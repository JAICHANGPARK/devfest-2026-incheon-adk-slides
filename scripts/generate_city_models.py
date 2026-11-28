#!/usr/bin/env python3
"""Generates sculpted 3D glTF 2.0 (.glb) models for ADK Agents City.

Pure Python standard library (zero external dependencies). Produces right-handed
Y-up binary glTF 2.0 assets with smooth/blended vertex normals, linear RGBA
vertex colors (COLOR_0), and clean child node groups (`trunk`/`crown`, etc.)
ready for `flutter_scene` `InstancedMesh` rendering.

Run from the repository root:
    python3 scripts/generate_city_models.py
"""

from __future__ import annotations

import json
import math
import os
import random
import struct
from typing import Callable, Iterable


ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT_DIR, "assets", "models")


def srgb_to_linear(c: float) -> float:
    c = max(0.0, min(1.0, c))
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_lin(h: int) -> tuple[float, float, float]:
    r = ((h >> 16) & 0xFF) / 255.0
    g = ((h >> 8) & 0xFF) / 255.0
    b = (h & 0xFF) / 255.0
    return (srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b))


def mix3(
    a: tuple[float, float, float],
    b: tuple[float, float, float],
    t: float,
) -> tuple[float, float, float]:
    t = max(0.0, min(1.0, t))
    return (
        a[0] + (b[0] - a[0]) * t,
        a[1] + (b[1] - a[1]) * t,
        a[2] + (b[2] - a[2]) * t,
    )


def v_add(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_sub(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_mul(a: tuple[float, float, float], s: float) -> tuple[float, float, float]:
    return (a[0] * s, a[1] * s, a[2] * s)


def v_dot(a: tuple[float, float, float], b: tuple[float, float, float]) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def v_cross(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def v_len(a: tuple[float, float, float]) -> float:
    return math.sqrt(v_dot(a, a))


def v_norm(a: tuple[float, float, float]) -> tuple[float, float, float]:
    l = v_len(a)
    return (0.0, 1.0, 0.0) if l < 1e-8 else (a[0] / l, a[1] / l, a[2] / l)


def fbm3(x: float, y: float, z: float, seed: float = 0.0) -> float:
    """Deterministic smooth 3D pseudo-FBM in roughly [-1, 1]."""
    p1 = math.sin(x * 2.1 + y * 1.7 + seed) * math.cos(z * 2.3 - x * 1.3 + seed * 0.7)
    p2 = math.sin(x * 4.7 - z * 3.9 + seed * 1.9) * math.cos(y * 4.3 + x * 2.1 - seed)
    p3 = math.sin((x + y + z) * 8.1 + seed * 2.7)
    return 0.56 * p1 + 0.30 * p2 + 0.14 * p3


class MeshBuilder:
    def __init__(self) -> None:
        self.positions: list[tuple[float, float, float]] = []
        self.normals: list[tuple[float, float, float]] = []
        self.colors: list[tuple[float, float, float, float]] = []
        self.indices: list[int] = []

    def add_vertex(
        self,
        pos: tuple[float, float, float],
        norm: tuple[float, float, float],
        col: tuple[float, float, float],
    ) -> int:
        idx = len(self.positions)
        self.positions.append(pos)
        self.normals.append(v_norm(norm))
        self.colors.append((col[0], col[1], col[2], 1.0))
        return idx

    def add_tri(self, i0: int, i1: int, i2: int) -> None:
        self.indices.extend((i0, i1, i2))

    def add_quad_ccw(self, a: int, b: int, c: int, d: int) -> None:
        self.indices.extend((a, b, c, a, c, d))

    def add_box(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        col: tuple[float, float, float],
        rot_x: float = 0.0,
        rot_y: float = 0.0,
        rot_z: float = 0.0,
    ) -> None:
        hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5

        def rot(v: tuple[float, float, float]) -> tuple[float, float, float]:
            x, y, z = v
            if rot_x:
                cx, sx = math.cos(rot_x), math.sin(rot_x)
                y, z = y * cx - z * sx, y * sx + z * cx
            if rot_y:
                cy, sy = math.cos(rot_y), math.sin(rot_y)
                x, z = x * cy + z * sy, -x * sy + z * cy
            if rot_z:
                cz, sz = math.cos(rot_z), math.sin(rot_z)
                x, y = x * cz - y * sz, x * sz + y * cz
            return v_add(center, (x, y, z))

        def rot_n(n: tuple[float, float, float]) -> tuple[float, float, float]:
            x, y, z = n
            if rot_x:
                cx, sx = math.cos(rot_x), math.sin(rot_x)
                y, z = y * cx - z * sx, y * sx + z * cx
            if rot_y:
                cy, sy = math.cos(rot_y), math.sin(rot_y)
                x, z = x * cy + z * sy, -x * sy + z * cy
            if rot_z:
                cz, sz = math.cos(rot_z), math.sin(rot_z)
                x, y = x * cz - y * sz, x * sz + y * cz
            return v_norm((x, y, z))

        faces = [
            ((0, 0, 1), [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)], 1.0),
            ((0, 0, -1), [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)], 0.94),
            ((1, 0, 0), [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)], 0.96),
            ((-1, 0, 0), [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)], 0.92),
            ((0, 1, 0), [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)], 1.04),
            ((0, -1, 0), [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)], 0.78),
        ]
        for n, pts, shade in faces:
            rn = rot_n(n)
            c = (min(1.0, col[0] * shade), min(1.0, col[1] * shade), min(1.0, col[2] * shade))
            ids = [self.add_vertex(rot(p), rn, c) for p in pts]
            self.add_quad_ccw(ids[0], ids[1], ids[2], ids[3])

    def add_cylinder_y(
        self,
        bottom_y: float,
        top_y: float,
        r_bot: float,
        r_top: float,
        col_bot: tuple[float, float, float],
        col_top: tuple[float, float, float],
        cx: float = 0.0,
        cz: float = 0.0,
        segs: int = 16,
        cap_bottom: bool = True,
        cap_top: bool = True,
    ) -> None:
        self.add_swept_tube(
            [(cx, bottom_y, cz), (cx, top_y, cz)],
            [r_bot, r_top],
            lambda t, a, p: mix3(col_bot, col_top, t),
            segs=segs,
            cap_start=cap_bottom,
            cap_end=cap_top,
        )

    def add_cylinder_x(
        self,
        x0: float,
        x1: float,
        radius: float,
        col: tuple[float, float, float],
        cy: float = 0.0,
        cz: float = 0.0,
        segs: int = 16,
    ) -> None:
        pts = [(x0, cy, cz), (x1, cy, cz)]
        self.add_swept_tube(
            pts,
            [radius, radius],
            lambda t, a, p: col,
            segs=segs,
            cap_start=True,
            cap_end=True,
        )

    def add_swept_tube(
        self,
        pts: list[tuple[float, float, float]],
        radii: list[float],
        color_fn: Callable[[float, float, tuple[float, float, float]], tuple[float, float, float]],
        segs: int = 10,
        cap_start: bool = True,
        cap_end: bool = True,
    ) -> None:
        n_rings = len(pts)
        rings: list[list[int]] = []

        prev_n: tuple[float, float, float] | None = None
        for i in range(n_rings):
            t_param = i / max(1, n_rings - 1)
            if i == 0:
                tangent = v_norm(v_sub(pts[1], pts[0]))
            elif i == n_rings - 1:
                tangent = v_norm(v_sub(pts[-1], pts[-2]))
            else:
                tangent = v_norm(v_sub(pts[i + 1], pts[i - 1]))

            if prev_n is None:
                ref = (0.0, 0.0, 1.0) if abs(tangent[2]) < 0.85 else (1.0, 0.0, 0.0)
                n_vec = v_norm(v_cross(ref, tangent))
            else:
                proj = v_sub(prev_n, v_mul(tangent, v_dot(prev_n, tangent)))
                n_vec = v_norm(proj) if v_len(proj) > 1e-5 else v_norm(v_cross((1.0, 0.0, 0.0), tangent))
            b_vec = v_norm(v_cross(tangent, n_vec))
            prev_n = n_vec

            ring: list[int] = []
            r = radii[i]
            for s in range(segs):
                a = s / segs * 2.0 * math.pi
                ca, sa = math.cos(a), math.sin(a)
                radial = v_add(v_mul(n_vec, ca), v_mul(b_vec, sa))
                pos = v_add(pts[i], v_mul(radial, r))
                col = color_fn(t_param, a, pos)
                ring.append(self.add_vertex(pos, radial, col))
            rings.append(ring)

        for i in range(n_rings - 1):
            r0, r1 = rings[i], rings[i + 1]
            for s in range(segs):
                sn = (s + 1) % segs
                self.add_quad_ccw(r0[s], r0[sn], r1[sn], r1[s])

        if cap_start:
            tangent0 = v_norm(v_sub(pts[0], pts[1]))
            col0 = color_fn(0.0, 0.0, pts[0])
            c_idx = self.add_vertex(pts[0], tangent0, col0)
            cap_ring = [self.add_vertex(self.positions[v], tangent0, col0) for v in rings[0]]
            for s in range(segs):
                sn = (s + 1) % segs
                self.add_tri(c_idx, cap_ring[sn], cap_ring[s])

        if cap_end:
            tangent1 = v_norm(v_sub(pts[-1], pts[-2]))
            col1 = color_fn(1.0, 0.0, pts[-1])
            c_idx = self.add_vertex(pts[-1], tangent1, col1)
            cap_ring = [self.add_vertex(self.positions[v], tangent1, col1) for v in rings[-1]]
            for s in range(segs):
                sn = (s + 1) % segs
                self.add_tri(c_idx, cap_ring[s], cap_ring[sn])

    def add_icosphere_cluster(
        self,
        center: tuple[float, float, float],
        rx: float,
        ry: float,
        rz: float,
        crown_mid: tuple[float, float, float],
        crown_rad: float,
        col_dark: tuple[float, float, float],
        col_mid: tuple[float, float, float],
        col_lit: tuple[float, float, float],
        seed: float,
        subdivisions: int = 2,
        displace_amp: float = 0.22,
    ) -> None:
        verts, tris = _make_icosphere(subdivisions)
        base_idx = len(self.positions)

        local_pts: list[tuple[float, float, float]] = []
        for vx, vy, vz in verts:
            px0 = center[0] + vx * rx
            py0 = center[1] + vy * ry
            pz0 = center[2] + vz * rz
            n_val = fbm3(px0 * 1.15, py0 * 1.15, pz0 * 1.15, seed=seed)
            scale = 1.0 + n_val * displace_amp
            px = center[0] + vx * rx * scale
            py = center[1] + vy * ry * scale
            pz = center[2] + vz * rz * scale
            local_pts.append((px, py, pz))

        accum_norm = [[0.0, 0.0, 0.0] for _ in range(len(local_pts))]
        for a, b, c in tris:
            p0, p1, p2 = local_pts[a], local_pts[b], local_pts[c]
            fn = v_cross(v_sub(p1, p0), v_sub(p2, p0))
            for k in (a, b, c):
                accum_norm[k][0] += fn[0]
                accum_norm[k][1] += fn[1]
                accum_norm[k][2] += fn[2]

        for i, pos in enumerate(local_pts):
            local_n = v_norm(tuple(accum_norm[i]))
            outward_n = v_norm(v_sub(pos, crown_mid))
            # Soft foliage normal blend removes faceted plastic speculars.
            blended_n = v_norm(v_add(v_mul(local_n, 0.55), v_mul(outward_n, 0.45)))

            rel = v_sub(pos, crown_mid)
            h_frac = max(0.0, min(1.0, (rel[1] / max(0.35, crown_rad) + 1.0) * 0.5))
            outer = min(1.0, v_len(rel) / max(0.4, crown_rad * 1.05))
            micro = 0.5 + 0.5 * fbm3(pos[0] * 2.2, pos[1] * 2.2, pos[2] * 2.2, seed=seed + 13.7)
            shade = 0.58 * h_frac + 0.27 * outer + 0.15 * micro
            if shade < 0.5:
                col = mix3(col_dark, col_mid, shade * 2.0)
            else:
                col = mix3(col_mid, col_lit, (shade - 0.5) * 2.0)

            self.positions.append(pos)
            self.normals.append(blended_n)
            self.colors.append((col[0], col[1], col[2], 1.0))

        for a, b, c in tris:
            self.indices.extend((base_idx + a, base_idx + b, base_idx + c))


def _make_icosphere(subdivisions: int) -> tuple[list[tuple[float, float, float]], list[tuple[int, int, int]]]:
    t = (1.0 + math.sqrt(5.0)) / 2.0
    raw = [
        (-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0),
        (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t),
        (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1),
    ]
    verts = [v_norm(v) for v in raw]
    tris = [
        (0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11),
        (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
        (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9),
        (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1),
    ]
    for _ in range(subdivisions):
        mid_cache: dict[tuple[int, int], int] = {}

        def midpoint(i0: int, i1: int) -> int:
            key = (min(i0, i1), max(i0, i1))
            if key in mid_cache:
                return mid_cache[key]
            m = v_norm(v_mul(v_add(verts[i0], verts[i1]), 0.5))
            idx = len(verts)
            verts.append(m)
            mid_cache[key] = idx
            return idx

        next_tris: list[tuple[int, int, int]] = []
        for a, b, c in tris:
            ab = midpoint(a, b)
            bc = midpoint(b, c)
            ca = midpoint(c, a)
            next_tris.extend([(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)])
        tris = next_tris
    return verts, tris


def write_glb(path: str, parts: dict[str, MeshBuilder]) -> None:
    buf = bytearray()
    buffer_views: list[dict[str, int]] = []
    accessors: list[dict[str, object]] = []
    meshes: list[dict[str, object]] = []
    nodes: list[dict[str, object]] = []

    def append_bytes(data: bytes, target: int) -> int:
        offset = len(buf)
        buf.extend(data)
        while len(buf) % 4 != 0:
            buf.append(0)
        bv_idx = len(buffer_views)
        buffer_views.append({
            "buffer": 0,
            "byteOffset": offset,
            "byteLength": len(data),
            "target": target,
        })
        return bv_idx

    for name, mb in parts.items():
        v_count = len(mb.positions)
        if v_count == 0 or not mb.indices:
            continue

        pos_bytes = bytearray()
        norm_bytes = bytearray()
        col_bytes = bytearray()
        lo = [float("inf"), float("inf"), float("inf")]
        hi = [float("-inf"), float("-inf"), float("-inf")]

        for (x, y, z), (nx, ny, nz), (r, g, b, a) in zip(mb.positions, mb.normals, mb.colors):
            lo[0], hi[0] = min(lo[0], x), max(hi[0], x)
            lo[1], hi[1] = min(lo[1], y), max(hi[1], y)
            lo[2], hi[2] = min(lo[2], z), max(hi[2], z)
            pos_bytes.extend(struct.pack("<fff", x, y, z))
            norm_bytes.extend(struct.pack("<fff", nx, ny, nz))
            col_bytes.extend(struct.pack("<ffff", r, g, b, a))

        idx_bytes = struct.pack(f"<{len(mb.indices)}I", *mb.indices)

        bv_pos = append_bytes(bytes(pos_bytes), 34962)
        bv_norm = append_bytes(bytes(norm_bytes), 34962)
        bv_col = append_bytes(bytes(col_bytes), 34962)
        bv_idx = append_bytes(idx_bytes, 34963)

        acc_pos = len(accessors)
        accessors.append({
            "bufferView": bv_pos,
            "componentType": 5126,
            "count": v_count,
            "type": "VEC3",
            "min": lo,
            "max": hi,
        })
        acc_norm = len(accessors)
        accessors.append({
            "bufferView": bv_norm,
            "componentType": 5126,
            "count": v_count,
            "type": "VEC3",
        })
        acc_col = len(accessors)
        accessors.append({
            "bufferView": bv_col,
            "componentType": 5126,
            "count": v_count,
            "type": "VEC4",
        })
        acc_idx = len(accessors)
        accessors.append({
            "bufferView": bv_idx,
            "componentType": 5125,
            "count": len(mb.indices),
            "type": "SCALAR",
        })

        mesh_idx = len(meshes)
        meshes.append({
            "name": name,
            "primitives": [{
                "attributes": {
                    "POSITION": acc_pos,
                    "NORMAL": acc_norm,
                    "COLOR_0": acc_col,
                },
                "indices": acc_idx,
                "mode": 4,
            }],
        })
        nodes.append({"name": name, "mesh": mesh_idx})

    gltf = {
        "asset": {"version": "2.0", "generator": "adk-slides generate_city_models.py"},
        "scene": 0,
        "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes,
        "meshes": meshes,
        "buffers": [{"byteLength": len(buf)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
    }
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(buf)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total_len))
        f.write(struct.pack("<II", len(json_bytes), 0x4E4F534A))
        f.write(json_bytes)
        f.write(struct.pack("<II", len(buf), 0x004E4942))
        f.write(buf)
    print(f"Wrote {os.path.relpath(path, ROOT_DIR):36s} ({total_len / 1024:6.1f} KB)")


def _sample_spline(
    p0: tuple[float, float, float],
    p1: tuple[float, float, float],
    p2: tuple[float, float, float],
    steps: int,
) -> list[tuple[float, float, float]]:
    out = []
    for i in range(steps + 1):
        t = i / steps
        omt = 1.0 - t
        out.append((
            omt * omt * p0[0] + 2 * omt * t * p1[0] + t * t * p2[0],
            omt * omt * p0[1] + 2 * omt * t * p1[1] + t * t * p2[1],
            omt * omt * p0[2] + 2 * omt * t * p1[2] + t * t * p2[2],
        ))
    return out


def build_deciduous_tree(
    filename: str,
    seed: int,
    trunk_h: float,
    base_r: float,
    branch_count: int,
    spread_r: float,
    crown_center_y: float,
    crown_rx: float,
    crown_ry: float,
    lobe_count: int,
    bark_dark: int,
    bark_light: int,
    leaf_dark: int,
    leaf_mid: int,
    leaf_lit: int,
    sub_branches: bool = True,
) -> None:
    rnd = random.Random(seed)
    trunk = MeshBuilder()
    crown = MeshBuilder()

    b_dark = hex_lin(bark_dark)
    b_light = hex_lin(bark_light)

    # Flared trunk rising gracefully into the crown.
    trunk_pts = []
    trunk_radii = []
    rings = 8
    lean_x = rnd.uniform(-0.14, 0.14)
    lean_z = rnd.uniform(-0.14, 0.14)
    for i in range(rings + 1):
        t = i / rings
        flare = 1.48 if i == 0 else (1.16 if i == 1 else 1.0)
        sx = lean_x * (t ** 1.3) + 0.08 * math.sin(t * 3.4 + seed)
        sz = lean_z * (t ** 1.3) + 0.07 * math.cos(t * 2.8 + seed)
        trunk_pts.append((sx, t * trunk_h, sz))
        trunk_radii.append(base_r * (1.0 - 0.56 * t) * flare)

    def bark_col(t: float, a: float, p: tuple[float, float, float]) -> tuple[float, float, float]:
        groove = 0.08 * math.sin(a * 4.0 + p[1] * 3.5)
        return mix3(b_dark, b_light, min(1.0, t * 0.85 + 0.15 + groove))

    trunk.add_swept_tube(trunk_pts, trunk_radii, bark_col, segs=10, cap_start=True, cap_end=True)

    # Spreading primary limbs + optional secondary forks.
    for b in range(branch_count):
        ang = (b / branch_count) * 2.0 * math.pi + rnd.uniform(-0.35, 0.35)
        h0 = trunk_h * rnd.uniform(0.56, 0.88)
        t0 = min(1.0, h0 / trunk_h)
        start = (
            lean_x * (t0 ** 1.3) + 0.08 * math.sin(t0 * 3.4 + seed),
            h0,
            lean_z * (t0 ** 1.3) + 0.07 * math.cos(t0 * 2.8 + seed),
        )
        reach = spread_r * rnd.uniform(0.65, 0.96)
        lift = trunk_h * rnd.uniform(0.32, 0.55)
        end = (
            start[0] + math.cos(ang) * reach,
            start[1] + lift,
            start[2] + math.sin(ang) * reach,
        )
        mid = (
            (start[0] + end[0]) * 0.5 + math.cos(ang + 0.4) * 0.12,
            (start[1] + end[1]) * 0.5 + 0.18,
            (start[2] + end[2]) * 0.5 + math.sin(ang + 0.4) * 0.12,
        )
        b_pts = _sample_spline(start, mid, end, 4)
        b_rad = [base_r * 0.44 * (1.0 - 0.65 * (k / 4.0)) for k in range(5)]
        trunk.add_swept_tube(b_pts, b_rad, bark_col, segs=7, cap_start=False, cap_end=True)

        if sub_branches:
            for side in (-0.65, 0.65):
                sub_start = b_pts[2]
                sub_ang = ang + side + rnd.uniform(-0.2, 0.2)
                sub_reach = spread_r * rnd.uniform(0.35, 0.52)
                sub_end = (
                    sub_start[0] + math.cos(sub_ang) * sub_reach,
                    sub_start[1] + rnd.uniform(0.45, 0.85),
                    sub_start[2] + math.sin(sub_ang) * sub_reach,
                )
                sub_mid = (
                    (sub_start[0] + sub_end[0]) * 0.5,
                    (sub_start[1] + sub_end[1]) * 0.5 + 0.12,
                    (sub_start[2] + sub_end[2]) * 0.5,
                )
                trunk.add_swept_tube(
                    _sample_spline(sub_start, sub_mid, sub_end, 3),
                    [base_r * 0.22, base_r * 0.16, base_r * 0.11, base_r * 0.06],
                    bark_col,
                    segs=6,
                    cap_start=False,
                    cap_end=True,
                )

    c_dark = hex_lin(leaf_dark)
    c_mid = hex_lin(leaf_mid)
    c_lit = hex_lin(leaf_lit)
    crown_mid = (0.0, crown_center_y, 0.0)
    crown_rad = max(crown_rx, crown_ry)

    # Organic fibonacci-golden-angle foliage lobe layout + top crown core.
    for i in range(lobe_count):
        if i == 0:
            pos = (0.0, crown_center_y + crown_ry * 0.22, 0.0)
            rx = crown_rx * 0.46
            ry = crown_ry * 0.44
        else:
            frac = i / lobe_count
            phi = math.acos(1.0 - 1.55 * frac)
            theta = i * 2.3999632 + rnd.uniform(-0.22, 0.22)
            radial_scale = 0.52 + 0.44 * math.sin(phi)
            pos = (
                math.sin(phi) * math.cos(theta) * crown_rx * radial_scale,
                crown_center_y + math.cos(phi) * crown_ry * 0.72 + rnd.uniform(-0.18, 0.18),
                math.sin(phi) * math.sin(theta) * crown_rx * radial_scale,
            )
            rx = crown_rx * rnd.uniform(0.32, 0.46)
            ry = crown_ry * rnd.uniform(0.32, 0.46)
        crown.add_icosphere_cluster(
            pos,
            rx,
            ry,
            rx * rnd.uniform(0.9, 1.12),
            crown_mid,
            crown_rad,
            c_dark,
            c_mid,
            c_lit,
            seed=seed * 17.3 + i * 3.1,
            subdivisions=2,
            displace_amp=0.22,
        )

    write_glb(os.path.join(OUT_DIR, filename), {"trunk": trunk, "crown": crown})


def build_pine_tree(filename: str) -> None:
    rnd = random.Random(42)
    trunk = MeshBuilder()
    crown = MeshBuilder()

    b_dark = hex_lin(0x4A3528)
    b_light = hex_lin(0x735642)

    def bark_col(t: float, a: float, p: tuple[float, float, float]) -> tuple[float, float, float]:
        return mix3(b_dark, b_light, min(1.0, 0.2 + t * 0.75 + 0.08 * math.sin(a * 5)))

    trunk_pts = [
        (0.0, 0.0, 0.0),
        (0.14, 0.65, 0.08),
        (0.26, 1.4, -0.05),
        (-0.08, 2.2, -0.14),
        (-0.22, 3.0, 0.05),
        (0.04, 3.7, 0.08),
    ]
    trunk_rad = [0.24, 0.18, 0.15, 0.13, 0.10, 0.06]
    trunk.add_swept_tube(trunk_pts, trunk_rad, bark_col, segs=10)

    pads = [
        ((0.95, 2.05, 0.45), (0.36, 1.55, 0.10), 1.05, 0.34),
        ((-1.05, 2.65, -0.35), (-0.12, 2.25, -0.14), 1.15, 0.36),
        ((0.42, 3.30, -0.78), (-0.18, 2.95, 0.04), 0.92, 0.32),
        ((0.02, 4.05, 0.06), (0.04, 3.60, 0.08), 0.98, 0.36),
    ]

    p_dark = hex_lin(0x1B3E2B)
    p_mid = hex_lin(0x2D5F42)
    p_lit = hex_lin(0x47825A)

    for idx, (pad_c, b_start, pr, ph) in enumerate(pads):
        mid = ((b_start[0] + pad_c[0]) * 0.5, (b_start[1] + pad_c[1]) * 0.5 - 0.08, (b_start[2] + pad_c[2]) * 0.5)
        end = (pad_c[0] * 0.85, pad_c[1] - 0.06, pad_c[2] * 0.85)
        trunk.add_swept_tube(
            _sample_spline(b_start, mid, end, 3),
            [0.085, 0.068, 0.05, 0.032],
            bark_col,
            segs=7,
            cap_start=False,
        )
        # Sculpted flattened cloud-pruned conifer pad (3 overlapping lobes per pad).
        for sub in range(3):
            ox = (sub - 1) * pr * 0.36 * (1 if idx % 2 == 0 else -1)
            oz = rnd.uniform(-0.22, 0.22) * pr
            crown.add_icosphere_cluster(
                (pad_c[0] + ox, pad_c[1] + sub * 0.04, pad_c[2] + oz),
                pr * 0.72,
                ph,
                pr * 0.68,
                (pad_c[0], pad_c[1] - 0.08, pad_c[2]),
                pr * 1.1,
                p_dark,
                p_mid,
                p_lit,
                seed=100 + idx * 11 + sub * 3,
                subdivisions=2,
                displace_amp=0.18,
            )

    write_glb(os.path.join(OUT_DIR, filename), {"trunk": trunk, "crown": crown})


def build_bush(filename: str) -> None:
    crown = MeshBuilder()
    c_dark = hex_lin(0x265434)
    c_mid = hex_lin(0x3F7A4D)
    c_lit = hex_lin(0x63A166)
    mid = (0.0, 0.42, 0.0)
    lobes = [
        (0.0, 0.48, 0.0, 0.44, 0.34, 0.44),
        (0.30, 0.36, 0.14, 0.32, 0.26, 0.30),
        (-0.32, 0.38, 0.12, 0.32, 0.27, 0.30),
        (0.12, 0.34, -0.30, 0.30, 0.24, 0.30),
        (-0.18, 0.36, -0.26, 0.29, 0.25, 0.29),
        (0.04, 0.56, 0.06, 0.28, 0.24, 0.28),
    ]
    for i, (x, y, z, rx, ry, rz) in enumerate(lobes):
        crown.add_icosphere_cluster(
            (x, y, z), rx, ry, rz, mid, 0.72, c_dark, c_mid, c_lit, seed=77 + i * 5, subdivisions=2, displace_amp=0.21
        )
    write_glb(os.path.join(OUT_DIR, filename), {"crown": crown})


def build_street_lamp(filename: str) -> None:
    pole = MeshBuilder()
    glow = MeshBuilder()
    iron_dark = hex_lin(0x222933)
    iron_top = hex_lin(0x364152)

    def iron_col(t: float, a: float, p: tuple[float, float, float]) -> tuple[float, float, float]:
        return mix3(iron_dark, iron_top, 0.3 + 0.5 * t)

    # Stepped cast-iron pedestal base + main tapered post.
    pole.add_cylinder_y(0.0, 0.16, 0.24, 0.20, iron_dark, iron_top, segs=12)
    pole.add_cylinder_y(0.16, 0.78, 0.15, 0.12, iron_dark, iron_top, segs=10)
    pole.add_cylinder_y(0.78, 3.65, 0.085, 0.055, iron_dark, iron_top, segs=10)

    # Decorative collar ring + curved gooseneck arm extending toward -Z (roadway).
    pole.add_cylinder_y(3.58, 3.70, 0.09, 0.09, iron_top, iron_top, segs=10)
    arm_pts = [
        (0.0, 3.65, 0.0),
        (0.0, 4.18, -0.24),
        (0.0, 4.35, -0.62),
        (0.0, 4.16, -0.96),
    ]
    pole.add_swept_tube(arm_pts, [0.052, 0.045, 0.040, 0.036], iron_col, segs=8)

    # Architectural lantern cap hood.
    pole.add_cylinder_y(4.08, 4.20, 0.24, 0.07, iron_dark, iron_top, cz=-0.96, segs=12)

    # Warm frosted lamp globe under the hood.
    g_dark = hex_lin(0xFCE8BE)
    g_mid = hex_lin(0xFFF3D4)
    g_lit = hex_lin(0xFFFDF5)
    glow.add_icosphere_cluster(
        (0.0, 3.96, -0.96),
        0.145,
        0.16,
        0.145,
        (0.0, 3.96, -0.96),
        0.2,
        g_dark,
        g_mid,
        g_lit,
        seed=9.0,
        subdivisions=2,
        displace_amp=0.0,
    )
    write_glb(os.path.join(OUT_DIR, filename), {"pole": pole, "glow": glow})


def build_park_bench(filename: str) -> None:
    frame = MeshBuilder()
    wood = MeshBuilder()
    iron = hex_lin(0x2B333E)
    cedar = hex_lin(0xB47B48)

    # Cast-iron leg frames & armrests left/right.
    for sx in (-0.64, 0.64):
        frame.add_box((sx, 0.22, 0.20), (0.06, 0.44, 0.07), iron)
        frame.add_box((sx, 0.22, -0.20), (0.06, 0.44, 0.07), iron)
        frame.add_box((sx, 0.42, 0.0), (0.07, 0.06, 0.48), iron)
        # Slanted backrest support + armrest.
        frame.add_box((sx, 0.66, -0.23), (0.06, 0.46, 0.06), iron, rot_x=-0.18)
        frame.add_box((sx, 0.62, 0.02), (0.07, 0.05, 0.44), iron)
        frame.add_box((sx, 0.52, 0.21), (0.06, 0.20, 0.06), iron)

    # 3 seat planks + 3 backrest slats.
    for iz, pz in enumerate((-0.14, 0.0, 0.14)):
        tint = mix3(cedar, hex_lin(0xC9905B), iz * 0.25)
        wood.add_box((0.0, 0.46, pz), (1.52, 0.045, 0.115), tint)
    for ib in range(3):
        by = 0.58 + ib * 0.13
        bz = -0.20 - ib * 0.024
        tint = mix3(hex_lin(0xA46D3D), cedar, ib * 0.35)
        wood.add_box((0.0, by, bz), (1.52, 0.10, 0.04), tint, rot_x=-0.18)

    write_glb(os.path.join(OUT_DIR, filename), {"frame": frame, "wood": wood})


def build_gym_props() -> None:
    # 1. Barbell (wide steel shaft + red 25kg + blue 20kg bumper plates)
    metal = MeshBuilder()
    plates = MeshBuilder()
    steel = hex_lin(0xCBD5E1)
    chrome_dark = hex_lin(0x94A3B8)
    red = hex_lin(0xD63838)
    blue = hex_lin(0x2D6CDF)

    metal.add_cylinder_x(-0.88, 0.88, 0.022, steel, segs=12)
    for side in (-1.0, 1.0):
        metal.add_cylinder_x(side * 0.56, side * 0.86, 0.036, chrome_dark, segs=12)
        p_in0, p_in1 = sorted((side * 0.60, side * 0.66))
        p_out0, p_out1 = sorted((side * 0.675, side * 0.725))
        plates.add_cylinder_x(p_in0, p_in1, 0.215, red, segs=22)
        plates.add_cylinder_x(p_out0, p_out1, 0.195, blue, segs=22)
    write_glb(os.path.join(OUT_DIR, "gym_barbell.glb"), {"metal": metal, "plates": plates})

    # 2. Dumbbell (compact chrome grip + hex rubber ends)
    d_metal = MeshBuilder()
    d_plates = MeshBuilder()
    rubber = hex_lin(0x252B34)
    d_metal.add_cylinder_x(-0.16, 0.16, 0.022, steel, segs=10)
    for side in (-1.0, 1.0):
        x0, x1 = sorted((side * 0.13, side * 0.23))
        d_plates.add_cylinder_x(x0, x1, 0.088, rubber, segs=6)
    write_glb(os.path.join(OUT_DIR, "gym_dumbbell.glb"), {"metal": d_metal, "plates": d_plates})


def _add_wheel_set(
    wheels: MeshBuilder,
    half_w: float,
    z_positions: list[float],
    radius: float,
    width: float = 0.22,
) -> None:
    tire = hex_lin(0x1E242C)
    hub = hex_lin(0xCBD5E1)
    for z in z_positions:
        for sx in (-1.0, 1.0):
            x_in = sx * (half_w - width * 0.65)
            x_out = sx * (half_w + width * 0.35)
            x0, x1 = sorted((x_in, x_out))
            wheels.add_cylinder_x(x0, x1, radius, tire, cy=radius, cz=z, segs=16)
            hub_out = sx * (half_w + width * 0.42)
            hx0, hx1 = sorted((x_out - sx * 0.02, hub_out))
            wheels.add_cylinder_x(hx0, hx1, radius * 0.56, hub, cy=radius, cz=z, segs=12)


def build_vehicles() -> None:
    dark_glass = hex_lin(0x223244)
    headlight = hex_lin(0xFFF6D6)
    taillight = hex_lin(0xD93838)
    bumper_dark = hex_lin(0x2E3640)

    # 1. City Transit Bus (off-white body + emerald-cyan lower band, facing +Z)
    b_body = MeshBuilder()
    b_glass = MeshBuilder()
    b_wheels = MeshBuilder()
    bus_white = hex_lin(0xF1F4F8)
    bus_teal = hex_lin(0x1B9C85)
    b_body.add_box((0.0, 1.24, 0.0), (1.82, 1.88, 5.10), bus_white)
    b_body.add_box((0.0, 0.52, 0.0), (1.85, 0.46, 5.12), bus_teal)
    b_body.add_box((0.0, 0.28, 2.54), (1.84, 0.18, 0.14), bumper_dark)
    b_body.add_box((0.0, 0.28, -2.54), (1.84, 0.18, 0.14), bumper_dark)
    # Roof AC units
    b_body.add_box((0.0, 2.26, 0.55), (1.10, 0.18, 1.45), hex_lin(0xDCE3EB))
    b_body.add_box((0.0, 2.24, -1.25), (0.95, 0.14, 0.90), hex_lin(0xDCE3EB))
    # Headlights & taillights
    for sx in (-0.64, 0.64):
        b_body.add_box((sx, 0.54, 2.57), (0.28, 0.16, 0.05), headlight)
        b_body.add_box((sx, 0.54, -2.57), (0.26, 0.16, 0.05), taillight)
    # Panoramic windshield + rear & side window strips
    b_glass.add_box((0.0, 1.50, 2.55), (1.62, 0.78, 0.05), dark_glass)
    b_glass.add_box((0.0, 1.54, -2.55), (1.52, 0.66, 0.05), dark_glass)
    b_glass.add_box((0.0, 1.52, 0.05), (1.86, 0.72, 4.35), dark_glass)
    _add_wheel_set(b_wheels, 0.84, [1.55, -1.55], 0.34, width=0.22)
    write_glb(
        os.path.join(OUT_DIR, "vehicle_bus.glb"),
        {"body": b_body, "glass": b_glass, "wheels": b_wheels},
    )

    # 2. Double-Decker Bus (crimson red + cream stripe, facing +Z)
    d_body = MeshBuilder()
    d_glass = MeshBuilder()
    d_wheels = MeshBuilder()
    dbl_red = hex_lin(0xC9343E)
    dbl_cream = hex_lin(0xF6EFE2)
    d_body.add_box((0.0, 1.66, 0.0), (1.82, 2.74, 4.95), dbl_red)
    d_body.add_box((0.0, 1.68, 0.0), (1.85, 0.22, 4.98), dbl_cream)
    d_body.add_box((0.0, 0.28, 2.46), (1.84, 0.18, 0.14), bumper_dark)
    d_body.add_box((0.0, 0.28, -2.46), (1.84, 0.18, 0.14), bumper_dark)
    for sx in (-0.64, 0.64):
        d_body.add_box((sx, 0.50, 2.49), (0.26, 0.15, 0.05), headlight)
        d_body.add_box((sx, 0.50, -2.49), (0.24, 0.15, 0.05), taillight)
    # Lower deck + upper deck panoramic windows
    for wy in (1.16, 2.38):
        d_glass.add_box((0.0, wy, 2.48), (1.58, 0.56, 0.05), dark_glass)
        d_glass.add_box((0.0, wy, -2.48), (1.48, 0.52, 0.05), dark_glass)
        d_glass.add_box((0.0, wy, 0.0), (1.86, 0.56, 4.25), dark_glass)
    _add_wheel_set(d_wheels, 0.84, [1.50, -1.50], 0.34, width=0.22)
    write_glb(
        os.path.join(OUT_DIR, "vehicle_double_bus.glb"),
        {"body": d_body, "glass": d_glass, "wheels": d_wheels},
    )

    # 3. Urban Sedan / Taxi (neutral white paint so runtime material tints any color)
    c_body = MeshBuilder()
    c_glass = MeshBuilder()
    c_wheels = MeshBuilder()
    paint_white = hex_lin(0xFFFFFF)
    c_body.add_box((0.0, 0.50, 0.0), (1.44, 0.52, 3.05), paint_white)
    c_body.add_box((0.0, 0.94, -0.14), (1.28, 0.44, 1.55), paint_white)
    c_body.add_box((0.0, 0.26, 1.52), (1.44, 0.12, 0.12), bumper_dark)
    c_body.add_box((0.0, 0.26, -1.52), (1.44, 0.12, 0.12), bumper_dark)
    for sx in (-0.48, 0.48):
        c_body.add_box((sx, 0.48, 1.54), (0.22, 0.11, 0.04), headlight)
        c_body.add_box((sx, 0.50, -1.54), (0.22, 0.11, 0.04), taillight)
    c_glass.add_box((0.0, 0.94, 0.65), (1.16, 0.34, 0.08), dark_glass, rot_x=-0.38)
    c_glass.add_box((0.0, 0.94, -0.92), (1.14, 0.34, 0.08), dark_glass, rot_x=0.42)
    c_glass.add_box((0.0, 0.93, -0.15), (1.31, 0.32, 1.18), dark_glass)
    _add_wheel_set(c_wheels, 0.68, [0.95, -0.95], 0.26, width=0.18)
    write_glb(
        os.path.join(OUT_DIR, "vehicle_car.glb"),
        {"body": c_body, "glass": c_glass, "wheels": c_wheels},
    )

    # 4. Compact Shuttle Van (neutral white paint for per-instance tinting)
    v_body = MeshBuilder()
    v_glass = MeshBuilder()
    v_wheels = MeshBuilder()
    v_body.add_box((0.0, 0.88, 0.0), (1.56, 1.24, 3.55), paint_white)
    v_body.add_box((0.0, 0.56, 1.72), (1.54, 0.60, 0.25), paint_white)
    v_body.add_box((0.0, 0.27, 1.80), (1.56, 0.14, 0.12), bumper_dark)
    v_body.add_box((0.0, 0.27, -1.78), (1.56, 0.14, 0.12), bumper_dark)
    for sx in (-0.54, 0.54):
        v_body.add_box((sx, 0.52, 1.86), (0.22, 0.13, 0.04), headlight)
        v_body.add_box((sx, 0.54, -1.79), (0.20, 0.14, 0.04), taillight)
    v_glass.add_box((0.0, 1.12, 1.76), (1.38, 0.48, 0.06), dark_glass, rot_x=-0.18)
    v_glass.add_box((0.0, 1.14, -1.78), (1.34, 0.46, 0.05), dark_glass)
    v_glass.add_box((0.0, 1.13, -0.15), (1.60, 0.46, 2.75), dark_glass)
    _add_wheel_set(v_wheels, 0.72, [1.10, -1.12], 0.28, width=0.20)
    write_glb(
        os.path.join(OUT_DIR, "vehicle_van.glb"),
        {"body": v_body, "glass": v_glass, "wheels": v_wheels},
    )


def main() -> None:
    print(f"Generating 3D city GLB models into {OUT_DIR} ...")
    build_deciduous_tree(
        "tree_zelkova.glb",
        seed=11,
        trunk_h=2.55,
        base_r=0.22,
        branch_count=5,
        spread_r=1.65,
        crown_center_y=3.55,
        crown_rx=1.92,
        crown_ry=1.35,
        lobe_count=20,
        bark_dark=0x4E3A2B,
        bark_light=0x775F4B,
        leaf_dark=0x2B5736,
        leaf_mid=0x467E4C,
        leaf_lit=0x6AA45C,
    )
    build_deciduous_tree(
        "tree_ginkgo.glb",
        seed=23,
        trunk_h=3.15,
        base_r=0.20,
        branch_count=5,
        spread_r=1.22,
        crown_center_y=3.85,
        crown_rx=1.42,
        crown_ry=1.68,
        lobe_count=18,
        bark_dark=0x5D5146,
        bark_light=0x827566,
        leaf_dark=0x9A7B1B,
        leaf_mid=0xD2AF31,
        leaf_lit=0xF3D458,
    )
    build_deciduous_tree(
        "tree_sakura.glb",
        seed=37,
        trunk_h=2.15,
        base_r=0.21,
        branch_count=5,
        spread_r=1.78,
        crown_center_y=3.20,
        crown_rx=1.98,
        crown_ry=1.18,
        lobe_count=20,
        bark_dark=0x4B3230,
        bark_light=0x70504C,
        leaf_dark=0xBA6888,
        leaf_mid=0xEEACC5,
        leaf_lit=0xFFF0F6,
    )
    build_pine_tree("tree_pine.glb")
    build_bush("tree_bush.glb")
    build_street_lamp("lamp_street.glb")
    build_park_bench("park_bench.glb")
    build_gym_props()
    build_vehicles()
    print("Done.")


if __name__ == "__main__":
    main()
