# 项目现状报告（七章整合开工前检查）

日期：2026-12-02 · 工作分支：`feat/seven-chapter-integration`（基于 `feat/ch01-art-foundation` @ `0888ec4`）

## 1. 检查范围

| 分支 | 最新提交 | 内容 |
|---|---|---|
| `main` | `e5ad7d0` | 只有 `docs/第一章_AI美术风格与资产制作说明.md` 原文 |
| `feat/ch01-art-foundation` | `0888ec4` | 在 main 基础上多 4 个提交：Godot 4.7.2 空项目、第一章美术生产目录与提示词、第一章剧情片段与第二周目锁定文档、资产检查脚本 |

- GitHub 上只有这两个分支，没有任何 PR（open 或 closed）。
- `feat/ch01-art-foundation` 领先 main 4 个提交，main 没有它不包含的提交，因此选它作为基线。

## 2. 现有可用内容

| 项目 | 状态 |
|---|---|
| Godot 项目 | `project.godot`：Godot 4.7.2，Forward+（暂定），1920×1080，**没有任何场景和脚本**（`scenes/`、`scripts/` 只有 `.gitkeep`） |
| 脚本语言 | 尚无代码。本次采用 GDScript（Godot 原生，无第三方插件） |
| 美术 | 没有任何图片或模型。只有第一章三项风格验证提示词与生产流程文档 |
| 第一章剧情 | **没有完整原稿**。仓库中有：`docs/ch01_story_first_loop.md`（10 步流程梗概 + 一段赎罪对白）、`docs/ch01_character_profiles.md`、`docs/second_loop_locked/NG2_CH01_OX_RETURN_TO_HALL_EVENT.md`（第二周目事件梗概，具体台词"待用户提供"） |
| 第二至七章剧情 | 本次附件，已原样归档到 `docs/story/source/difu_story_draft_3.txt` |
| 工具 | `tools/check_art_assets.py`（资产命名与体积检查） |

## 3. 必须沿用的旧规范

- Godot 4.7.2、Forward+ 暂定、核心场景不依赖 Forward+ 独有效果（`art/chapter_01/PIPELINE.md` 第 4 节）。
- 美术资产命名、`candidate/` 与 `approved/` 分离、`.gdignore`、不启用 Git LFS、单文件体积上限。
- 不生成、不伪造图片；角色造型未经作者验收不定稿。
- 第二周目内容隔离存放的做法。

## 4. 旧文档与本次附件的冲突（不擅自修改，已登记 `docs/story/OPEN_QUESTIONS.md`）

旧的第一章文档写于本次附件之前，以下几处与本次附件不一致：

- 旧文档里主角的上司叫"上司"，本次附件中是"判官"。
- 旧文档使用"百世殿"；本次附件改名为"轮回殿（原轮回塔 / 百世殿）"，并且写明轮回殿**第二章才开放**。但旧的第一章第二周目事件需要在百世殿看回忆。
- 旧文档是**一只会说话的幽灵伙伴**（有台词「有些事情啊，第一次看不明白也没关系。」）；本次附件是**一大一小两只幽灵，只会"啾啾""叽叽"**。
- 旧文档写"主角没有失忆"；本次附件写主角"自己都记不清"真实年龄。两者不一定冲突，但需要作者确认表述。

在作者确认前，旧文档原样保留，新框架以本次附件为准；第一章在游戏中只放"待作者补充"的占位入口。

## 5. 计划新增与修改

新增（不覆盖旧文件）：

- `docs/story/`：游戏概览、世界与场景、角色、章节总览、各章文档、CG 目录、任务流程、轮回点规则、待确认问题。
- `docs/production/SEVEN_CHAPTER_IMPLEMENTATION_PLAN.md`：开发阶段与验收标准。
- `scripts/`、`scenes/`、`data/`：通用游戏框架与章节剧情数据。
- `tests/`：可在无界面模式下运行的自动流程测试。

修改：

- `project.godot`：设置主场景、自动加载（autoload）和输入映射。
- `.gitignore`：如有需要补充。

不修改：`main` 分支、旧第一章文档与美术文件、剧情原稿。
