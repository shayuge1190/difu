# 章节脚本数据格式 v0.2

章节脚本：`data/chapters/<章节ID>.json`。CG 目录：`data/cg/*.json`。角色表：`data/characters.json`。立绘表：`data/portraits.json`（立绘系统实现时新增）。

执行器：`scripts/core/story_runner.gd`，七章共用。指令按顺序执行，上一条完成才执行下一条。

v0.2 新增对白的立绘与表情字段（第 3 节）。**v0.1 的脚本不需要修改即可继续运行**：没有立绘字段时，系统按说话人自动选择立绘、表情为 `normal`。

## 1. 文件结构

```json
{
  "id": "ch02",
  "source": "原稿出处",
  "steps": [ { "op": "...", ... } ]
}
```

## 2. 指令一览

| op | 字段 | 说明 | 状态 |
|---|---|---|---|
| `say` | 见第 3 节 | 角色对白 | 已实现（立绘字段待实现） |
| `think` | 同 `say` | 内心独白，显示"（内心）" | 已实现 |
| `narr` | `text` | 旁白，不显示立绘 | 已实现 |
| `quest` | `text` | 更新任务（只用原稿写明的任务文字），同时写入检查点 | 已实现 |
| `hint` | `text` | 操作提示，不属于剧情 | 已实现 |
| `scene` | `id` | 剧情强制切换场景 | 已实现 |
| `guests` | `list`、`at`（可选，站位点） | 设置场景中的剧情角色 | 已实现 |
| `despawn` | `list` | 角色离开当前场景（如走上奈何桥） | 已实现 |
| `follow` / `unfollow` | `id` | 角色跟随主角 / 停止跟随 | 已实现 |
| `wait_interact` | `target`、`hint` | 等玩家走到角色身边按 E | 已实现 |
| `wait_arrive` | `scene`、`hint` | 等玩家通过传送点前往地点 | 已实现 |
| `choice` | `options`、`speaker`（可选）、`expr`（可选） | 选项，见第 4 节 | 已实现（立绘字段待实现） |
| `branch` | `if`、`then`、`else` | 条件跳转 | 已实现 |
| `goto` / `label` | `label` / `name` | 跳转与标签 | 已实现 |
| `cg` | `id`、`return_scene`（可选） | 播放一整段 CG，结束后才继续 | 已实现 |
| `unlock_location` | `id` | 开放传送地点 | 已实现 |
| `wait` | `seconds` | 等待 | 已实现 |
| `end` | `ending`（`normal` / `hidden`） | 章节结束 | 已实现 |

条件：`can_unlock:ID:点数`、`unlocked:ID`、`has_points:N`、`playthrough>=N`。

## 3. 对白字段（`say` / `think`）

| 字段 | 必填 | 说明 |
|---|---|---|
| `speaker` | 二选一 | 角色 ID（如 `judge`），推荐 |
| `who` | 二选一 | 角色显示名（如 `判官`），v0.1 写法，通过 `characters.json` 换算成角色 ID |
| `text` | 是 | 对白文本，逐句录自原稿 |
| `portrait` | 否 | 立绘 ID。默认等于说话人的角色 ID；`"none"` 表示本句不显示立绘 |
| `expr` | 否 | 表情 ID（`normal`、`smile`、`sad`、`angry`、`surprised` 等）。设置后对该角色持续有效，直到再次设置或本段对话结束 |
| `name` | 否 | 临时覆盖姓名牌（角色尚未自我介绍时使用） |
| `pending` | 否 | 原稿中待作者确认、暂不显示的内容说明。游戏不显示，只供整理与核对 |

角色表中 `no_portrait: true` 的角色（第一章的狗、牛）说话时不显示立绘，姓名显示在对话框内。

示例：

```json
{"op": "say", "speaker": "judge", "expr": "angry", "text": "我听见了！敢消极摸鱼？信不信我扣你工资！！"}
{"op": "say", "speaker": "judge", "text": "算岁数他当你爷爷都绰绰有余，哪来的童工。"}
{"op": "say", "speaker": "ghosts", "text": "啾啾！"}
```

第二行没有 `expr`，判官保持上一句的 `angry`。第三行是幽灵叫声：幽灵没有立绘，系统自动隐藏立绘。

### 规则（由测试自动检查）

- 幽灵（`ghost: true` 的角色）的 `text` 只能由叫声字符组成（`characters.json` 中的 `ghost_sound_pattern`），不能出现人类语言。
- 幽灵对白不允许设置 `portrait`。
- `expr` 必须是立绘表中该角色已登记的表情；未登记时测试报警告，运行时退回 `normal`。

## 4. 选项

```json
{"op": "choice", "speaker": "player", "options": [
  {"text": "老大，刚刚你还教育我们要秉公办事的啊？", "goto": "c1"},
  {"text": "老大，那能不能不扣我工资？", "goto": "c2"}
]}
```

| 字段 | 说明 |
|---|---|
| `speaker`、`expr`（choice 级） | 显示选项时的立绘。不写则不显示立绘（系统性选项） |
| `options[].text` | 选项文字 |
| `options[].goto` | 选择后跳转的标签；不写则继续下一条 |
| `options[].unlock`、`options[].cost` | 隐藏选项：只在可解锁（点数足够或已解锁）时显示，选择时扣点，同一项不重复扣点 |
| `options[].show_if` | 显示条件 |
| `options[].disabled`、`options[].note` | 显示但不可选 |

## 5. CG 目录

```json
"CH02_CG_01_MEMORY": {
  "chapter": "ch02", "title": "...", "hidden": false, "tint": "#2a2236",
  "shots": [
    {"desc": "画面说明（无正式素材时作为占位画面）", "image": "res://...", "video": "res://...", "frames": [], "fps": 12,
     "lines": [{"who": "小丽", "text": "CG 字幕"}]}
  ]
}
```

CG 内台词只作为 CG 字幕，不使用对话框，也不显示对话立绘。

镜头字段 `overlay`：由 Godot 叠加在画面中央的文字（如「阳寿已尽」），不画进图片。`art_note`：美术制作说明，游戏不显示。

## 6. 立绘表（`data/portraits.json`，立绘系统实现时新增）

```json
{
  "canvas": [1200, 1800],
  "portraits": {
    "judge": {
      "normal": "res://art/portraits/judge/approved/CHAR_JUDGE_PORTRAIT_NORMAL_v01.png",
      "angry":  "res://art/portraits/judge/approved/CHAR_JUDGE_PORTRAIT_ANGRY_v01.png"
    }
  }
}
```

只登记 `approved/` 中的文件。没有登记的角色在开发版显示占位卡。
