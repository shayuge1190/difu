> **历史记录（2026-12-02）**：本文件写于第一章新原稿 `difu_story_draft_4.txt` 之前。剧情相关内容已被取代；美术提示词与资产规划需要按新原稿重新核对，核对结果见 `art/chapter_01/reports/DRAFT4_REVIEW.md`。标为"不得沿用"的内容不能直接用于制作。

# 第一章 AI 美术生产与 Godot 导入方案 v0.4

依据：`docs/第一章_AI美术风格与资产制作说明.md` 与 `art/chapter_01/reference/chapter1_style_board_v1.png`。
范围：只覆盖第一章。当前处于阶段 A（三项风格验证），验收前不批量生产。

## 1. 已确认决定（2026-12-02）

| 项目 | 决定 |
|---|---|
| 2D 图片生成 | 方案 A：用户在外部用 ChatGPT ImageGen 生成，上传到工作区。仓库内不配置任何图像 / 3D API Key。 |
| 我的职责 | 读取图片、质量检查、命名、登记、整理目录、导入 Godot 测试。不生成、不伪造图片或模型。 |
| 3D 主角 | 先出概念图 → 用户验收 → 用户使用图生 3D 网页工具生成 GLB、自动绑定骨骼与动画 → 上传 → 我导入 Godot。暂不做大规模 3D 生产。 |
| 引擎 | Godot 4.7.2，`project.godot` 位于仓库根目录。 |
| 目标平台 | Windows PC 3D 原型。 |
| 渲染器 | Forward+，**暂定**。核心场景不得依赖 Forward+ 独有效果（见第 4 节）。确定移动端或网页发行后再评估 Mobile / Compatibility。 |
| Git 工作流 | `main` 只有基础文档提交；工作在 `feat/ch01-art-foundation`；三项验证资产验收后再开 PR。 |
| Git LFS | 暂不启用。单个文件 > 50 MiB 单独评估；任何文件不得超过 95 MiB（GitHub 普通 Git 硬上限 100 MiB）。 |

## 2. 生产流程

### 2.1 2D（剧情 CG、概念图、后续立绘）

1. 我在 `prompts/` 写好可整段复制的 ChatGPT 提示词（ChatGPT 没有单独的反向提示词栏，所以"Avoid: …"写在同一段里）。
2. 用户在 ChatGPT 生成，上传原图（PNG，不要截图、不要二次压缩）。
3. 我按命名规则改名后放入对应 `candidate/`，运行 `python3 tools/check_art_assets.py`：检查命名、体积、分辨率、比例、透明通道。
4. 我逐张目检：文字 / 乱码 / 水印、手脚结构、多余角色、与设定冲突、剧透风险。结果写进对应 `prompts/*.md` 的生成记录。
5. 我在 Godot 中导入测试（CG 全屏显示、概念图仅作参考不导入）。
6. 用户验收 → 我复制到 `approved/`，去掉 `_candNN` 后缀，状态改为"已验收"。未验收的图永远不进 `approved/`。

### 2.2 Q 版 3D 主角

1. 概念图：方向 A / B / C 各 2 张 → 用户选定 1 个方向。
2. 我写多视角提示词（正面 / 侧面 / 背面 / 3/4，A 字站姿）→ 用户在 ChatGPT 生成并上传。
3. 用户用图生 3D 网页工具生成 GLB，在工具内完成重拓扑、自动绑定、待机 / 走路动画，导出 GLB 上传。
4. 我检查 GLB（体积、面数、骨骼、动画名称、尺寸），导入 Godot，放进阎罗殿灰盒截图交用户验收。

对 GLB 的要求：单位米，身高约 1.0 m，原点在脚底中心，Y 轴向上，面朝 -Z；三角面约 10k–30k；贴图 ≤ 2048²；动画至少 `idle`、`walk`。

### 2.3 阎罗殿场景

1. AI 概念图确定布局、配色、灯光气氛。
2. 灰盒：我在 Godot 中用基础几何体（盒体、圆柱、CSG）按概念图搭建地面、台阶、高台、柱子、墙体、碰撞体，不需要人工建模。
3. 后续阶段：案桌、王座、卷宗架、灯笼、屏风等单件道具由图生 3D 生成，替换灰盒占位体。

验证阶段交付：概念图（已验收的 1 张）+ 放入主角（或 1.0 m 占位胶囊体）的灰盒截图 1 张。

## 3. 目录结构（Godot 项目根 = 仓库根）

```text
project.godot
.gitignore / .gitattributes
docs/第一章_AI美术风格与资产制作说明.md
tools/check_art_assets.py         # 资产检查脚本（.gdignore）
scenes/chapter_01/                # 第一章场景（灰盒、CG 测试场景）
scripts/                          # GDScript
art/chapter_01/
  PIPELINE.md
  reference/chapter1_style_board_v1.png      # 待用户上传（.gdignore）
  prompts/                                   # 提示词与生成记录（.gdignore）
  reports/ART_PRODUCTION_STATUS.md           # （.gdignore）
  characters/protagonist/candidate/          # （.gdignore）
  characters/protagonist/approved/
  environments/yanluo_hall/candidate/        # （.gdignore）
  environments/yanluo_hall/approved/
  cg/first_loop/candidate/                   # （.gdignore）
  cg/first_loop/approved/
  cg/second_loop_locked/                     # 第二周目资产登记与提示词草稿，暂不生成图片（.gdignore）
docs/second_loop_locked/                     # 第二周目剧情文档（锁定）
```

- 带 `.gdignore` 的目录不会被 Godot 导入。只有 `approved/` 中的文件会被游戏引用。
- 候选图在导入测试时临时复制到 `scenes/chapter_01/_import_test/`（不提交），测试后删除。
- 其他角色与场景目录（ghost_companion、supervisor、protagonist_home、naihe_bridge、baishi_hall 等）进入对应阶段时再建。

## 4. 渲染器约束（Forward+ 暂定）

核心场景只使用三个渲染器都支持的功能：

- 允许：DirectionalLight3D、OmniLight3D、SpotLight3D、StandardMaterial3D、普通深度雾（Environment Fog）、Glow、天空 / 环境光、烘焙光照贴图（LightmapGI）。
- 只能作为可关闭的增强效果：体积雾（Volumetric Fog）、SDFGI、VoxelGI、SSAO、SSIL、SSR。场景关闭这些效果后必须仍然可读、气氛基本成立。
- 每个场景的增强效果集中在单独的 `Environment` 资源里，方便按渲染器切换。

## 5. 资产规格与 Godot 导入设置

| 类型 | 规格 | Godot 4.7 导入设置 |
|---|---|---|
| 剧情 CG | 16:9 PNG，宽度 ≥ 1920，单张建议 < 10 MiB | Texture2D，Compress: Lossless，Mipmaps 关 |
| 2D 立绘（后续） | 以 `docs/production/PORTRAIT_ART_SPEC.md` 第 2 节为准（2026-12-02 起全游戏统一 1200×1800 透明 PNG） | Lossless，开启 Fix Alpha Border，检查边缘白边 |
| 概念图 | PNG | 不导入（留在 candidate/ 或 reference/） |
| 3D 角色 | GLB，见 2.2 节要求，建议 < 30 MiB | 场景导入；材质提取为 `.tres`；动画保存在 AnimationPlayer |
| 3D 道具（后续） | GLB，单件，原点在底部中心 | 简单碰撞体（盒体或 Simple Convex） |

## 6. 命名规则

- 目录：英文小写 + 下划线，不出现空格。
- 资产文件：`CH01_<类型>_<名称>_vNN[_candNN].<ext>`，资产编号部分用大写（与说明文档一致），版本与候选后缀用小写。
- 同一资产只保留一种文件名，不建立中英文两份。

| 资产 | 候选文件名示例 | 验收后文件名 |
|---|---|---|
| 主角概念 | `CH01_CHAR_PROTAGONIST_CONCEPT_A_v01_cand01.png` | `CH01_CHAR_PROTAGONIST_CONCEPT_A_v01.png` |
| 阎罗殿概念 | `CH01_ENV_YANLUO_HALL_CONCEPT_v01_cand01.png` | `CH01_ENV_YANLUO_HALL_CONCEPT_v01.png` |
| 阎罗殿灰盒截图 | — | `CH01_ENV_YANLUO_HALL_GREYBOX_SHOT_v01.png` |
| 剧情 CG | `CH01_CG_002_FIRST_LOOP_DOG_LUXURY_HOME_v01_cand01.png` | `CH01_CG_002_FIRST_LOOP_DOG_LUXURY_HOME_v01.png` |
| 第二周目 CG | `NG2_CH01_CG_004_SECOND_LOOP_ONLY_DID_NOT_SAVE_v01_cand01.png` | `NG2_CH01_CG_004_SECOND_LOOP_ONLY_DID_NOT_SAVE_v01.png` |

## 7. 剧透控制（用户正式设定 2026-12-02 第三版，取代前两版）

### 7.1 第一周目（正常展示）

- 青牛成为牛之后这一世的完整经历：现代农村的农家三口（农夫、农妇、女儿）善待青牛、日常劳作、为救农夫挡刀、青牛死亡、一家三口为它烧纸钱。
- 对应 CG：**CH01_CG_005～007 属于第一周目**，文件名带 `FIRST_LOOP`，提示词在 `prompts/`。
- 青牛借钱给狗、与狗交流、后来消失等表面事件，保留悬念。青牛最终投胎为富态男人的儿子，主角在富态男人第二世死亡、回到阎罗殿后才得知。
- **穷苦男人主动请求去十八层地狱赎罪属于第一周目**：他只说"生前做错过一件事"，被追问时说「这件事，我不想再提了。」只表现愧疚和赎罪意愿，不透露原因。使用立绘 + 对话，不做 CG。
- 幽灵伙伴的神秘台词保留，第一周目不解释含义：「有些事情啊，第一次看不明白也没关系。」「等你真的经历过一次，就知道哪里不对劲了。」
- 主角没有失忆。
- 剧情与对白：`docs/ch01_story_first_loop.md`；角色档案：`docs/ch01_character_profiles.md`。

### 7.2 世界观：天庭投胎指标（第一周目正式设定）

- 天庭因人间生育率下降、香火减少，对地府下达投胎指标。
- 地府必须尽可能安排亡灵轮回。
- 人道名额有限，畜生道也成为轮回分流渠道。
- 上司用人口 KPI 拒绝穷苦男人进入十八层地狱。
- 这段台词既是讽刺，也解释了为什么两个男人都必须投胎。富态老板插嘴「这么说，我投胎当狗也算是为人间做贡献？」，上司回「你？你能少祸害几个人间百姓，就算贡献了。」
- 美术影响：上司立绘需要"叹气抱怨上级指标""毒舌"表情；富态老板需要"插嘴时的自以为是"表情。第一章不为此新增 CG。
- 天庭的奇葩新规定可以作为贯穿全游戏的幽默支线，在后续章节偶尔出现。第一章之外暂不设计、不制作资产。

### 7.3 第二周目（锁定）

- **青牛成为牛之前的人生属于第二周目**：同一个同村人过去经常嘲笑他；这个同村人醉酒意外落水；他看见了却因怨恨袖手旁观，没有呼救或找人帮忙（没有推人、没有直接伤害）；同村人溺亡，他一直愧疚；他后来死于富态老板的豆腐渣工程事故。
- 嘲讽者与溺亡者是同一人，第二周目 CG 必须使用同一个同村人形象。
- 第二周目轮回点事件「返回阎罗殿看看」：消耗 1 点（第一周目通关奖励 3 点，剩余 2 点跨章节保留）；青牛保持青牛魂形态；穷苦男人的人形只出现在百世殿回忆中；不改变青牛最终投胎为富态男人儿子的结果。
- 剧情文档：`docs/second_loop_locked/NG2_CH01_OX_RETURN_TO_HALL_EVENT.md`。
- 资产登记与提示词草稿：`cg/second_loop_locked/NG2_CH01_ASSET_REGISTER.md`。文件名用 `NG2_CH01_` 前缀并带 `SECOND_LOOP_ONLY`。暂不生成图片。

### 7.4 隔离规则

- `prompts/` 目录只放第一周目提示词。第一周目提示词、立绘、对话和 UI 文本不得引用 7.3 节内容，反向提示词也不写这些内容（只用"回忆画面、叠影、象征性意象"等通用词）。
- 第一周目资产额外检查：
  - 穷苦男人的第一周目立绘不穿工地服装、不戴安全帽、身上没有灰尘或伤痕。
  - CH01_CG_001 中穷苦男人与富态老板之间不表现相识或仇视。
  - 青牛与穷苦男人相关的第一周目画面不出现池塘或河边落水、酒瓶、工地等意象。
  - 赎罪请求对白只说"生前做错过一件事"，不加入具体线索。
- 每份提示词写完后对照本节检查一遍，结果记录在 `reports/ART_PRODUCTION_STATUS.md`。
