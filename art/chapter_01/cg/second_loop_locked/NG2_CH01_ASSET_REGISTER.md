# NG2_CH01 第二周目资产登记（锁定）

> **SECOND_LOOP_ONLY · 锁定目录**
>
> 本目录内容不得用于第一周目资产，也不得复制到 `art/chapter_01/prompts/`。剧情依据：`docs/second_loop_locked/NG2_CH01_OX_RETURN_TO_HALL_EVENT.md`。
>
> 当前状态：**只登记，不生成图片。** 下列提示词是草稿，生成前需要用户确认剧情问题，并等相关角色（贫穷男人、上司）的第一周目造型验收。

文件命名：`NG2_CH01_CG_<编号>_SECOND_LOOP_ONLY_<名称>_vNN[_candNN].png`，候选图放在本目录的 `candidate/`（到生成时再建）。

## 1. 资产清单

| 编号 | 画面内容 | 剧情依据 | 状态 | 依赖 |
|---|---|---|---|---|
| NG2_CH01_CG_001 | 他生前被同村人嘲讽 | 第 1 节第 1 条 | 锁定·提示词草稿 | 贫穷男人立绘验收；同村人造型 |
| NG2_CH01_CG_002 | 同村人醉酒落水，他看见却因为怨恨没有施救 | 第 1 节第 2～4 条 | 锁定·提示词草稿 | 同上 |
| NG2_CH01_CG_003 | 他死于富态老板的豆腐渣工程事故 | 第 1 节第 5 条 | 锁定·提示词草稿 | 贫穷男人立绘验收 |
| NG2_CH01_CG_004 | 到地府后主动要求去十八层地狱赎罪 | 第 1 节第 6 条 | 锁定·待写提示词 | 待确认问题 2 |
| NG2_CH01_CG_005 | 主角折返阎罗殿，青牛仍在，上司与地府人员议论 | 第 4.3 节 1～3 | 锁定·待写提示词 | 待确认问题 3；阎罗殿与上司验收 |
| NG2_CH01_CG_006 | 青牛决定投胎成为富态男人的儿子 | 第 4.3 节 5 | 锁定·待写提示词 | 待确认问题 3、5；对话台词 |

可能需要的立绘（待确认问题 3 后决定）：青牛在阎罗殿的形象、同村人。

## 2. 提示词草稿

通用要求：16:9 横图，宽度 ≥ 1920 px；必须附已验收的贫穷男人立绘作为角色参考；他在这一段比第一周目阎罗殿中的形象更年轻，年龄 `待用户确认`。

### NG2_CH01_CG_001_SECOND_LOOP_ONLY_MOCKED_BY_VILLAGER_v01

```
Create a 16:9 widescreen landscape image. Keep the man's face and build consistent with the attached character reference, but younger.

Original Chinese fantasy cinematic anime story CG, painful and restrained mood. A modest village lane in the countryside. A plainly dressed man stands with his head lowered and fists clenched while a fellow villager points at him and laughs mockingly; a few other villagers look on from a doorway. Grey overcast light, muted colors, emotional distance between the man and the others. Cinematic composition with layered depth.

Avoid: any text, letters, gibberish, subtitles, speech bubbles, watermark, logo, UI; physical violence; gore; photorealism; low resolution; collage or multiple panels.
```

### NG2_CH01_CG_002_SECOND_LOOP_ONLY_DID_NOT_SAVE_v01

画面原则：不直接画溺水挣扎与遗体。重点是他站在岸边、看见了却没有上前的瞬间，以及他的怨恨与犹豫。

```
Create a 16:9 widescreen landscape image. Keep the man's face and build consistent with the attached character reference, but younger.

Original Chinese fantasy cinematic anime story CG, heavy moral moment, non-graphic. Night by a dark village river under pale moonlight. A wine jar lies tipped over on the muddy bank and spreading ripples break the surface of the water, showing that someone has just fallen in, but no struggling person or body is visible. The man stands a few steps away on the bank, half turned toward the water, his face caught between resentment and hesitation, one foot planted, not moving to help. Cold blue moonlight, thin mist over the water, oppressive silence. Cinematic composition, the man and the ripples as the two focal points.

Avoid: any text, letters, gibberish, subtitles, speech bubbles, watermark, logo, UI; a visible drowning person, body, hands in the water or corpse; gore; horror; photorealism; low resolution; collage or multiple panels.
```

### NG2_CH01_CG_003_SECOND_LOOP_ONLY_CONSTRUCTION_COLLAPSE_v01

画面原则：表现豆腐渣工程坍塌的瞬间与危险，不画伤者、血迹或遗体。富态老板不必出现在画面中（是否出现 `待用户确认`）。

```
Create a 16:9 widescreen landscape image. Keep the man's face and build consistent with the attached character reference.

Original Chinese fantasy cinematic anime story CG, tragic and non-graphic. A half-finished concrete building on a construction site at dusk. Poor-quality concrete crumbles and a section of scaffolding and wall begins to collapse in a cloud of grey dust, exposing thin, sparse rebar. The man, in worn work clothes and a safety helmet, looks up at the falling structure, frozen in the moment before it reaches him. Other workers are small silhouettes running in the distance. Harsh orange dusk light through the dust. Cinematic composition.

Avoid: any text, letters, gibberish, signs with writing, company logos, subtitles, speech bubbles, watermark, UI; injured people, blood, gore, bodies; photorealism; low resolution; collage or multiple panels.
```

## 3. 第一周目需要回避的关联细节

为防止第一周目资产无意中暴露上述内容，第一周目制作时检查（同步写入 `art/chapter_01/PIPELINE.md` 第 7 节）：

- 贫穷男人第一周目立绘：不穿工地服装，不戴安全帽，身上没有灰尘或伤痕。
- CH01_CG_001（阎罗殿递钱）：贫穷男人与富态老板之间不表现相识、仇视等关联。
- 第一周目中青牛和贫穷男人相关画面：不出现河流落水、酒坛、工地等意象。
