#!/usr/bin/env python3
"""Embeds external Textures/*.png URIs directly into bundled Kenney CC0 .glb files.

Kenney's GLB exports reference sibling `Textures/colormap.png` (etc.) by relative
URI, which Flutter's asset-bundled `Node.fromGlbAsset` cannot resolve when only
the `.glb` is shipped. This script packs each kit's PNG directly into the GLB's
BIN chunk as a glTF 2.0 `bufferView` + `mimeType: "image/png"` so every model is
100% self-contained with zero broken external URIs.
"""

from __future__ import annotations

import json
import pathlib
import struct
import sys

GLB_MAGIC = 0x46546C67  # 'glTF'
GLB_VERSION = 2
CHUNK_JSON = 0x4E4F534A  # 'JSON'
CHUNK_BIN = 0x004E4942   # 'BIN\0'

MODELS_DIR = pathlib.Path(__file__).resolve().parents[2] / 'assets' / 'models'
CACHE_DIR = pathlib.Path('/tmp/kenney_tex_cache')

# Exact 1:1 mapping from each bundled GLB filename to its source Kenney kit.
GLB_TO_KIT: dict[str, str] = {
    'car_ambulance.glb': 'car',
    'car_delivery.glb': 'car',
    'car_hatchback.glb': 'car',
    'car_police.glb': 'car',
    'car_sedan.glb': 'car',
    'car_suv.glb': 'car',
    'car_taxi.glb': 'car',
    'car_van.glb': 'car',
    'bldg_commercial_a.glb': 'city-commercial',
    'bldg_commercial_b.glb': 'city-commercial',
    'bldg_commercial_c.glb': 'city-commercial',
    'prop_awning.glb': 'city-commercial',
    'prop_parasol.glb': 'city-commercial',
    'bldg_suburban_a.glb': 'city-suburban',
    'bldg_suburban_b.glb': 'city-suburban',
    'bldg_suburban_c.glb': 'city-suburban',
    'prop_chimney.glb': 'city-industrial',
    'prop_roof_tank.glb': 'city-industrial',
    'prop_barrier.glb': 'retro-urban',
    'prop_dumpster.glb': 'retro-urban',
    'dc_chair.glb': 'space-station',
    'dc_console_wide.glb': 'space-station',
    'dc_display_wall.glb': 'space-station',
    'dc_floor_panel.glb': 'space-station',
    'dc_pipe.glb': 'space-station',
    'dc_pipe_bend.glb': 'space-station',
    'dc_terminal.glb': 'space-station',
    'dc_wall_detail.glb': 'space-station',
    'food_croissant.glb': 'food',
    'food_cup_coffee.glb': 'food',
}


def resolve_png(kit: str, uri: str) -> bytes:
    filename = pathlib.Path(uri).name
    candidate = CACHE_DIR / f'{kit}__{filename}'
    if not candidate.exists():
        raise FileNotFoundError(f'Missing cached texture {candidate} for {kit}/{uri}')
    data = candidate.read_bytes()
    if data[:8] != b'\x89PNG\r\n\x1a\n':
        raise ValueError(f'Invalid PNG signature in {candidate}')
    return data


def embed_textures_in_glb(glb_path: pathlib.Path, kit: str) -> tuple[int, int]:
    raw = glb_path.read_bytes()
    magic, version, total_len = struct.unpack_from('<III', raw, 0)
    if magic != GLB_MAGIC or version != GLB_VERSION:
        raise ValueError(f'Not a glTF 2.0 GLB: {glb_path}')

    json_len, json_type = struct.unpack_from('<II', raw, 12)
    if json_type != CHUNK_JSON:
        raise ValueError(f'Expected JSON chunk first in {glb_path}')
    doc = json.loads(raw[20 : 20 + json_len].decode('utf-8'))

    bin_header_off = 20 + json_len
    if bin_header_off < len(raw):
        bin_len, bin_type = struct.unpack_from('<II', raw, bin_header_off)
        if bin_type != CHUNK_BIN:
            raise ValueError(f'Expected BIN chunk second in {glb_path}')
        bin_data = bytearray(raw[bin_header_off + 8 : bin_header_off + 8 + bin_len])
    else:
        bin_data = bytearray()

    images = doc.get('images', [])
    buffer_views = doc.setdefault('bufferViews', [])
    buffers = doc.setdefault('buffers', [{'byteLength': len(bin_data)}])

    embedded_count = 0
    for img in images:
        uri = img.get('uri')
        if not uri:
            continue
        png_bytes = resolve_png(kit, uri)
        # Pad BIN buffer to 4-byte boundary before appending image bytes.
        while len(bin_data) % 4 != 0:
            bin_data.append(0)
        offset = len(bin_data)
        bin_data.extend(png_bytes)
        bv_index = len(buffer_views)
        buffer_views.append({
            'buffer': 0,
            'byteOffset': offset,
            'byteLength': len(png_bytes),
        })
        img.pop('uri', None)
        img['bufferView'] = bv_index
        img['mimeType'] = 'image/png'
        embedded_count += 1

    # Normalize cartoon-friendly PBR factors on retro-urban props that exported metallic=1.0.
    for mat in doc.get('materials', []):
        pbr = mat.get('pbrMetallicRoughness')
        if isinstance(pbr, dict) and kit == 'retro-urban':
            pbr['metallicFactor'] = 0.0
            pbr['roughnessFactor'] = max(float(pbr.get('roughnessFactor', 0.85)), 0.82)

    while len(bin_data) % 4 != 0:
        bin_data.append(0)
    buffers[0]['byteLength'] = len(bin_data)

    json_bytes = json.dumps(doc, separators=(',', ':'), ensure_ascii=False).encode('utf-8')
    while len(json_bytes) % 4 != 0:
        json_bytes += b' '

    new_total = 12 + 8 + len(json_bytes) + 8 + len(bin_data)
    out = bytearray()
    out.extend(struct.pack('<III', GLB_MAGIC, GLB_VERSION, new_total))
    out.extend(struct.pack('<II', len(json_bytes), CHUNK_JSON))
    out.extend(json_bytes)
    out.extend(struct.pack('<II', len(bin_data), CHUNK_BIN))
    out.extend(bin_data)

    glb_path.write_bytes(bytes(out))
    return embedded_count, len(out) - len(raw)


def main() -> int:
    total_embedded = 0
    total_delta = 0
    for name, kit in sorted(GLB_TO_KIT.items()):
        path = MODELS_DIR / name
        if not path.exists():
            print(f'ERROR: missing {path}', file=sys.stderr)
            return 1
        count, delta = embed_textures_in_glb(path, kit)
        total_embedded += count
        total_delta += delta
        print(f'Embedded {count} PNG(s) into {name:26s} (kit={kit:15s}, +{delta:6d} bytes)')

    # Verify zero remaining external image URIs across ALL bundled GLBs.
    remaining = []
    for glb in sorted(MODELS_DIR.rglob('*.glb')):
        raw = glb.read_bytes()
        c0_len, _ = struct.unpack_from('<II', raw, 12)
        doc = json.loads(raw[20 : 20 + c0_len].decode('utf-8'))
        for img in doc.get('images', []):
            if 'uri' in img:
                remaining.append((glb.name, img['uri']))
    if remaining:
        print(f'ERROR: unresolved image URIs remain: {remaining}', file=sys.stderr)
        return 1

    print(f'SUCCESS: embedded {total_embedded} textures across {len(GLB_TO_KIT)} GLBs (+{total_delta / 1024:.1f} KB total, 0 external URIs left).')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
