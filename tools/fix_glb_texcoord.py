#!/usr/bin/env python3
"""把 GLB 里贴图真正对应的那套 UV 设成 TEXCOORD_0，去掉其他 UV 套和没人用的数据。

Tripo 有的导出带两套 UV：TEXCOORD_0 是一套不对应贴图的展开，贴图实际对应 TEXCOORD_1；
材质又没写 texCoord（默认用 TEXCOORD_0），所以任何按 glTF 规范读的软件（包括 Godot）里贴图都是花的。
只改 UV 引用并压缩二进制数据，网格、材质、贴图字节都原样保留。只用 Python 标准库。

用法：python3 tools/fix_glb_texcoord.py 输入.glb 输出.glb [--use 1]   （--use：要保留的 UV 套编号，默认 1）
"""
import json
import struct
import sys


def read_glb(path):
    d = open(path, "rb").read()
    assert d[:4] == b"glTF", "不是 GLB"
    off, js, bin_data = 12, None, b""
    while off + 8 <= len(d):
        clen, ctype = struct.unpack("<II", d[off:off + 8])
        chunk = d[off + 8:off + 8 + clen]
        off += 8 + clen
        if ctype == 0x4E4F534A:
            js = json.loads(chunk.decode("utf-8"))
        elif ctype == 0x004E4942:
            bin_data = chunk
    return js, bin_data


def write_glb(path, js, bin_data):
    j = json.dumps(js, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    j += b" " * (-len(j) % 4)
    b = bytes(bin_data) + b"\0" * (-len(bin_data) % 4)
    total = 12 + 8 + len(j) + 8 + len(b)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(j), 0x4E4F534A) + j)
        f.write(struct.pack("<II", len(b), 0x004E4942) + b)


def compact(js, bin_data):
    """去掉没人引用的 accessor 和 bufferView，二进制数据按 4 字节对齐重新排。"""
    if any("sparse" in a for a in js.get("accessors", [])):
        raise SystemExit("含 sparse accessor，本工具不处理")
    used = set()
    for m in js.get("meshes", []):
        for p in m["primitives"]:
            used.update(p["attributes"].values())
            if "indices" in p:
                used.add(p["indices"])
            for t in p.get("targets", []):
                used.update(t.values())
    for s in js.get("skins", []):
        if "inverseBindMatrices" in s:
            used.add(s["inverseBindMatrices"])
    for a in js.get("animations", []):
        for smp in a["samplers"]:
            used.update((smp["input"], smp["output"]))
    amap = {old: new for new, old in enumerate(sorted(used))}
    js["accessors"] = [js["accessors"][i] for i in sorted(used)]
    for m in js.get("meshes", []):
        for p in m["primitives"]:
            p["attributes"] = {k: amap[v] for k, v in p["attributes"].items()}
            if "indices" in p:
                p["indices"] = amap[p["indices"]]
            p["targets"] = [{k: amap[v] for k, v in t.items()} for t in p.get("targets", [])] or None
            if p["targets"] is None:
                del p["targets"]
    for s in js.get("skins", []):
        if "inverseBindMatrices" in s:
            s["inverseBindMatrices"] = amap[s["inverseBindMatrices"]]
    for a in js.get("animations", []):
        for smp in a["samplers"]:
            smp["input"], smp["output"] = amap[smp["input"]], amap[smp["output"]]
    used_bv = sorted({a["bufferView"] for a in js["accessors"] if "bufferView" in a}
                     | {im["bufferView"] for im in js.get("images", []) if "bufferView" in im})
    out, bvs, bmap = bytearray(), [], {}
    for old in used_bv:
        bv = dict(js["bufferViews"][old])
        start = bv.get("byteOffset", 0)
        out += b"\0" * (-len(out) % 4)
        data = bin_data[start:start + bv["byteLength"]]
        bv["byteOffset"] = len(out)
        out += data
        bmap[old] = len(bvs)
        bvs.append(bv)
    js["bufferViews"] = bvs
    for a in js["accessors"]:
        if "bufferView" in a:
            a["bufferView"] = bmap[a["bufferView"]]
    for im in js.get("images", []):
        if "bufferView" in im:
            im["bufferView"] = bmap[im["bufferView"]]
    js["buffers"] = [{"byteLength": len(out)}]
    return out


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    use = 1
    if "--use" in sys.argv:
        use = int(sys.argv[sys.argv.index("--use") + 1])
        args = [a for a in args if a != str(use)]
    if len(args) != 2:
        print(__doc__)
        return 2
    js, bin_data = read_glb(args[0])
    key = "TEXCOORD_%d" % use
    changed = 0
    for m in js.get("meshes", []):
        for p in m["primitives"]:
            attrs = p["attributes"]
            if key not in attrs:
                raise SystemExit("%s 里有图元没有 %s" % (args[0], key))
            keep = attrs[key]
            for k in [k for k in attrs if k.startswith("TEXCOORD_")]:
                del attrs[k]
            attrs["TEXCOORD_0"] = keep
            changed += 1
    for mat in js.get("materials", []):    # 材质里写明的 texCoord 都改回 0
        for tex in [mat.get("pbrMetallicRoughness", {}).get(k) for k in ("baseColorTexture", "metallicRoughnessTexture")] + \
                   [mat.get(k) for k in ("normalTexture", "occlusionTexture", "emissiveTexture")]:
            if isinstance(tex, dict):
                tex.pop("texCoord", None)
    write_glb(args[1], js, compact(js, bin_data))
    print("%s → %s：%d 个图元改用原 %s 作为 TEXCOORD_0" % (args[0], args[1], changed, key))
    return 0


if __name__ == "__main__":
    sys.exit(main())
