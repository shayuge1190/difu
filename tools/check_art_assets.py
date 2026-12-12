#!/usr/bin/env python3
"""Check art files: path naming, file size, PNG dimensions, GLB contents.

Usage: python3 tools/check_art_assets.py [root]   (default root: art)
Exit code 1 if any error is found. Uses only the Python standard library.

GLB report: glTF version, triangle count, animation names, skins, embedded texture sizes.
Warnings follow docs/production/CHARACTER_MODEL_SPEC.md.
"""
import json
import re
import struct
import sys
from pathlib import Path

WARN_BYTES = 50 * 1024 * 1024   # 50 MiB: needs separate review
ERROR_BYTES = 95 * 1024 * 1024  # stay well below GitHub's 100 MiB hard limit
MODEL_WARN_BYTES = 30 * 1024 * 1024
MODEL_MAX_TRIS = 30000
MAX_TEXTURE = 2048

DIR_RE = re.compile(r"^[a-z0-9_]+$")
# Chapter assets: [NG2_]CH01_<TYPE>_..._vNN[_candNN].<ext>
# Character assets (portraits, models, design sheets): CHAR_<ID>_<KIND>_..._vNN[_candNN].<ext>
# Scene props (furniture GLB, static, no rig): PROP_<LOCATION>_<ITEM>_vNN[_candNN].glb
# 设定多视图等参考图可以保留作者提供的 WebP 原图
ASSET_RE = re.compile(r"^((NG2_)?CH01|CHAR|PROP)_[A-Z0-9_]+_v\d{2}(_cand\d{2})?\.(png|glb|webp)$")
PROP_MAX_TRIS = 10000   # 家具是静态小件，见 docs/production/HOME_SCENE_SPEC.md
IGNORED_NAMES = {".gdignore", ".gitkeep"}
IDLE_KEYS = ("idle", "stand", "breath", "wait")
WALK_KEYS = ("walk", "jog", "run", "move")


def png_size(path: Path):
    with path.open("rb") as f:
        head = f.read(33)
    if head[:8] != b"\x89PNG\r\n\x1a\n" or head[12:16] != b"IHDR":
        return None
    width, height = struct.unpack(">II", head[16:24])
    color_type = head[25]
    has_alpha = color_type in (4, 6)
    return width, height, has_alpha


def image_bytes_size(b: bytes):
    """(width, height) of PNG or JPEG bytes, or None."""
    if b[:8] == b"\x89PNG\r\n\x1a\n" and len(b) >= 24:
        return struct.unpack(">II", b[16:24])
    if b[:2] == b"\xff\xd8":
        i = 2
        while i + 9 < len(b):
            if b[i] != 0xFF:
                i += 1
                continue
            marker = b[i + 1]
            if marker in (0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF):
                h, w = struct.unpack(">HH", b[i + 5:i + 9])
                return w, h
            seg_len = struct.unpack(">H", b[i + 2:i + 4])[0]
            i += 2 + seg_len
    return None


def glb_info(path: Path):
    data = path.read_bytes()
    if len(data) < 20 or data[:4] != b"glTF":
        return None
    version = struct.unpack("<I", data[4:8])[0]
    off, js, bin_chunk = 12, None, b""
    while off + 8 <= len(data):
        clen, ctype = struct.unpack("<II", data[off:off + 8])
        off += 8
        chunk = data[off:off + clen]
        off += clen
        if ctype == 0x4E4F534A:
            js = json.loads(chunk.decode("utf-8"))
        elif ctype == 0x004E4942:
            bin_chunk = chunk
    if js is None:
        return None
    acc = js.get("accessors", [])
    tris = 0
    for mesh in js.get("meshes", []):
        for prim in mesh.get("primitives", []):
            if prim.get("mode", 4) != 4:
                continue
            if "indices" in prim:
                tris += acc[prim["indices"]]["count"] // 3
            elif "POSITION" in prim.get("attributes", {}):
                tris += acc[prim["attributes"]["POSITION"]]["count"] // 3
    uv_sets = max((sum(1 for k in p.get("attributes", {}) if k.startswith("TEXCOORD_"))
                   for m in js.get("meshes", []) for p in m.get("primitives", [])), default=0)
    anims = [a.get("name", "#%d" % i) for i, a in enumerate(js.get("animations", []))]
    images = []
    for im in js.get("images", []):
        if "bufferView" in im:
            bv = js["bufferViews"][im["bufferView"]]
            start = bv.get("byteOffset", 0)
            images.append(image_bytes_size(bin_chunk[start:start + bv["byteLength"]]))
        else:
            images.append(None)
    return {"version": version, "tris": tris, "anims": anims, "skins": len(js.get("skins", [])), "images": images,
            "uv_sets": uv_sets}


def main() -> int:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else "art")
    errors, warnings = [], []

    for p in sorted(root.rglob("*")):
        rel = p.relative_to(root)
        # inbox 是作者网页上传的中转区，目录和文件名随意（例如「主角」），整理归档后才检查命名
        in_inbox = "inbox" in rel.parts
        if p.is_dir():
            if not in_inbox and not DIR_RE.match(p.name):
                errors.append(f"目录名不合规（只允许小写字母、数字、下划线）: {rel}")
            continue
        if p.name in IGNORED_NAMES or p.suffix == ".md" or p.name.endswith(".import"):
            continue
        if " " in p.name and not in_inbox:
            errors.append(f"文件名含空格: {rel}")
        if p.suffix.lower() in (".png", ".glb", ".webp") and "reference" not in rel.parts and not in_inbox:
            if not ASSET_RE.match(p.name):
                errors.append(f"资产文件名不符合命名规则: {rel}")
        size = p.stat().st_size
        if size >= ERROR_BYTES:
            errors.append(f"文件过大 {size / 2**20:.1f} MiB（上限 95 MiB）: {rel}")
        elif size >= WARN_BYTES:
            warnings.append(f"文件超过 50 MiB，需要单独评估 {size / 2**20:.1f} MiB: {rel}")
        if p.suffix.lower() == ".png":
            info = png_size(p)
            if info is None:
                errors.append(f"不是有效的 PNG: {rel}")
                continue
            w, h, alpha = info
            ratio = w / h
            print(f"{rel}: {w}x{h}, 比例 {ratio:.3f}, 透明通道={'有' if alpha else '无'}, {size / 2**20:.2f} MiB")
            if "cg" in rel.parts and (abs(ratio - 16 / 9) > 0.01 or w < 1920):
                warnings.append(f"CG 不是 16:9 或宽度 < 1920: {rel} ({w}x{h})")
            if "_PORTRAIT_" in p.name:
                if abs(ratio - 2 / 3) > 0.01:
                    warnings.append(f"立绘不是 2:3: {rel} ({w}x{h})")
                if not alpha:
                    warnings.append(f"立绘没有透明通道: {rel}")
        if p.suffix.lower() == ".glb":
            info = glb_info(p)
            if info is None:
                errors.append(f"不是有效的 GLB: {rel}")
                continue
            imgs = ", ".join("%dx%d" % s if s else "未知格式" for s in info["images"]) or "无"
            print(f"{rel}: glTF {info['version']}, {info['tris']} 三角面, 骨骼 {info['skins']} 套, "
                  f"动画 {info['anims'] or '无'}, 贴图 {imgs}, {size / 2**20:.2f} MiB")
            if info["version"] != 2:
                errors.append(f"GLB 不是 glTF 2.0: {rel}")
            # source/ 存放建模工具的原始导出（高面数、未绑骨），只用来重新绑骨，不进游戏，不按游戏规格检查
            if "source" in rel.parts:
                continue
            is_prop = p.name.startswith("PROP_")
            max_tris = PROP_MAX_TRIS if is_prop else MODEL_MAX_TRIS
            if info["tris"] > max_tris:
                warnings.append(f"三角面 {info['tris']} 超过 {max_tris}: {rel}")
            if size > MODEL_WARN_BYTES:
                warnings.append(f"模型超过 30 MiB: {rel}")
            for s in info["images"]:
                if s and max(s) > MAX_TEXTURE:
                    warnings.append(f"贴图 {s[0]}x{s[1]} 超过 {MAX_TEXTURE}: {rel}")
            # 家具与漂浮小幽灵（代码驱动漂浮）是静态模型，不需要骨骼和走路动画
            is_ghost = "GHOST" in p.name.upper()
            if is_prop or is_ghost:
                if is_prop and (info["skins"] or info["anims"]):
                    warnings.append(f"家具模型带了骨骼或动画（静态家具不需要，可以去掉）: {rel}")
                # Tripo 有的导出带两套 UV、贴图对应第二套，游戏里贴图会花（HOME_SCENE_SPEC.md 第 7 节）
                if info["uv_sets"] > 1:
                    warnings.append(f"静态模型有 {info['uv_sets']} 套 UV，贴图可能显示成花块，"
                                    f"用 tools/fix_glb_texcoord.py 处理: {rel}")
                continue
            names = [a.lower() for a in info["anims"]]
            if not any(k in n for n in names for k in IDLE_KEYS):
                warnings.append(f"没有找到待机动画（名称含 idle/stand 等）: {rel}")
            if not any(k in n for n in names for k in WALK_KEYS):
                warnings.append(f"没有找到走路动画（名称含 walk 等）: {rel}")
            if info["skins"] == 0:
                warnings.append(f"模型没有骨骼（未绑定）: {rel}")

    for w in warnings:
        print("WARN ", w)
    for e in errors:
        print("ERROR", e)
    print(f"检查完成：{len(errors)} 个错误，{len(warnings)} 个警告")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
