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
  --render 目录          额外渲染静止/待机/走路/跑步姿势的检查图（Cycles CPU）

流程：合并网格 → 转成面朝 -Y（导出 glTF 后为 +Z）→ 脚底落地、水平居中 → 减面
→ 从网格测量手臂和腿的位置 → 建骨架 → 自动权重（失败的顶点从最近的已绑定顶点补）
→ 待机 Idle、原地走路 Walk、原地跑步 Run 三段动画 → 导出 GLB。

走路和跑步按游戏里的移动速度生成：支撑脚相对身体向后移动的速度正好等于移动速度，
所以脚踩在地上不打滑（腿用两段 IK 求解）。速度要和 scripts/world/player_controller.gd 一致。
"""
import bpy, sys, math, os, re
import numpy as np
from mathutils import Vector, Matrix, Quaternion
from mathutils.kdtree import KDTree

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, DST = argv[0], argv[1]
opts = {"--facing": "+x", "--tris": "28000", "--render": ""}
i = 2
while i < len(argv):
    opts[argv[i]] = argv[i + 1]
    i += 2
FPS = 60              # 动画逐帧采样，60 帧/秒：高刷新率屏幕上也不显得一顿一顿
GAME_HEIGHT = 1.1     # 游戏里的身高（data/models.json），模型按这个比例缩放，脚步速度跟着缩放
WALK_SPEED = 2.0      # 米/秒，= PlayerController.WALK_SPEED
RUN_SPEED = 4.5       # 米/秒，= PlayerController.RUN_SPEED
WALK_FRAMES = 26      # 走路一个循环（左右各一步）的帧数；26 帧 = 0.43 秒，见第 5 节的步幅说明
RUN_FRAMES = 36       # 跑步一个循环；36 帧 = 0.6 秒
IDLE_FRAMES = 120     # 待机呼吸一个循环；2 秒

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
# 姿势都用"骨架空间里的转动"描述，再换算成各骨骼的局部旋转，不受各骨骼局部轴方向的影响。
# 骨架空间：-Y 是角色正前方，+Z 向上，+X 是角色左手方向。
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='POSE')
pb = rig.pose.bones
for b in pb:
    b.rotation_mode = 'QUATERNION'
rig.animation_data_create()
AX_RIGHT = Vector((-1, 0, 0))   # 绕它正转：朝下的腿/手臂往前摆，朝前的脚尖往上翘
AX_LEFT = Vector((1, 0, 0))     # 绕它正转：朝上的躯干向前倾
AX_UP = Vector((0, 0, 1))
AX_Y = Vector((0, 1, 0))
SCALE = GAME_HEIGHT / H
G = 9.8 / SCALE                 # 重力（骨架单位/秒²），跑步腾空的抛物线按它算


def rot(axis, deg):
    return Quaternion(axis, math.radians(deg))


def rest(bn):
    return rig.data.bones[bn].matrix_local.to_3x3().normalized()


def to_local(bn, q):
    """在骨架空间里绕骨骼头部转 q（相对父骨骼已有的转动）→ 骨骼局部旋转。"""
    R = rest(bn)
    return (R.inverted() @ q.to_matrix() @ R).to_quaternion()


def sag(v):
    """矢状面角度（度）：从正下方算起，向前为正。"""
    return math.degrees(math.atan2(-v.y, -v.z))


def smooth(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)


def rot2(v, deg):
    """矢状面 (f 向前, z 向上) 里逆时针转：脚绕支点转动，正 = 脚尖上翘。"""
    a = math.radians(deg)
    return (v[0] * math.cos(a) - v[1] * math.sin(a), v[0] * math.sin(a) + v[1] * math.cos(a))


pts = coords()
LEG = {}
for side, s in (("L", 1), ("R", -1)):
    th, sh = rig.data.bones["thigh." + side], rig.data.bones["shin." + side]
    sole = pts[(s * pts[:, 0] > 0.01 * H) & (pts[:, 2] < 0.02 * H)]
    LEG[side] = {
        "hip": th.head_local.copy(),
        "LT": (th.tail_local - th.head_local).length,
        "LS": (sh.tail_local - sh.head_local).length,
        "rest_t": sag(th.tail_local - th.head_local),
        "rest_s": sag(sh.tail_local - sh.head_local),
        "ankle_f": -sh.tail_local.y, "ankle_z": sh.tail_local.z,
        "toe_f": float(-sole[:, 1].min()), "heel_f": float(-sole[:, 1].max()),
    }
    print("RIG leg %s: LT=%.3f LS=%.3f rest thigh %.1f° shin %.1f°, ankle f=%.3f z=%.3f, heel f=%.3f toe f=%.3f" % (
        side, LEG[side]["LT"], LEG[side]["LS"], LEG[side]["rest_t"], LEG[side]["rest_s"],
        LEG[side]["ankle_f"], LEG[side]["ankle_z"], LEG[side]["heel_f"], LEG[side]["toe_f"]))

# 步态参数。v 为骨架单位/秒（游戏速度 ÷ 缩放）；duty 为一只脚着地时间占周期的比例。
# 走路 2.0 m/s：这个角色腿长约 0.35 m（游戏里），一步最多迈 0.4~0.45 m，
# 所以一个循环（两步）只能约 0.43 秒；更长的周期在 2.0 m/s 下每步要迈 0.8 m 以上，脚必然打滑。
# 跑步 4.5 m/s、0.6 秒一个循环：每步 0.3 秒，着地约 0.1 秒、腾空约 0.2 秒。
GAIT = {
    "walk": {"v": WALK_SPEED / SCALE, "T": WALK_FRAMES / FPS, "duty": 0.52, "lift": 0.045 * H,
             "heel_up": 14.0, "toe_off": 32.0, "heel_roll": 0.15, "toe_roll": 0.35, "center": 0.0},
    "run": {"v": RUN_SPEED / SCALE, "T": RUN_FRAMES / FPS, "duty": 0.0, "lift": 0.11 * H,
            "heel_up": 6.0, "toe_off": 42.0, "heel_roll": 0.12, "toe_roll": 0.45, "center": 0.0},
}
# 跑步着地时间由"一次着地能后移多远"决定：接触点后移距离 ≈ 腿能够到的前后范围
RUN_STANCE_TRAVEL = 0.36 * H
GAIT["run"]["duty"] = RUN_STANCE_TRAVEL / (GAIT["run"]["v"] * GAIT["run"]["T"])


def stance_point(side, g, t):
    """支撑期 t 秒时：踝关节 (f, z) 与脚掌俯仰。接触点以速度 v 向后移动。"""
    L = LEG[side]
    t_st = g["duty"] * g["T"]
    S = g["v"] * t_st
    heel0 = L["heel_f"] + g["center"] + S / 2
    heel = heel0 - g["v"] * t
    a_heel = (L["ankle_f"] - L["heel_f"], L["ankle_z"])
    a_toe = (L["ankle_f"] - L["toe_f"], L["ankle_z"])
    r_h, r_t = g["heel_roll"] * t_st, g["toe_roll"] * t_st
    if t < r_h:                                     # 脚跟着地，脚掌往下放平
        pitch = g["heel_up"] * (1 - smooth(t / r_h))
        r = rot2(a_heel, pitch)
        return (heel + r[0], r[1]), pitch
    if t <= t_st - r_t:                             # 全脚掌着地
        return (heel + a_heel[0], a_heel[1]), 0.0
    toe = heel + (L["toe_f"] - L["heel_f"])         # 脚跟抬起，绕脚尖转
    pitch = -g["toe_off"] * smooth((t - (t_st - r_t)) / r_t)
    r = rot2(a_toe, pitch)
    return (toe + r[0], r[1]), pitch


def foot_target(side, g, u):
    """步态相位 u（0 = 这只脚脚跟着地）时的踝关节目标、脚掌俯仰、是否着地。"""
    T = g["T"]
    t_st = g["duty"] * T
    t = (u % 1.0) * T
    if t < t_st:
        a, p = stance_point(side, g, t)
        return a, p, True
    a0, p0 = stance_point(side, g, t_st)           # 离地
    a1, p1 = stance_point(side, g, 0.0)            # 下一次着地
    s = (t - t_st) / (T - t_st)
    f = a0[0] + (a1[0] - a0[0]) * smooth(s)
    z = a0[1] + (a1[1] - a0[1]) * s + g["lift"] * math.sin(math.pi * s) ** 0.8
    p = p0 + (p1 - p0) * smooth(s)
    return (f, z), p, False


def solve_leg(side, hip, ankle):
    """两段 IK（矢状面）：返回大腿、小腿的绝对角度（度）与够不着的距离。"""
    L = LEG[side]
    hf, hz = -hip.y, hip.z
    dx, dz = ankle[0] - hf, hz - ankle[1]
    d = math.hypot(dx, dz)
    reach = (L["LT"] + L["LS"]) * 0.999
    short = max(0.0, d - reach)
    d = min(max(d, abs(L["LT"] - L["LS"]) + 1e-4), reach)
    alpha = math.atan2(dx, dz)
    cos_b = (L["LT"] ** 2 + d * d - L["LS"] ** 2) / (2 * L["LT"] * d)
    th = alpha + math.acos(min(1.0, max(-1.0, cos_b)))      # 膝盖在髋-踝连线前方
    kf, kz = hf + L["LT"] * math.sin(th), hz - L["LT"] * math.cos(th)
    return math.degrees(th), math.degrees(math.atan2(ankle[0] - kf, kz - ankle[1])), short


def hip_joint(side, hips_q, dz):
    hips_head = rig.data.bones["hips"].head_local
    return hips_head + hips_q @ (LEG[side]["hip"] - hips_head) + Vector((0, 0, dz))


def max_dz(side, hips_q, ankle, margin):
    """支撑脚够得着时，骨盆最多能停在多高（相对静止姿势）。"""
    L = LEG[side]
    h = hip_joint(side, hips_q, 0.0)
    reach = (L["LT"] + L["LS"]) * 0.999 - margin
    df = ankle[0] - (-h.y)
    if abs(df) >= reach:
        return -1.0
    return ankle[1] + math.sqrt(reach * reach - df * df) - h.z


# 手臂基础姿势：从 A 字摊手放下来、前臂旋前，手心朝大腿、大拇指朝前。
# down：在 A 字站姿（约 50° 下垂）基础上再放下的角度，留出手和长袍、挎包之间的空隙；
# twist：旋前角度，前臂、手腕分摊，避免手腕处拧麻花。左手为正、右手为负（镜像）。
ARM = {"down": 23.0, "twist_fore": 55.0, "twist_hand": 30.0}
# 每侧手臂额外外展的角度，由 5b 节按"手和袖子离长袍、挎包至少 ARM_GAP"自动求出（挎包一侧通常要多一些）
ARM_OUT = {"L": 0.0, "R": 0.0}
ARM_GAP = 0.008 * H


def arm_pose(q, side, swing=0.0, flex=10.0, out=0.0):
    s = 1 if side == "L" else -1
    w = rot(AX_RIGHT, swing) @ rot(AX_Y, s * (ARM["down"] - out - ARM_OUT[side]))
    q["upper_arm." + side] = to_local("upper_arm." + side, w)
    q["forearm." + side] = Quaternion((1, 0, 0), math.radians(flex)) @ Quaternion((0, 1, 0), math.radians(s * ARM["twist_fore"]))
    q["hand." + side] = Quaternion((0, 1, 0), math.radians(s * ARM["twist_hand"]))


def leg_pose(q, side, hips_q, dz, ankle, pitch):
    L = LEG[side]
    t_abs, s_abs, short = solve_leg(side, hip_joint(side, hips_q, dz), ankle)
    d_t, d_s = t_abs - L["rest_t"], s_abs - L["rest_s"]
    q["thigh." + side] = to_local("thigh." + side, hips_q.inverted() @ rot(AX_RIGHT, d_t))   # 抵消骨盆扭转，腿留在前后方向
    q["shin." + side] = to_local("shin." + side, rot(AX_RIGHT, d_s - d_t))
    q["foot." + side] = to_local("foot." + side, rot(AX_RIGHT, pitch - d_s))
    return short


def torso_pose(q, hips_q, spine=(0, 0), chest=(0, 0), head=(0, 0)):
    """各段相对父骨骼的 (前倾°, 扭转°)。"""
    q["hips"] = to_local("hips", hips_q)
    for bn, (lean, yaw) in (("spine", spine), ("chest", chest), ("head", head)):
        q[bn] = to_local(bn, rot(AX_UP, yaw) @ rot(AX_LEFT, lean))


def idle_pose(u):
    q = {}
    br = math.sin(u * 2 * math.pi)
    torso_pose(q, Quaternion(), spine=(-0.5 * br, 0), chest=(1.5 * br, 0), head=(-1.2 * br, 0))
    for side in ("L", "R"):
        arm_pose(q, side, swing=0.8 * br, flex=10.0, out=1.2 * br)
    return q, 0.0, 0.0


def gait_legs_dz(kind, u, hips_q):
    """返回两只脚的目标与骨盆高度。左脚相位 u，右脚相位 u+0.5。"""
    g = GAIT[kind]
    feet = {side: foot_target(side, g, u + (0.0 if side == "L" else 0.5)) for side in ("L", "R")}
    return g, feet


def walk_dz_curve(hips_of):
    """走路骨盆高度：每帧取"支撑脚够得着"的上限，再平滑。"""
    g = GAIT["walk"]
    n = WALK_FRAMES
    raw = []
    for f in range(n):
        u = f / n
        hq = hips_of(u)
        _, feet = gait_legs_dz("walk", u, hq)
        lim = min(max_dz(side, hq, a, 0.004 * H) for side, (a, p, on) in feet.items() if on)
        raw.append(min(lim, -0.006 * H))           # 膝盖保持一点弯曲，不完全伸直
    raw = np.array(raw)
    k = np.array([1, 4, 6, 4, 1], float)
    k /= k.sum()
    sm = sum(k[i] * np.roll(raw, i - 2) for i in range(5))
    return np.minimum(sm, raw)


def run_dz(u):
    """跑步骨盆高度：着地时被压低（压缩量 D），腾空时按重力走抛物线，两段在接点处速度连续。"""
    g = GAIT["run"]
    half = g["T"] / 2
    t_s = g["duty"] * g["T"]
    t_f = half - t_s
    hq = Quaternion()
    a0, _ = stance_point("L", g, 0.0)
    a1, _ = stance_point("L", g, t_s)
    dz_c = min(max_dz("L", hq, a0, 0.004 * H), max_dz("L", hq, a1, 0.004 * H))
    D = G * t_f * t_s / (2 * math.pi)
    t = (u * g["T"]) % half
    if t < t_s:
        return dz_c - D * math.sin(math.pi * t / t_s)
    tf = t - t_s
    return dz_c + 0.5 * G * tf * (t_f - tf)


def walk_hips(u):
    c = math.cos(2 * math.pi * u)
    return rot(AX_UP, -5.0 * c)                     # 左脚在前时骨盆左侧向前


def run_hips(u):
    c = math.cos(2 * math.pi * u)
    return rot(AX_UP, -8.0 * c)


WALK_DZ = None


def walk_pose(u):
    global WALK_DZ
    if WALK_DZ is None:
        WALK_DZ = walk_dz_curve(walk_hips)
    q = {}
    c = math.cos(2 * math.pi * u)
    hq = walk_hips(u)
    dz = float(np.interp(u * WALK_FRAMES, np.arange(WALK_FRAMES + 1), np.append(WALK_DZ, WALK_DZ[0])))
    torso_pose(q, hq, spine=(3.0, 2.0 * c), chest=(0.0, 8.0 * c), head=(-2.0, -5.0 * c))
    _, feet = gait_legs_dz("walk", u, hq)
    short = 0.0
    for side, (a, p, on) in feet.items():
        short = max(short, leg_pose(q, side, hq, dz, a, p))
    # 摆臂与对侧腿同步：左脚在前（u=0）时右臂在前
    arm_pose(q, "L", swing=-18.0 * c, flex=12.0 + 8.0 * max(0.0, -c), out=2.0)
    arm_pose(q, "R", swing=18.0 * c, flex=12.0 + 8.0 * max(0.0, c), out=2.0)
    return q, dz, short


def run_pose(u):
    q = {}
    c = math.cos(2 * math.pi * u)
    hq = run_hips(u)
    dz = run_dz(u)
    torso_pose(q, hq, spine=(6.0, 3.0 * c), chest=(4.0, 8.0 * c), head=(-8.0, -7.0 * c))
    _, feet = gait_legs_dz("run", u, hq)
    short = 0.0
    for side, (a, p, on) in feet.items():
        short = max(short, leg_pose(q, side, hq, dz, a, p))
    arm_pose(q, "L", swing=8.0 - 36.0 * c, flex=72.0 + 10.0 * c, out=12.0)
    arm_pose(q, "R", swing=8.0 + 36.0 * c, flex=72.0 - 10.0 * c, out=12.0)
    return q, dz, short


def apply_pose(q, dz):
    for b in pb:
        b.rotation_quaternion = q.get(b.name, Quaternion())
        b.location = (0, 0, 0)
    pb["hips"].location = (0, dz, 0)               # hips 骨骼局部 Y 轴 = 世界 +Z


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


ACTIONS = {}


def make_action(name, frames, pose_fn):
    """逐帧打关键帧（frames+1 帧，首尾相同），四元数保持连续，推进 NLA 轨道。"""
    act = bpy.data.actions.new(name)
    rig.animation_data.action = act
    prev = {}
    worst = 0.0
    for f in range(frames + 1):
        q, dz, short = pose_fn((f % frames) / frames)
        worst = max(worst, short)
        for bn, qq in q.items():
            if bn in prev and prev[bn].dot(qq) < 0:
                q[bn] = -qq
            prev[bn] = q[bn]
        apply_pose(q, dz)
        for b in pb:
            b.keyframe_insert("rotation_quaternion", frame=f)
            if b.name == "hips":
                b.keyframe_insert("location", frame=f)
    for fc in action_fcurves(act):
        for kp in fc.keyframe_points:
            kp.interpolation = 'LINEAR'
    act.use_fake_user = True
    tr = rig.animation_data.nla_tracks.new()
    tr.name = name
    tr.strips.new(name, 0, act)
    rig.animation_data.action = None
    ACTIONS[name] = (frames, pose_fn)
    print("RIG action %s: %d frames (%.2f s @ %d fps), leg IK shortfall max %.4f" % (name, frames, frames / FPS, FPS, worst))
    return act


for kind in ("walk", "run"):
    g = GAIT[kind]
    print("RIG gait %s: %.2f m/s, cycle %.3f s, duty %.2f, stance travel %.3f (%.3f m in game), steps/s %.1f" % (
        kind, g["v"] * SCALE, g["T"], g["duty"], g["v"] * g["duty"] * g["T"], g["v"] * g["duty"] * g["T"] * SCALE, 2 / g["T"]))


# ---------- 5b. 姿势检查：手心朝向、手和袖子与身体的间隙 ----------
def dominant_bones():
    names_ = [vg.name for vg in body.vertex_groups]
    Wm = np.zeros((len(body.data.vertices), len(names_)))
    for v in body.data.vertices:
        for gg in v.groups:
            Wm[v.index, gg.group] = gg.weight
    return np.array(names_)[Wm.argmax(1)]


DOM = dominant_bones()
BODY_MASK = np.isin(DOM, ["hips", "spine", "chest", "thigh.L", "thigh.R"])
REST_PTS = coords()
HAND_INFO = {}
for side in ("L", "R"):
    hv = REST_PTS[DOM == "hand." + side]
    mu = hv.mean(0)
    _, _, vt = np.linalg.svd(hv - mu, full_matrices=False)
    n = vt[2]                                       # 手掌最薄的方向 = 手心法线
    if n[1] > 0:                                    # 静止姿势手心朝前（-Y）
        n = -n
    a = vt[1]                                       # 横跨手掌的方向，大拇指一侧伸得更远
    proj = (hv - mu) @ a
    if abs(proj.min()) > abs(proj.max()):
        a = -a
    HAND_INFO[side] = (Vector(n), Vector(a))


def posed_points(q, dz):
    apply_pose(q, dz)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    ev = body.evaluated_get(dg)
    m = ev.to_mesh()
    a = np.empty(len(m.vertices) * 3)
    m.vertices.foreach_get("co", a)
    ev.to_mesh_clear()
    return a.reshape(-1, 3)


def arm_gaps(q, dz):
    """每侧手、前臂（含袖子）离躯干、长袍、挎包最近的距离，以及最近点。"""
    P = posed_points(q, dz)
    idx = np.nonzero(BODY_MASK)[0]
    kd = KDTree(len(idx))
    for j, k in enumerate(idx):
        kd.insert(P[k], j)
    kd.balance()
    res = {}
    for side in ("L", "R"):
        best = (1e9, -1, -1)
        for k in np.nonzero(np.isin(DOM, ["hand." + side, "forearm." + side]))[0]:
            _, j, d = kd.find(P[k])
            if d < best[0]:
                best = (d, k, idx[j])
        res[side] = best
    return res, P


def check_pose(label, q, dz):
    res, P = arm_gaps(q, dz)
    out = []
    for side in ("L", "R"):
        gap, k, bk = res[side]
        D = pb["hand." + side].matrix.to_3x3().normalized() @ rest("hand." + side).inverted()
        n, a = D @ HAND_INFO[side][0], D @ HAND_INFO[side][1]
        medial = Vector((-1, 0, 0)) if side == "L" else Vector((1, 0, 0))
        out.append("%s: 手心朝内偏差 %.0f°（朝前 %.2f，朝上 %.2f），拇指朝前 %.2f，离身体 %.3f" % (
            side, math.degrees(n.angle(medial)), -n.y, n.z, -a.y, gap))
    print("RIG check %-7s " % label + " | ".join(out))


# 先按间隙定每侧手臂外展角度：待机和走路的几个相位都要留出 ARM_GAP
probe = [lambda: idle_pose(0.0)] + [(lambda u=u: walk_pose(u)) for u in (0.0, 0.25, 0.5, 0.75)]
for side in ("L", "R"):
    for out in range(0, 16, 1):
        ARM_OUT[side] = float(out)
        worst = min(arm_gaps(*fn()[:2])[0][side][0] for fn in probe)
        if worst >= ARM_GAP:
            break
    print("RIG arm %s: 外展 %.0f°（下垂 %.0f°），最小间隙 %.3f" % (side, ARM_OUT[side], ARM["down"] - ARM_OUT[side], worst))
apply_pose({}, 0.0)

make_action("Idle", IDLE_FRAMES, idle_pose)
make_action("Walk", WALK_FRAMES, walk_pose)
make_action("Run", RUN_FRAMES, run_pose)

for tr in rig.animation_data.nla_tracks:          # 检查时关掉动画，姿势只来自 apply_pose
    tr.mute = True
check_pose("rest", {}, 0.0)
for label, kind, u in (("idle", "Idle", 0.0), ("walk0", "Walk", 0.0), ("walk25", "Walk", 0.25),
                       ("walk50", "Walk", 0.5), ("run0", "Run", 0.0), ("run25", "Run", 0.25), ("run50", "Run", 0.5)):
    frames_, fn = ACTIONS[kind]
    q, dz, _ = fn(u)
    check_pose(label, q, dz)
run_curve = [run_dz(f / RUN_FRAMES) for f in range(RUN_FRAMES)]
print("RIG pelvis walk dz %.3f..%.3f, run dz %.3f..%.3f (骨架单位，游戏里 ×%.2f)" % (
    WALK_DZ.min(), WALK_DZ.max(), min(run_curve), max(run_curve), SCALE))
for tr in rig.animation_data.nla_tracks:
    tr.mute = False
apply_pose({}, 0.0)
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
    wq, rq = WALK_FRAMES // 4, RUN_FRAMES // 4
    shots = [("rest", None, None), ("idle", "Idle", 30),
             ("walkA", "Walk", 0), ("walkB", "Walk", wq), ("walkC", "Walk", 2 * wq),
             ("runA", "Run", 0), ("runB", "Run", rq), ("runC", "Run", 2 * rq)]
    for label, act_name, frame in shots:
        for tr in rig.animation_data.nla_tracks:
            tr.mute = (tr.name != act_name)
        scene.frame_set(frame if frame is not None else 0)
        if act_name is None:
            for tr in rig.animation_data.nla_tracks:
                tr.mute = True
            for b in rig.pose.bones:
                b.rotation_quaternion = Quaternion()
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
                          export_force_sampling=True, export_frame_step=1,
                          export_skins=True, export_yup=True)
print("RIG exported", DST, "bones=%d" % len(names))
