# 第一章美术生产状态

更新：2026-12-02（青牛剧情正式设定第二版）· 分支 `feat/ch01-art-foundation`

状态定义：待生成 / 候选 / 待验收 / 已验收；第二周目另有"锁定"。只有仓库中真实存在、通过检查并经用户确认的文件才能标为"已验收"。

当前仓库中**没有任何图片或 3D 模型**。

## 1. 第一周目（FIRST_LOOP）

### 1.1 阶段 A：风格验证（本轮）

| 编号 | 用途 | 状态 | 文件路径（相对 `art/chapter_01/`） | 提示词 | 生成工具 | 剧透等级 |
|---|---|---|---|---|---|---|
| CH01_CHAR_PROTAGONIST_CONCEPT_v01（A/B/C） | 主角 Q 版 3D 概念，3 个方向 × 2 张 | 待生成 | `characters/protagonist/candidate/` | `prompts/CH01_CHAR_PROTAGONIST_CONCEPT_v01.md` | ChatGPT ImageGen（外部） | 无 |
| CH01_ENV_YANLUO_HALL_CONCEPT_v01 | 阎罗殿概念图 × 4 | 待生成 | `environments/yanluo_hall/candidate/` | `prompts/CH01_ENV_YANLUO_HALL_CONCEPT_v01.md` | ChatGPT ImageGen（外部） | 无 |
| CH01_ENV_YANLUO_HALL_GREYBOX_SHOT_v01 | 阎罗殿灰盒截图 | 待生成（依赖概念图验收） | `environments/yanluo_hall/candidate/` | 同上（灰盒规格） | Godot 4.7.2 | 无 |
| CH01_CG_002_FIRST_LOOP_DOG_LUXURY_HOME_v01 | 狗在富裕家庭冷漠拒绝主人 × 4 | 待生成 | `cg/first_loop/candidate/` | `prompts/CH01_CG_002_FIRST_LOOP_DOG_LUXURY_HOME_v01.md` | ChatGPT ImageGen（外部） | FIRST_LOOP |

### 1.2 阶段 D：第一周目剧情 CG（三项验证通过后才开始）

| 编号 | 画面内容 | 状态 | 提示词 |
|---|---|---|---|
| CH01_CG_001 | 富态老板在阎罗殿向上司递钱，贫穷男人在旁等待 | 待写提示词 | — |
| CH01_CG_003 | 狗看见孩子被人贩子盯上却冷眼旁观 | 待写提示词 | — |
| CH01_CG_004 | 狗被赶出家门，成为流浪狗 | 待写提示词 | — |
| CH01_CG_005 | 青牛在农家劳作，农户一家善待它 | 待生成（提示词已写） | `prompts/CH01_CG_005_FIRST_LOOP_OX_FARM_LIFE_v01.md` |
| CH01_CG_006 | 青牛为救主人挡刀 | 待生成（提示词已写） | `prompts/CH01_CG_006_FIRST_LOOP_OX_PROTECTS_FARMER_v01.md` |
| CH01_CG_007 | 青牛死亡，主人一家告别并烧纸钱 | 待生成（提示词已写） | `prompts/CH01_CG_007_FIRST_LOOP_OX_FAREWELL_PAPER_MONEY_v01.md` |
| CH01_CG_008 | 男人被老夫妻收养 | 待写提示词 | — |
| CH01_CG_009～012 | 见说明文档 6.2 节 | 待写提示词 | — |

候选图存放：`cg/first_loop/candidate/`；验收后：`cg/first_loop/approved/`。

## 2. 第二周目（SECOND_LOOP_ONLY，锁定，不生成）

剧情文档：`docs/second_loop_locked/NG2_CH01_OX_RETURN_TO_HALL_EVENT.md`
资产登记：`cg/second_loop_locked/NG2_CH01_ASSET_REGISTER.md`

| 编号 | 画面内容 | 状态 |
|---|---|---|
| NG2_CH01_CG_001 | 他生前被同村人嘲讽 | 锁定·提示词草稿 |
| NG2_CH01_CG_002 | 同村人醉酒落水，他没有施救 | 锁定·提示词草稿 |
| NG2_CH01_CG_003 | 豆腐渣工程事故 | 锁定·提示词草稿 |
| NG2_CH01_CG_004 | 到地府后主动要求去十八层地狱赎罪 | 锁定·待写提示词 |
| NG2_CH01_CG_005 | 主角折返阎罗殿，青牛仍在，地府人员议论 | 锁定·待写提示词 |
| NG2_CH01_CG_006 | 青牛决定投胎成为富态男人的儿子 | 锁定·待写提示词 |

## 3. 参考资料

| 文件 | 状态 |
|---|---|
| `reference/chapter1_style_board_v1.png` | 待用户上传 |

## 4. 提示词剧透检查（2026-12-02 第二版设定）

检查项：A 主角失忆意象；B 青牛成为牛之前的人生（嘲讽、落水、未施救、工程事故、要求赎罪）；C 幽灵伙伴台词含义；D 未确认设定被锁定。

| 提示词 | A | B | C | D | 结论 |
|---|---|---|---|---|---|
| 主角概念 | 无 | 无 | 不涉及 | 三方向均为探索 | 通过 |
| 阎罗殿概念 | 不涉及 | 无（无人物） | 不涉及 | 无 | 通过 |
| CG_002 狗 | 不涉及 | 无 | 不涉及 | 狗外形与主人呈现按确认设定 | 通过 |
| CG_005 农家生活 | 不涉及 | 无；画面无河流、酒坛、工地 | 不涉及 | 青牛、农户一家、时代为暂定，待验收 | 通过 |
| CG_006 挡刀 | 不涉及 | 无 | 不涉及 | 盗贼不设计成可辨认角色 | 通过 |
| CG_007 告别烧纸钱 | 不涉及 | 无 | 不涉及 | 烧纸钱并入 CG_007 | 通过 |

`prompts/` 中的文件用 `grep` 检查过，不含"同村""落水""溺""酒""工地""豆腐渣""十八层""地狱""赎罪"等词。

## 5. 待用户确认

第一周目：
- CG_005～007 中农户一家的成员（默认：农夫、农妇、一个孩子）和时代背景。
- 资产文件名中编号部分保持大写（当前做法），还是全部改为小写。

第二周目：见剧情文档第 6 节。
