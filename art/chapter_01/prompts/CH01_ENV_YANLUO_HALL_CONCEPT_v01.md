> **历史记录（2026-12-02）**：本文件写于第一章新原稿 `difu_story_draft_4.txt` 之前。剧情相关内容已被取代；美术提示词与资产规划需要按新原稿重新核对，核对结果见 `art/chapter_01/reports/DRAFT4_REVIEW.md`。标为"不得沿用"的内容不能直接用于制作。

# CH01_ENV_YANLUO_HALL_CONCEPT_v01 · 阎罗殿 3D 场景概念 + 灰盒

- 状态：待生成
- 剧透等级：无（第一周目安全）
- 生成工具：ChatGPT ImageGen（外部，由用户生成并上传）
- 输出 1：概念图 4 张候选，16:9 横图，宽度 ≥ 1920 px，无人物
- 输出 2：Godot 灰盒截图（概念图验收后，由我在 Godot 中搭建并截图）
- 上传后存放：`art/chapter_01/environments/yanluo_hall/candidate/CH01_ENV_YANLUO_HALL_CONCEPT_v01_cand01.png` … `_cand04.png`
- 参考图：可以附参考板，但只作为配色与气氛参考，并在对话中说明"不要复制参考板中的建筑和文字"。

## 空间需求（来自说明文档）

- 一个主要审判厅，小而庄严，不是迷宫。
- 阎罗王高台座席（后方，抬高）。
- 上司办公 / 收卷宗的位置（侧面案桌）。
- 亡灵等候位置（入口一侧）。
- 同一场景通过镜头和站位承担报到、收钱、审批、任务、再次审判等剧情。
- 庄严，带一点衙门官僚的幽默感，不能像鬼屋。

## 提示词（整段复制到 ChatGPT）

镜头：第三人称斜俯视约 45°，与游戏镜头一致，便于转成灰盒。

```
Create a 16:9 widescreen landscape image.

Stylized 3D Chinese underworld judgment hall interior, original ancient Chinese architecture, compact and dignified. Dark red lacquered wood columns and beams, deep teal stone floor tiles, restrained antique gold accents. A central judge desk with a brush holder and scroll stacks sits on a raised throne platform at the back, reached by a few wide steps. On one side, a clerk desk piled with ledgers and scroll shelves; on the other side near the entrance, a simple waiting area with low wooden benches. Wooden folding screens, warm paper lanterns, subtle floor mist. Warm lantern light contrasts with cool teal ambient light. High-angle three-quarter game camera view with clear, readable, walkable floor space. Cozy stylized 3D game environment with rounded shapes. No characters.

Avoid: any text, letters, calligraphy, plaques or banners with writing, gibberish, watermark, logo, UI; any people or creatures; horror, skulls, gore, blood; photorealism; low resolution; maze-like or huge open-world layout; collage or multiple panels.
```

## 灰盒规格（概念图验收后执行）

| 元素 | 尺寸（米，约） | 备注 |
|---|---|---|
| 大厅地面 | 16 × 12 | 主角身高约 1.0 m |
| 后方高台 | 6 × 3，高 0.9 | 3 级台阶 |
| 中央审判案桌 | 3 × 1，高 0.9 | 位于高台上 |
| 侧面上司案桌 | 2 × 1，高 0.8 | 一侧 |
| 等候区 | 4 × 3 | 入口另一侧，长凳占位 |
| 柱子 | 直径 0.6，高 5 | 两排各 3 根 |

灯光：基础方案只用 DirectionalLight / OmniLight（4–6 个暖色灯笼光）+ 冷色环境光 + 普通深度雾（Fog）。体积雾只作为可关闭的增强效果，见 `PIPELINE.md` 第 4 节。尺寸会按验收的概念图调整。

## 生成记录

| 文件 | 工具/模型 | 种子 | 修改次数 | 状态 |
|---|---|---|---|---|
| （尚无） | ChatGPT ImageGen | 不适用 | | |
