#!/usr/bin/env python3
"""Check chapter 1 art files for path naming, file size and PNG dimensions.

Usage: python3 tools/check_art_assets.py [root]   (default root: art/chapter_01)
Exit code 1 if any error is found. Uses only the Python standard library.
"""
import re
import struct
import sys
from pathlib import Path

WARN_BYTES = 50 * 1024 * 1024   # 50 MiB: needs separate review
ERROR_BYTES = 95 * 1024 * 1024  # stay well below GitHub's 100 MiB hard limit

DIR_RE = re.compile(r"^[a-z0-9_]+$")
# Asset IDs follow the design doc: [NG2_]CH01_<TYPE>_..._vNN[_candNN].<ext>
ASSET_RE = re.compile(r"^(NG2_)?CH01_[A-Z0-9_]+_v\d{2}(_cand\d{2})?\.(png|glb)$")
IGNORED_NAMES = {".gdignore", ".gitkeep"}


def png_size(path: Path):
    with path.open("rb") as f:
        head = f.read(33)
    if head[:8] != b"\x89PNG\r\n\x1a\n" or head[12:16] != b"IHDR":
        return None
    width, height = struct.unpack(">II", head[16:24])
    color_type = head[25]
    has_alpha = color_type in (4, 6)
    return width, height, has_alpha


def main() -> int:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else "art/chapter_01")
    errors, warnings = [], []

    for p in sorted(root.rglob("*")):
        rel = p.relative_to(root)
        if p.is_dir():
            if not DIR_RE.match(p.name):
                errors.append(f"目录名不合规（只允许小写字母、数字、下划线）: {rel}")
            continue
        if p.name in IGNORED_NAMES or p.suffix == ".md" or p.name.endswith(".import"):
            continue
        if " " in p.name:
            errors.append(f"文件名含空格: {rel}")
        if p.suffix.lower() in (".png", ".glb") and "reference" not in rel.parts:
            if not ASSET_RE.match(p.name):
                errors.append(f"资产文件名不符合 CH01_..._vNN[_candNN] 规则: {rel}")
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
            line = f"{rel}: {w}x{h}, 比例 {ratio:.3f}, 透明通道={'有' if alpha else '无'}, {size / 2**20:.2f} MiB"
            print(line)
            if "cg" in rel.parts and (abs(ratio - 16 / 9) > 0.01 or w < 1920):
                warnings.append(f"CG 不是 16:9 或宽度 < 1920: {rel} ({w}x{h})")

    for w in warnings:
        print("WARN ", w)
    for e in errors:
        print("ERROR", e)
    print(f"检查完成：{len(errors)} 个错误，{len(warnings)} 个警告")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
