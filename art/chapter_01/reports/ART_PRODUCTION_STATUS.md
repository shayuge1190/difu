# 第一章美术生产状态

更新：2026-12-02 · 阶段 A（风格验证）· 分支 `feat/ch01-art-foundation`

状态定义：待生成 / 候选 / 待验收 / 已验收。只有仓库中真实存在、通过检查并经用户确认的文件才能标为"已验收"。

## 阶段 A：风格验证资产

| 编号 | 用途 | 状态 | 文件路径（相对 `art/chapter_01/`） | 提示词 | 生成工具 | 剧透等级 |
|---|---|---|---|---|---|---|
| CH01_CHAR_PROTAGONIST_CONCEPT_v01（A/B/C） | 主角 Q 版 3D 概念，3 个方向 × 2 张 | 待生成 | `characters/protagonist/candidate/` | `prompts/CH01_CHAR_PROTAGONIST_CONCEPT_v01.md` | ChatGPT ImageGen（外部） | 无 |
| CH01_ENV_YANLUO_HALL_CONCEPT_v01 | 阎罗殿概念图 × 4 | 待生成 | `environments/yanluo_hall/candidate/` | `prompts/CH01_ENV_YANLUO_HALL_CONCEPT_v01.md` | ChatGPT ImageGen（外部） | 无 |
| CH01_ENV_YANLUO_HALL_GREYBOX_SHOT_v01 | 阎罗殿灰盒截图 | 待生成（依赖概念图验收） | `environments/yanluo_hall/candidate/` | 同上（灰盒规格） | Godot 4.7.2 | 无 |
| CH01_CG_002_FIRST_LOOP_DOG_LUXURY_HOME_v01 | 狗在富裕家庭冷漠拒绝主人 × 4 | 待生成 | `cg/first_loop/candidate/` | `prompts/CH01_CG_002_FIRST_LOOP_DOG_LUXURY_HOME_v01.md` | ChatGPT ImageGen（外部） | FIRST_LOOP |

## 参考资料

| 文件 | 状态 |
|---|---|
| `reference/chapter1_style_board_v1.png` | 待用户上传（目前只在聊天附件中） |

## 提示词剧透检查（2026-12-02）

| 提示词 | 主角失忆意象 | 青牛 / 贫穷男人罪孽或隐藏因果 | 幽灵伙伴台词含义 | 未确认设定被锁定 | 结论 |
|---|---|---|---|---|---|
| 主角概念 | 无 | 无 | 不涉及 | 外形三方向均为探索 | 通过 |
| 阎罗殿概念 | 不涉及 | 无（无人物） | 不涉及 | 无 | 通过 |
| CG_002 狗 | 不涉及 | 无（画面无牛、无农家） | 不涉及 | 主人只露手/手臂/模糊身影；狗外形按 2026-12-02 暂定 | 通过 |

## 待用户确认（不阻塞阶段 A）

- CH01_CG_005～007（青牛农家生活、挡刀、告别）：属于第一周目可见的表层事件，还是移到第二周目？在确认前不写这三张的提示词。
- 说明文档 6.3 节写第二周目前缀为 `NG2_CH01_`，第 9 节示例为 `CH01_NG2_CG_001_LOCKED_PLACEHOLDER.md`，两者不一致。
- 资产文件名中的编号部分是否保持大写（`CH01_CG_002_...`，与说明文档一致），还是全部改为小写。

## 第二周目资产

`cg/second_loop_locked/` 中没有任何内容文件，未生成任何第二周目资产。
