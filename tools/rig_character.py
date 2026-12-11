"""Q 版人形角色自动绑骨（Blender 无界面模式，已用 Blender 5.3 验证）。

适用：A 字或 T 字站姿、双臂离开身体、身高方向为 glTF +Y 的人形模型（例如 Tripo 导出的 GLB）。
不适用：四足动物、漂浮的幽灵（它们另做）。

用法：
  blender -b --factory-startup --python tools/rig_character.py -- 输入.glb 输出.glb [选项]
主角（从仓库里的原始导出重新生成，改了脚本后用同一条命令）：
  blender -b --factory-startup --python tools/rig_character.py -- \\
      art/models/player/source/CHAR_PLAYER_MODEL_SOURCE_v01.glb \\
      art/models/player/approved/CHAR_PLAYER_MODEL_v01.glb --tris 0 \\
      --rigid-box "-0.19,-0.03,-0.15,0.09,0.29,0.475;0.035,0.12,-0.14,0.03,0.32,0.45"
选项：
  --facing +x|-x|+y|-y   输入模型的正面朝向（glTF 导入后的 Blender 坐标）。Tripo 默认导出 +x。
  --tris N               减面目标三角面数（默认 28000；0 = 不减面，保留建模工具重拓扑出的布线）
  --rigid 关键字,...     材质名含这些关键字的部件只跟躯干走，不跟大腿、手臂变形（多部件模型用）
  --rigid-box 框;框...   单网格模型用：框里的配件顶点只跟躯干走（主角：挎包、令牌），格式见第 4 节
  --fingers 放松,握拳    每只手加一根整块手指骨，待机/走路、跑步时四指往手心弯的角度（例：32,80）。
                         模型的手本来就是拳头时不要加（主角现在的模型不加）
  --render 目录          额外渲染静止/待机/走路/跑步姿势的检查图（Cycles CPU）
  --arm ...              调试用：手动指定手臂角度、不自动求，格式见第 5b 节

流程：合并网格 → 转成面朝 -Y（导出 glTF 后为 +Z）→ 脚底落地、水平居中 → 减面（--tris 0 时不减）
→ 从网格测量手臂和腿的位置 → 建骨架 → 自动权重（失败的顶点从最近的已绑定顶点补），配件只跟躯干走
→（--fingers）每只手加一根整块手指骨
→ 按"手和袖子不穿进身体、长袍、挎包"自动求手臂角度 → 待机 Idle、原地走路 Walk、原地跑步 Run 三段动画 → 导出 GLB。

走路和跑步按游戏里的移动速度生成：支撑脚相对身体向后移动的速度正好等于移动速度，
所以脚踩在地上不打滑（腿用两段 IK 求解）。速度要和 scripts/world/player_controller.gd 一致。
"""
import bpy, sys, math, os, re
import numpy as np
from mathutils import Vector, Matrix, Quaternion
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree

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
# 只有一个材质时（例如 Tripo 智能重拓扑的单网格模型），贴图按用途改名 basecolor / normal，
# 材质改名 body：Godot 提取出来就是"模型名_basecolor.jpg"这样的短名字，不带 Tripo 的长串编号
MATS = [m for m in bpy.data.materials if m.users and m.node_tree]
if len(MATS) == 1:
    MATS[0].name = "body"
    for nd in MATS[0].node_tree.nodes:
        if nd.type != 'TEX_IMAGE' or nd.image is None:
            continue
        for lk in nd.outputs["Color"].links:
            if lk.to_node.type == 'BSDF_PRINCIPLED' and lk.to_socket.name == "Base Color":
                nd.image.name = "basecolor"
            elif lk.to_node.type == 'NORMAL_MAP':
                nd.image.name = "normal"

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
# 鞋底整块跟脚走：踝关节以下靠近地面的部分只归 foot 骨骼（往上到踝关节高度的 0.85 倍平滑过渡回自动权重）。
# 单网格模型的靴子和小腿连成一块，自动权重会给鞋底分一部分小腿权重，支撑脚踩着地、小腿往前转时鞋底跟着小腿在地上蹭
for side, s in (("L", 1), ("R", -1)):
    an_z = rig.data.bones["foot." + side].head_local.z
    m_ = (s * p[:, 0] > 0.01 * H) & (p[:, 2] < 0.85 * an_z) & (np.isin(W.argmax(1), [col["foot." + side], col["shin." + side]]))
    x_ = np.clip((0.85 * an_z - p[m_, 2]) / (0.35 * an_z), 0.0, 1.0)
    f_ = x_ * x_ * (3 - 2 * x_)
    row = np.zeros(len(names))
    row[col["foot." + side]] = 1.0
    W[m_] = W[m_] * (1 - f_[:, None]) + row * f_[:, None]
    print("RIG sole %s: %d 个顶点（踝关节 %.3f 以下）往 foot 过渡，%d 个完全跟脚" % (side, int(m_.sum()), an_z, int((f_ > 0.999).sum())))
# 挂在身上的配件（例如挎包、背带、令牌）跟着躯干走，不跟着大腿、手臂甩
TORSO_KEEP = np.zeros(len(names), bool)
TORSO_KEEP[[col[n] for n in ("hips", "spine", "chest", "head")]] = True


def torso_only(rows):
    """只留躯干骨骼的权重（重新归一化）；本来没有躯干权重的顶点给 hips。"""
    out = rows * TORSO_KEEP
    empty = out.sum(1) < 1e-4
    out[empty, col["hips"]] = 1.0
    return out / out.sum(1, keepdims=True)


adj = [[] for _ in range(nv)]
for e in body.data.edges:
    a_, b_ = e.vertices
    adj[a_].append(b_)
    adj[b_].append(a_)
# 多部件模型：--rigid 后面写材质名里的关键字（逗号分隔），这些材质的部件整块跟躯干
if opts.get("--rigid"):
    keys = [k for k in opts["--rigid"].split(",") if k]
    mats = {i for i, m in enumerate(body.data.materials) if m and any(k in m.name for k in keys)}
    rv = np.array(sorted({v for pl in body.data.polygons if pl.material_index in mats for v in pl.vertices}), int)
    if len(rv):
        W[rv] = torso_only(W[rv])
    print("RIG rigid parts %s: %d verts -> torso" % ([body.data.materials[i].name for i in mats], len(rv)))
# 单网格模型（配件和身体连成一整块、只有一个材质）：--rigid-box 用"位置框 + 贴图颜色"选出配件顶点。
# 每个框 x0,x1,y0,y1,z0,z1[,色相下限,色相上限]，坐标按身高的倍数（脚本转向后的坐标：+X 角色左手，-Y 正前方，+Z 向上），
# 多个框用分号隔开。写了色相（0～360°，下限大于上限表示跨过 0°，例如 340,45 = 红到棕）就只选基础色贴图在这个色相、
# 饱和度 ≥ 0.25、亮度 0.12～0.8（排除皮肤、深色裤子）的顶点：挎包是棕色皮革，身后的长袍是青色，按颜色才分得开；
# 只按框选会把挎包后面的长袍也定住，大腿往前抬时会从长袍里穿出来。选完补上被颜色细节漏掉的小洞。
# 框里主要归躯干、大腿骨骼的顶点（手臂、手的顶点不动）只跟躯干走；外面紧挨着的两圈顶点按 2/3、1/3 过渡，免得接缝处被拉开。


def vertex_hsv():
    """每个顶点在基础色贴图上的 (色相°, 饱和度, 亮度)，取它第一个面角的 UV；没有贴图时返回 None。"""
    me = body.data
    img = None
    for m in me.materials:
        bsdf = next((n for n in (m.node_tree.nodes if m and m.node_tree else []) if n.type == 'BSDF_PRINCIPLED'), None)
        if bsdf and bsdf.inputs["Base Color"].links and getattr(bsdf.inputs["Base Color"].links[0].from_node, "image", None):
            img = bsdf.inputs["Base Color"].links[0].from_node.image
            break
    if img is None or not me.uv_layers:
        return None
    w_, h_ = img.size
    px = np.empty(w_ * h_ * 4, np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h_, w_, 4)
    li = np.empty(len(me.loops), np.int64)
    me.loops.foreach_get("vertex_index", li)
    uv = np.empty(len(me.loops) * 2, np.float32)
    me.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    first = np.full(nv, -1)
    first[li[::-1]] = np.arange(len(li))[::-1]
    vuv = uv[np.maximum(first, 0)]
    rgb = px[np.clip((vuv[:, 1] % 1.0) * (h_ - 1), 0, h_ - 1).astype(int),
             np.clip((vuv[:, 0] % 1.0) * (w_ - 1), 0, w_ - 1).astype(int), :3].astype(float)
    mx, mn = rgb.max(1), rgb.min(1)
    dlt = np.maximum(mx - mn, 1e-6)
    r_, g_, b_ = rgb[:, 0], rgb[:, 1], rgb[:, 2]
    hue = np.where(mx == r_, ((g_ - b_) / dlt) % 6, np.where(mx == g_, (b_ - r_) / dlt + 2, (r_ - g_) / dlt + 4)) * 60
    return hue, np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0), mx


if opts.get("--rigid-box"):
    dom0 = W.argmax(1)
    body_cols = [col[n] for n in ("hips", "spine", "chest", "thigh.L", "thigh.R")]
    HSV = None
    inside = np.zeros(nv)
    for spec in opts["--rigid-box"].split(";"):
        vals = [float(v) for v in spec.split(",")]
        x0, x1, y0, y1, z0, z1 = (v * H for v in vals[:6])
        strength = vals[8] if len(vals) >= 9 else 1.0
        m = ((p[:, 0] >= x0) & (p[:, 0] <= x1) & (p[:, 1] >= y0) & (p[:, 1] <= y1) & (p[:, 2] >= z0) & (p[:, 2] <= z1))
        if len(vals) >= 8:
            if HSV is None:
                HSV = vertex_hsv()
            hue, sat, val = HSV
            h0, h1 = vals[6], vals[7]
            in_hue = (hue >= h0) & (hue <= h1) if h0 <= h1 else (hue >= h0) | (hue <= h1)
            colour = in_hue & (sat >= 0.25) & (val >= 0.12) & (val <= 0.8)
            box = m.copy()
            m &= colour
            for _ in range(2):                    # 补洞：框里没选上、但一半以上邻居都选上了的顶点
                fill = np.array([box[v] and not m[v] and len(adj[v]) > 0 and np.mean(m[adj[v]]) >= 0.5 for v in range(nv)])
                m |= fill
        m &= np.isin(dom0, body_cols)
        q_ = p[m]
        print("RIG rigid box %s: %d verts%s" % (spec, m.sum(), (" x[%+.3f,%+.3f] y[%+.3f,%+.3f] z[%.3f,%.3f]" % (
            q_[:, 0].min(), q_[:, 0].max(), q_[:, 1].min(), q_[:, 1].max(), q_[:, 2].min(), q_[:, 2].max())) if m.any() else ""))
        inside = np.maximum(inside, m * strength)
    inside *= np.isin(dom0, body_cols)
    # strength（第 9 个数，默认 1）：选中的顶点有多少跟躯干走，其余仍跟大腿。配件和长袍连成一块时不要给 1：
    # 大腿往前抬会把长袍往前顶，配件完全不动的话，裤子会从配件周围的长袍里穿出来。
    # 过渡：离选中顶点 RIGID_FALLOFF 以内的身体顶点按距离平滑过渡（选中处 strength → 外沿 0），
    # 比按网格圈数过渡平滑：颜色选出来的边缘是锯齿状的，按圈数过渡会把长袍拉出一道道口子
    RIGID_FALLOFF = 0.035 * H
    hit = inside > 0
    if hit.any():
        kd_r = KDTree(int(hit.sum()))
        idx_r = np.nonzero(hit)[0]
        for j, k in enumerate(idx_r):
            kd_r.insert(p[k], j)
        kd_r.balance()
        bfac = np.zeros(nv)
        for k in range(nv):
            _, j, dist = kd_r.find(p[k])
            x_ = max(0.0, 1.0 - dist / RIGID_FALLOFF)
            bfac[k] = inside[idx_r[j]] * x_ * x_ * (3 - 2 * x_)
        bfac *= np.isin(dom0, body_cols)
        bfac[hit] = inside[hit]
        sel = bfac > 1e-3
        W[sel] = bfac[sel, None] * torso_only(W[sel]) + (1 - bfac[sel, None]) * W[sel]
        print("RIG rigid box: %d verts -> torso（强度 %s），%d verts 过渡" % (
            hit.sum(), sorted({round(float(v), 2) for v in inside[hit]}), int(sel.sum() - hit.sum())))

# 小臂、手的权重不许渗到腰侧和长袍上：A 字站姿下手肘、拳头离腰、长袍只有几厘米，Blender 自动权重会渗过去，
# 手臂放下来时把那里的长袍扯变形。判断办法：沿网格表面从拳头走到这个顶点的路程（经过腋下绕过去）比直线距离长很多的，
# 就不是手臂上的顶点，去掉它的小臂、手权重（没有别的权重时，借最近的一个正常顶点的权重）。
import heapq
edge_list = [(e.vertices[0], e.vertices[1]) for e in body.data.edges]
nbr = [[] for _ in range(nv)]
for a_, b_ in edge_list:
    l_ = float(np.linalg.norm(p[a_] - p[b_]))
    nbr[a_].append((b_, l_))
    nbr[b_].append((a_, l_))
bleed_total = 0
for side in ("L", "R"):
    jh, jf = col["hand." + side], col["forearm." + side]
    seeds = np.nonzero(W.argmax(1) == jh)[0]
    if not len(seeds):
        continue
    geo = np.full(nv, np.inf)
    heap = [(0.0, int(s)) for s in seeds]
    geo[seeds] = 0.0
    heapq.heapify(heap)
    while heap:
        g_, v = heapq.heappop(heap)
        if g_ > geo[v] or g_ > 0.6 * H:
            continue
        for u_, l_ in nbr[v]:
            if g_ + l_ < geo[u_]:
                geo[u_] = g_ + l_
                heapq.heappush(heap, (g_ + l_, u_))
    kd_s = KDTree(len(seeds))
    for j, k in enumerate(seeds):
        kd_s.insert(p[k], j)
    kd_s.balance()
    euc = np.array([kd_s.find(p[k])[2] for k in range(nv)])
    armw = W[:, jh] + W[:, jf]
    bleed = (armw > 1e-4) & (geo > 1.6 * euc + 0.02 * H)
    W[bleed, jh] = 0.0
    W[bleed, jf] = 0.0
    bleed_total += int(bleed.sum())
    print("RIG arm weights %s: 去掉 %d 个顶点上渗过去的小臂、手权重（最多 %.2f）" % (
        side, int(bleed.sum()), float(armw[bleed].max()) if bleed.any() else 0.0))
empty = W.sum(1) < 1e-4
if empty.any():
    ok_ = np.nonzero(~empty)[0]
    kd_e = KDTree(len(ok_))
    for j, k in enumerate(ok_):
        kd_e.insert(p[k], j)
    kd_e.balance()
    for k in np.nonzero(empty)[0]:
        W[k] = W[ok_[kd_e.find(p[k])[1]]]

# 手指（--fingers 放松,握拳）：每只手加一根整块的手指骨 fingers.L / fingers.R（掌指关节 → 指尖），四指一起弯，
# 大拇指仍跟手掌走。只给手指张开的模型用；手本来就是拳头的模型不要加，免得把拳头拧变形。
# 这两根骨骼不参加 Blender 自动权重，权重在这里按位置算：沿"手腕 → 指尖"方向，掌指关节前后一段平滑过渡。
# 掌指关节从网格找：只留手上离手腕超过 t0 的顶点，网格连通块（每块至少 4 个顶点）有 3 块以上时四指已经分开，
# 这个 t0 就是指缝；关节在指缝往手腕方向退 FINGER_PIVOT_BACK 倍手长。贴图坐标（UV）不动，只改权重。
FINGER_PIVOT_BACK = 0.10
FINGER_BLEND = (0.06, 0.08)        # 关节前、后过渡段的长度（手长的倍数）：前面 0 → 后面 1
FINGER_CURL = None
if opts.get("--fingers"):
    _r, _f = (float(v) for v in opts["--fingers"].split(","))
    FINGER_CURL = {"relax": _r, "fist": _f}     # 四指往手心弯（度）：待机、走路；跑步


def components(verts):
    """verts 在网格上连成的块（只沿 verts 之间的边走）。"""
    keep, seen, out = set(verts), set(), []
    for v in verts:
        if v in seen:
            continue
        stack, comp = [v], []
        seen.add(v)
        while stack:
            x = stack.pop()
            comp.append(x)
            for y in adj[x]:
                if y in keep and y not in seen:
                    seen.add(y)
                    stack.append(y)
        out.append(comp)
    return out


if FINGER_CURL:
    W = np.hstack([W, np.zeros((nv, 2))])
    for side in ("L", "R"):
        names.append("fingers." + side)
        col["fingers." + side] = len(names) - 1
    FINGERS = {}
    for side in ("L", "R"):
        a = arms[side]
        d = (a["tip"] - a["wrist"]).normalized()
        hand_len = (a["tip"] - a["wrist"]).length
        tv = (p - np.array(a["wrist"])) @ np.array(d)
        hk = np.nonzero(W.argmax(1) == col["hand." + side])[0]
        web = 0.75 * hand_len
        for f0 in np.arange(0.40, 0.96, 0.01):
            if sum(len(c) >= 4 for c in components(hk[tv[hk] > f0 * hand_len].tolist())) >= 3:
                web = f0 * hand_len
                break
        piv = web - FINGER_PIVOT_BACK * hand_len
        t0, t1 = piv - FINGER_BLEND[0] * hand_len, piv + FINGER_BLEND[1] * hand_len
        tip_v = int(hk[np.argmax(tv[hk])])
        fing = np.array(next(c for c in components(hk[tv[hk] > t0].tolist()) if tip_v in c))   # 伸过 t0 的大拇指是另一块，不算
        x = np.clip((tv[fing] - t0) / (t1 - t0), 0.0, 1.0)
        w = x * x * (3 - 2 * x)
        jh, jf = col["hand." + side], col["fingers." + side]
        W[fing, jf] = W[fing, jh] * w
        W[fing, jh] *= 1 - w
        # 手心法线：手上顶点最薄的方向（静止姿势手心朝前）。手指骨的 Z 轴对准它，绕骨骼 X 轴正转 = 四指往手心弯
        hv = p[hk] - p[hk].mean(0)
        nrm = Vector(np.linalg.svd(hv, full_matrices=False)[2][2])
        if nrm.y > 0:
            nrm = -nrm
        FINGERS[side] = (a["wrist"] + d * piv, a["tip"].copy(), (nrm - d * nrm.dot(d)).normalized())
        print("RIG fingers %s: 指缝 %.2f、掌指关节 %.2f（手长的倍数，从手腕算），%d 个顶点跟手指弯" % (
            side, web / hand_len, piv / hand_len, int((w > 1e-3).sum())))
    bpy.ops.object.mode_set(mode='EDIT')
    for side, (head_, tail_, nrm) in FINGERS.items():
        b = rig.data.edit_bones.new("fingers." + side)
        b.head, b.tail = head_, tail_
        b.align_roll(nrm)
        b.parent = rig.data.edit_bones["hand." + side]
        b.use_deform = True
    bpy.ops.object.mode_set(mode='OBJECT')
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
    # 脚跟、脚尖取真正贴地的那一圈（离地 0.5 厘米以内）：靴底前后是圆的话，2 厘米高处的靴子轮廓比着地点靠外，
    # 脚掌绕它转时真正着地的点会在地上滑
    sole = pts[(s * pts[:, 0] > 0.01 * H) & (pts[:, 2] < 0.005 * H)]
    vt_, vs_ = th.tail_local - th.head_local, sh.tail_local - sh.head_local
    # 腿只绕 AX_RIGHT（左右方向的轴）转，骨骼的左右分量不变，所以 IK 用矢状面里的投影长度。
    # 膝盖比髋、踝靠外的模型（例如主角 v02，小腿朝里斜 14°）用整根长度算的话，支撑脚会悬空约 6 毫米
    LEG[side] = {
        "hip": th.head_local.copy(),
        "LT": math.hypot(vt_.y, vt_.z),
        "LS": math.hypot(vs_.y, vs_.z),
        "rest_t": sag(vt_),
        "rest_s": sag(vs_),
        "ankle_f": -sh.tail_local.y, "ankle_z": sh.tail_local.z,
        "toe_f": float(-sole[:, 1].min()), "heel_f": float(-sole[:, 1].max()),
    }
    print("RIG leg %s: 大腿 %.3f 小腿 %.3f（矢状面投影；整根 %.3f / %.3f），rest thigh %.1f° shin %.1f°, ankle f=%.3f z=%.3f, heel f=%.3f toe f=%.3f" % (
        side, LEG[side]["LT"], LEG[side]["LS"], vt_.length, vs_.length, LEG[side]["rest_t"], LEG[side]["rest_s"],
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


# 手臂：不在 A 字姿势的骨骼局部轴上叠加旋转，而是在骨架空间里直接定出每节骨骼的方向（相对胸腔），
# 屈肘、摆臂都绕 AX_RIGHT，严格在身体前后方向的竖直面里，左右镜像。
#   abd：待机、走路时大臂偏离竖直向外的角度，左右相同（5b 节按没挂挎包那侧离长袍的间隙自动求最小值）
#   pron_fore / pron_hand：旋前角度，前臂、手腕分摊，避免手腕处拧麻花；合计 90° 时手心正对大腿、大拇指朝前
ARM = {"abd": 10.0, "pron_fore": 60.0, "pron_hand": 30.0}
# 待机、走路时挎包那侧的防穿模微调（5b 节自动求，按"从正面看改动最小"的顺序试）：
#   swing 整条手臂前后偏一点（度，向前为正）；abd 多外展；arc 往前摆时每摆 1° 再向外绕多少度
ARM_FIX = {"L": {"swing": 0.0, "abd": 0.0, "arc": 0.0}, "R": {"swing": 0.0, "abd": 0.0, "arc": 0.0}}
# 跑步：握拳贴身轻快跑。小拳头在肚子到胸口之间前后摆，小臂往身体中线收。不叠加 ARM_FIX。
# 下面的 k 是摆动相位：+1 = 往前摆到头，0 = 中间，-1 = 往后摆到头。
#   abd：摆到中间时的外展，左右相同（5b 节按没挂挎包那侧的间隙求最小值）；往后摆时多外展、往前摆时少外展 RUN_ABD_BACK·k
#   back / fwd：大臂往后、往前摆到头的角度（相对胸腔）。挎包挡在手往后摆的路线上时，那一侧的 back 收小（5b 节自动求）
#   摆动中心在 +16°：手肘 70°～75° 时，拳头再往后摆就会碰到往前抬的大腿和被它顶起的长袍
RUN_ARM = {side: {"abd": 10.0, "back": -8.0, "fwd": 40.0} for side in ("L", "R")}
RUN_ABD_BACK = 8.0
RUN_FLEX = (72.5, -2.5)         # 屈肘 = 72.5° − 2.5°·k：往后摆到头 75°，往前 70°
RUN_INWARD = (22.0, 8.0, 10.0)  # 小臂绕大臂轴往身体中线转 = 22° + 8°·k − 10°·k²（肩内旋，肘角不变）：
                                # 往前摆和中间收得多，往后摆到头只收 4°，拳头从胯前侧过去，不碰大腿
RUN_WRIST = 6.0                 # 手腕往手心一侧略扣（度）
WALK_SWING = 12.0   # 走路摆臂幅度（度，相对胸腔，前后各这么多），两臂相同；每秒 4.6 步，摆幅小一点更利落


def basis(y, z):
    """以 y 为骨骼方向、z 为参考方向的右手正交基（列 = 局部 X、Y、Z），与 Blender 骨骼轴约定一致。"""
    y = y.normalized()
    z = (z - y * z.dot(y)).normalized()
    return Matrix((y.cross(z), y, z)).transposed()


def arm_pose(q, side, swing=0.0, flex=8.0, abd=None, fix=True, inward=0.0, wrist=0.0, curl=None):
    """swing：大臂前后摆（度，向前为正，相对胸腔）；flex：屈肘（度）；abd：外展（度，默认 ARM["abd"]）。
    fix：待机、走路时叠加 ARM_FIX（挎包那侧的偏摆、外展、往前摆时向外绕）；跑步另有 RUN_ARM，不叠加。
    inward：小臂绕大臂轴往身体中线转（肩内旋，度），肘角不变；wrist：手腕往手心一侧弯（度）；
    curl：四指往手心弯（度，默认 FINGER_CURL["relax"]；没有 --fingers 时不建手指骨，忽略）。"""
    s = 1.0 if side == "L" else -1.0
    a_deg = ARM["abd"] if abd is None else abd
    sw = swing
    if fix:
        f_ = ARM_FIX[side]
        a_deg += f_["abd"] + f_["arc"] * max(0.0, swing)
        sw += f_["swing"]
    a = math.radians(a_deg)
    r_u = rot(AX_RIGHT, sw)
    u = r_u @ Vector((s * math.sin(a), 0.0, -math.cos(a)))                 # 大臂方向
    b_u = basis(u, r_u @ Vector((0.0, -1.0, 0.0)))
    r_f = rot(AX_RIGHT, sw + flex)
    a_f = a * math.cos(math.radians(flex))     # 屈肘越多小臂越朝正前：伸直时与大臂同线，屈 90° 时正对前方
    f = r_f @ Vector((s * math.sin(a_f), 0.0, -math.cos(a_f)))              # 小臂方向
    palm0 = r_f @ Vector((0.0, -1.0, 0.0))                                  # 未旋前时手心朝向（A 字姿势手心朝前）
    if inward:
        r_in = rot(u, s * inward)              # 左臂绕大臂轴正转、右臂反转都是往里
        f, palm0 = r_in @ f, r_in @ palm0
    b_f = basis(f, rot(f, s * ARM["pron_fore"]) @ palm0)
    pz = rot(f, s * (ARM["pron_fore"] + ARM["pron_hand"])) @ palm0         # 旋前后的手心朝向
    pz = (pz - f * pz.dot(f)).normalized()
    wr = math.radians(wrist)
    b_h = basis(f * math.cos(wr) + pz * math.sin(wr), pz * math.cos(wr) - f * math.sin(wr))
    w_u = (b_u @ rest("upper_arm." + side).inverted()).to_quaternion()
    w_f = (b_f @ rest("forearm." + side).inverted()).to_quaternion()
    w_h = (b_h @ rest("hand." + side).inverted()).to_quaternion()
    q["upper_arm." + side] = to_local("upper_arm." + side, w_u)
    q["forearm." + side] = to_local("forearm." + side, w_u.inverted() @ w_f)
    q["hand." + side] = to_local("hand." + side, w_f.inverted() @ w_h)
    # 手指骨的 Z 轴对准手心，绕自己的 X 轴正转就是四指往手心弯（骨骼局部旋转，跟着手走）
    if FINGER_CURL:
        q["fingers." + side] = Quaternion((1.0, 0.0, 0.0), math.radians(FINGER_CURL["relax"] if curl is None else curl))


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
        arm_pose(q, side, swing=0.8 * br, flex=6.0, abd=ARM["abd"] + 0.6 * br)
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
    return rot(AX_UP, -5.0 * c)


WALK_DZ = None


def walk_pose(u):
    global WALK_DZ
    if WALK_DZ is None:
        WALK_DZ = walk_dz_curve(walk_hips)
    q = {}
    c = math.cos(2 * math.pi * u)
    hq = walk_hips(u)
    dz = float(np.interp(u * WALK_FRAMES, np.arange(WALK_FRAMES + 1), np.append(WALK_DZ, WALK_DZ[0])))
    torso_pose(q, hq, spine=(3.0, 2.0 * c), chest=(0.0, 5.0 * c), head=(-2.0, -2.0 * c))
    _, feet = gait_legs_dz("walk", u, hq)
    short = 0.0
    for side, (a, p, on) in feet.items():
        short = max(short, leg_pose(q, side, hq, dz, a, p))
    # 摆臂与对侧腿同步：左脚在前（u=0）时右臂在前
    arm_pose(q, "L", swing=-WALK_SWING * c, flex=8.0 + 6.0 * max(0.0, -c))
    arm_pose(q, "R", swing=WALK_SWING * c, flex=8.0 + 6.0 * max(0.0, c))
    return q, dz, short


def run_pose(u):
    q = {}
    c = math.cos(2 * math.pi * u)
    hq = run_hips(u)
    dz = run_dz(u)
    # 梦幻西游式 Q 版利落跑：躯干前倾 11°，胸腔只扭 ±4.5°，头抬回来看前方
    torso_pose(q, hq, spine=(7.0, 0.0), chest=(4.0, 4.5 * c), head=(-8.0, 0.5 * c))
    _, feet = gait_legs_dz("run", u, hq)
    short = 0.0
    for side, (a, p, on) in feet.items():
        short = max(short, leg_pose(q, side, hq, dz, a, p))
    # 握拳贴身轻快跑：大臂在 back..fwd 之间按正弦前后摆（默认 -8°..+40°，即以 +16° 为中心 ±24°），参数见 RUN_ARM 上面的说明
    for side, k in (("L", -c), ("R", c)):
        r = RUN_ARM[side]
        mid, amp = (r["fwd"] + r["back"]) / 2, (r["fwd"] - r["back"]) / 2
        arm_pose(q, side, swing=mid + amp * k, flex=RUN_FLEX[0] + RUN_FLEX[1] * k, abd=r["abd"] - RUN_ABD_BACK * k,
                 fix=False, inward=RUN_INWARD[0] + RUN_INWARD[1] * k - RUN_INWARD[2] * k * k,
                 wrist=RUN_WRIST, curl=FINGER_CURL["fist"] if FINGER_CURL else None)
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
HAND_BONES = {side: ["hand." + side] + (["fingers." + side] if FINGER_CURL else []) for side in ("L", "R")}   # 手（+ 四指）
for side in ("L", "R"):
    hv = REST_PTS[np.isin(DOM, HAND_BONES[side])]
    mu = hv.mean(0)
    _, sv, vt = np.linalg.svd(hv - mu, full_matrices=False)
    if sv[2] < 0.42 * sv[0]:          # 最薄方向不到最长方向的 0.42：摊开的手（旧版大摊手 0.31，主角现在的拳头 0.55）
        # 摊开的手：最薄的方向 = 手心法线（静止姿势手心朝前，-Y）；横跨手掌、伸得更远的一侧是大拇指
        n = vt[2] if vt[2][1] < 0 else -vt[2]
        a = vt[1]
        proj = (hv - mu) @ a
        if abs(proj.min()) > abs(proj.max()):
            a = -a
        kind = "摊开"
    else:
        # 拳头没有"最薄的方向"。A 字站姿的模型拳心朝前（主角 v02 从四个方向看过：四指卷起来的一面朝前，
        # 大拇指在手臂上侧，手背朝后），所以拳心 = 垂直于手臂、朝前；大拇指 = 垂直于手臂、朝上
        d_ = np.array((arms[side]["tip"] - arms[side]["wrist"]).normalized())
        n = np.array((0.0, -1.0, 0.0)) - d_ * -d_[1]
        n /= np.linalg.norm(n)
        a = np.cross(d_, n)
        a = a if a[2] > 0 else -a
        kind = "拳头"
    HAND_INFO[side] = (Vector(n), Vector(a))
    print("RIG hand %s: %s（主成分 %.3f/%.3f/%.3f），静止姿势手心朝 %s，大拇指朝 %s" % (
        side, kind, sv[0], sv[1], sv[2], tuple(round(x, 2) for x in n), tuple(round(x, 2) for x in a)))
# 袖子只查小臂靠手腕的一半（袖口一段）：袖口扎进长袍从外面看得见；靠手肘那一半的宽袖子手臂一放下就贴着腰侧，
# 夹在手臂和身体中间，从外面看不到，查它会把手臂推得离身体很远
SLEEVE_IDX = {}
for side in ("L", "R"):
    el_, wr_ = arms[side]["elbow"], arms[side]["wrist"]
    seg = wr_ - el_
    t_ = (REST_PTS - np.array(el_)) @ np.array(seg) / seg.length_squared
    SLEEVE_IDX[side] = np.nonzero((DOM == "forearm." + side) & (t_ >= 0.5))[0]


def posed_points(q, dz):
    """摆好姿势后的顶点坐标和顶点法线。"""
    apply_pose(q, dz)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    ev = body.evaluated_get(dg)
    m = ev.to_mesh()
    a = np.empty(len(m.vertices) * 3)
    m.vertices.foreach_get("co", a)
    nr = np.empty(len(m.vertices) * 3)
    m.vertices.foreach_get("normal", nr)
    ev.to_mesh_clear()
    return a.reshape(-1, 3), nr.reshape(-1, 3)


# 躯干、长袍、挎包的三角面（顶点都归躯干/大腿骨骼的面），用来算手和袖子到身体表面的"有符号距离"：
# 负数 = 扎进身体里（穿模），正数 = 离表面的间隙。比只看最近顶点准（顶点间距约 1 厘米）。
BODY_TRIS = [tuple(pl.vertices) for pl in body.data.polygons if all(BODY_MASK[v] for v in pl.vertices)]
HAND_GAP = 0.003 * H        # 手不能碰到长袍、挎包（看得最清楚的穿模）
SLEEVE_GAP = -0.012 * H     # 宽袖子半径约 5 厘米，内侧贴着身体陷进 1 厘米以内从外面看不出来


def arm_gaps(q, dz):
    """每侧：手的最小有符号距离、袖口（小臂靠手腕的一半，见 SLEEVE_IDX）的最小有符号距离。
    正负号看最近那个面的顶点法线（按到最近点的距离加权平均）。只用面法线的话，最近点落在棱上或衣褶里时，
    身体外面的点会被误判成扎进去好几厘米（实测袖子 +0.7 厘米被算成 -5 厘米）。"""
    P, N = posed_points(q, dz)
    bvh = BVHTree.FromPolygons([Vector(v) for v in P], BODY_TRIS)
    res = {}
    for side in ("L", "R"):
        out = []
        for idx_ in (np.nonzero(np.isin(DOM, HAND_BONES[side]))[0], SLEEVE_IDX[side]):
            best = 1e9
            for k in idx_:
                p = Vector(P[k])
                loc, _, ti, _ = bvh.find_nearest(p)
                if loc is None:
                    continue
                vs = BODY_TRIS[ti]
                w = np.array([1.0 / max((Vector(P[v]) - loc).length, 1e-6) for v in vs])
                n = Vector((N[list(vs)] * w[:, None]).sum(0)).normalized()
                best = min(best, (p - loc).dot(n))
            out.append(best)
        res[side] = tuple(out)
    return res, P


def arm_ok(res, side):
    hand, sleeve = res[side]
    return hand >= HAND_GAP and sleeve >= SLEEVE_GAP


def check_pose(label, q, dz):
    res, P = arm_gaps(q, dz)
    out = []
    for side in ("L", "R"):
        hand, sleeve = res[side]
        D = pb["hand." + side].matrix.to_3x3().normalized() @ rest("hand." + side).inverted()
        n, a = D @ HAND_INFO[side][0], D @ HAND_INFO[side][1]
        medial = Vector((-1, 0, 0)) if side == "L" else Vector((1, 0, 0))
        fdir = (pb["forearm." + side].tail - pb["forearm." + side].head).normalized()
        udir = (pb["upper_arm." + side].tail - pb["upper_arm." + side].head).normalized()
        # 小臂在胸腔坐标里的水平朝向：从正前方往身体中线偏多少度（正 = 往里收）
        C = pb["chest"].matrix.to_3x3().normalized() @ rest("chest").inverted()
        fc = C.inverted() @ fdir
        s_ = 1.0 if side == "L" else -1.0
        inward = ("，小臂往里收 %+.0f°" % math.degrees(math.atan2(-s_ * fc.x, -fc.y))) if label.startswith("run") else ""
        out.append("%s: 手心朝内偏差 %.0f°，拇指朝前 %.2f，屈肘 %.0f°%s（胸腔坐标小臂朝向 %.2f,%.2f,%.2f），手/袖离身体 %.3f/%.3f" % (
            side, math.degrees(n.angle(medial)), -a.y, math.degrees(udir.angle(fdir)), inward,
            fc.x, -fc.y, fc.z, hand, sleeve))
    print("RIG check %-7s " % label + " | ".join(out))


# 先按间隙定手臂姿势（待机、走路、跑步各取若干相位，手离躯干、长袍、挎包至少 HAND_GAP，袖子陷进去不超过 SLEEVE_GAP）：
# 1) 左右相同的最小外展 abd，以没有挎包的一侧为准；
# 2) 另一侧若被挎包挡住，按"从正面看改动最小"的顺序试：整条手臂前后偏几度、往前摆时向外绕，再不行才多外展；
# 3) 跑步：左右相同的最小外展；挎包那侧的手往后摆时若扫进挎包，收小这一侧往后摆的角度。
# 相位按"最容易穿模"排在前面，搜索时一旦不行就提前停：待机、往前摆的几个相位、再其他
WALK_U = [0.125, 0.875, 0.0, 0.25, 0.75, 0.375, 0.625, 0.5]
RUN_U = [0.5, 0.0, 0.4375, 0.5625, 0.9375, 0.0625] + [i / 16 for i in range(16) if i not in (0, 1, 7, 8, 9, 15)]
IDLE_WALK = [lambda: idle_pose(0.0)] + [(lambda u=u: walk_pose(u)) for u in WALK_U]
RUN_PH = [(lambda u=u: run_pose(u)) for u in RUN_U]


def side_ok(side, probes, hand_only=False):
    """hand_only：跑步时手肘弯到 70°～75°，厚袖子在肘窝处必然挤在一起、贴着身体，只检查手（含手指）。"""
    for fn in probes:
        res = arm_gaps(*fn()[:2])[0]
        if (res[side][0] < HAND_GAP) if hand_only else not arm_ok(res, side):
            return False
    return True


def min_abd(side, probes, set_abd, hand_only=False, lo=4, hi=30):
    """从 lo 度起逐度加外展，返回这一侧第一个不穿模的角度（都不行就返回 hi）。"""
    for a in range(lo, hi + 1):
        set_abd(float(a))
        if side_ok(side, probes, hand_only):
            return float(a)
    return float(hi)


def set_run_abd(a):
    for side in ("L", "R"):
        RUN_ARM[side]["abd"] = a


if opts.get("--arm"):
    # 手动指定（调试用）：--arm 外展,挎包侧:偏摆:外展:外绕,跑步外展:挎包侧跑步往后摆到   例：--arm 14,R:-10:2:0.4,14:-8
    a_, fix_, run_ = opts["--arm"].split(",")
    ARM["abd"] = float(a_)
    other, sw_, ad_, arc_ = (fix_.split(":") + ["0", "0", "0"])[:4]
    ARM_FIX[other] = {"swing": float(sw_), "abd": float(ad_), "arc": float(arc_)}
    ra_, rb_ = run_.split(":")
    set_run_abd(float(ra_))
    RUN_ARM[other]["back"] = float(rb_)
    need = run_need = "手动"
else:
    # 待机、走路：两侧各自需要的最小外展，取小的一侧（没挂挎包）为准
    need = {side: min_abd(side, IDLE_WALK, lambda a: ARM.__setitem__("abd", a)) for side in ("L", "R")}
    base_side = min(need, key=need.get)
    other = "R" if base_side == "L" else "L"
    # 挎包那侧：按代价从小到大试，第一个不穿模的就用。代价按"从正面（游戏镜头）看有多显眼"定：
    #   整条手臂前后偏 1°：1（正面几乎看不出来）；往前摆时向外绕：按摆到最前时多出的外展角度的一半、每度 1.5；
    #   这一侧一直多外展 1°（左右不对称，最显眼）：8；两侧一起多外展 1°（对称，但手臂离身体远一点）：5。
    # 同代价先试往前摆
    cands = sorted((5.0 * db + abs(sw) + 0.75 * arc * WALK_SWING + 8.0 * ad, -sw, db, sw, ad, arc)
                   for db in range(0, 4) for sw in range(-14, 7, 2) for ad in range(0, 5)
                   for arc in (0.0, 0.2, 0.4, 0.7, 1.0))
    for _, _, db, sw, ad, arc in cands:
        ARM["abd"] = need[base_side] + db
        ARM_FIX[other] = {"swing": float(sw), "abd": float(ad), "arc": arc}
        if side_ok(other, IDLE_WALK) and (db == 0 or side_ok(base_side, IDLE_WALK)):
            break
    # 跑步：外展左右相同，以没挂挎包那侧为准（只查手）；挎包那侧往后摆时手若扫进挎包，
    # 先收小这一侧往后摆到的角度（每度代价 1），不够再加外展（每度代价 3）
    run_need = {base_side: min_abd(base_side, RUN_PH, set_run_abd, hand_only=True, hi=24)}
    set_run_abd(run_need[base_side])
    back0 = RUN_ARM[other]["back"]
    run_cands = sorted(((back - back0) + 3.0 * extra, back, extra)
                       for back in range(int(back0), 21, 2) for extra in range(0, 5))
    for _, back, extra in run_cands:
        RUN_ARM[other]["back"] = float(back)
        RUN_ARM[other]["abd"] = run_need[base_side] + extra
        if side_ok(other, RUN_PH, hand_only=True):
            break
print("RIG arm idle/walk: 两侧外展 %.0f°（离竖直），%s 侧偏摆 %+.0f° 外展 %+.0f° 往前摆时外绕 %.1f°/°（各侧单独需要的外展：%s）" % (
    ARM["abd"], other, ARM_FIX[other]["swing"], ARM_FIX[other]["abd"], ARM_FIX[other]["arc"], need))
print("RIG arm run: 摆到中间时外展 左 %.0f° 右 %.0f°（往后摆到头 +%.0f°、往前 -%.0f°），大臂摆动 左 %+.0f°..%+.0f° 右 %+.0f°..%+.0f°（相对胸腔），"
      "屈肘 %.0f°～%.0f°，小臂往里收 %.0f%+.0fk-%.0fk²（各侧单独需要的外展：%s）" % (
          RUN_ARM["L"]["abd"], RUN_ARM["R"]["abd"], RUN_ABD_BACK, RUN_ABD_BACK, RUN_ARM["L"]["back"], RUN_ARM["L"]["fwd"],
          RUN_ARM["R"]["back"], RUN_ARM["R"]["fwd"], RUN_FLEX[0] + RUN_FLEX[1], RUN_FLEX[0] - RUN_FLEX[1],
          RUN_INWARD[0], RUN_INWARD[1], RUN_INWARD[2], run_need))
apply_pose({}, 0.0)

make_action("Idle", IDLE_FRAMES, idle_pose)
make_action("Walk", WALK_FRAMES, walk_pose)
make_action("Run", RUN_FRAMES, run_pose)

for tr in rig.animation_data.nla_tracks:          # 检查时关掉动画，姿势只来自 apply_pose
    tr.mute = True
check_pose("rest", {}, 0.0)
for label, kind, u in (("idle", "Idle", 0.0), ("walk0", "Walk", 0.0), ("walk25", "Walk", 0.25),
                       ("walk50", "Walk", 0.5), ("walk75", "Walk", 0.75), ("run0", "Run", 0.0),
                       ("run25", "Run", 0.25), ("run50", "Run", 0.5), ("run75", "Run", 0.75)):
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
    def aim(az, el, tz=0.5 * H, scale=1.2 * H):
        """az：0 = 正前方，+90 = 角色左侧；el：俯视角（度）。镜头离注视点 (0, 0, tz) 4 个单位。"""
        a_, e_ = math.radians(az), math.radians(el)
        return (4 * math.cos(e_) * math.sin(a_), -4 * math.cos(e_) * math.cos(a_), tz + 4 * math.sin(e_)), (90 - el, 0, az), scale

    # top_q / top_q_r：斜前方 45°、俯视 40° 的上半身近景，接近游戏里的跟随镜头（俯视约 38°），看手型
    views = {"front": aim(0, 0), "side": aim(90, 0), "back": aim(180, 0), "side_r": aim(-90, 0),
             "q_r": aim(-45, 12), "q": aim(45, 12),
             "top_q": aim(45, 40, 0.45 * H, 0.7 * H), "top_q_r": aim(-45, 40, 0.45 * H, 0.7 * H)}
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
        for vname, (loc, ang, scale) in views.items():
            if label == "rest" and vname in ("q", "top_q"):
                continue
            cam.location = loc
            cam.rotation_euler = tuple(math.radians(r) for r in ang)
            cam.data.ortho_scale = scale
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
