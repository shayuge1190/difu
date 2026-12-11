"""Q 版人形角色自动绑骨（Blender 无界面模式，已用 Blender 5.3 验证）。

适用：A 字或 T 字站姿、双臂离开身体、身高方向为 glTF +Y 的人形模型（例如 Tripo 导出的 GLB）。
不适用：四足动物、漂浮的幽灵（它们另做）。

用法：
  blender -b --factory-startup --python tools/rig_character.py -- 输入.glb 输出.glb [选项]
例：
  blender -b --factory-startup --python tools/rig_character.py -- \\
      art/inbox/主角/tripo_xxx.glb art/models/player/approved/CHAR_PLAYER_MODEL_v01.glb --render /tmp/rig_check
选项：
  --facing +x|-x|+y|-y   输入模型的正面朝向（glTF 导入后的 Blender 坐标）。Tripo 默认导出 +x。
  --tris N               减面目标三角面数（默认 28000；0 = 不减面）
  --render 目录          额外渲染静止/待机/走路姿势的检查图（Cycles CPU）

流程：合并网格 → 转成面朝 -Y（导出 glTF 后为 +Z）→ 脚底落地、水平居中 → 减面
→ 从网格测量手臂和腿的位置 → 建骨架 → 自动权重（失败的顶点从最近的已绑定顶点补）
→ 待机 Idle、原地走路 Walk 两段动画 → 导出 GLB。
"""
import bpy, sys, math, os, re
import numpy as np
from mathutils import Vector, Matrix
from mathutils.kdtree import KDTree

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, DST = argv[0], argv[1]
opts = {"--facing": "+x", "--tris": "28000", "--render": ""}
i = 2
while i < len(argv):
    opts[argv[i]] = argv[i + 1]
    i += 2
FPS = 30

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS
bpy.ops.import_scene.gltf(filepath=SRC)
# 贴图名只留 ASCII：Godot 导入时按"模型名_贴图名"把贴图提取成文件，
# Tripo 的贴图名带导出时的中文文件名（如"3d人偶模型_tripo_part_0_basecolor"）
for img in bpy.data.images:
    base = re.sub(r"\.(jpe?g|png|webp)$", "", img.name, flags=re.I)
    img.name = re.sub(r"_+", "_", re.sub(r"[^A-Za-z0-9_]+", "", base)).strip("_") or "tex"

# ---------- 1. 合并、转向、落地 ----------
meshes = [o for o in scene.objects if o.type == 'MESH']
for o in [o for o in scene.objects if o.type == 'ARMATURE']:
    bpy.data.objects.remove(o)          # 输入若已带骨架，丢弃重绑
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
if len(meshes) > 1:
    bpy.ops.object.join()
body = bpy.context.active_object
body.name = "Body"
body.data.name = "Body"
for o in [o for o in scene.objects if o.type == 'EMPTY']:
    bpy.data.objects.remove(o)
for m in list(body.modifiers):
    body.modifiers.remove(m)
yaw = {"+x": -90, "-x": 90, "+y": 180, "-y": 0}[opts["--facing"]]
# glTF 导入的物体是四元数旋转模式，直接改矩阵最稳
body.matrix_world = Matrix.Rotation(math.radians(yaw), 4, 'Z') @ body.matrix_world
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def coords():
    a = np.empty(len(body.data.vertices) * 3)
    body.data.vertices.foreach_get("co", a)
    return a.reshape(-1, 3)


def set_coords(a):
    body.data.vertices.foreach_set("co", a.ravel())
    body.data.update()


p = coords()
feet = p[p[:, 2] < p[:, 2].min() + 0.1 * np.ptp(p[:, 2])]
shift = np.array([-(p[:, 0].max() + p[:, 0].min()) / 2, -feet[:, 1].mean(), -p[:, 2].min()])
set_coords(p + shift)

bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.remove_doubles(threshold=0.0001)
bpy.ops.mesh.delete_loose()
bpy.ops.object.mode_set(mode='OBJECT')
tris0 = sum(len(f.vertices) - 2 for f in body.data.polygons)
target = int(opts["--tris"])
if target and tris0 > target:
    mod = body.modifiers.new("Decimate", 'DECIMATE')
    mod.ratio = target / tris0
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
if body.data.has_custom_normals:
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
bpy.ops.object.shade_smooth()
tris = sum(len(f.vertices) - 2 for f in body.data.polygons)
print("RIG tris %d -> %d" % (tris0, tris))

# ---------- 2. 测量 ----------
p = coords()
H = p[:, 2].max()


def clusters(vals, gap=0.015):
    s = np.sort(vals)
    out, start = [], s[0]
    for a, b in zip(s[:-1], s[1:]):
        if b - a > gap:
            out.append((start, a))
            start = b
    out.append((start, s[-1]))
    return out


def slab(z, half=0.006):
    return p[np.abs(p[:, 2] - z) < half * H]


def leg_center(z):
    q = slab(z)
    cl = [c for c in clusters(q[:, 0]) if c[1] - c[0] > 0.02 * H]
    left = [c for c in cl if (c[0] + c[1]) / 2 > 0]
    if len(cl) < 2 or not left:
        return None
    c = left[0]
    sel = q[(q[:, 0] >= c[0]) & (q[:, 0] <= c[1])]
    return Vector(((c[0] + c[1]) / 2, sel[:, 1].mean(), z))


ankle = leg_center(0.10 * H) or Vector((0.065 * H, 0, 0.10 * H))
knee_c = leg_center(0.19 * H) or ankle
sole = p[p[:, 2] < 0.03 * H]
toe_y = sole[:, 1].min()
xmax = np.abs(p[:, 0]).max()

arms = {}
for side, s in (("L", 1), ("R", -1)):
    q = p[(s * p[:, 0] > 0.55 * xmax) & (p[:, 2] > 0.25 * H)]
    mu = q.mean(0)
    d = np.linalg.svd(q - mu, full_matrices=False)[2][0]
    if d[0] * s < 0:
        d = -d
    t = (q - mu) @ d
    tip_t = t.max()
    # 沿轴线的截面中位半径：从指尖往回找袖口（半径突然变大的位置）
    rel = p - mu
    ta = rel @ d
    r = np.linalg.norm(rel - np.outer(ta, d), axis=1)
    radii = []
    for k in range(0, 30):
        tt = tip_t - 0.01 * H * k
        m = (np.abs(ta - tt) < 0.004 * H) & (r < 0.09 * H)
        radii.append(np.median(r[m]) if m.any() else 0)
    radii = np.array(radii)
    hand_len = 0.125 * H
    for k in range(7, 20):
        if radii[k] > 1.35 * radii[6:k].mean() and radii[k] > 0.032 * H:
            hand_len = 0.01 * H * (k - 1)
            break
    pt = lambda dist: Vector(mu + d * (tip_t - dist))
    arms[side] = {"tip": pt(0.01 * H), "wrist": pt(hand_len),
                  "elbow": pt(hand_len + 0.105 * H), "shoulder": pt(0.33 * H),
                  "angle": math.degrees(math.atan2(-d[2], abs(d[0])))}
print("RIG H=%.3f ankle=%s knee=%s toe_y=%.3f" % (H, tuple(round(v, 3) for v in ankle), tuple(round(v, 3) for v in knee_c), toe_y))
for side, a in arms.items():
    print("RIG arm", side, {k: (tuple(round(x, 3) for x in v) if isinstance(v, Vector) else round(v, 1)) for k, v in a.items()})

# ---------- 3. 骨架 ----------
Z = lambda f: f * H
lx = (ankle.x + knee_c.x) / 2
bpy.ops.object.armature_add(location=(0, 0, 0))
rig = bpy.context.active_object
rig.name = "Rig"
rig.data.name = "Rig"
bpy.ops.object.mode_set(mode='EDIT')
eb = rig.data.edit_bones
eb.remove(eb[0])
FWD = Vector((0, -1, 0))


def bone(name, head, tail, parent=None, deform=True, roll_to=FWD):
    b = eb.new(name)
    b.head, b.tail = Vector(head), Vector(tail)
    b.align_roll(roll_to)
    if parent:
        b.parent = eb[parent]
    b.use_deform = deform
    return b


def core_y(z):
    """躯干/头部中心的前后位置：取该高度中间一条（|x| 小）的顶点，前后范围的中点。"""
    q = slab(z, 0.01)
    q = q[np.abs(q[:, 0]) < 0.06 * H]
    return float((q[:, 1].min() + q[:, 1].max()) / 2) if len(q) else 0.0


cy = core_y(Z(0.56))
hy = core_y(Z(0.75))
print("RIG torso_y=%.3f head_y=%.3f" % (cy, hy))
bone("root", (0, 0, 0), (0, 0, Z(0.08)), deform=False)
bone("hips", (0, cy, Z(0.39)), (0, cy, Z(0.47)), "root")
bone("spine", (0, cy, Z(0.47)), (0, cy, Z(0.53)), "hips")
bone("chest", (0, cy, Z(0.53)), (0, cy, Z(0.625)), "spine")
bone("head", (0, (cy + hy) / 2, Z(0.625)), (0, hy, Z(0.95)), "chest")
for side, s in (("L", 1), ("R", -1)):
    a = arms[side]
    bone("upper_arm." + side, a["shoulder"], a["elbow"], "chest")
    bone("forearm." + side, a["elbow"], a["wrist"], "upper_arm." + side)
    bone("hand." + side, a["wrist"], a["tip"], "forearm." + side)
    hip = Vector((s * lx * 0.95, cy, Z(0.39)))
    kn = Vector((s * knee_c.x, knee_c.y - 0.005 * H, Z(0.225)))
    an = Vector((s * ankle.x, ankle.y, Z(0.075)))
    toe = Vector((s * ankle.x, toe_y + 0.012 * H, Z(0.02)))
    bone("thigh." + side, hip, kn, "hips")
    bone("shin." + side, kn, an, "thigh." + side)
    bone("foot." + side, an, toe, "shin." + side, roll_to=Vector((0, 0, 1)))
bpy.ops.object.mode_set(mode='OBJECT')

# ---------- 4. 权重 ----------
bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.parent_set(type='ARMATURE_AUTO')

groups = {g.index: g.name for g in body.vertex_groups}
names = [b.name for b in rig.data.bones if b.use_deform]
nv = len(body.data.vertices)
W = np.zeros((nv, len(names)))
col = {n: i for i, n in enumerate(names)}
for v in body.data.vertices:
    for g in v.groups:
        n = groups[g.group]
        if n in col:
            W[v.index, col[n]] = g.weight
tot = W.sum(1)
missing = tot < 1e-4
print("RIG unweighted verts after auto: %d / %d" % (missing.sum(), nv))
p = coords()
if missing.any() and (~missing).any():
    kd = KDTree(int((~missing).sum()))
    idx = np.nonzero(~missing)[0]
    for j, k in enumerate(idx):
        kd.insert(p[k], j)
    kd.balance()
    for k in np.nonzero(missing)[0]:
        _, j, _ = kd.find(p[k])
        W[k] = W[idx[j]]
# 头部（帽子、头发）整块跟头走
neck_z = Z(0.625)
blend = np.clip((p[:, 2] - neck_z) / (0.035 * H), 0, 1)
head_row = np.zeros(len(names))
head_row[col["head"]] = 1
W = W * (1 - blend[:, None]) + head_row * blend[:, None]
# 每个顶点最多 4 根骨骼、归一化
order = np.argsort(-W, axis=1)
np.put_along_axis(W, order[:, 4:], 0.0, axis=1)
W /= np.maximum(W.sum(1, keepdims=True), 1e-8)
for g in list(body.vertex_groups):
    body.vertex_groups.remove(g)
vgs = [body.vertex_groups.new(name=n) for n in names]
for j, vg in enumerate(vgs):
    nz = np.nonzero(W[:, j] > 1e-4)[0]
    for k in nz:
        vg.add([int(k)], float(W[k, j]), 'REPLACE')

# ---------- 5. 动画 ----------
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='POSE')
pb = rig.pose.bones
for b in pb:
    b.rotation_mode = 'XYZ'
rig.animation_data_create()
ARM_DOWN = 15     # 手臂在 A 字站姿基础上再放下的角度


def base_pose():
    pose = {}
    for side, s in (("L", 1), ("R", -1)):
        pose["upper_arm." + side] = [0, 0, -s * ARM_DOWN]
        pose["forearm." + side] = [8, 0, 0]
    return pose


def add(pose, bn, rot):
    cur = pose.setdefault(bn, [0, 0, 0])
    for k in range(3):
        cur[k] += rot[k]


def action_fcurves(act):
    """兼容 Blender 4.4+ 的分层动作（layers/strips/channelbags）与旧接口。"""
    out = []
    for layer in getattr(act, "layers", []):
        for strip in layer.strips:
            for cb in getattr(strip, "channelbags", []):
                out.extend(cb.fcurves)
    if not out and hasattr(act, "fcurves"):
        out = list(act.fcurves)
    return out


def make_action(name, frames, keys):
    act = bpy.data.actions.new(name)
    rig.animation_data.action = act
    for f, pose, hips_z in keys:
        for b in pb:
            b.rotation_euler = (0, 0, 0)
            b.location = (0, 0, 0)
        for bn, rot in pose.items():
            pb[bn].rotation_euler = tuple(math.radians(r) for r in rot)
        pb["hips"].location = (0, hips_z, 0)   # 骨骼局部 Y 轴 = 世界 +Z
        for b in pb:
            b.keyframe_insert("rotation_euler", frame=f)
            if b.name == "hips":
                b.keyframe_insert("location", frame=f)
    fcs = action_fcurves(act)
    for fc in fcs:
        fc.modifiers.new('CYCLES')      # 首尾切线按循环计算，循环接缝不顿
        fc.update()
    print("RIG action %s: %d fcurves, frames 0..%d" % (name, len(fcs), frames))
    act.use_fake_user = True
    tr = rig.animation_data.nla_tracks.new()
    tr.name = name
    tr.strips.new(name, int(keys[0][0]), act)
    rig.animation_data.action = None
    return act


def idle(phase):
    pose = base_pose()
    br = math.sin(phase * 2 * math.pi)
    add(pose, "chest", [1.5 * br, 0, 0])
    add(pose, "spine", [-0.5 * br, 0, 0])
    add(pose, "head", [-1.2 * br, 0, 0])
    for side, s in (("L", 1), ("R", -1)):
        add(pose, "upper_arm." + side, [0, 0, s * 1.5 * br])
    return pose, 0.0


make_action("Idle", 60, [(f, *idle(f / 60.0)) for f in range(0, 61, 10)])

SW, KNEE, ARM, KNEE0 = 26, 42, 18, 6
LT, LS = Z(0.39) - Z(0.225), Z(0.225) - Z(0.075)


def ankle_rise(thigh_deg, shin_deg):
    """大腿/小腿转角下，脚踝比站直时抬高多少（矢状面近似）。"""
    t, s = math.radians(thigh_deg), math.radians(thigh_deg + shin_deg)
    return (LT + LS) - (LT * math.cos(t) + LS * math.cos(s))


def walk(phase):
    """phase 0 = 左脚在前着地，0.5 = 右脚在前着地。"""
    pose = base_pose()
    w = phase * 2 * math.pi
    c = math.cos(w)
    # 摆动腿经过身体下方时屈膝抬脚
    sL = max(0.0, -math.sin(w))
    sR = max(0.0, math.sin(w))
    legs = {"L": (SW * c, -KNEE * sL - KNEE0, 10 * sL), "R": (-SW * c, -KNEE * sR - KNEE0, 10 * sR)}
    for side, (th, sh, ft) in legs.items():
        add(pose, "thigh." + side, [th, 0, 0])
        add(pose, "shin." + side, [sh, 0, 0])
        add(pose, "foot." + side, [ft, 0, 0])
    add(pose, "upper_arm.L", [-ARM * c, 0, 0])
    add(pose, "upper_arm.R", [ARM * c, 0, 0])
    add(pose, "forearm.L", [6 * max(0, -c), 0, 0])
    add(pose, "forearm.R", [6 * max(0, c), 0, 0])
    add(pose, "hips", [0, -4 * c, 0])     # 左脚在前时骨盆左侧向前
    add(pose, "chest", [0, 7 * c, 0])     # 肩膀反向扭，跟摆臂一致
    add(pose, "spine", [3, 0, 0])
    # 骨盆下沉量 = 支撑脚（较低的那只）抬起的高度，保证脚踩在地上
    drop = min(ankle_rise(th, sh) for th, sh, _ in legs.values())
    return pose, -drop


WALK_FRAMES = 12
make_action("Walk", WALK_FRAMES, [(f, *walk(f / WALK_FRAMES)) for f in range(0, WALK_FRAMES + 1, 2)])
bpy.ops.object.mode_set(mode='OBJECT')

# ---------- 6. 检查渲染 ----------
out_dir = opts["--render"]
if out_dir:
    os.makedirs(out_dir, exist_ok=True)
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 12
    scene.cycles.use_denoising = False
    scene.render.resolution_x, scene.render.resolution_y = 420, 560
    scene.render.film_transparent = False
    world = bpy.data.worlds.new("W")
    scene.world = world
    if world.node_tree is None:        # Blender 4.x 需要手动开节点；5.x 默认就有
        world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.78, 0.82, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    grey = None
    if len(body.data.materials) == 0:      # 没有材质（白模）才临时上灰色，渲染完拿掉
        grey = bpy.data.materials.new("Grey")
        if grey.node_tree is None:
            grey.use_nodes = True
        grey.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.62, 0.6, 0.58, 1)
        body.data.materials.append(grey)
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", 'SUN'))
    sun.data.energy = 3
    sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
    scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 1.2 * H
    scene.collection.objects.link(cam)
    scene.camera = cam
    views = {"front": ((0, -4, 0.5 * H), (90, 0, 0)), "side": ((4, 0, 0.5 * H), (90, 0, 90)),
             "back": ((0, 4, 0.5 * H), (90, 0, 180)),
             "q": ((2.8, -2.8, 0.5 * H + 3.96 * math.tan(math.radians(12))), (78, 0, 45))}
    shots = [("rest", None, None), ("idle", "Idle", 15), ("walkA", "Walk", 0), ("walkB", "Walk", 3), ("walkC", "Walk", 6)]
    for label, act_name, frame in shots:
        for tr in rig.animation_data.nla_tracks:
            tr.mute = (tr.name != act_name)
        scene.frame_set(frame if frame is not None else 0)
        if act_name is None:
            for tr in rig.animation_data.nla_tracks:
                tr.mute = True
            for b in rig.pose.bones:
                b.rotation_euler = (0, 0, 0)
                b.location = (0, 0, 0)
        for vname, (loc, rot) in views.items():
            if label == "rest" and vname == "q":
                continue
            cam.location = loc
            cam.rotation_euler = tuple(math.radians(r) for r in rot)
            scene.render.filepath = os.path.join(out_dir, "%s_%s.png" % (label, vname))
            bpy.ops.render.render(write_still=True)
    for tr in rig.animation_data.nla_tracks:
        tr.mute = False
    if grey is not None:
        body.data.materials.clear()
        bpy.data.materials.remove(grey)
    bpy.data.objects.remove(sun)
    bpy.data.objects.remove(cam)

# ---------- 7. 导出 ----------
bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
rig.select_set(True)
bpy.ops.export_scene.gltf(filepath=DST, export_format='GLB', use_selection=True,
                          export_animations=True, export_animation_mode='NLA_TRACKS',
                          export_skins=True, export_yup=True)
print("RIG exported", DST, "bones=%d" % len(names))
