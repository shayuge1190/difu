# 3D 角色模型规范 v0.1

适用：在 3D 地府场景中出现的 Q 版角色（主角可操作，其余角色站在场景中）。制作流程见 `CH01_UI_SAMPLE_ART_KIT.md` 第 3 节。

## 1. 文件要求

| 项目 | 要求 |
|---|---|
| 格式 | GLB（glTF 2.0），一个文件，贴图内嵌 |
| 体积 | 30 MiB 以内（GitHub 普通 Git 上限 100 MiB；不启用 LFS） |
| 三角面 | 约 1 万～3 万 |
| 贴图 | 不超过 2048×2048 |
| 骨骼 | 已绑定（自动绑骨即可） |
| 动画 | 至少待机、走路各一个；走路为原地循环（in place），不带位移 |
| 动画名 | 不限。游戏按关键字识别：待机 idle / stand / breath / wait，走路 walk / jog / run / move |
| 尺寸、原点、朝向 | 不限。游戏自动处理（第 3 节） |

`tools/check_art_assets.py` 会报告以上各项并对超标项给出警告。

## 2. 目录与命名

```
art/models/<角色ID>/
  candidate/   # 候选（加 .gdignore，不进游戏）
  approved/    # 作者验收后的正式模型
```

文件名：`CHAR_<角色ID大写>_MODEL_vNN[_candNN].glb`，例如 `CHAR_PLAYER_MODEL_v01.glb`。

登记：`data/models.json`。只登记 `approved/` 中的文件；路径为空时使用占位胶囊体。

```json
"player": {"path": "res://art/models/player/approved/CHAR_PLAYER_MODEL_v01.glb", "height": 1.1, "yaw_offset": 180}
```

## 3. 游戏中的处理

代码：`scripts/core/model_data.gd`、`scripts/world/actor_placeholder.gd`、`scripts/world/player_controller.gd`。

| 处理 | 说明 |
|---|---|
| 缩放 | 按所有网格的包围盒，缩放到登记的 `height`（米） |
| 着地与居中 | 模型最低点放在地面，水平中心对准角色位置 |
| 朝向 | glTF 规定模型正面朝 +Z，Godot 前方是 -Z，所以默认转 180°（`yaw_offset`）。个别模型不对时只改这个数 |
| 主角动画 | 移动时播放走路，停下播放待机，0.15 秒过渡；两段动画自动设为循环 |
| 其他角色 | 播放待机，默认面向镜头 |
| 头顶文字 | 按模型身高放置；正式模型不再标注"〔占位〕" |
| 载入失败 | 文件缺失或无法读取时退回占位胶囊体，游戏不中断 |
| 未导入的文件 | 新放进项目、还没用 Godot 编辑器打开过的 GLB，运行时直接读取；打开编辑器导入后按正常资源载入 |

自动测试用 Godot 现场生成的一个带两段动画的测试 GLB，走一遍以上全部处理（`tests/test_runner.gd` `test_character_model`）。测试 GLB 不是美术资源，不进仓库。

## 4. 身高（占位值，待作者确认）

| 角色 | 登记身高 |
|---|---|
| 主角 | 1.1 m |
| 判官 | 1.55 m |

Q 版下成年人与孩子的身高比例待主角、判官模型都到位后由作者确认。

## 5. 暂不支持（需要时再做）

- 说话动画、表情动画（对话表情由 2D 立绘负责）。
- 非主角角色走动（剧情中跟随主角的角色目前平移，没有走路动画）。
- 手持道具（如判官的生死簿）。3D 模型先不带道具；需要时作为单独的道具模型挂到手部骨骼。
- 正式模型是否保留头顶名字标签，待定。
