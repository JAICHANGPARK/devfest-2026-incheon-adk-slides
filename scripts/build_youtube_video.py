#!/usr/bin/env python3
"""Generate slide-by-slide Gemini TTS narration and assemble a YouTube 1080p MP4."""

from __future__ import annotations

import argparse
import base64
from concurrent.futures import ThreadPoolExecutor, as_completed
import json
import os
from pathlib import Path
import random
import re
import ssl
import subprocess
import sys
import time
import urllib.error
import urllib.request
import wave

DEFAULT_MODEL = "gemini-3.8-flash-tts"
DEFAULT_VOICE = "Charon"
DEFAULT_STYLE = "calm, clear, professional Korean tech conference presenter"
TARGET_SAMPLE_RATE = 24000
TARGET_CHANNELS = 1
TARGET_SAMPLE_WIDTH = 2


def get_gcloud_access_token() -> str:
    """Obtain an OAuth2 access token from gcloud without proxy/custom CA interference."""
    clean_env = dict(os.environ)
    for var in (
        "http_proxy",
        "https_proxy",
        "HTTP_PROXY",
        "HTTPS_PROXY",
        "SSL_CERT_FILE",
        "REQUESTS_CA_BUNDLE",
        "CURL_CA_BUNDLE",
    ):
        clean_env.pop(var, None)
    clean_env["NO_PROXY"] = "127.0.0.1,localhost"
    proc = subprocess.run(
        ["gcloud", "auth", "print-access-token"],
        env=clean_env,
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0 or not proc.stdout.strip():
        raise RuntimeError(
            f"gcloud auth print-access-token failed: {proc.stderr.strip()}"
        )
    return proc.stdout.strip()


def load_gemini_api_key(repo_root: Path) -> str:
    """Resolve GEMINI_API_KEY from .env.local first, then environment, without printing it."""
    dot_env = repo_root / ".env.local"
    if dot_env.exists():
        for raw_line in dot_env.read_text(encoding="utf-8").splitlines():
            line = raw_line.strip()
            if not line or line.startswith("#"):
                continue
            if line.startswith("export "):
                line = line[len("export ") :].strip()
            if line.startswith("GEMINI_API_KEY="):
                val = line.split("=", 1)[1].strip()
                if (val.startswith('"') and val.endswith('"')) or (
                    val.startswith("'") and val.endswith("'")
                ):
                    val = val[1:-1]
                if val:
                    return val.strip()
    env_key = os.environ.get("GEMINI_API_KEY", "").strip()
    if env_key:
        return env_key
    raise RuntimeError("GEMINI_API_KEY not found in .env.local or environment")


def is_valid_wav(path: Path) -> bool:
    """Return True if path exists, exceeds 10KB, and opens cleanly via wave."""
    if not path.exists() or path.stat().st_size <= 10 * 1024:
        return False
    try:
        with wave.open(str(path), "rb") as wf:
            return wf.getnframes() > 0 and wf.getframerate() > 0
    except Exception:
        return False


def parse_sample_rate(mime_type: str) -> int:
    match = re.search(r"rate=(\d+)", mime_type or "")
    return int(match.group(1)) if match else TARGET_SAMPLE_RATE


def pcm_or_wav_to_wav_bytes(raw_bytes: bytes, mime_type: str, out_path: Path) -> None:
    """Write decoded Gemini audio bytes as a valid WAV file atomically."""
    tmp_path = out_path.with_suffix(".wav.tmp")
    if raw_bytes.startswith(b"RIFF"):
        tmp_path.write_bytes(raw_bytes)
    else:
        rate = parse_sample_rate(mime_type)
        with wave.open(str(tmp_path), "wb") as wf:
            wf.setnchannels(TARGET_CHANNELS)
            wf.setsampwidth(TARGET_SAMPLE_WIDTH)
            wf.setframerate(rate)
            wf.writeframes(raw_bytes)
    os.replace(tmp_path, out_path)


def ensure_uniform_wav(path: Path) -> None:
    """Resample in-place via ffmpeg if a WAV is not 24kHz mono 16-bit PCM."""
    with wave.open(str(path), "rb") as wf:
        ch = wf.getnchannels()
        sw = wf.getsampwidth()
        sr = wf.getframerate()
    if ch == TARGET_CHANNELS and sw == TARGET_SAMPLE_WIDTH and sr == TARGET_SAMPLE_RATE:
        return
    tmp_path = path.with_suffix(".norm.wav")
    subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-v",
            "error",
            "-i",
            str(path),
            "-ac",
            str(TARGET_CHANNELS),
            "-ar",
            str(TARGET_SAMPLE_RATE),
            "-sample_fmt",
            "s16",
            str(tmp_path),
        ],
        check=True,
    )
    os.replace(tmp_path, path)


def _build_tts_body(
    *,
    script: str,
    voice: str,
    style: str,
    use_speech_metadata: bool,
) -> bytes:
    part: dict[str, object] = {"text": script.strip()}
    if use_speech_metadata and style:
        part["speechMetadata"] = {"style": style}
    payload = {
        "contents": [
            {
                "role": "user",
                "parts": [part],
            }
        ],
        "generationConfig": {
            "responseModalities": ["AUDIO"],
            "speechConfig": {
                "voiceConfig": {
                    "prebuiltVoiceConfig": {
                        "voiceName": voice,
                    }
                }
            },
        },
    }
    return json.dumps(payload, ensure_ascii=False).encode("utf-8")


def synthesize_slide_tts(
    *,
    model: str,
    voice: str,
    page: int,
    total: int,
    script: str,
    out_path: Path,
    api_key: str = "",
    vertex_project: str = "",
    vertex_location: str = "global",
    access_token: str = "",
    style: str = DEFAULT_STYLE,
) -> tuple[int, float]:
    """Synthesize a single slide's script into a WAV file with retries."""
    if is_valid_wav(out_path):
        ensure_uniform_wav(out_path)
        with wave.open(str(out_path), "rb") as wf:
            dur = wf.getnframes() / float(wf.getframerate())
        return page, dur

    if vertex_project:
        host = (
            "aiplatform.googleapis.com"
            if vertex_location == "global"
            else f"{vertex_location}-aiplatform.googleapis.com"
        )
        url = (
            f"https://{host}/v1/projects/{vertex_project}/locations/"
            f"{vertex_location}/publishers/google/models/{model}:generateContent"
        )
        headers = {
            "Content-Type": "application/json; charset=utf-8",
            "Authorization": f"Bearer {access_token}",
            "x-goog-user-project": vertex_project,
        }
    else:
        url = (
            f"https://generativelanguage.googleapis.com/v1beta/models/"
            f"{model}:generateContent"
        )
        headers = {
            "Content-Type": "application/json; charset=utf-8",
            "x-goog-api-key": api_key,
        }
    use_speech_metadata = bool(vertex_project and style)
    body = _build_tts_body(
        script=script,
        voice=voice,
        style=style,
        use_speech_metadata=use_speech_metadata,
    )
    ca_file = next(
        (
            p
            for p in (
                "/etc/ssl/cert.pem",
                "/opt/homebrew/etc/ca-certificates/cert.pem",
            )
            if os.path.exists(p)
        ),
        None,
    )
    ssl_ctx = ssl.create_default_context(cafile=ca_file)
    opener = urllib.request.build_opener(
        urllib.request.ProxyHandler({}),
        urllib.request.HTTPSHandler(context=ssl_ctx),
    )

    last_err: Exception | None = None
    for attempt in range(1, 7):
        req = urllib.request.Request(
            url,
            data=body,
            method="POST",
            headers=headers,
        )
        try:
            with opener.open(req, timeout=120) as resp:
                resp_json = json.loads(resp.read().decode("utf-8"))
            candidates = resp_json.get("candidates") or []
            audio_part = None
            for cand in candidates:
                parts = (cand.get("content") or {}).get("parts") or []
                for part in parts:
                    inline = part.get("inlineData") or part.get("inline_data")
                    if inline and inline.get("data"):
                        audio_part = inline
                        break
                if audio_part:
                    break
            if not audio_part:
                raise RuntimeError(
                    f"Slide {page}: missing inlineData audio in response: "
                    f"{json.dumps(resp_json, ensure_ascii=False)[:400]}"
                )
            raw_bytes = base64.b64decode(audio_part["data"])
            mime_type = audio_part.get("mimeType") or audio_part.get("mime_type") or ""
            pcm_or_wav_to_wav_bytes(raw_bytes, mime_type, out_path)
            ensure_uniform_wav(out_path)
            with wave.open(str(out_path), "rb") as wf:
                dur = wf.getnframes() / float(wf.getframerate())
            print(f"[{page:02d}/{total}] {out_path.name} ({dur:.2f}s)", flush=True)
            return page, dur
        except urllib.error.HTTPError as exc:
            err_body = exc.read().decode("utf-8", errors="replace")[:500]
            if (
                exc.code == 400
                and use_speech_metadata
                and "speechmetadata" in err_body.lower()
            ):
                use_speech_metadata = False
                body = _build_tts_body(
                    script=script,
                    voice=voice,
                    style=style,
                    use_speech_metadata=False,
                )
                continue
            last_err = RuntimeError(
                f"Slide {page} HTTP {exc.code}: {err_body}"
            )
            if exc.code in (400, 401, 402, 403, 404) or (
                exc.code == 429 and "per day" in err_body.lower()
            ):
                raise last_err from exc
        except (urllib.error.URLError, TimeoutError, RuntimeError) as exc:
            last_err = exc

        delay = min(30.0, (2 ** (attempt - 1)) * 1.5 + random.uniform(0.1, 0.9))
        print(
            f"[retry {attempt}/6] slide {page:02d} failed ({last_err}); sleeping {delay:.1f}s",
            file=sys.stderr,
            flush=True,
        )
        time.sleep(delay)

    raise RuntimeError(f"Slide {page} failed after 6 attempts: {last_err}")


def format_yt_timestamp(seconds: float, force_hours: bool = False) -> str:
    total_sec = max(0, int(round(seconds)))
    h = total_sec // 3600
    m = (total_sec % 3600) // 60
    s = total_sec % 60
    if h > 0 or force_hours:
        return f"{h}:{m:02d}:{s:02d}"
    return f"{m:02d}:{s:02d}"


def format_srt_timestamp(seconds: float) -> str:
    ms_total = max(0, int(round(seconds * 1000.0)))
    h = ms_total // 3_600_000
    ms_total %= 3_600_000
    m = ms_total // 60_000
    ms_total %= 60_000
    s = ms_total // 1000
    ms = ms_total % 1000
    return f"{h:02d}:{m:02d}:{s:02d},{ms:03d}"


def split_caption_chunks(text: str, max_chars: int = 44) -> list[str]:
    """Split Korean narration text into balanced 1-2 line subtitle chunks."""
    cleaned = re.sub(r"\s+", " ", text.strip())
    if not cleaned:
        return []
    raw_sentences = re.split(r"(?<=[.!?])\s+", cleaned)
    chunks: list[str] = []
    for sent in raw_sentences:
        sent = sent.strip()
        if not sent:
            continue
        if len(sent) <= max_chars:
            chunks.append(sent)
            continue
        words = sent.split(" ")
        buf = ""
        for w in words:
            candidate = f"{buf} {w}".strip() if buf else w
            if len(candidate) <= max_chars:
                buf = candidate
            else:
                if buf:
                    chunks.append(buf)
                buf = w
        if buf:
            chunks.append(buf)

    formatted: list[str] = []
    for chunk in chunks:
        if len(chunk) <= 24:
            formatted.append(chunk)
        else:
            mid = len(chunk) // 2
            best_split = -1
            best_dist = 999
            for idx, ch in enumerate(chunk):
                if ch == " " and abs(idx - mid) < best_dist:
                    best_dist = abs(idx - mid)
                    best_split = idx
            if best_split > 0:
                formatted.append(f"{chunk[:best_split]}\n{chunk[best_split + 1:]}")
            else:
                formatted.append(chunk)
    return formatted


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--notes", default="exports/speaker_notes.json")
    parser.add_argument("--slides-dir", default="exports/slides")
    parser.add_argument("--out-dir", default="exports/video")
    parser.add_argument(
        "--output", default="exports/devfest-2026-incheon-adk-slides-youtube.mp4"
    )
    parser.add_argument("--model", default=DEFAULT_MODEL)
    parser.add_argument("--voice", default=DEFAULT_VOICE)
    parser.add_argument("--workers", type=int, default=3)
    parser.add_argument("--limit", type=int, default=0)
    parser.add_argument("--vertex-project", default="")
    parser.add_argument("--vertex-location", default="global")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    notes_path = (repo_root / args.notes).resolve()
    slides_dir = (repo_root / args.slides_dir).resolve()
    out_dir = (repo_root / args.out_dir).resolve()
    audio_dir = out_dir / "audio"
    output_mp4 = (repo_root / args.output).resolve()

    out_dir.mkdir(parents=True, exist_ok=True)
    audio_dir.mkdir(parents=True, exist_ok=True)
    output_mp4.parent.mkdir(parents=True, exist_ok=True)

    if args.vertex_project:
        access_token = get_gcloud_access_token()
        api_key = ""
    else:
        access_token = ""
        api_key = load_gemini_api_key(repo_root)
    notes = json.loads(notes_path.read_text(encoding="utf-8"))
    slide_pngs = sorted(
        p
        for p in slides_dir.glob("*.png")
        if "_overview_songdo_map" not in p.name
    )
    if len(notes) != len(slide_pngs):
        raise RuntimeError(
            f"Mismatch between notes ({len(notes)}) and slide PNGs ({len(slide_pngs)})"
        )

    if args.limit and args.limit > 0:
        notes = notes[: args.limit]
        slide_pngs = slide_pngs[: args.limit]

    total = len(notes)
    if args.vertex_project:
        print(
            f"Generating TTS for {total} slides via Vertex AI "
            f"(project={args.vertex_project}, location={args.vertex_location}, "
            f"model={args.model}, voice={args.voice})...",
            flush=True,
        )
    else:
        print(
            f"Generating TTS for {total} slides using {args.model} (voice={args.voice})...",
            flush=True,
        )

    # Probe the first uncached slide synchronously so auth/billing/daily quota issues fail fast.
    probe_note = next(
        (
            n
            for n in notes
            if not is_valid_wav(audio_dir / f"slide_{int(n['page']):02d}.wav")
        ),
        notes[0],
    )
    probe_page = int(probe_note["page"])
    synthesize_slide_tts(
        api_key=api_key,
        vertex_project=args.vertex_project,
        vertex_location=args.vertex_location,
        access_token=access_token,
        model=args.model,
        voice=args.voice,
        page=probe_page,
        total=total,
        script=probe_note["script"],
        out_path=audio_dir / f"slide_{probe_page:02d}.wav",
    )

    remaining_notes = [n for n in notes if int(n["page"]) != probe_page]
    if remaining_notes:
        with ThreadPoolExecutor(max_workers=max(1, args.workers)) as pool:
            futures = [
                pool.submit(
                    synthesize_slide_tts,
                    api_key=api_key,
                    vertex_project=args.vertex_project,
                    vertex_location=args.vertex_location,
                    access_token=access_token,
                    model=args.model,
                    voice=args.voice,
                    page=int(note["page"]),
                    total=total,
                    script=note["script"],
                    out_path=audio_dir / f"slide_{int(note['page']):02d}.wav",
                )
                for note in remaining_notes
            ]
            for fut in as_completed(futures):
                fut.result()

    # Assemble sample-accurate full PCM narration.
    full_wav = out_dir / "full_narration.wav"
    slide_timings: list[dict[str, object]] = []
    frame_cursor = 0
    bytes_per_frame = TARGET_CHANNELS * TARGET_SAMPLE_WIDTH

    with wave.open(str(full_wav), "wb") as out_wf:
        out_wf.setnchannels(TARGET_CHANNELS)
        out_wf.setsampwidth(TARGET_SAMPLE_WIDTH)
        out_wf.setframerate(TARGET_SAMPLE_RATE)

        for idx, (note, png_path) in enumerate(zip(notes, slide_pngs)):
            page = int(note["page"])
            wav_path = audio_dir / f"slide_{page:02d}.wav"
            lead_sec = 0.50 if idx == 0 else 0.35
            tail_sec = 1.50 if idx == total - 1 else (0.85 if idx == 0 else 0.75)
            lead_frames = int(round(lead_sec * TARGET_SAMPLE_RATE))
            tail_frames = int(round(tail_sec * TARGET_SAMPLE_RATE))

            with wave.open(str(wav_path), "rb") as in_wf:
                pcm_frames = in_wf.readframes(in_wf.getnframes())
                speech_frames = in_wf.getnframes()

            out_wf.writeframes(b"\x00" * (lead_frames * bytes_per_frame))
            out_wf.writeframes(pcm_frames)
            out_wf.writeframes(b"\x00" * (tail_frames * bytes_per_frame))

            total_slide_frames = lead_frames + speech_frames + tail_frames
            start_sec = frame_cursor / float(TARGET_SAMPLE_RATE)
            speech_start_sec = (frame_cursor + lead_frames) / float(TARGET_SAMPLE_RATE)
            speech_end_sec = (
                frame_cursor + lead_frames + speech_frames
            ) / float(TARGET_SAMPLE_RATE)
            end_sec = (frame_cursor + total_slide_frames) / float(TARGET_SAMPLE_RATE)
            frame_cursor += total_slide_frames

            slide_timings.append(
                {
                    "page": page,
                    "sectionLabel": note["sectionLabel"],
                    "title": note["title"],
                    "script": note["script"],
                    "png": png_path,
                    "start_sec": start_sec,
                    "speech_start_sec": speech_start_sec,
                    "speech_end_sec": speech_end_sec,
                    "end_sec": end_sec,
                    "duration_sec": end_sec - start_sec,
                }
            )

    total_duration = frame_cursor / float(TARGET_SAMPLE_RATE)
    print(f"Assembled full narration WAV: {total_duration:.2f}s", flush=True)

    # Loudness-normalize audio for YouTube (-16 LUFS).
    norm_m4a = out_dir / "full_narration_norm.m4a"
    subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-v",
            "warning",
            "-i",
            str(full_wav),
            "-af",
            "loudnorm=I=-16:TP=-1.5:LRA=11",
            "-ar",
            "48000",
            "-ac",
            "2",
            "-c:a",
            "aac",
            "-b:a",
            "192k",
            str(norm_m4a),
        ],
        check=True,
    )

    # Write ffmpeg concat manifest.
    concat_txt = out_dir / "slides_concat.txt"
    concat_lines: list[str] = []
    for item in slide_timings:
        escaped = str(item["png"]).replace("'", "'\\''")
        concat_lines.append(f"file '{escaped}'")
        concat_lines.append(f"duration {item['duration_sec']:.6f}")
    last_escaped = str(slide_timings[-1]["png"]).replace("'", "'\\''")
    concat_lines.append(f"file '{last_escaped}'")
    concat_txt.write_text("\n".join(concat_lines) + "\n", encoding="utf-8")

    print("Encoding 1080p YouTube MP4 via ffmpeg...", flush=True)
    subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-v",
            "warning",
            "-f",
            "concat",
            "-safe",
            "0",
            "-i",
            str(concat_txt),
            "-i",
            str(norm_m4a),
            "-vf",
            "scale=1920:1080:flags=lanczos,format=yuv420p",
            "-c:v",
            "libx264",
            "-tune",
            "stillimage",
            "-preset",
            "medium",
            "-crf",
            "20",
            "-r",
            "30",
            "-c:a",
            "copy",
            "-movflags",
            "+faststart",
            "-shortest",
            str(output_mp4),
        ],
        check=True,
    )

    # Write YouTube Chapters & full 77-slide timestamps.
    chapters_path = output_mp4.parent / "youtube_chapters.txt"
    timestamps_77_path = output_mp4.parent / "youtube_timestamps_77.txt"
    force_hours = total_duration >= 3600

    seen_sections: set[str] = set()
    chapter_lines: list[str] = []
    slide_lines: list[str] = []
    for item in slide_timings:
        ts = format_yt_timestamp(float(item["start_sec"]), force_hours=force_hours)
        sec = str(item["sectionLabel"])
        title = str(item["title"])
        page = int(item["page"])
        if sec not in seen_sections:
            seen_sections.add(sec)
            chapter_lines.append(f"{ts} {sec} - {title}")
        slide_lines.append(f"{ts} [{page:02d}] {sec} | {title}")

    chapters_path.write_text("\n".join(chapter_lines) + "\n", encoding="utf-8")
    timestamps_77_path.write_text("\n".join(slide_lines) + "\n", encoding="utf-8")

    # Write Korean SRT subtitles aligned proportionally to speech intervals.
    srt_path = output_mp4.with_suffix(".srt")
    srt_blocks: list[str] = []
    cue_idx = 1
    for item in slide_timings:
        chunks = split_caption_chunks(str(item["script"]))
        if not chunks:
            continue
        s_start = float(item["speech_start_sec"])
        s_end = float(item["speech_end_sec"])
        span = max(0.5, s_end - s_start)
        weights = [max(1, len(c.replace("\n", ""))) for c in chunks]
        total_w = float(sum(weights))
        cursor = s_start
        for chunk, w in zip(chunks, weights):
            chunk_dur = span * (w / total_w)
            c_start = cursor
            c_end = min(s_end, cursor + chunk_dur)
            cursor = c_end
            srt_blocks.append(
                f"{cue_idx}\n"
                f"{format_srt_timestamp(c_start)} --> {format_srt_timestamp(c_end)}\n"
                f"{chunk}\n"
            )
            cue_idx += 1

    srt_path.write_text("\n".join(srt_blocks), encoding="utf-8")
    print(f"DONE -> {output_mp4} ({total_duration:.2f}s)", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
