#!/usr/bin/env python3
"""Generates a high-detail 42U GPU Server Rack GLB (`assets/models/dc_server_rack.glb`).

Builds a multi-material PBR glTF 2.0 binary (`1.12m W x 2.42m H x 1.02m D`,
grounded at `y = 0`, front bezel facing `+Z`) featuring:
- Anodized dark steel chassis, chamfered corner posts & rubber leveling feet
- Recessed inner bay, side ventilation ribs & top cable-management duct collar
- 19-inch chrome mounting rails with pull handles
- 1U top network switch + 3x 4U GPU compute blades with circular intake grilles
  + 3x 2U NVMe storage trays + 3U bottom UPS louver bay
- Dark visor indicator strips positioned cleanly for pulsing rack LEDs
"""

from __future__ import annotations

import json
import math
import os
import struct
from typing import Dict, List, Tuple


class MeshBuilder:
    def __init__(self) -> None:
        self.pos: List[float] = []
        self.norm: List[float] = []
        self.idx: List[int] = []

    def add_box(
        self,
        cx: float,
        cy: float,
        cz: float,
        w: float,
        h: float,
        d: float,
    ) -> None:
        hx, hy, hz = w * 0.5, h * 0.5, d * 0.5
        faces = [
            # +Z front
            ((0, 0, 1), [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]),
            # -Z back
            ((0, 0, -1), [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)]),
            # +X right
            ((1, 0, 0), [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)]),
            # -X left
            ((-1, 0, 0), [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)]),
            # +Y top
            ((0, 1, 0), [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)]),
            # -Y bottom
            ((0, -1, 0), [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)]),
        ]
        for (nx, ny, nz), corners in faces:
            base = len(self.pos) // 3
            for x, y, z in corners:
                self.pos.extend([cx + x, cy + y, cz + z])
                self.norm.extend([nx, ny, nz])
            self.idx.extend([base, base + 1, base + 2, base, base + 2, base + 3])

    def add_cylinder_z(
        self,
        cx: float,
        cy: float,
        cz: float,
        radius: float,
        depth: float,
        segments: int = 16,
    ) -> None:
        z0 = cz - depth * 0.5
        z1 = cz + depth * 0.5
        # Front cap (+Z) & Back cap (-Z)
        for z_val, nz, flip in [(z1, 1.0, False), (z0, -1.0, True)]:
            center_idx = len(self.pos) // 3
            self.pos.extend([cx, cy, z_val])
            self.norm.extend([0.0, 0.0, nz])
            ring_start = len(self.pos) // 3
            for i in range(segments):
                a = 2.0 * math.pi * i / segments
                self.pos.extend([cx + radius * math.cos(a), cy + radius * math.sin(a), z_val])
                self.norm.extend([0.0, 0.0, nz])
            for i in range(segments):
                i_next = (i + 1) % segments
                if flip:
                    self.idx.extend([center_idx, ring_start + i_next, ring_start + i])
                else:
                    self.idx.extend([center_idx, ring_start + i, ring_start + i_next])
        # Side barrel
        base = len(self.pos) // 3
        for i in range(segments + 1):
            a = 2.0 * math.pi * (i % segments) / segments
            ca, sa = math.cos(a), math.sin(a)
            self.pos.extend([cx + radius * ca, cy + radius * sa, z0])
            self.norm.extend([ca, sa, 0.0])
            self.pos.extend([cx + radius * ca, cy + radius * sa, z1])
            self.norm.extend([ca, sa, 0.0])
        for i in range(segments):
            v = base + i * 2
            self.idx.extend([v, v + 2, v + 3, v, v + 3, v + 1])

    def add_cylinder_y(
        self,
        cx: float,
        cy: float,
        cz: float,
        radius: float,
        height: float,
        segments: int = 12,
    ) -> None:
        y0 = cy - height * 0.5
        y1 = cy + height * 0.5
        for y_val, ny, flip in [(y1, 1.0, False), (y0, -1.0, True)]:
            center_idx = len(self.pos) // 3
            self.pos.extend([cx, y_val, cz])
            self.norm.extend([0.0, ny, 0.0])
            ring_start = len(self.pos) // 3
            for i in range(segments):
                a = 2.0 * math.pi * i / segments
                self.pos.extend([cx + radius * math.cos(a), y_val, cz + radius * math.sin(a)])
                self.norm.extend([0.0, ny, 0.0])
            for i in range(segments):
                i_next = (i + 1) % segments
                if flip:
                    self.idx.extend([center_idx, ring_start + i_next, ring_start + i])
                else:
                    self.idx.extend([center_idx, ring_start + i, ring_start + i_next])
        base = len(self.pos) // 3
        for i in range(segments + 1):
            a = 2.0 * math.pi * (i % segments) / segments
            ca, sa = math.cos(a), math.sin(a)
            self.pos.extend([cx + radius * ca, y0, cz + radius * sa])
            self.norm.extend([ca, 0.0, sa])
            self.pos.extend([cx + radius * ca, y1, cz + radius * sa])
            self.norm.extend([ca, 0.0, sa])
        for i in range(segments):
            v = base + i * 2
            self.idx.extend([v, v + 3, v + 2, v, v + 1, v + 3])


def build_rack_primitives() -> Dict[str, MeshBuilder]:
    """Constructs separated material buckets for the 42U GPU Server Rack."""
    chassis = MeshBuilder()   # Dark anodized cabinet shell
    recess = MeshBuilder()    # Deep matte interior bay & fan cavities
    chrome = MeshBuilder()    # 19-inch mounting rails, latches & pull handles
    bezel = MeshBuilder()     # Brushed slate compute & storage faceplates
    visor = MeshBuilder()     # Subtle cyan/emerald glass accent trim strips

    w, h, d = 1.12, 2.42, 1.02
    foot_h = 0.06

    # 1. 4 Heavy-duty rubber leveling feet at corners (`y = 0 .. 0.06`)
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            recess.add_cylinder_y(sx * 0.46, foot_h * 0.5, sz * 0.41, 0.055, foot_h, segments=12)

    # 2. Outer cabinet frame: top plinth, bottom plinth, back wall, left/right side panels, corner posts
    frame_y0 = foot_h
    frame_h = h - foot_h - 0.08  # Leave room at top for cable duct collar
    frame_cy = frame_y0 + frame_h * 0.5

    # Solid rear & interior core (`d = 0.88` centered slightly back to form a crisp front recess)
    chassis.add_box(0.0, frame_cy, -0.05, w - 0.04, frame_h, d - 0.14)
    # Recessed dark front bay backing (`z = 0.39`)
    recess.add_box(0.0, frame_cy, 0.395, w - 0.16, frame_h - 0.12, 0.02)

    # Bottom base plinth & top roof plinth (full width/depth)
    chassis.add_box(0.0, frame_y0 + 0.035, 0.0, w, 0.07, d)
    chassis.add_box(0.0, frame_y0 + frame_h - 0.035, 0.0, w, 0.07, d)

    # 4 Chamfered vertical outer structural corner pillars
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            chassis.add_box(sx * (w * 0.5 - 0.045), frame_cy, sz * (d * 0.5 - 0.045), 0.09, frame_h, 0.09)

    # Side ventilation louvers (7 horizontal cooling ribs per side)
    for sx in (-1.0, 1.0):
        for i in range(7):
            ry = 0.38 + i * 0.27
            bezel.add_box(sx * (w * 0.5 - 0.008), ry, -0.02, 0.024, 0.16, 0.64)

    # Top cable management duct collar & cooling exhaust shroud (`y = 2.34 .. 2.42`)
    chassis.add_box(0.0, 2.38, -0.04, 0.72, 0.08, 0.54)
    recess.add_box(0.0, 2.385, -0.04, 0.62, 0.075, 0.44)
    chrome.add_box(-0.42, 2.37, 0.38, 0.14, 0.06, 0.10)
    chrome.add_box(0.42, 2.37, 0.38, 0.14, 0.06, 0.10)

    # 3. 19-inch chrome vertical rack rails on Left & Right inside front bezel (`z = 0.445`)
    for sx in (-1.0, 1.0):
        chrome.add_box(sx * 0.445, frame_cy, 0.44, 0.035, frame_h - 0.16, 0.03)

    # 4. Internal 42U hardware stack (bottom UPS -> 3x NVMe 2U -> 3x GPU 4U -> 1U switch)
    z_face = 0.435

    def add_handle(hx: float, hy: float, hz: float, hh: float) -> None:
        # U-shaped silver pull handle projecting forward
        chrome.add_box(hx, hy + hh * 0.38, hz + 0.02, 0.016, 0.016, 0.04)
        chrome.add_box(hx, hy - hh * 0.38, hz + 0.02, 0.016, 0.016, 0.04)
        chrome.add_box(hx, hy, hz + 0.04, 0.018, hh * 0.80, 0.016)

    # Bottom 3U UPS / PDU unit (`y = 0.24`)
    bezel.add_box(0.0, 0.24, z_face, 0.84, 0.22, 0.05)
    for lx in (-0.28, -0.14, 0.0, 0.14, 0.28):
        recess.add_box(lx, 0.24, z_face + 0.022, 0.09, 0.14, 0.018)
    add_handle(-0.39, 0.24, z_face + 0.02, 0.14)
    add_handle(0.39, 0.24, z_face + 0.02, 0.14)

    # 3x 2U NVMe storage trays (`y = 0.46, 0.62, 0.78`)
    for tray in range(3):
        ty = 0.45 + tray * 0.155
        bezel.add_box(0.0, ty, z_face, 0.84, 0.13, 0.05)
        for bay in range(6):
            bx = -0.30 + bay * 0.12
            recess.add_box(bx, ty, z_face + 0.023, 0.095, 0.09, 0.015)
            chrome.add_box(bx - 0.032, ty, z_face + 0.032, 0.014, 0.06, 0.012)
        add_handle(-0.39, ty, z_face + 0.02, 0.10)
        add_handle(0.39, ty, z_face + 0.02, 0.10)

    # 3x 4U High-Density AI/GPU Compute Blades (`y = 1.04, 1.38, 1.72`)
    for gpu in range(3):
        gy = 1.03 + gpu * 0.34
        bezel.add_box(0.0, gy, z_face, 0.84, 0.29, 0.055)
        chrome.add_box(0.0, gy + 0.125, z_face + 0.026, 0.74, 0.014, 0.012)
        # Dual circular turbine intake grilles per GPU blade + central heatsink channel
        for fx in (-0.21, 0.21):
            recess.add_cylinder_z(fx, gy - 0.01, z_face + 0.024, 0.095, 0.02, segments=16)
            chrome.add_cylinder_z(fx, gy - 0.01, z_face + 0.029, 0.026, 0.018, segments=10)
        recess.add_box(0.0, gy - 0.01, z_face + 0.025, 0.12, 0.16, 0.016)
        visor.add_box(0.0, gy - 0.105, z_face + 0.030, 0.56, 0.018, 0.01)
        add_handle(-0.39, gy, z_face + 0.025, 0.22)
        add_handle(0.39, gy, z_face + 0.025, 0.22)

    # Top 1U Top-of-Rack Network Switch (`y = 2.02`) + 1U Patch Panel (`y = 2.15`)
    for sy, ports in [(2.01, 8), (2.14, 10)]:
        bezel.add_box(0.0, sy, z_face, 0.84, 0.105, 0.05)
        for p in range(ports):
            px = -0.30 + p * (0.60 / (ports - 1))
            recess.add_box(px, sy, z_face + 0.024, 0.042, 0.048, 0.015)
        visor.add_box(-0.35, sy, z_face + 0.028, 0.03, 0.02, 0.01)

    return {
        "rack_chassis": chassis,
        "rack_recess": recess,
        "rack_chrome": chrome,
        "rack_bezel": bezel,
        "rack_visor": visor,
    }


def export_glb(path: str, parts: Dict[str, MeshBuilder]) -> None:
    materials = {
        "rack_chassis": {
            "name": "anodized_chassis",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.055, 0.075, 0.115, 1.0],
                "metallicFactor": 0.65,
                "roughnessFactor": 0.36,
            },
        },
        "rack_recess": {
            "name": "matte_cavity",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.020, 0.028, 0.045, 1.0],
                "metallicFactor": 0.25,
                "roughnessFactor": 0.68,
            },
        },
        "rack_chrome": {
            "name": "brushed_chrome",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.68, 0.74, 0.82, 1.0],
                "metallicFactor": 0.88,
                "roughnessFactor": 0.22,
            },
        },
        "rack_bezel": {
            "name": "slate_faceplate",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.11, 0.15, 0.22, 1.0],
                "metallicFactor": 0.52,
                "roughnessFactor": 0.40,
            },
        },
        "rack_visor": {
            "name": "cyan_visor_accent",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.10, 0.62, 0.68, 1.0],
                "metallicFactor": 0.20,
                "roughnessFactor": 0.18,
            },
            "emissiveFactor": [0.08, 0.55, 0.62],
        },
    }

    bin_chunks: List[bytes] = []
    buffer_views: List[dict] = []
    accessors: List[dict] = []
    meshes: List[dict] = []
    nodes: List[dict] = []
    gltf_materials: List[dict] = []

    offset = 0

    def append_bytes(raw: bytes) -> Tuple[int, int]:
        nonlocal offset
        pad = (4 - (len(raw) % 4)) % 4
        padded = raw + b"\x00" * pad
        bv_idx = len(buffer_views)
        buffer_views.append({
            "buffer": 0,
            "byteOffset": offset,
            "byteLength": len(raw),
        })
        bin_chunks.append(padded)
        offset += len(padded)
        return bv_idx, len(raw)

    for mat_idx, (name, mb) in enumerate(parts.items()):
        gltf_materials.append(materials[name])
        v_count = len(mb.pos) // 3
        xs = mb.pos[0::3]
        ys = mb.pos[1::3]
        zs = mb.pos[2::3]
        pos_min = [min(xs), min(ys), min(zs)]
        pos_max = [max(xs), max(ys), max(zs)]

        pos_bytes = struct.pack(f"<{len(mb.pos)}f", *mb.pos)
        norm_bytes = struct.pack(f"<{len(mb.norm)}f", *mb.norm)
        idx_bytes = struct.pack(f"<{len(mb.idx)}I", *mb.idx)

        bv_pos, _ = append_bytes(pos_bytes)
        bv_norm, _ = append_bytes(norm_bytes)
        bv_idx, _ = append_bytes(idx_bytes)

        acc_pos = len(accessors)
        accessors.append({
            "bufferView": bv_pos,
            "componentType": 5126,  # FLOAT
            "count": v_count,
            "type": "VEC3",
            "min": pos_min,
            "max": pos_max,
        })
        acc_norm = len(accessors)
        accessors.append({
            "bufferView": bv_norm,
            "componentType": 5126,
            "count": v_count,
            "type": "VEC3",
        })
        acc_idx = len(accessors)
        accessors.append({
            "bufferView": bv_idx,
            "componentType": 5125,  # UNSIGNED_INT
            "count": len(mb.idx),
            "type": "SCALAR",
        })

        mesh_idx = len(meshes)
        meshes.append({
            "name": name,
            "primitives": [{
                "attributes": {"POSITION": acc_pos, "NORMAL": acc_norm},
                "indices": acc_idx,
                "material": mat_idx,
            }],
        })
        nodes.append({"name": name, "mesh": mesh_idx})

    bin_blob = b"".join(bin_chunks)
    gltf = {
        "asset": {"version": "2.0", "generator": "adk_dart_3d_slides/generate_dc_rack_glb.py"},
        "scene": 0,
        "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes,
        "meshes": meshes,
        "materials": gltf_materials,
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": len(bin_blob)}],
    }

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    json_pad = (4 - (len(json_bytes) % 4)) % 4
    json_bytes += b" " * json_pad

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_blob)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total_len))
        f.write(struct.pack("<II", len(json_bytes), 0x4E4F534A))
        f.write(json_bytes)
        f.write(struct.pack("<II", len(bin_blob), 0x004E4942))
        f.write(bin_blob)

    print(f"Wrote {path} ({total_len} bytes, {len(nodes)} sub-meshes)")


if __name__ == "__main__":
    out = os.path.join(
        os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
        "assets",
        "models",
        "dc_server_rack.glb",
    )
    export_glb(out, build_rack_primitives())
