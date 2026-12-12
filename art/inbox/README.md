# 上传收件箱

作者把生成好的文件直接上传到这里（GitHub 网页：本目录 → Add file → Upload files → 提交到 `feat/seven-chapter-integration` 分支）。文件名随意。

我会检查后改名、移到正式目录、登记，再把这里清空：

| 文件 | 去向 |
|---|---|
| 主角 GLB 模型（建模工具导出，未绑骨） | 原文件 → `art/models/player/source/`；我绑骨后 → `art/models/player/approved/`，登记 `data/models.json` |
| 主角设定图（定稿） | `art/chapter_01/characters/protagonist/approved/` |
| 侧面、背面图 | `art/chapter_01/characters/protagonist/candidate/`（建模参考，不进游戏） |
| 立绘 | `art/portraits/player/approved/`，登记 `data/portraits.json` |
| 场景概念图（定稿） | `art/chapter_01/environments/<场景>/approved/`（只作参考，不进游戏） |
| 家具、陈设 GLB（例如 `主角居所/` 里的床、书桌，`阎罗殿/` 里的宝座、宫灯） | 需要处理的原文件 → `art/models/props/<场景>/source/`；检查、改名后 → `art/models/props/<场景>/approved/`，登记 `data/props.json`。规范见 `docs/production/HOME_SCENE_SPEC.md`、`YANLUO_HALL_SPEC.md` |

本目录有 `.gdignore`，Godot 不会导入这里的文件。
