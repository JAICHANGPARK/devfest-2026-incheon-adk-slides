#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

BUILD_MODE="--release"
START_WEB=1
WEB_ONLY=0
KEEP_WEB=0

for arg in "$@"; do
  case "$arg" in
    --debug) BUILD_MODE="--debug" ;;
    --release) BUILD_MODE="--release" ;;
    --no-web) START_WEB=0 ;;
    --web-only) WEB_ONLY=1 ;;
    --keep-web) KEEP_WEB=1 ;;
    -h|--help)
      cat <<'HELP'
Usage: ./scripts/start_presentation.sh [options]

Reads GEMINI_API_KEY / GEMINI_MODEL / ADK_WEB_PORT from .env.local (or .env / shell env)
and starts both the 74/77 adk web server and the macOS 3D presentation app together.

Options:
  --release   Run Flutter macOS app in release mode (default)
  --debug     Run Flutter macOS app in debug mode
  --no-web    Skip starting the local adk web server
  --web-only  Only start/restart adk web on port 8000 and exit
  --keep-web  Keep adk web running after the presentation app closes
HELP
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

load_presentation_env() {
  local env_file line key value is_local
  for env_file in "$REPO_ROOT/.env" "$REPO_ROOT/.env.local"; do
    [[ -f "$env_file" ]] || continue
    is_local=0
    [[ "$env_file" == *.env.local ]] && is_local=1
    while IFS= read -r line || [[ -n "$line" ]]; do
      line="${line#"${line%%[![:space:]]*}"}"
      [[ -z "$line" || "$line" == \#* ]] && continue
      line="${line#export }"
      [[ "$line" == *=* ]] || continue
      key="${line%%=*}"
      key="${key%"${key##*[![:space:]]}"}"
      value="${line#*=}"
      value="${value#"${value%%[![:space:]]*}"}"
      value="${value%"${value##*[![:space:]]}"}"
      if [[ "$value" == \"*\" && "$value" == *\" && ${#value} -ge 2 ]]; then
        value="${value:1:${#value}-2}"
      elif [[ "$value" == \'*\' && "$value" == *\' && ${#value} -ge 2 ]]; then
        value="${value:1:${#value}-2}"
      fi
      [[ -z "$value" || "$value" == "YOUR_API_KEY" || "$value" == *"YOUR_API_KEY"* ]] && continue
      case "$key" in
        GEMINI_API_KEY|GOOGLE_API_KEY|GEMINI_MODEL|ADK_WEB_PORT)
          if [[ "$is_local" -eq 1 || -z "${!key:-}" ]]; then
            export "$key=$value"
            if [[ "$is_local" -eq 1 && "$key" == "GEMINI_API_KEY" ]]; then
              export "GOOGLE_API_KEY=$value"
            elif [[ "$is_local" -eq 1 && "$key" == "GOOGLE_API_KEY" ]]; then
              export "GEMINI_API_KEY=$value"
            fi
          fi
          ;;
      esac
    done < "$env_file"
  done
}

load_presentation_env

EFFECTIVE_API_KEY="${GEMINI_API_KEY:-${GOOGLE_API_KEY:-}}"
if [[ "$EFFECTIVE_API_KEY" == "YOUR_API_KEY" || "$EFFECTIVE_API_KEY" == *"YOUR_API_KEY"* ]]; then
  EFFECTIVE_API_KEY=""
fi
MODEL="${GEMINI_MODEL:-gemini-4-hydrogen}"
PORT="${ADK_WEB_PORT:-8000}"

if [[ -n "$EFFECTIVE_API_KEY" ]]; then
  export GEMINI_API_KEY="$EFFECTIVE_API_KEY"
  export GOOGLE_API_KEY="$EFFECTIVE_API_KEY"
  echo "[DevFest Slides] API key: configured (model: $MODEL)"
else
  echo "[DevFest Slides] API key: not set (offline fallback mode, model: $MODEL)"
  echo "[DevFest Slides] Tip: cp .env.example .env.local and set GEMINI_API_KEY=..."
fi

ADK_WEB_PID=""
cleanup() {
  if [[ -n "$ADK_WEB_PID" && "$KEEP_WEB" -eq 0 && "$WEB_ONLY" -eq 0 ]]; then
    echo "[DevFest Slides] Stopping adk web (pid: $ADK_WEB_PID)..."
    kill "$ADK_WEB_PID" 2>/dev/null || true
    lsof -ti tcp:"$PORT" | xargs kill 2>/dev/null || true
  fi
}
trap cleanup EXIT INT TERM

if [[ "$START_WEB" -eq 1 ]]; then
  lsof -ti tcp:"$PORT" | xargs kill -9 2>/dev/null || true
  sleep 0.5
  ADK_WEB_LOG="/tmp/devfest_2026_adk_web.log"
  echo "[DevFest Slides] Starting adk web on http://127.0.0.1:${PORT}/dev-ui/ (log: $ADK_WEB_LOG)"
  env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY \
    NO_PROXY=127.0.0.1,localhost \
    GEMINI_MODEL="$MODEL" \
    ADK_WEB_PORT="$PORT" \
    "$SCRIPT_DIR/run_adk_web_demo.sh" >"$ADK_WEB_LOG" 2>&1 &
  ADK_WEB_PID=$!

  READY=0
  for _ in $(seq 1 25); do
    if env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY \
      curl -sf "http://127.0.0.1:${PORT}/list-apps" >/dev/null 2>&1; then
      READY=1
      break
    fi
    sleep 1
  done

  if [[ "$READY" -eq 1 ]]; then
    echo "[DevFest Slides] adk web ready at http://127.0.0.1:${PORT}/dev-ui/"
  else
    echo "[DevFest Slides] Warning: adk web did not respond within 25s (see $ADK_WEB_LOG)" >&2
  fi
fi

if [[ "$WEB_ONLY" -eq 1 ]]; then
  echo "[DevFest Slides] --web-only complete. adk web stays running on http://127.0.0.1:${PORT}/dev-ui/"
  exit 0
fi

cd "$REPO_ROOT"
DART_DEFINES=(--dart-define=GEMINI_MODEL="$MODEL")
if [[ -n "$EFFECTIVE_API_KEY" ]]; then
  DART_DEFINES+=(--dart-define=GEMINI_API_KEY="$EFFECTIVE_API_KEY")
fi

echo "[DevFest Slides] Launching macOS presentation app ($BUILD_MODE)..."
exec env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY \
  NO_PROXY=127.0.0.1,localhost \
  flutter run -d macos "$BUILD_MODE" "${DART_DEFINES[@]}"
