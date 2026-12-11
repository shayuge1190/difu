"""对 Tripo Studio 官方类人绑定导出的三动画 GLB（含 idle / walk / run）做 Q 版动画后处理：

1. 将 walk 动画提速（默认 1.45x，匹配 2.6 m/s 的轻快走路节拍）；
2. 将原本偏写实低重心冲刺的 run 动画，替换为基于挺拔 walk 动捕克隆增强的「Q 版轻快小跑（Jog）」
   （默认 2.25x 步频，腿部步幅 +18%、摆臂 +30%、骨盆上下弹性 +35%，身姿端正不驼背不后仰）。

用法：
  python tools/tune_tripo_rig.py 输入.glb 输出.glb [--walk-scale 1.45] [--jog-scale 2.25]
"""
import argparse
import json
import math
import struct
import numpy as np

JOG_AMP = {
    "L_Thigh": 1.18,
    "R_Thigh": 1.18,
    "L_Calf": 1.18,
    "R_Calf": 1.18,
    "L_Upperarm": 1.30,
    "R_Upperarm": 1.30,
    "L_Forearm": 1.25,
    "R_Forearm": 1.25,
    "Waist": 0.90,
    "Spine01": 0.90,
    "Spine02": 0.90,
    "Head": 0.85,
}


def q_norm(q):
    return q / max(float(np.linalg.norm(q)), 1e-8)


def q_slerp(q0, q1, t):
    q0 = q_norm(q0)
    q1 = q_norm(q1)
    dot = float(np.dot(q0, q1))
    if dot < 0.0:
        q1 = -q1
        dot = -dot
    dot = min(1.0, max(-1.0, dot))
    if dot > 0.99995:
        return q_norm((1.0 - t) * q0 + t * q1)
    theta = math.acos(dot)
    sin_t = math.sin(theta)
    return q_norm((math.sin((1.0 - t) * theta) / sin_t) * q0 + (math.sin(t * theta) / sin_t) * q1)


def avg_quat(qs):
    qn = qs.astype(np.float64)
    qn = qn / np.maximum(np.linalg.norm(qn, axis=1, keepdims=True), 1e-8)
    vals, vecs = np.linalg.eigh(qn.T @ qn)
    return q_norm(vecs[:, np.argmax(vals)])


def read_accessor_f32(gltf, bin_buf, acc_idx):
    acc = gltf["accessors"][acc_idx]
    assert acc["componentType"] == 5126, f"Expected FLOAT accessor, got {acc['componentType']}"
    dims = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[acc["type"]]
    bv = gltf["bufferViews"][acc["bufferView"]]
    off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    cnt = acc["count"]
    arr = np.frombuffer(bin_buf, dtype=np.float32, count=cnt * dims, offset=off).copy()
    return arr.reshape((cnt,) if dims == 1 else (cnt, dims))


def append_accessor_f32(gltf, bin_buf, arr, acc_type):
    arr = np.ascontiguousarray(arr, dtype=np.float32)
    pad = (-len(bin_buf)) % 4
    if pad:
        bin_buf.extend(b"\x00" * pad)
    byte_offset = len(bin_buf)
    raw = arr.tobytes()
    bin_buf.extend(raw)
    bv_idx = len(gltf["bufferViews"])
    gltf["bufferViews"].append({
        "buffer": 0,
        "byteOffset": byte_offset,
        "byteLength": len(raw),
    })
    acc_idx = len(gltf["accessors"])
    if acc_type == "SCALAR":
        mn, mx = [float(arr.min())], [float(arr.max())]
    else:
        mn = [float(x) for x in arr.min(axis=0)]
        mx = [float(x) for x in arr.max(axis=0)]
    gltf["accessors"].append({
        "bufferView": bv_idx,
        "componentType": 5126,
        "count": int(arr.shape[0]),
        "type": acc_type,
        "min": mn,
        "max": mx,
    })
    return acc_idx


def tune_glb(src, dst, walk_scale=1.45, jog_scale=2.25):
    with open(src, "rb") as f:
        magic, ver, _ = struct.unpack("<4sII", f.read(12))
        assert magic == b"glTF" and ver == 2
        c0_len, c0_type = struct.unpack("<I4s", f.read(8))
        assert c0_type == b"JSON"
        gltf = json.loads(f.read(c0_len).decode("utf-8"))
        c1_len, c1_type = struct.unpack("<I4s", f.read(8))
        assert c1_type == b"BIN\x00"
        bin_buf = bytearray(f.read(c1_len))

    walk_anim = None
    run_idx = None
    for idx, anim in enumerate(gltf.get("animations", [])):
        nm = anim.get("name", "").lower()
        if "walk" in nm and walk_anim is None:
            walk_anim = anim
        elif "run" in nm and run_idx is None:
            run_idx = idx

    if walk_anim is None:
        raise RuntimeError("未在 GLB 中找到 walk 动画")

    # 1. 若存在 run 动画，用挺拔 walk 重建为 Q 版轻快小跑
    jog_dur = None
    if run_idx is not None:
        jog_time_map = {}
        new_samplers = []
        new_channels = []
        for ch in walk_anim["channels"]:
            samp = walk_anim["samplers"][ch["sampler"]]
            inp_idx = samp["input"]
            out_idx = samp["output"]
            path = ch["target"].get("path")
            ni = ch["target"].get("node")
            bname = gltf["nodes"][ni].get("name", "") if ni is not None else ""

            if inp_idx not in jog_time_map:
                t_arr = read_accessor_f32(gltf, bin_buf, inp_idx)
                jog_t = (t_arr / jog_scale).astype(np.float32)
                jog_time_map[inp_idx] = append_accessor_f32(gltf, bin_buf, jog_t, "SCALAR")
            new_inp = jog_time_map[inp_idx]

            acc_type = gltf["accessors"][out_idx]["type"]
            data = read_accessor_f32(gltf, bin_buf, out_idx)

            if path == "rotation" and bname in JOG_AMP:
                amp = JOG_AMP[bname]
                q_mean = avg_quat(data)
                out_q = np.empty_like(data)
                for k in range(data.shape[0]):
                    rk = q_slerp(q_mean, data[k].astype(np.float64), amp)
                    if k > 0 and float(np.dot(out_q[k - 1], rk)) < 0.0:
                        rk = -rk
                    out_q[k] = rk.astype(np.float32)
                new_out = append_accessor_f32(gltf, bin_buf, out_q, "VEC4")
            elif path == "translation" and bname == "Hip":
                mean_y = float(data[:, 1].mean())
                data[:, 1] = mean_y + (data[:, 1] - mean_y) * 1.35
                new_out = append_accessor_f32(gltf, bin_buf, data, "VEC3")
            else:
                new_out = append_accessor_f32(gltf, bin_buf, data, acc_type)

            samp_id = len(new_samplers)
            new_samplers.append({
                "input": new_inp,
                "interpolation": samp.get("interpolation", "LINEAR"),
                "output": new_out,
            })
            new_channels.append({"sampler": samp_id, "target": dict(ch["target"])})

        run_name = gltf["animations"][run_idx].get("name", "run.001")
        gltf["animations"][run_idx] = {
            "name": run_name,
            "channels": new_channels,
            "samplers": new_samplers,
        }
        jog_dur = gltf["accessors"][next(iter(jog_time_map.values()))]["max"][0]

    # 2. 对 walk 自身做提速
    walk_time_scaled = set()
    old_dur = 0.0
    for ch in walk_anim["channels"]:
        inp_idx = walk_anim["samplers"][ch["sampler"]]["input"]
        if inp_idx in walk_time_scaled:
            continue
        acc = gltf["accessors"][inp_idx]
        bv = gltf["bufferViews"][acc["bufferView"]]
        off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        cnt = acc["count"]
        arr = np.frombuffer(bin_buf, dtype=np.float32, count=cnt, offset=off).copy()
        old_dur = max(old_dur, float(arr.max()))
        arr = (arr / walk_scale).astype(np.float32)
        bin_buf[off : off + cnt * 4] = arr.tobytes()
        acc["min"] = [float(arr.min())]
        acc["max"] = [float(arr.max())]
        walk_time_scaled.add(inp_idx)

    bin_buf.extend(b"\x00" * ((-len(bin_buf)) % 4))
    gltf["buffers"][0]["byteLength"] = len(bin_buf)

    json_bytes = json.dumps(gltf, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    json_bytes += b" " * ((-len(json_bytes)) % 4)
    new_total = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)

    with open(dst, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, new_total))
        f.write(struct.pack("<I4s", len(json_bytes), b"JSON"))
        f.write(json_bytes)
        f.write(struct.pack("<I4s", len(bin_buf), b"BIN\x00"))
        f.write(bin_buf)

    walk_dur = gltf["accessors"][next(iter(walk_time_scaled))]["max"][0]
    print(f"Tuned {dst} ({new_total/1024/1024:.2f} MiB): walk {old_dur:.3f}s -> {walk_dur:.3f}s ({walk_scale}x), jog={jog_dur:.3f}s ({jog_scale}x)" if jog_dur else f"Tuned {dst}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--walk-scale", type=float, default=1.45)
    ap.add_argument("--jog-scale", type=float, default=2.25)
    args = ap.parse_args()
    tune_glb(args.src, args.dst, args.walk_scale, args.jog_scale)
