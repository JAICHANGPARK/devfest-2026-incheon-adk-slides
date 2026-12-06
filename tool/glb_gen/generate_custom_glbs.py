#!/usr/bin/env python3
"""Zero-dependency procedural glTF 2.0 (.glb) generator for ADK Runtime City.

Generates sculpted PBR .glb assets into assets/models/ using only Python 3's
standard library, then validates every generated binary's glTF 2.0 header,
chunk alignment, accessors, and triangle counts.
"""

from __future__ import annotations

import json
import math
import struct
from pathlib import Path
from typing import Sequence

Vec3 = tuple[float, float, float]


def _srgb_to_linear(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _rgba_lin(r: int, g: int, b: int, a: float = 1.0) -> list[float]:
    return [
        round(_srgb_to_linear(r / 255.0), 6),
        round(_srgb_to_linear(g / 255.0), 6),
        round(_srgb_to_linear(b / 255.0), 6),
        round(a, 6),
    ]


def _rgb_lin(r: int, g: int, b: int, scale: float = 1.0) -> list[float]:
    return [
        round(_srgb_to_linear(r / 255.0) * scale, 6),
        round(_srgb_to_linear(g / 255.0) * scale, 6),
        round(_srgb_to_linear(b / 255.0) * scale, 6),
    ]


def _norm(v: Vec3) -> Vec3:
    l = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
    if l < 1e-9:
        return (0.0, 1.0, 0.0)
    return (v[0] / l, v[1] / l, v[2] / l)


def _sub(a: Vec3, b: Vec3) -> Vec3:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _cross(a: Vec3, b: Vec3) -> Vec3:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


class _PrimitiveMesh:
    def __init__(self, material_name: str) -> None:
        self.material_name = material_name
        self.positions: list[Vec3] = []
        self.normals: list[Vec3] = []
        self.indices: list[int] = []

    def add_tri(self, p0: Vec3, p1: Vec3, p2: Vec3) -> None:
        n = _norm(_cross(_sub(p1, p0), _sub(p2, p0)))
        base = len(self.positions)
        self.positions.extend((p0, p1, p2))
        self.normals.extend((n, n, n))
        self.indices.extend((base, base + 1, base + 2))

    def add_quad(self, p0: Vec3, p1: Vec3, p2: Vec3, p3: Vec3) -> None:
        self.add_tri(p0, p1, p2)
        self.add_tri(p0, p2, p3)

    def add_lathe(
        self,
        profile: Sequence[tuple[float, float]],
        segments: int = 18,
        center_xz: tuple[float, float] = (0.0, 0.0),
        flute_amp: float = 0.0,
        flute_freq: int = 0,
        cap_bottom: bool = True,
        cap_top: bool = True,
    ) -> None:
        cx, cz = center_xz
        rings: list[list[int]] = []
        base_idx = len(self.positions)

        for r_idx, (rad, y) in enumerate(profile):
            ring: list[int] = []
            # Estimate tangent along profile for smooth normal
            r_prev, y_prev = profile[max(0, r_idx - 1)]
            r_next, y_next = profile[min(len(profile) - 1, r_idx + 1)]
            dr = r_next - r_prev
            dy = y_next - y_prev

            for s in range(segments):
                ang = (s / segments) * math.tau
                flute = 1.0 + flute_amp * math.sin(ang * flute_freq) if flute_freq > 0 else 1.0
                eff_r = rad * flute
                ca, sa = math.cos(ang), math.sin(ang)
                px = cx + ca * eff_r
                pz = cz + sa * eff_r
                # Outward normal in radial-vertical plane
                nx, ny, nz = _norm((ca * dy, -dr, sa * dy))
                ring.append(len(self.positions))
                self.positions.append((px, y, pz))
                self.normals.append((nx, ny, nz))
            rings.append(ring)

        for r_idx in range(len(rings) - 1):
            r0 = rings[r_idx]
            r1 = rings[r_idx + 1]
            for s in range(segments):
                sn = (s + 1) % segments
                a, b = r0[s], r0[sn]
                c, d = r1[sn], r1[s]
                self.indices.extend((a, b, c, a, c, d))

        if cap_bottom and profile[0][0] > 1e-4:
            bot_y = profile[0][1]
            c_idx = len(self.positions)
            self.positions.append((cx, bot_y, cz))
            self.normals.append((0.0, -1.0, 0.0))
            r0 = rings[0]
            for s in range(segments):
                sn = (s + 1) % segments
                v0 = len(self.positions)
                self.positions.append(self.positions[r0[s]])
                self.normals.append((0.0, -1.0, 0.0))
                v1 = len(self.positions)
                self.positions.append(self.positions[r0[sn]])
                self.normals.append((0.0, -1.0, 0.0))
                self.indices.extend((c_idx, v1, v0))

        if cap_top and profile[-1][0] > 1e-4:
            top_y = profile[-1][1]
            c_idx = len(self.positions)
            self.positions.append((cx, top_y, cz))
            self.normals.append((0.0, 1.0, 0.0))
            rn = rings[-1]
            for s in range(segments):
                sn = (s + 1) % segments
                v0 = len(self.positions)
                self.positions.append(self.positions[rn[s]])
                self.normals.append((0.0, 1.0, 0.0))
                v1 = len(self.positions)
                self.positions.append(self.positions[rn[sn]])
                self.normals.append((0.0, 1.0, 0.0))
                self.indices.extend((c_idx, v0, v1))
        _ = base_idx

    def add_sphere(
        self,
        center: Vec3,
        rx: float,
        ry: float | None = None,
        rz: float | None = None,
        segs: int = 12,
        rings: int = 8,
    ) -> None:
        ry = rx if ry is None else ry
        rz = rx if rz is None else rz
        cx, cy, cz = center
        grid: list[list[int]] = []
        for r in range(rings + 1):
            phi = math.pi * (r / rings)
            sp, cp = math.sin(phi), math.cos(phi)
            row: list[int] = []
            for s in range(segs):
                th = math.tau * (s / segs)
                ct, st = math.cos(th), math.sin(th)
                px = cx + rx * sp * ct
                py = cy + ry * cp
                pz = cz + rz * sp * st
                nx, ny, nz = _norm((sp * ct / max(rx, 1e-4), cp / max(ry, 1e-4), sp * st / max(rz, 1e-4)))
                row.append(len(self.positions))
                self.positions.append((px, py, pz))
                self.normals.append((nx, ny, nz))
            grid.append(row)

        for r in range(rings):
            for s in range(segs):
                sn = (s + 1) % segs
                a, b = grid[r][s], grid[r][sn]
                c, d = grid[r + 1][sn], grid[r + 1][s]
                if r > 0:
                    self.indices.extend((a, b, c))
                if r < rings - 1:
                    self.indices.extend((a, c, d))

    def add_torus(
        self,
        center: Vec3,
        major_r: float,
        minor_r: float,
        segs: int = 18,
        tube_segs: int = 8,
        tilt_x: float = 0.0,
    ) -> None:
        cx, cy, cz = center
        ct_x, st_x = math.cos(tilt_x), math.sin(tilt_x)
        grid: list[list[int]] = []
        for i in range(segs):
            u = math.tau * (i / segs)
            cu, su = math.cos(u), math.sin(u)
            row: list[int] = []
            for j in range(tube_segs):
                v = math.tau * (j / tube_segs)
                cv, sv = math.cos(v), math.sin(v)
                lx = (major_r + minor_r * cv) * cu
                ly = minor_r * sv
                lz = (major_r + minor_r * cv) * su
                lnx, lny, lnz = cv * cu, sv, cv * su
                # Apply optional X-axis rotation (e.g. vertical wreath)
                ry = ly * ct_x - lz * st_x
                rz = ly * st_x + lz * ct_x
                ny = lny * ct_x - lnz * st_x
                nz = lny * st_x + lnz * ct_x
                row.append(len(self.positions))
                self.positions.append((cx + lx, cy + ry, cz + rz))
                self.normals.append(_norm((lnx, ny, nz)))
            grid.append(row)
        for i in range(segs):
            inext = (i + 1) % segs
            for j in range(tube_segs):
                jnext = (j + 1) % tube_segs
                a, b = grid[i][j], grid[inext][j]
                c, d = grid[inext][jnext], grid[i][jnext]
                self.indices.extend((a, b, c, a, c, d))

    def add_swept_tube(
        self,
        points: Sequence[Vec3],
        radii: Sequence[float],
        radial_segs: int = 10,
        cap_ends: bool = True,
    ) -> None:
        assert len(points) == len(radii) and len(points) >= 2
        rings: list[list[int]] = []
        up_ref: Vec3 = (0.0, 1.0, 0.0)

        for i, pt in enumerate(points):
            if i == 0:
                t = _norm(_sub(points[1], points[0]))
            elif i == len(points) - 1:
                t = _norm(_sub(points[-1], points[-2]))
            else:
                t = _norm(_sub(points[i + 1], points[i - 1]))
            ref = up_ref if abs(t[1]) < 0.92 else (1.0, 0.0, 0.0)
            n_dir = _norm(_cross(ref, t))
            b_dir = _norm(_cross(t, n_dir))
            rad = radii[i]
            ring: list[int] = []
            for s in range(radial_segs):
                a = math.tau * (s / radial_segs)
                ca, sa = math.cos(a), math.sin(a)
                nx = n_dir[0] * ca + b_dir[0] * sa
                ny = n_dir[1] * ca + b_dir[1] * sa
                nz = n_dir[2] * ca + b_dir[2] * sa
                ring.append(len(self.positions))
                self.positions.append((pt[0] + nx * rad, pt[1] + ny * rad, pt[2] + nz * rad))
                self.normals.append(_norm((nx, ny, nz)))
            rings.append(ring)

        for i in range(len(rings) - 1):
            r0, r1 = rings[i], rings[i + 1]
            for s in range(radial_segs):
                sn = (s + 1) % radial_segs
                a, b = r0[s], r0[sn]
                c, d = r1[sn], r1[s]
                self.indices.extend((a, b, c, a, c, d))

        if cap_ends:
            for end_idx, reverse in ((0, True), (-1, False)):
                pt = points[end_idx]
                t = _norm(_sub(points[1], points[0])) if reverse else _norm(_sub(points[-1], points[-2]))
                cap_n = (-t[0], -t[1], -t[2]) if reverse else t
                c_idx = len(self.positions)
                self.positions.append(pt)
                self.normals.append(cap_n)
                ring = rings[end_idx]
                for s in range(radial_segs):
                    sn = (s + 1) % radial_segs
                    v0 = len(self.positions)
                    self.positions.append(self.positions[ring[s]])
                    self.normals.append(cap_n)
                    v1 = len(self.positions)
                    self.positions.append(self.positions[ring[sn]])
                    self.normals.append(cap_n)
                    if reverse:
                        self.indices.extend((c_idx, v1, v0))
                    else:
                        self.indices.extend((c_idx, v0, v1))

    def add_box(self, center: Vec3, sx: float, sy: float, sz: float, rot_y: float = 0.0) -> None:
        cx, cy, cz = center
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        cr, sr = math.cos(rot_y), math.sin(rot_y)

        def xf(x: float, y: float, z: float) -> Vec3:
            return (cx + x * cr + z * sr, cy + y, cz - x * sr + z * cr)

        v000 = xf(-hx, -hy, -hz)
        v100 = xf(hx, -hy, -hz)
        v110 = xf(hx, hy, -hz)
        v010 = xf(-hx, hy, -hz)
        v001 = xf(-hx, -hy, hz)
        v101 = xf(hx, -hy, hz)
        v111 = xf(hx, hy, hz)
        v011 = xf(-hx, hy, hz)

        self.add_quad(v001, v101, v111, v011)  # +Z
        self.add_quad(v100, v000, v010, v110)  # -Z
        self.add_quad(v101, v100, v110, v111)  # +X
        self.add_quad(v000, v001, v011, v010)  # -X
        self.add_quad(v011, v111, v110, v010)  # +Y
        self.add_quad(v000, v100, v101, v001)  # -Y

    def add_star_3d(
        self,
        center: Vec3,
        outer_r: float,
        inner_r: float,
        depth: float,
        points: int = 5,
    ) -> None:
        cx, cy, cz = center
        front = (cx, cy, cz + depth * 0.5)
        back = (cx, cy, cz - depth * 0.5)
        ring: list[Vec3] = []
        for i in range(points * 2):
            ang = math.pi * 0.5 + i * (math.pi / points)
            r = outer_r if i % 2 == 0 else inner_r
            ring.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r, cz))
        for i in range(len(ring)):
            nxt = (i + 1) % len(ring)
            self.add_tri(front, ring[i], ring[nxt])
            self.add_tri(back, ring[nxt], ring[i])


class GlbBuilder:
    def __init__(self, name: str) -> None:
        self.name = name
        self.materials: list[dict] = []
        self.mat_index: dict[str, int] = {}
        self.prims: dict[str, _PrimitiveMesh] = {}

    def add_material(
        self,
        name: str,
        rgba: tuple[int, int, int, float],
        metallic: float = 0.05,
        roughness: float = 0.65,
        emissive_rgb: tuple[int, int, int] | None = None,
        emissive_scale: float = 1.0,
    ) -> _PrimitiveMesh:
        if name not in self.mat_index:
            mat: dict = {
                "name": name,
                "pbrMetallicRoughness": {
                    "baseColorFactor": _rgba_lin(*rgba),
                    "metallicFactor": round(metallic, 4),
                    "roughnessFactor": round(roughness, 4),
                },
            }
            if emissive_rgb is not None:
                mat["emissiveFactor"] = _rgb_lin(*emissive_rgb, scale=emissive_scale)
            self.mat_index[name] = len(self.materials)
            self.materials.append(mat)
            self.prims[name] = _PrimitiveMesh(name)
        return self.prims[name]

    def add_ink_outline(
        self,
        source_prims: Sequence[_PrimitiveMesh],
        thickness: float,
    ) -> None:
        """Adds an inverted-hull comic ink outline shell around [source_prims]."""
        ink = self.add_material("toon_ink", (17, 24, 39, 1.0), metallic=0.0, roughness=1.0)
        for src in source_prims:
            if not src.indices:
                continue
            # Average normals of coincident vertices so extruded shells have no seam cracks.
            accum: dict[tuple[int, int, int], list[float]] = {}
            for p, n in zip(src.positions, src.normals):
                key = (round(p[0] * 10000), round(p[1] * 10000), round(p[2] * 10000))
                slot = accum.get(key)
                if slot is None:
                    accum[key] = [n[0], n[1], n[2]]
                else:
                    slot[0] += n[0]
                    slot[1] += n[1]
                    slot[2] += n[2]
            smooth_n: dict[tuple[int, int, int], Vec3] = {
                k: _norm((v[0], v[1], v[2])) for k, v in accum.items()
            }

            base = len(ink.positions)
            for p in src.positions:
                key = (round(p[0] * 10000), round(p[1] * 10000), round(p[2] * 10000))
                sn = smooth_n[key]
                ink.positions.append(
                    (p[0] + sn[0] * thickness, p[1] + sn[1] * thickness, p[2] + sn[2] * thickness)
                )
                ink.normals.append((-sn[0], -sn[1], -sn[2]))
            for i in range(0, len(src.indices), 3):
                a, b, c = src.indices[i], src.indices[i + 1], src.indices[i + 2]
                # Flip winding so front-face culling shows only the silhouette rim.
                ink.indices.extend((base + a, base + c, base + b))

    def build_bytes(self) -> bytes:
        bin_buf = bytearray()
        buffer_views: list[dict] = []
        accessors: list[dict] = []
        gltf_prims: list[dict] = []

        def append_chunk(raw: bytes, target: int) -> int:
            while len(bin_buf) % 4 != 0:
                bin_buf.append(0)
            offset = len(bin_buf)
            bin_buf.extend(raw)
            bv_idx = len(buffer_views)
            buffer_views.append(
                {
                    "buffer": 0,
                    "byteOffset": offset,
                    "byteLength": len(raw),
                    "target": target,
                }
            )
            return bv_idx

        for mat_name, prim in self.prims.items():
            if not prim.indices:
                continue
            pos_bytes = b"".join(struct.pack("<3f", *p) for p in prim.positions)
            nrm_bytes = b"".join(struct.pack("<3f", *n) for n in prim.normals)
            idx_bytes = struct.pack(f"<{len(prim.indices)}I", *prim.indices)

            pos_bv = append_chunk(pos_bytes, 34962)
            nrm_bv = append_chunk(nrm_bytes, 34962)
            idx_bv = append_chunk(idx_bytes, 34963)

            xs = [p[0] for p in prim.positions]
            ys = [p[1] for p in prim.positions]
            zs = [p[2] for p in prim.positions]

            pos_acc = len(accessors)
            accessors.append(
                {
                    "bufferView": pos_bv,
                    "componentType": 5126,
                    "count": len(prim.positions),
                    "type": "VEC3",
                    "min": [min(xs), min(ys), min(zs)],
                    "max": [max(xs), max(ys), max(zs)],
                }
            )
            nrm_acc = len(accessors)
            accessors.append(
                {
                    "bufferView": nrm_bv,
                    "componentType": 5126,
                    "count": len(prim.normals),
                    "type": "VEC3",
                }
            )
            idx_acc = len(accessors)
            accessors.append(
                {
                    "bufferView": idx_bv,
                    "componentType": 5125,
                    "count": len(prim.indices),
                    "type": "SCALAR",
                }
            )
            gltf_prims.append(
                {
                    "attributes": {"POSITION": pos_acc, "NORMAL": nrm_acc},
                    "indices": idx_acc,
                    "material": self.mat_index[mat_name],
                }
            )

        while len(bin_buf) % 4 != 0:
            bin_buf.append(0)

        gltf = {
            "asset": {"version": "2.0", "generator": "adk_dart_3d_slides/generate_custom_glbs.py"},
            "scene": 0,
            "scenes": [{"nodes": [0]}],
            "nodes": [{"name": self.name, "mesh": 0}],
            "meshes": [{"name": self.name, "primitives": gltf_prims}],
            "materials": self.materials,
            "buffers": [{"byteLength": len(bin_buf)}],
            "bufferViews": buffer_views,
            "accessors": accessors,
        }
        json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        while len(json_bytes) % 4 != 0:
            json_bytes += b" "

        total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
        out = bytearray()
        out.extend(struct.pack("<3I", 0x46546C67, 2, total_len))
        out.extend(struct.pack("<2I", len(json_bytes), 0x4E4F534A))
        out.extend(json_bytes)
        out.extend(struct.pack("<2I", len(bin_buf), 0x004E4942))
        out.extend(bin_buf)
        return bytes(out)


def build_christmas_tree() -> bytes:
    """Normalized unit-height (y=0..1) webtoon/cartoon Christmas tree with ink outlines."""
    g = GlbBuilder("custom_christmas_tree")
    bark = g.add_material("bark", (139, 90, 43, 1.0), metallic=0.0, roughness=0.90)
    pine_a = g.add_material("pine_deep", (21, 153, 87, 1.0), metallic=0.0, roughness=0.86)
    pine_b = g.add_material("pine_rich", (31, 184, 107, 1.0), metallic=0.0, roughness=0.84)
    snow = g.add_material("snow", (252, 254, 255, 1.0), metallic=0.0, roughness=0.82)
    gold = g.add_material("gold_glow", (250, 204, 21, 1.0), metallic=0.15, roughness=0.35, emissive_rgb=(250, 204, 21), emissive_scale=1.15)
    ruby = g.add_material("ruby_glow", (244, 63, 94, 1.0), metallic=0.10, roughness=0.36, emissive_rgb=(244, 63, 94), emissive_scale=1.05)
    emerald = g.add_material("emerald_glow", (52, 211, 153, 1.0), metallic=0.10, roughness=0.38, emissive_rgb=(52, 211, 153), emissive_scale=0.95)
    ice = g.add_material("ice_glow", (56, 189, 248, 1.0), metallic=0.12, roughness=0.34, emissive_rgb=(56, 189, 248), emissive_scale=1.05)
    cobalt = g.add_material("cobalt_box", (59, 130, 246, 1.0), metallic=0.0, roughness=0.80)

    # Tapered bark trunk
    bark.add_lathe([(0.055, 0.0), (0.048, 0.08), (0.038, 0.16), (0.028, 0.22)], segments=12)

    # 6 organic fluted spruce tiers + sculpted snow rims
    tiers = 6
    for t in range(tiers):
        frac = t / tiers
        base_y = 0.13 + frac * 0.66
        h = 0.22 - frac * 0.03
        rad = 0.24 * (1.0 - frac * 0.72)
        foliage = pine_a if t % 2 == 0 else pine_b
        foliage.add_lathe(
            [
                (rad * 0.28, base_y),
                (rad * 1.00, base_y + h * 0.10),
                (rad * 0.74, base_y + h * 0.55),
                (rad * 0.16, base_y + h),
            ],
            segments=18,
            flute_amp=0.10,
            flute_freq=9,
        )
        snow.add_torus((0.0, base_y + h * 0.11, 0.0), rad * 0.94, 0.012, segs=18, tube_segs=6)

    # 24 spiraled ornaments
    ornaments = (gold, ruby, emerald, ice)
    for i in range(24):
        u = (i + 0.5) / 24.0
        y = 0.16 + u * 0.72
        r = 0.225 * (1.0 - u * 0.78)
        a = i * 1.75
        ornaments[i % 4].add_sphere((math.cos(a) * r, y, math.sin(a) * r), 0.018, segs=8, rings=6)

    # 5-point 3D star topper
    gold.add_star_3d((0.0, 0.955, 0.0), outer_r=0.055, inner_r=0.024, depth=0.024, points=5)

    # 3 ribbon-wrapped gift boxes around the base
    gifts = (
        (-0.15, 0.14, 0.075, ruby, gold, 0.25),
        (0.16, 0.12, 0.068, emerald, ruby, -0.40),
        (0.01, -0.17, 0.072, cobalt, gold, 0.65),
    )
    for gx, gz, sz, b_mat, r_mat, yaw in gifts:
        bh = sz * 0.80
        b_mat.add_box((gx, bh * 0.5, gz), sz, bh, sz, rot_y=yaw)
        r_mat.add_box((gx, bh * 0.5, gz), sz + 0.005, bh + 0.005, sz * 0.22, rot_y=yaw)
        r_mat.add_box((gx, bh * 0.5, gz), sz * 0.22, bh + 0.005, sz + 0.005, rot_y=yaw)

    g.add_ink_outline([bark, pine_a, pine_b, cobalt], thickness=0.0085)
    return g.build_bytes()


def build_snowman() -> bytes:
    """Webtoon/cartoon snowman (~2.5m tall) with crisp ink outline & vibrant colors."""
    g = GlbBuilder("custom_snowman")
    snow = g.add_material("snow", (255, 255, 255, 1.0), metallic=0.0, roughness=0.84)
    coal = g.add_material("coal", (17, 24, 39, 1.0), metallic=0.0, roughness=0.90)
    carrot = g.add_material("carrot", (251, 146, 60, 1.0), metallic=0.0, roughness=0.78)
    scarf = g.add_material("scarf_red", (239, 68, 68, 1.0), metallic=0.0, roughness=0.82)
    hat = g.add_material("top_hat", (30, 41, 59, 1.0), metallic=0.0, roughness=0.84)
    twig = g.add_material("twig", (120, 74, 42, 1.0), metallic=0.0, roughness=0.90)
    holly = g.add_material("holly", (34, 197, 94, 1.0), metallic=0.0, roughness=0.82)

    snow.add_sphere((0.0, 0.52, 0.0), 0.62, 0.56, 0.62, segs=16, rings=10)
    snow.add_sphere((0.0, 1.32, 0.0), 0.45, 0.42, 0.45, segs=16, rings=10)
    snow.add_sphere((0.0, 1.94, 0.0), 0.34, 0.32, 0.34, segs=16, rings=10)

    # Knit scarf + fluttering tail
    scarf.add_torus((0.0, 1.66, 0.0), 0.30, 0.085, segs=18, tube_segs=8)
    scarf.add_swept_tube(
        [(0.18, 1.64, 0.24), (0.28, 1.44, 0.32), (0.34, 1.24, 0.36)],
        [0.07, 0.065, 0.055],
        radial_segs=8,
    )

    # Carrot nose, coal eyes, smile & buttons
    carrot.add_swept_tube([(0.0, 1.95, 0.31), (0.0, 1.94, 0.48), (0.0, 1.92, 0.62)], [0.065, 0.04, 0.008], radial_segs=8)
    for ex in (-0.11, 0.11):
        coal.add_sphere((ex, 2.04, 0.30), 0.042, segs=8, rings=6)
    for i in range(5):
        ang = -0.45 + i * 0.225
        coal.add_sphere((math.sin(ang) * 0.20, 1.84 - math.cos(ang) * 0.04, 0.30), 0.024, segs=6, rings=4)
    for b in range(3):
        coal.add_sphere((0.0, 1.48 - b * 0.17, 0.43 - b * 0.015), 0.045, segs=8, rings=6)

    # Twig arms
    for sx in (-1.0, 1.0):
        twig.add_swept_tube(
            [(sx * 0.38, 1.40, 0.0), (sx * 0.72, 1.54, 0.06), (sx * 0.96, 1.68, 0.12)],
            [0.042, 0.032, 0.020],
            radial_segs=7,
        )
        twig.add_swept_tube([(sx * 0.76, 1.56, 0.07), (sx * 0.88, 1.72, 0.02)], [0.022, 0.014], radial_segs=6)

    # Top hat with red band & holly
    hat.add_lathe(
        [(0.42, 2.20), (0.42, 2.24), (0.25, 2.25), (0.25, 2.56), (0.27, 2.58)],
        segments=16,
    )
    scarf.add_lathe([(0.256, 2.25), (0.256, 2.33)], segments=16, cap_bottom=False, cap_top=False)
    holly.add_sphere((0.24, 2.30, 0.12), 0.055, 0.035, 0.055, segs=8, rings=6)
    scarf.add_sphere((0.26, 2.31, 0.16), 0.035, segs=6, rings=5)

    g.add_ink_outline([snow, scarf, carrot, hat], thickness=0.032)
    return g.build_bytes()


def build_korean_lamp() -> bytes:
    """Webtoon/cartoon Korean gooseneck street lamp (~4.8m, arm toward -Z) with ink outline."""
    g = GlbBuilder("custom_korean_lamp")
    iron = g.add_material("pole_iron", (38, 52, 73, 1.0), metallic=0.18, roughness=0.68)
    glow = g.add_material("lamp_glow", (254, 240, 138, 1.0), metallic=0.0, roughness=0.25, emissive_rgb=(255, 224, 128), emissive_scale=1.7)
    pine = g.add_material("wreath_pine", (34, 197, 94, 1.0), metallic=0.0, roughness=0.84)
    red = g.add_material("wreath_red", (239, 68, 68, 1.0), metallic=0.0, roughness=0.78)
    gold = g.add_material("wreath_gold", (250, 204, 21, 1.0), metallic=0.15, roughness=0.35, emissive_rgb=(250, 204, 21), emissive_scale=1.0)

    # Octagonal stepped pedestal + tapered shaft
    iron.add_lathe(
        [(0.24, 0.0), (0.24, 0.16), (0.19, 0.24), (0.15, 0.80), (0.11, 0.92), (0.085, 3.85)],
        segments=12,
    )
    # Smooth curved gooseneck arm extending toward -Z
    iron.add_swept_tube(
        [
            (0.0, 3.82, 0.0),
            (0.0, 4.32, -0.18),
            (0.0, 4.62, -0.58),
            (0.0, 4.58, -1.04),
            (0.0, 4.38, -1.26),
        ],
        [0.082, 0.072, 0.062, 0.054, 0.048],
        radial_segs=10,
    )
    # Lantern hood + glowing frosted diffuser centered at -Z gooseneck tip
    iron.add_lathe(
        [(0.25, 4.24), (0.20, 4.35), (0.08, 4.41)],
        segments=14,
        center_xz=(0.0, -1.26),
    )
    glow.add_sphere((0.0, 4.18, -1.26), 0.17, 0.14, 0.17, segs=12, rings=8)

    # Mini holiday wreath hung on front of pole
    pine.add_torus((0.0, 2.75, 0.13), 0.20, 0.055, segs=16, tube_segs=6, tilt_x=math.pi * 0.5)
    red.add_box((0.0, 2.95, 0.16), 0.16, 0.08, 0.05)
    for i in range(6):
        a = i * (math.tau / 6.0)
        (gold if i % 2 == 0 else red).add_sphere((math.cos(a) * 0.20, 2.75 + math.sin(a) * 0.20, 0.18), 0.028, segs=6, rings=5)

    g.add_ink_outline([iron, pine], thickness=0.022)
    return g.build_bytes()


def build_holiday_arch() -> bytes:
    """Webtoon/cartoon Songdo holiday promenade arch (span 5.6m, height 4.8m) with ink outline."""
    g = GlbBuilder("custom_holiday_arch")
    granite = g.add_material("granite", (241, 245, 249, 1.0), metallic=0.0, roughness=0.84)
    snow = g.add_material("snow", (255, 255, 255, 1.0), metallic=0.0, roughness=0.82)
    pine = g.add_material("pine", (31, 184, 107, 1.0), metallic=0.0, roughness=0.85)
    gold = g.add_material("gold_glow", (250, 204, 21, 1.0), metallic=0.15, roughness=0.35, emissive_rgb=(250, 204, 21), emissive_scale=1.25)
    ruby = g.add_material("ruby_glow", (244, 63, 94, 1.0), metallic=0.10, roughness=0.36, emissive_rgb=(244, 63, 94), emissive_scale=1.15)
    cyan = g.add_material("cyan_glow", (56, 189, 248, 1.0), metallic=0.12, roughness=0.34, emissive_rgb=(56, 189, 248), emissive_scale=1.15)

    # Twin sculpted granite plinths with snow caps
    for sx in (-2.55, 2.55):
        granite.add_lathe([(0.56, 0.0), (0.56, 0.55), (0.48, 0.68), (0.46, 1.20)], segments=12, center_xz=(sx, 0.0))
        snow.add_torus((sx, 1.20, 0.0), 0.44, 0.07, segs=14, tube_segs=6)

    # Sweeping evergreen garland arch
    arch_pts: list[Vec3] = []
    arch_radii: list[float] = []
    steps = 18
    for i in range(steps + 1):
        u = i / steps
        ang = math.pi * (1.0 - u)
        px = math.cos(ang) * 2.55
        py = 1.15 + math.sin(ang) * 3.25
        arch_pts.append((px, py, 0.0))
        arch_radii.append(0.28 + 0.04 * math.sin(u * math.pi))
    pine.add_swept_tube(arch_pts, arch_radii, radial_segs=10)

    # Festive ornaments along arch
    mats = (gold, ruby, cyan)
    for i in range(16):
        u = (i + 0.5) / 16.0
        ang = math.pi * (1.0 - u)
        px = math.cos(ang) * 2.55
        py = 1.15 + math.sin(ang) * 3.25
        z_off = 0.28 if i % 2 == 0 else -0.28
        mats[i % 3].add_sphere((px, py, z_off), 0.11, segs=8, rings=6)

    # 3D Golden Star at arch apex
    gold.add_star_3d((0.0, 4.78, 0.0), outer_r=0.44, inner_r=0.19, depth=0.18, points=5)

    g.add_ink_outline([granite, pine], thickness=0.036)
    return g.build_bytes()


def validate_glb(path: Path) -> tuple[int, int]:
    data = path.read_bytes()
    magic, version, total_len = struct.unpack_from("<3I", data, 0)
    assert magic == 0x46546C67, f"{path.name}: bad magic {hex(magic)}"
    assert version == 2, f"{path.name}: bad version {version}"
    assert total_len == len(data), f"{path.name}: length mismatch {total_len} != {len(data)}"
    json_len, json_type = struct.unpack_from("<2I", data, 12)
    assert json_type == 0x4E4F534A, f"{path.name}: missing JSON chunk"
    gltf = json.loads(data[20 : 20 + json_len].decode("utf-8"))
    assert gltf["asset"]["version"] == "2.0"
    assert len(gltf["meshes"]) == 1 and len(gltf["meshes"][0]["primitives"]) >= 1
    tri_count = 0
    for prim in gltf["meshes"][0]["primitives"]:
        acc = gltf["accessors"][prim["indices"]]
        tri_count += acc["count"] // 3
    assert tri_count > 0
    return len(data), tri_count


def main() -> None:
    repo_root = Path(__file__).resolve().parents[2]
    out_dir = repo_root / "assets" / "models"
    out_dir.mkdir(parents=True, exist_ok=True)

    targets = {
        "custom_christmas_tree.glb": build_christmas_tree,
        "custom_snowman.glb": build_snowman,
        "custom_korean_lamp.glb": build_korean_lamp,
        "custom_holiday_arch.glb": build_holiday_arch,
    }
    for filename, fn in targets.items():
        path = out_dir / filename
        path.write_bytes(fn())
        size_b, tris = validate_glb(path)
        print(f"Generated & validated {path.relative_to(repo_root)} ({size_b:,} bytes, {tris:,} tris)")


if __name__ == "__main__":
    main()
