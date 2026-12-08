> **历史记录（2026-12-02）**：本文件写于第一章新原稿 `difu_story_draft_4.txt` 之前。剧情相关内容已被取代；美术提示词与资产规划需要按新原稿重新核对，核对结果见 `art/chapter_01/reports/DRAFT4_REVIEW.md`。标为"不得沿用"的内容不能直接用于制作。

# NG2_CH01 第二周目资产登记（锁定）

> **SECOND_LOOP_ONLY · 锁定目录**
>
> 本目录内容不得用于第一周目资产，也不得复制到 `art/chapter_01/prompts/`。剧情依据：`docs/second_loop_locked/NG2_CH01_OX_RETURN_TO_HALL_EVENT.md`。
>
> 当前状态：**只登记，不生成图片。** 提示词是草稿，生成前需要穷苦男人的第一周目立绘与同村人造型验收。

文件命名：`NG2_CH01_<类型>_<编号>_SECOND_LOOP_ONLY_<名称>_vNN[_candNN].png`，候选图放在本目录的 `candidate/`（到生成时再建）。

## 1. 资产清单

### 1.1 角色

| 编号 | 内容 | 状态 | 说明 |
|---|---|---|---|
| NG2_CH01_CHAR_VILLAGER_CONCEPT_v01 | 同村人（嘲讽者 = 溺亡者，同一人） | 锁定·提示词草稿 | **先于 CG_001、002、004 验收**；之后这三张 CG 都必须附这张图作为角色参考 |
| （共用）CH01_CHAR_OX_SPIRIT_CONCEPT_v01 | 青牛魂 | 见第一周目 `prompts/` | 不含秘密，第一、二周目共用 |

穷苦男人生前的人形：使用第一周目已验收的穷苦男人立绘作为角色参考，只出现在百世殿的过去回忆 CG 中，不另做第二周目立绘。

### 1.2 CG

百世殿回忆（穷苦男人生前，人形）：

| 编号 | 画面内容 | 状态 | 角色参考 |
|---|---|---|---|
| NG2_CH01_CG_001 | 同村人当众嘲笑穷苦男人，他在村里抬不起头 | 锁定·提示词草稿 | 穷苦男人、同村人 |
| NG2_CH01_CG_002 | 同村人喝醉酒，意外掉进水里（事件发生的远景） | 锁定·提示词草稿 | 同村人、穷苦男人（远处） |
| NG2_CH01_CG_003 | 穷苦男人死于富态老板的豆腐渣工程事故 | 锁定·提示词草稿 | 穷苦男人 |
| NG2_CH01_CG_004 | **关键回忆**：他站在岸边，明明可以呼救、找人帮忙，却因怨恨没有行动 | 锁定·提示词草稿 | 穷苦男人、同村人 |

阎罗殿（青牛魂）：

| 编号 | 画面内容 | 状态 | 依赖 |
|---|---|---|---|
| NG2_CH01_CG_005 | 主角折返阎罗殿，青牛魂仍在，上司与地府人员议论 | 锁定·待写提示词 | 主角、阎罗殿、上司、青牛魂验收；"其他地府人员"待确认 |
| NG2_CH01_CG_006 | 青牛魂主动决定投胎成为富态男人的儿子 | 锁定·待写提示词 | 同上；对话台词 |

> 编号变更（2026-12-02 第三版）：原 CG_002"未施救"拆为 CG_002（落水远景）与 CG_004（未施救的关键回忆）；原 CG_004"请求去十八层地狱"移到第一周目，并且不做 CG，只用立绘 + 对话。

## 2. 提示词草稿

通用要求：16:9 横图，宽度 ≥ 1920 px；回忆画面统一采用略微褪色、边缘柔和的色调，便于与现实场景区分。他在回忆中的年龄：`待用户确认`（默认比阎罗殿中的形象年轻几岁）。落水地点：剧情只写"掉进水里"，草稿默认为村边池塘，`待用户确认`。同村人的外形细节（体格、表情、衣着）只是方向，以验收图为准。

### NG2_CH01_CHAR_VILLAGER_CONCEPT_v01

```
Create one image, portrait orientation.

Original Chinese fantasy anime visual novel character art. A man from a modern Chinese village, about the same age as the poor man in the attached reference, sturdy build, loud and arrogant bearing, a mocking half-smile, wearing ordinary rural clothes with a slightly flashy touch such as a cheap gold-colored watch. He looks like someone who enjoys making fun of others, but he is an ordinary villager, not a monster. Full body, front view, one character only, plain light grey background, soft studio lighting, clean linework and painterly shading.

Avoid: any text, letters, gibberish, watermark, logo, UI; more than one person; horror; gore; photorealism; low resolution; collage, multiple views or character sheet.
```

### NG2_CH01_CG_001_SECOND_LOOP_ONLY_MOCKED_BY_VILLAGER_v01

```
Create a 16:9 widescreen landscape image. Keep both men exactly as in the attached character references.

Original Chinese fantasy cinematic anime story CG, a slightly faded memory with soft edges, painful and restrained mood. A lane in a modern Chinese village. The plainly dressed poor man stands with his head lowered and fists clenched while the villager points at him and laughs loudly; a few other villagers watch from doorways, some smirking. Grey overcast light, muted colors, emotional distance between the poor man and everyone else. Cinematic composition with layered depth.

Avoid: any text, letters, gibberish, signs, subtitles, speech bubbles, watermark, logo, UI; physical violence; gore; photorealism; low resolution; collage or multiple panels.
```

### NG2_CH01_CG_002_SECOND_LOOP_ONLY_VILLAGER_FALLS_IN_v01

画面原则：远景，表现落水这一瞬间与他"看见了"。不画挣扎细节与遗体。

```
Create a 16:9 widescreen landscape image. Keep both men exactly as in the attached character references.

Original Chinese fantasy cinematic anime story CG, a slightly faded memory with soft edges, non-graphic. Night by a village pond under pale moonlight. On the near bank, the drunk villager staggers, a liquor bottle slipping from his hand, losing his balance at the water's edge in the moment of falling. Far behind him on a dirt path, the poor man has stopped walking and is looking toward him, small in the frame. Cold blue moonlight, thin mist over the water, quiet and ominous. Wide cinematic composition.

Avoid: any text, letters, gibberish, labels on the bottle, subtitles, speech bubbles, watermark, logo, UI; anyone pushing; struggling in the water, a body or corpse; gore; horror; photorealism; low resolution; collage or multiple panels.
```

### NG2_CH01_CG_003_SECOND_LOOP_ONLY_CONSTRUCTION_COLLAPSE_v01

画面原则：表现豆腐渣工程坍塌的瞬间与危险，不画伤者、血迹或遗体。富态老板是否出现：`待用户确认`（草稿中不出现）。

```
Create a 16:9 widescreen landscape image. Keep the man exactly as in the attached character reference.

Original Chinese fantasy cinematic anime story CG, a slightly faded memory with soft edges, tragic and non-graphic. A half-finished concrete building on a construction site at dusk. Poor-quality concrete crumbles and a section of scaffolding and wall begins to collapse in a cloud of grey dust, exposing thin, sparse rebar. The man, in worn work clothes and a safety helmet, looks up at the falling structure, frozen in the moment before it reaches him. Other workers are small silhouettes running in the distance. Harsh orange dusk light through the dust. Cinematic composition.

Avoid: any text, letters, gibberish, signs with writing, company logos, subtitles, speech bubbles, watermark, UI; injured people, blood, gore, bodies; photorealism; low resolution; collage or multiple panels.
```

### NG2_CH01_CG_004_SECOND_LOOP_ONLY_DID_NOT_SAVE_v01

画面原则：近景，第二周目的情绪核心。重点是他站在岸边、明明可以呼救或找人帮忙却没有行动的那一刻：怨恨、犹豫、动摇。他没有推人，没有任何伤害动作。水面只有扩散的涟漪，不画溺水者。

```
Create a 16:9 widescreen landscape image. Keep the man exactly as in the attached character reference.

Original Chinese fantasy cinematic anime story CG, a slightly faded memory with soft edges, heavy moral moment, non-graphic. Night by the same village pond under pale moonlight. Medium close-up of the poor man standing still on the bank, half turned toward the dark water, where only spreading ripples break the surface. His face is torn between old resentment and hesitation; his lips are pressed shut, one hand half raised then stopped, as if he could call out for help but does not. In the far background, the faint warm lights of village houses where help could have been found. Cold blue moonlight, thin mist, oppressive silence. Cinematic composition with the man and the ripples as the two focal points.

Avoid: any text, letters, gibberish, subtitles, speech bubbles, watermark, logo, UI; a visible drowning person, hands in the water, body or corpse; pushing or any violent action; gore; horror; photorealism; low resolution; collage or multiple panels.
```

## 3. 第一周目需要回避的关联细节

为防止第一周目资产无意中暴露上述内容，第一周目制作时检查（同步写入 `art/chapter_01/PIPELINE.md` 7.3 节）：

- 穷苦男人的第一周目立绘：不穿工地服装，不戴安全帽，身上没有灰尘或伤痕。
- CH01_CG_001（阎罗殿递钱）：穷苦男人与富态老板之间不表现相识、仇视等关联。
- 第一周目中青牛与穷苦男人相关画面：不出现池塘或河边落水、酒瓶、工地等意象。
- 第一周目的赎罪请求对白只说"生前做错过一件事"，不加入任何具体线索。
