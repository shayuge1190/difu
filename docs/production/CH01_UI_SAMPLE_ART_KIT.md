# 第一章 UI 样板美术制作包：主角 + 判官

用途：作者在外部一次做完主角和判官的设定图、立绘、3D 模型，然后一次性发给我。我负责检查、命名、放目录、登记、导入 Godot、测试和推送。

剧情依据：`docs/story/source/difu_story_draft_4.txt`。规范：`PORTRAIT_ART_SPEC.md`（立绘）、`CHARACTER_MODEL_SPEC.md`（3D 模型）。

> 以下外形细节（发型、配色、服装款式）是我提的**方向**，不是原稿设定，以你验收的图片为准。原稿明确的只有标注"原稿"的几条。

## 0. 流程总览

| 步骤 | 工具 | 产出 | 谁决定 |
|---|---|---|---|
| 1 | ChatGPT | 主角设定图：方向 A、B 各出 2 张 | 你从中选 1 张 |
| 2 | ChatGPT | 用选中的设定图出侧面、背面各 1 张（给建模工具用） | — |
| 3 | 图生 3D 网页工具 | 主角 GLB（含骨骼、待机、走路） | — |
| 4 | ChatGPT | 主角立绘：普通、惊讶 | 你验收 |
| 5～8 | 同上 | 判官重复 1～4（立绘为普通、生气） | 你验收 |
| 9 | — | 把选中的设定图、侧面/背面图、GLB、立绘一起发给我，文件名随意 | — |

主角和判官可以分开做：先只做主角 1～4 发给我也行。

**进度（2026-12-12）**

| 项目 | 状态 | 文件 |
|---|---|---|
| 主角设定图 | 已定稿（2026-12-11 换成小拳头版 v02） | `art/chapter_01/characters/protagonist/approved/CHAR_PLAYER_DESIGN_FRONT_v02.jpg`；侧面、背面在同级 `candidate/`（仍是旧版大摊手，只作建模参考） |
| 主角 3D 模型 | v01 已接入游戏；2026-12-11 源模型换成作者的「微握拳 + 智能重拓扑」版，重新绑骨，待作者本地验收 | `art/models/player/approved/CHAR_PLAYER_MODEL_v01.glb`（Tripo 原始导出在 `source/`） |
| 主角居所概念图 | 已定稿（2026-12-12） | `art/chapter_01/environments/home/approved/CH01_ENV_HOME_CONCEPT_v01.jpg` |
| 主角居所场景 | 2026-12-12 按定稿概念图搭好建筑壳体（木地板、泥墙木梁、格棂窗和窗外雾景、前矮墙门缺口、地毯） | `scripts/world/location_builder.gd`；规范见 `docs/production/HOME_SCENE_SPEC.md` |
| 主角居所家具 GLB（10 件，含作者新增的右前角矮茶几组） | 2026-12-12 已装配，待作者本地看实机。4 件修了 UV（原文件在 `source/`） | `art/models/props/home/approved/`，登记 `data/props.json`；装配记录见规范第 7 节 |
| 判官、阎罗王设定图和 3D 模型 | 作者 2026-12-12 推送（Tripo 绑骨，判官待机 / 走路，阎罗王另有坐姿）。阎罗王在殿里默认坐在宝座上；实机精修时作者重做了他的坐姿（垂腿平脚、双拳搭扶手），锁住了判官待机的下半身防滑步 | `art/chapter_01/characters/judge/`、`yanluo/`；`art/models/judge/approved/`、`art/models/yanluo/approved/`，登记 `data/models.json` |
| 阎罗殿概念图 | 已定稿（2026-12-12） | `art/chapter_01/environments/yanluo_hall/approved/CH01_ENV_YANLUO_HALL_CONCEPT_v01.jpg` |
| 阎罗殿场景 | 2026-12-12 按定稿概念图做减法搭好建筑壳体（青石板地、石砖墙、贴墙红柱横梁、红毯、前矮墙门缺口、高台石阶护栏、「阎罗殿」牌匾） | `scripts/world/location_builder.gd`；规范见 `docs/production/YANLUO_HALL_SPEC.md` |
| 阎罗殿陈设 GLB（6 件：宝座、屏风、判官案桌、宫灯 ×6、香炉 ×2、青石小鬼雕像 ×12）和御用脚踏 | 2026-12-12 装配；作者当天实机精修并验收（提交 `4479f54`、`7696334`），阎罗殿定稿 | `art/models/props/yanluo_hall/approved/`，登记 `data/props.json`；装配记录见规范第 7 节 |
| 主角立绘（普通、惊讶） | 待做 | — |
| 判官立绘 | 待做 | — |

ChatGPT 使用要点：
- 每个方向开一个新对话，避免互相影响。
- 第 2、4 步必须**附上选中的设定图**作为参考图。
- 出图不满意直接在同一对话里说"保持其他不变，只改 X"。

## 1. 主角

原稿：外表约十一二岁的男孩（小溪称他"鬼差哥哥"），地府实习鬼差，自称"实习引渡人"；戴帽子（第一章"把帽子戴反了"）；有身份令牌（第一章"摸半天摸不到身份令牌"）。真实年龄久远、身世不揭晓。

设计要求：
- 普通实习生，不像黑白无常、牛头马面（第二章小丽的吐槽："鬼差不应该是黑白无常、牛头马面那种配置吗？"——"我就是个实习生罢了。"）。
- 帽子前后要能看出区别，这样"戴反了"成立。
- 不加任何暗示身世的元素（伤疤、发光眼、锁链、神秘符号等）。
- 为了自动绑骨：A 字站姿、手臂离开身体、手里不拿东西、袖子和下摆不要长而飘。

### 1.1 设定图 · 方向 A：传统小吏

```
Create one image, portrait orientation 2:3.

Character design for a 3D game model. One original stylized chibi 3D game character, about 2.5 heads tall, large head and compact body, rounded readable silhouette, appealing but not childish, polished game-ready look.

The character: a human-looking boy who appears about 11 to 12 years old, an apprentice clerk ("intern") of the Chinese underworld. Slightly sleepy, earnest, a little clumsy everyday-kid expression. Short black hair. A dark indigo knee-length clerk jacket with deep red trim and a simple sash, matching trousers, simple cloth shoes. A small soft black official cap with two short flaps at the back, so the front and back of the cap look clearly different. A wooden identity token hanging from a red cord at the waist.

Pose: neutral A-pose, standing straight, arms held slightly away from the body, hands open and empty, both feet fully visible. Front view, full body, one character only. Plain light grey background, soft even studio lighting, no cast shadows. Sleeves and hems short and close to the body.

Avoid: any text, letters, logo, watermark, UI; more than one character; multiple views or character sheet; props in the hands; long flowing sleeves, capes or ribbons; horror, skulls, chains, scars, glowing eyes, mysterious symbols; tall hats or all-black / all-white long robes; photorealism; adult proportions.
```

### 1.2 设定图 · 方向 B：打工实习生

偏地府职场喜剧：令牌像员工工牌一样挂在胸前。

```
Create one image, portrait orientation 2:3.

Character design for a 3D game model. One original stylized chibi 3D game character, about 2.5 heads tall, large head and compact body, rounded readable silhouette, appealing but not childish, polished game-ready look.

The character: a human-looking boy who appears about 11 to 12 years old, an apprentice clerk of the Chinese underworld with an overworked office-intern vibe. Slightly sleepy, earnest, a little clumsy expression. Short, slightly messy dark brown hair. A grey-teal Chinese stand-collar tunic jacket with dark red piping, dark trousers, simple cloth shoes. A soft round cap with a short front brim, so wearing it backwards would be obvious. A wooden identity token hanging on a red lanyard around the neck, like an employee badge.

Pose: neutral A-pose, standing straight, arms held slightly away from the body, hands open and empty, both feet fully visible. Front view, full body, one character only. Plain light grey background, soft even studio lighting, no cast shadows. Sleeves and hems short and close to the body.

Avoid: any text, letters, logo, watermark, UI; more than one character; multiple views or character sheet; props in the hands; long flowing sleeves, capes or ribbons; horror, skulls, chains, scars, glowing eyes, mysterious symbols; tall hats or all-black / all-white long robes; photorealism; adult proportions.
```

### 1.3 侧面、背面（附上选中的设定图）

各开一次，把 `[VIEW]` 换成 `left side view`（侧面）或 `back view`（背面）：

```
Use the attached image as the exact character reference. Create the SAME character in the SAME A-pose, with the same proportions, colors and details, shown from the [VIEW]. One view only, full body, orthographic look without perspective distortion, same framing and scale as the reference, plain light grey background, soft even lighting, no shadows, portrait orientation 2:3.

Avoid: changing any design detail, adding props, text, multiple views in one image.
```

### 1.4 立绘（附上选中的设定图）

规范要点：精致化卡通半身像，头身可以比 3D 舒展，但保持柔和可爱，不做写实成人动漫风；透明背景；2:3。

普通：

```
Use the attached image as the exact character reference: same face, hair, cap, clothing, colors, identity token and age. Create a dialogue portrait for a game UI: a refined, soft, cute cartoon illustration. Proportions may be slightly more natural than the chibi model, but keep the same character and keep it soft and cartoonish, not a realistic adult anime style. Half body from the top of the cap to the upper thighs, body turned slightly toward the left side of the image, the body continues to the bottom edge of the image. Neutral, slightly sleepy expression. Transparent background. Portrait orientation 2:3.

Avoid: any background, text, logo, watermark, frame, speech bubble, props in the hands, other characters.
```

惊讶（附上已经验收的"普通"立绘）：

```
Use the attached portrait as the exact reference. Keep everything identical: canvas size, position, scale, clothing, cap, hair, colors and pose. Change only the facial expression to surprised (eyes wide, mouth slightly open); a small hand gesture is allowed. Transparent background. Portrait orientation 2:3.
```

## 2. 判官

原稿：瘦高、像书生（第五章："旁边那个瘦高个像书生的，肯定是判官"）；有胡子（第五章"判官捋了捋胡子"）；翻阅、敲着生死簿（第一章、第七章）；严肃刻薄、爱扣工资、收纸钱，偶尔有人情味。

### 2.1 设定图

```
Create one image, portrait orientation 2:3.

Character design for a 3D game model. One original stylized chibi 3D game character, about 3 heads tall (slightly taller proportions than a child character), rounded readable silhouette, polished game-ready look, appealing and not scary.

The character: an adult man, the judge of the Chinese underworld court and a strict, sharp-tongued boss. Tall and thin, looks like a scholar. A neat, thin black beard he likes to stroke. Narrow eyes with a stern, slightly sarcastic expression. A dark crimson scholar-official robe with black trim and a belt, a compact black official hat.

Pose: neutral A-pose, standing straight, arms held slightly away from the body, hands open and empty, both feet visible. Front view, full body, one character only. Plain light grey background, soft even studio lighting, no cast shadows. Sleeves not too long or flowing.

Avoid: any text, letters, logo, watermark, UI; more than one character; multiple views; props in the hands; horror, demon face, monster features, skulls; photorealism.
```

侧面、背面：同 1.3。

### 2.2 立绘

普通（附上选中的判官设定图）：在 1.4 的"普通"提示词基础上，把第一句的人物描述换成 `same face, beard, hat, robe and colors`，表情改为 `stern, unimpressed expression, holding an old thick ledger (the Book of Life and Death) in one hand`。生死簿是原稿中判官的标志道具，可以出现在立绘里；3D 模型先不带道具。

生气（附上已验收的判官"普通"立绘）：用 1.4 的"惊讶"提示词，把表情改为 `angry, scolding (eyebrows down, mouth open as if shouting about a pay cut)`。

## 3. 图生 3D 网页工具

工具二选一，都能在同一个网站里完成生成、绑骨、加动画、导出带动画的 GLB：
- Meshy：官方有 Godot 流程教程，可导出带动画的单个 GLB（[Meshy 的 Godot 教程](https://www.meshy.ai/tutorials/create-3d-game-in-godot)）。
- Tripo：多视角生成至少需要正面和侧面两张图（[Tripo 多视角说明](https://www.tripo3d.ai/product-doc/model-generation/multi-view-to-3d)）。

步骤：
1. 上传正面（选中的设定图）、侧面、背面，生成模型。
2. 检查：脸、帽子、令牌是否保留；手指和手臂没有和身体粘在一起。
3. 优化：三角面 1 万～3 万；贴图 2048 或 1024。
4. 自动绑骨：选人形角色。Q 版大头比例如果绑骨失败，换另一个工具再试。
5. 动画：选一个待机（idle）和一个走路（walk）。**走路选"原地"（in place），不要带向前位移。**
6. 导出：GLB 格式、包含动画、一个文件，30 MB 以内。

尺寸、朝向、原点不用管：游戏会自动缩放到设定身高、脚底着地、转到正确朝向。动画名字也不用改，名字里带 idle / walk 等常见词就能识别。

**不在网站里绑骨也可以**（主角采用这种方式）：第 3、4、5 步跳过，只导出带贴图、没绑骨的 GLB，上传到 `art/inbox/`，由我用 `tools/rig_character.py` 在 Blender 里减面、绑骨、加待机和走路动画。导出前确认事项见 `CHARACTER_MODEL_SPEC.md` 第 5 节（重点：预览是彩色的；不要开部件拆分）。

## 4. 发给我之后我做什么

1. 运行 `tools/check_art_assets.py`：报告三角面、动画、骨骼、贴图尺寸，立绘的比例和透明通道。
2. 改名、放入 `approved/`，登记到 `data/models.json` 与 `data/portraits.json`。
3. 跑全部自动测试，并在沙箱中实际渲染第一章报到对白检查效果。
4. 推送，并告诉你本地验收看哪里。
5. 主角模型进游戏后，再按你之前的决定处理对话构图（已知问题④）。
