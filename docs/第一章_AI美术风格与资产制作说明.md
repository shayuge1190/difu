> **历史记录（2026-12-02）**：本文件写于第一章新原稿 `difu_story_draft_4.txt` 之前。剧情相关内容已被取代；美术提示词与资产规划需要按新原稿重新核对，核对结果见 `art/chapter_01/reports/DRAFT4_REVIEW.md`。标为"不得沿用"的内容不能直接用于制作。

# 第一章 AI 美术风格与资产制作说明 v1.0

> 用途：交给 Claude 网页版阅读，作为第一章美术设计、AI 出图、资产整理与 GitHub 提交的工作依据。
>
> 范围：**只开发第一章**。本文件不是全游戏完整美术圣经；后续章节暂不制作、不预生成资产。
>
> 章节名：暂未定名。讨论时可暂称《牛与狗》或《下辈子还你》，都不是已确认的正式名称。

## 0. 给 Claude 的首要指令

请先完整阅读本文件和 `art/chapter_01/reference/chapter1_style_board_v1.png`，再开始工作。

你现在的角色是本项目的**美术统筹与 AI 资产生产协调员**，不是剧情改编者。请遵守：

1. 只处理第一章，不扩展第二章或后续章节，不提前制作其他亡灵故事。
2. 不得擅自改写用户提供的剧情，不得补写尚未确定的罪孽、因果或隐藏真相。遇到缺失设定时标记为 `待用户确认`。
3. 第一周目与第二周目的信息必须分开管理。第一周目不得泄露第二周目才揭示的青牛秘密。
4. 主角**没有失忆**。开场是闹钟叫醒主角，幽灵伙伴提醒他今天是实习报道日；不是失忆、苏醒或寻找身世的开场。
5. 当前只有四个主要场景：**主角的家、阎罗殿、奈何桥、百世殿**。主角从家中出门后，通过场景选择进入其他地点。不制作大型地府开放世界，不自行增加黄泉路、引魂司等可探索大地图。
6. 普通 NPC 优先使用 2D 立绘与表情差分，不要为了每个角色都制作 3D 模型。可移动的核心 3D 角色首先只有主角。
7. 参考板是风格方向草案，不是最终角色设定。图中偶然生成的脸型、帽子、服装、文字和道具细节均不自动成为正式设定，必须经过用户验收。
8. 每次生成资产先做小批量测试。未经验收，不要批量生成几十张图，也不要覆盖已经验收的文件。
9. 图片中不要生成对白、字幕、Logo、水印、UI、文字框或游戏按钮。文字与 UI 由 Godot 实现。
10. 最终交付必须说明：新增了什么、文件路径、使用了什么生成工具、哪些已验收、哪些待确认、是否有第一周目剧透风险。

---

## 1. 游戏美术定位

### 1.1 一句话定位

一款以**温馨与沉重并存**为基调的东方奇幻叙事游戏。玩家扮演一名刚入职的实习小鬼差，在轻松甚至荒诞的地府日常中，见证亡灵的选择、因果与轮回；故事通过 Q 版 3D 探索、精美 2D 人物立绘和电影感剧情 CG 呈现。

### 1.2 三层视觉表现

| 层级 | 用途 | 推荐表现 | 生产优先级 |
|---|---|---|---|
| A. Q 版 3D | 主角在家、阎罗殿等场景中移动与互动 | 圆润、精致、玩具感、可爱但不幼稚的原创 Q 版 3D | 高：先做主角和一个场景测试 |
| B. 2D 人物立绘 | 对话、表情、审判场景 | 精致东方幻想动画插画，半身或全身透明背景 | 高：第一章固定角色 |
| C. 2D 剧情 CG | 亡灵的生平、回忆、情绪高潮 | 电影感构图、细腻表情、层次光影；可搭配漫画分镜 | 高：按剧情节点制作 |

**重要原则：** 不是所有人物都需要 3D 化。主角是 Q 版 3D 可操作角色；大部分 NPC 和亡灵以 2D 立绘及 CG 表现。3D 场景不追求大地图，重点是小而完整、构图好、光线有氛围。

### 1.3 风格关键词

**中文关键词**

- 原创东方奇幻、国风幻想、日系动画叙事插画
- 温暖灯笼光、柔和体积雾、细腻环境光
- Q 版比例、圆润轮廓、精致玩具感、清晰剪影
- 视觉小说人物立绘、表情差分、电影感剧情 CG
- 温馨日常与沉重情绪反差、含蓄表达、非恐怖地府

**英文关键词（可直接放进图像模型提示词）**

- `original Chinese-inspired fantasy world`
- `stylized chibi 3D game character`
- `large head, compact body, rounded silhouette`
- `cozy stylized 3D environment`
- `anime visual novel character portrait`
- `expressive character face, consistent costume design`
- `cinematic anime story illustration`
- `emotional visual novel CG`
- `soft volumetric lighting, warm lantern glow`
- `misty atmosphere, painterly background`
- `wide cinematic composition, 16:9`
- `no text, no logo, no watermark`

不要把某一款现有游戏或某位画师的名字当作唯一风格指令。可以借鉴“Q 版比例、圆润程度、镜头语言”等抽象特征，但必须形成原创角色和原创美术设计。

---

## 2. 参考板说明

请查看：`art/chapter_01/reference/chapter1_style_board_v1.png`。下图为本项目第一版视觉方向拼板：

![第一章美术风格参考板](../art/chapter_01/reference/chapter1_style_board_v1.png)

这张图是本项目第一版视觉方向拼板，供 Claude 与美术生成工具理解整体气氛。它主要表达：

- Q 版小鬼差与小型地府场景的比例关系；
- 2D 立绘与 3D 探索场景并存；
- 阎罗殿的庄严、奈何桥的宁静、百世殿的神秘、主角家的温暖；
- 第一章 CG 应有的情绪跨度：荒诞、温暖、失落、催泪。

**参考板不是最终资产，也不是锁定设定。** AI 拼图中的中文可能有错字，细节可能不准确；不得将参考板里的文字、人物服饰和具体设计当作游戏内成品。

---

## 3. 场景范围：只保留四个

### 3.1 主角的家

**作用：** 开场、章节间休息、幽灵伙伴日常对话、从家里选择前往其他场景。

**画面关键词：** 小而温馨、木质家具、柔暖灯光、生活气息、轻微神秘感、可爱但不是现代公寓。

**必需空间：** 床铺与闹钟、门口、简单桌面、少量鬼差工作用品、幽灵伙伴常待的位置。第一版不需要做很多房间。

**图像提示词：**

> 一间原创东方奇幻世界中的小型鬼差住所，温馨而略带神秘感，木质家具、简单床铺、会响的旧式闹钟、工作令牌和小灯具，窗外有淡淡雾气和远处灯火，室内暖黄色灯光，精致 Q 版 3D 游戏场景，圆润卡通造型，干净清晰的游戏环境构图，适合角色自由移动的小型室内关卡，无人物，无文字，无 UI，16:9。
>
> `cozy stylized 3D Chinese fantasy room, small apprentice spirit-guide home, wooden furniture, simple bed, old alarm clock, warm lantern lighting, compact explorable game level, rounded stylized props, no character, no text, no UI, 16:9`

### 3.2 阎罗殿

**作用：** 第一章最重要的剧情舞台。亡灵报到、上司收钱、阎罗王审批、主角接收任务，以及故事后段的再次审判都在这里发生。

**画面关键词：** 庄严、宽阔但不是巨大迷宫、深红木色、黛青、少量金色、案桌、卷宗、令牌、灯笼、秩序感。可带一点官僚衙门的幽默气质，但不能像恐怖鬼屋。

**空间需求：** 一个主要审判厅、阎罗王高台、上司办公/收卷宗位置、亡灵等候位置。第一章可以用同一个场景，通过镜头和角色站位表现不同剧情。

**图像提示词：**

> 原创东方地府阎罗殿内部，小型但庄严的古代审判大厅，深红木结构、黛青石材、克制的金色装饰，中央审判案桌，后方较高的阎罗王座席，两侧有卷宗、灯笼和木质屏风，空气中有轻微薄雾，温暖灯火与冷色环境光形成对比，精致 stylized 3D 游戏场景，清晰可读的空间布局，适合 Q 版角色在其中行走和对话，无角色，无文字，无 UI，16:9。
>
> `stylized 3D Chinese underworld judgment hall, original ancient Chinese architecture, dark red wood, deep teal stone, restrained antique gold accents, judge desk, raised throne platform, scroll shelves, warm lanterns, subtle mist, readable compact game level, no characters, no text, no UI, 16:9`

### 3.3 奈何桥

**作用：** 亡灵投胎、孟婆煮汤、主角送亡灵离开。它是情绪场景，不需要复杂玩法。

**画面关键词：** 安静、雾蓝、青灰、淡金灯光、河面反光、桥、汤摊、柔雾、离别感。避免血腥、恐怖、过度阴森。

**图像提示词：**

> 原创东方奇幻地府奈何桥，古朴石桥横跨安静的雾色河流，桥边有孟婆的小汤摊和几盏温暖灯笼，远处只有朦胧轮回光影，蓝灰色夜雾与暖金灯火形成温柔对比，安静、神秘、带有离别感但不恐怖，精致 stylized 3D 游戏环境，适合小型剧情场景，无人物，无文字，无 UI，16:9。
>
> `stylized 3D Chinese fantasy Naihe Bridge, quiet misty river, small soup stall, warm golden lanterns, blue-grey atmosphere, peaceful and bittersweet farewell mood, gentle reflections, compact game environment, no horror, no characters, no text, no UI, 16:9`

### 3.4 百世殿

**作用：** 主角使用法器查看亡灵生平。主要承担 2D CG、漫画分镜或记忆画面的展示，不需要设计成复杂可探索的大地图。

**画面关键词：** 神秘、安静、靛蓝、淡金、记忆光点、卷轴或镜面、层次纵深。它可以是一个仪式感很强的房间。

**图像提示词：**

> 原创东方奇幻百世殿内部，一间安静神秘的记忆殿堂，靛蓝与淡金色为主，中央有用于查看亡灵生平的古老法器，周围悬浮少量微光记忆碎片、卷轴或半透明光幕，空间简洁、有仪式感，柔和体积光，精致 stylized 3D 游戏场景，适合角色站立互动，无人物，无文字，无 UI，16:9。
>
> `stylized 3D Chinese fantasy memory hall, indigo and pale gold palette, ancient memory artifact, a few floating glowing memory fragments, scrolls and translucent light panels, quiet mysterious atmosphere, elegant compact game room, no characters, no text, no UI, 16:9`

---

## 4. 第一章人物资产清单

### 4.1 主要固定角色

| 角色 | 建议表现 | 必备资产 | 备注 |
|---|---|---|---|
| 实习小鬼差（主角） | Q 版 3D 可操作角色；需要时可有 2D 对话头像 | 3D 正面/侧面/背面设定、基础待机/走路动作测试、头像 | 主角没有失忆；具体外形仍待用户验收 |
| 幽灵伙伴 | 先做 2D 立绘或简单漂浮 3D | 标准设定、常态/提醒/吐槽/神秘微笑等表情 | 陪伴主角；偶尔说出只有二周目才理解的话 |
| 上司 | 2D 半身立绘 | 标准立绘、冷笑、收钱时的假客气、严肃训人、装傻等表情 | 表面油滑、爱占便宜；权限边界和真实动机不要擅自补写 |
| 阎罗王 | 2D 半身或全身立绘 | 标准立绘、审判严肃、观察、宣判等表情 | 第一章主要负责最终审批 |
| 孟婆 | 2D 半身立绘 | 标准立绘、平静、看穿一切、收钱后若无其事等表情 | 不要过度做成恐怖老太太；具体年龄外貌待验收 |

### 4.2 第一章亡灵与动物角色

| 角色 | 建议表现 | 需要的表情/状态 |
|---|---|---|
| 富态中年老板 | 2D 立绘 | 得意、讨价还价、惊慌、愤怒、心虚 |
| 贫穷衰败的中年男人 | 2D 立绘 | 疲惫、悔恨、平静接受、疑惑 |
| 狗（富态老板第一世） | 2D CG/记忆画面 | 傲慢、拒绝亲近、冷漠、流浪状态 |
| 青牛 | 2D CG/记忆画面 | 温顺、勤劳、守护、倒下后的安静状态 |
| 青牛魂 | 2D 立绘 | 青灰色、略带半透明的牛魂，不恢复人形；温和、低落、有些愧疚 |
| 农家三口（农夫、农妇、女儿） | 2D CG 配角 | 现代中国农村；珍惜青牛、惊慌、悲伤告别。设定见 `docs/ch01_character_profiles.md` |
| 老夫妻 | 2D CG/记忆画面 | 收养孩子时的温柔、劳累、衰老 |
| 第二世的男人 | 可复用贫穷男人的部分人物特征，但需独立年龄阶段设计 | 婴儿/青年/中年阶段可用分镜蒙太奇，不必全部做独立立绘 |

**资产控制原则：** 亡灵角色优先立绘复用；动物和人生回忆优先通过 CG 表现。除非后续玩法确实需要移动，不要把狗、青牛、农民、老夫妻全部建成 3D 游戏角色。

---

## 5. 第一章剧情与剧透控制

### 5.1 开场不能改成失忆剧情

开场流程：

1. 闹钟响，把主角吵醒。
2. 幽灵伙伴提醒主角：今天是实习报道/上班的日子。
3. 主角慌忙起床，收拾令牌与工作用品。
4. 主角冒冒失失赶到阎罗殿。
5. 上司臭骂主角迟到，主角开始第一天工作。

主角知道自己是谁、知道自己是实习小鬼差，也知道今天要上班。不要使用“失去记忆”“醒来不认识自己”“寻找身世”等桥段。

### 5.2 第一周目与第二周目的信息边界

**第一周目：**

- 主角是实习小鬼差，第一次在阎罗殿旁观审批；暂时没有独立引渡任务。
- 玩家见到富态老板与贫穷男人，了解他们选择投胎的过程。贫穷男人主动请求去十八层地狱赎罪，只说"生前做错过一件事"，被上司以天庭投胎指标拒绝后投胎做牛（立绘 + 对话，不做 CG；对白见 `docs/ch01_story_first_loop.md`）。
- 可以看到富态老板成为狗后的表层经历，以及它最终被主角引渡回地府。
- 可以完整看到贫穷男人成为青牛后这一世的经历：农家主人一家善待青牛、青牛日常劳作、为救主人挡刀、青牛死亡、主人一家为它烧纸钱。第一周目可以让玩家看到青牛这一世的善良和牺牲。
- 狗向青牛借纸钱，随后第二次投胎做人；它被老夫妻收养、长大后好逸恶劳、卖祖宅炒股发财、成家生子后暴毙，回到阎罗殿接受审判。
- 男人听到自己的儿子是青牛转世、财富归还因果债务的说法。第一周目主角没有返回阎罗殿查看青牛，直到此时才知道这件事。
- 上司把男人送去奈何桥；本轮孟婆最终给它喝孟婆汤。

**第二周目才揭示，第一周目不得解释：**

- 贫穷男人/青牛在更早以前究竟犯过什么罪孽，以及他主动要求赎罪的完整原因。
- 青牛真正的隐藏经历、隐藏动机或尚未公开的因果。
- 男人第二次投胎后，青牛为什么不再出现在阎罗殿。
- 青牛与男人的轮回关系中尚未解释的关键真相。
- 幽灵伙伴那些奇怪话语背后的真实含义。

> **正式设定（用户确认，2026-12-02 第三版，取代此前的剧情边界提醒）：**
>
> - 青牛成为牛之后这一世的经历全部属于第一周目，CH01_CG_005～007 正常制作。农家为现代中国农村的一家三口（农夫、农妇、女儿）。
> - 贫穷男人主动请求去十八层地狱赎罪属于第一周目，但只表现愧疚和赎罪意愿。第一周目不揭示青牛成为牛之前的人生，也不揭示它为什么主动要求赎罪。
> - 天庭因人间生育率下降、香火减少，对地府下达投胎指标；人道名额有限，畜生道也作为分流渠道。这是第一周目的正式世界观，也解释了为什么两个男人都必须投胎。
> - 第一周目与第二周目中，青牛最终都会投胎成为富态男人的儿子。
> - 第一周目可以出现青牛借钱给狗、与狗交流、后来消失等表面事件，保留悬念。
> - 青牛成为牛之前的人生与第二周目轮回点事件记录在 `docs/second_loop_locked/`。第一周目的 CG、立绘、对话和提示词不得引用该目录中的任何内容。

### 5.3 幽灵伙伴的伏笔台词

可以在第一周目自然散落少量短句，不要连续解释：

- 「有些事情啊，第一次看不明白也没关系。」
- 「等你真的经历过一次，就知道哪里不对劲了。」

表现方式建议：幽灵伙伴说完后轻轻飘走、转移话题，或者露出一瞬间难以读懂的表情。不要配神秘反派式特写，不要用画面直接说明它知道什么。

---

## 6. 第一章 CG 制作规划

不要给每句对话都生成一张 CG。优先制作能表达剧情转折、情绪变化和关键动作的画面。背景可以复用，局部镜头可通过 Godot 缩放、平移、遮罩、淡入淡出完成。

### 6.1 第一批建议制作（风格验证与垂直切片）

| 编号 | 画面内容 | 情绪/用途 | 第一周目可见？ |
|---|---|---|---|
| CH01_CG_001 | 富态老板在阎罗殿向上司递钱，贫穷男人在旁边等待 | 荒诞、建立地府职场氛围 | 是 |
| CH01_CG_002 | 狗成为有钱人家的宠物，却对主人和抚摸表现冷漠 | 讽刺、展示性格未变 | 是 |
| CH01_CG_003 | 狗看见孩子被人贩子盯上，却选择冷眼旁观（不画暴力细节） | 道德选择、关键转折 | 是 |
| CH01_CG_004 | 狗被赶出家门，成为流浪狗 | 失落、后果 | 是 |
| CH01_CG_005 | 青牛在农家劳作，农户一家把它当家人照顾 | 温暖、建立反差 | 是 |
| CH01_CG_006 | 夜间青牛冲上前保护牛主人，画面表现动作瞬间，不呈现血腥伤口 | 情感高潮 | 是 |
| CH01_CG_007 | 青牛死亡，牛主人一家围着青牛悲伤告别并为它烧纸钱 | 催泪、章节重点 | 是 |
| CH01_CG_008 | 男人成为人后被老夫妻收养；可用一张暖色回忆图或漫画蒙太奇 | 温暖但埋下后续落差 | 是 |

### 6.2 后续补完的第一章 CG

- CH01_CG_009：老夫妻年老、男人仍然好逸恶劳的时间蒙太奇。
- CH01_CG_010：男人炒股发财、成家，给孩子起名时突然暴毙。
- CH01_CG_011：男人回到阎罗殿，质问上司为何刚发财就死。
- CH01_CG_012：最终审判与奈何桥送别。

### 6.3 第二周目专属资产（先登记，不生成）

统一使用 `NG2_CH01_` 前缀登记。现阶段只建立占位清单，不生成完整 CG，不写画面揭示内容。待用户确定第二周目完整剧情后再制作。

> 2026-12-02 更新：用户已确定青牛相关的第二周目剧情。剧情文档在 `docs/second_loop_locked/`，资产登记与提示词草稿在 `art/chapter_01/cg/second_loop_locked/`。仍然暂不生成图片。

---

## 7. 可复制的 AI 出图提示词

下列提示词是“基准提示词”。实际生成时，把人物参考图、场景参考图和本次镜头内容一起提供给模型。若模型支持参考图权重、角色参考或风格参考，优先使用已经验收的参考图。

### 7.1 统一 2D 立绘风格前缀

> 原创东方奇幻视觉小说人物立绘，精致日系动画与东方服饰审美融合，细腻干净的线条与柔和绘画质感，人物结构准确，五官和年龄特征清晰，表情有戏，服装细节精致但不过度堆砌，柔和的角色补光，完整半身像，人物居中，透明背景，不带文字、不带 UI、不带水印。保持角色参考图中的脸型、发型、年龄、服装剪裁、颜色和配饰完全一致，只改变本次指定的表情和姿势。
>
> `original Chinese fantasy anime visual novel character portrait, refined anime illustration, expressive face, clean linework, painterly shading, consistent facial features and costume, half-body portrait, centered composition, transparent background, no text, no UI, no watermark, preserve the exact approved character design`

### 7.2 统一剧情 CG 风格前缀

> 原创东方奇幻叙事游戏剧情 CG，精致动画电影质感，细腻人物表情和肢体语言，电影分镜式构图，前景、中景、背景有清晰层次，光影服务于情绪，温暖与冷色环境光自然融合，画面完整、可作为视觉小说全屏 CG，16:9 横构图。严格沿用人物参考图，不改变角色脸型、年龄、发型、衣服和动物外观。画面中不出现文字、对白框、字幕、Logo、水印或游戏 UI。
>
> `original Chinese fantasy cinematic anime story CG, emotional visual storytelling, expressive body language, cinematic composition, layered foreground midground background, nuanced lighting, 16:9 widescreen, preserve approved character designs, no text, no speech bubbles, no subtitle, no logo, no watermark, no UI`

### 7.3 统一 Q 版 3D 角色前缀

> 单个原创 Q 版 3D 游戏角色，头大身小，圆润可爱但不幼稚，清楚的轮廓和可读的服装结构，材质精致、颜色克制，适合第三人称斜视角小型 RPG 场景。角色自然站立，双脚完整落地，双手和身体结构正确，干净中性背景，柔和棚拍灯光。只生成一个角色，不要角色拼图，不要多视角合成，不要文字。
>
> `one original stylized chibi 3D game character, large head and compact body, rounded readable silhouette, polished game-ready look, appealing but not childish, clean costume shapes, neutral standing pose, both feet visible, correct anatomy, soft studio lighting, plain background, one character only, no collage, no text`

### 7.4 主角小鬼差概念探索

> 一个原创东方地府的实习小鬼差，Q 版 3D 游戏角色，身材小巧、头部比例较大，带有非人类幽灵气质但不恐怖，穿着适合地府基层工作人员的简洁制服，携带工作令牌与小型引魂灯，外观体现冒失、认真、略可爱的性格。全身正面站立，设计清晰，纯净背景。服装颜色、帽子、发型和具体五官仍属于概念探索，请生成 3 个差异明确但都符合世界观的设计方案，不要把三人合成一张角色。
>
> `original chibi 3D apprentice ghost guide, small non-human spirit clerk, cute but not childish, simple underworld uniform, work token and small guiding lantern, slightly clumsy and earnest personality, full body front view, clean studio background, original design exploration, no existing franchise imitation`

### 7.5 幽灵伙伴概念探索

> 一个长期陪伴实习小鬼差的幽灵伙伴，体型小巧、能够漂浮，形态友善而有一点神秘感，不恐怖、不邪恶；表情可以从活泼提醒转为短暂深沉。设计应简洁、剪影容易识别，适合 2D 立绘或简单 3D 漂浮模型。先探索外观，不添加文字或复杂背景。
>
> `small floating ghost companion, friendly and whimsical with a subtle mysterious quality, simple memorable silhouette, expressive face, soft ethereal glow, original Chinese fantasy game character, no horror, no text`

### 7.6 上司立绘概念

> 东方地府基层主管/引渡事务上司，成年男性形象，外表看起来熟悉官场规则、油滑圆通，训斥实习生时严厉，收受贿赂时又能摆出假客气，整体带一点黑色幽默但不能变成纯反派。原创东方幻想服装，角色半身立绘，表情自然，透明背景。年龄、脸型、发型、服装细节先生成概念方案，待用户确认后锁定。
>
> `Chinese fantasy underworld supervisor, middle-aged male official, streetwise and bureaucratic, stern when scolding an intern, falsely polite when taking a bribe, subtle dark humor, original costume, half-body visual novel portrait, transparent background`

### 7.7 阎罗王立绘概念

> 东方地府的阎罗王，庄严、克制、有威严，不是夸张怪物，也不是恐怖形象。服装具有东方古代审判者气质，少量深红与暗金细节，脸部有丰富而克制的表情，能表现审判时的公正与压力。半身或坐姿全身立绘，透明背景。
>
> `dignified Yanluo King, original Chinese underworld judge, authoritative and restrained, ancient Chinese ceremonial robe, dark red and antique gold details, wise expressive face, elegant visual novel character art, no horror`

### 7.8 孟婆立绘概念

> 东方地府奈何桥边的孟婆，气质平静、温和、阅历深，似乎什么都看在眼里，偶尔会露出心照不宣的微笑。避免恐怖老太太套路，服饰应有原创东方古典气质，半身立绘，透明背景。
>
> `Meng Po, calm and perceptive keeper of the underworld soup stall, warm but enigmatic, subtle knowing smile, original Chinese fantasy costume, elegant anime visual novel portrait, no horror stereotypes`

### 7.9 富态中年老板立绘

> 一个中年男性亡灵，生前是有钱有势的工程老板，体态富态，衣着昂贵讲究，神情自信、精明、习惯用钱解决问题，笑容里带着轻视。需要能表现得意、讨价还价、惊慌和恼怒等表情。不要把“有钱”做成滑稽丑角；人物应有现实可信度。半身立绘，透明背景。
>
> `wealthy middle-aged construction tycoon, stout but well-groomed, expensive tailored clothing, confident entitled expression, shrewd eyes, used to solving problems with money, Chinese fantasy visual novel character portrait, transparent background`

### 7.10 贫穷衰败的中年男人立绘

> 一个衣着朴素、略显破旧、面容疲惫的中年男性亡灵，神情有愧疚和长期劳累留下的沉重感，但不能画成坏人或纯粹可怜的符号。他有克制、愿意承担责任的一面。半身立绘，透明背景。具体罪孽和过去经历尚未公开，不要在服装或道具上画出暗示性线索。
>
> `worn and weary middle-aged man, modest old clothes, tired face, remorseful and restrained expression, dignity beneath hardship, Chinese fantasy visual novel portrait, do not imply or invent his undisclosed past crime`

### 7.11 狗的第一世 CG：富贵家庭中的宠物狗

> 一只外表健康漂亮的宠物狗生活在富裕家庭的精致客厅中，主人给它准备昂贵的狗窝和食物，正想亲近它，但狗冷漠地扭过头，不愿意服从或回应。画面带一点讽刺意味，狗的眼神显得傲慢而不耐烦，环境富裕但气氛略冷。原创动画电影质感，16:9，无文字。
>
> `beautiful pet dog in a wealthy modern home, luxury dog bed and food, owner gently reaching out, dog turns away with aloof arrogant expression, subtle ironic mood, cinematic anime story CG, 16:9, no text`

### 7.12 狗对孩子遇险袖手旁观的 CG

> 夜间住宅门口，一个孩子正被陌生人诱导离开，画面保持非暴力、非血腥，不描绘挣扎或伤害细节。前景的宠物狗已经看见异常，却冷漠地站在原地，没有吠叫也没有阻止；远处能看到屋内或街道灯光。构图重点是狗的冷漠与事件的危险感，而不是展示犯罪过程。原创动画电影质感，16:9。
>
> `nighttime residential entrance, a child being lured away by a suspicious stranger, non-graphic and non-violent depiction, foreground pet dog notices but remains indifferent and does not bark, emotional moral turning point, cinematic anime CG, no injury, no graphic content, 16:9`

### 7.13 青牛在农家被善待的表层 CG

> 一头温顺结实的青牛在朴素的农家院落里休息，农户一家给它添水添草、轻轻抚摸它，环境有田地、木屋和傍晚暖光。青牛虽然需要劳作，但与这一家人有深厚的信任。画面温暖、安静、朴素，原创东方乡村动画电影质感，16:9。只表现目前已知的表层生活，不添加任何隐藏身份、前世罪孽或第二周目真相。
>
> `gentle sturdy blue-grey ox in a humble Chinese countryside farmhouse, farmer family caring for it with water and hay, trust and warmth, rice fields and wooden house at sunset, cinematic anime story CG, show only the known surface life, no hidden backstory clues, 16:9`

### 7.14 青牛挡刀救人的表层 CG

> 夜晚的农家院落，一名盗贼持刀威胁牛主人，青牛从侧面冲上前挡在主人身前，动作瞬间紧张而有力量。画面重点表现保护、牺牲和牛主人震惊的表情，不出现血腥伤口，不夸张暴力。东方乡村夜色，灯笼暖光与冷色夜雾对比，电影感动画 CG，16:9。不要揭示青牛隐藏的过去。
>
> `nighttime rural Chinese courtyard, a thief threatens the farmer, a loyal blue-grey ox rushes between them to protect its owner, dramatic protective action, no gore, no visible wound, lantern light against cool night mist, emotional cinematic anime CG, no hidden backstory clues, 16:9`

### 7.15 共用反向提示词

> 不要文字、不要乱码、不要字幕、不要对白气泡、不要水印、不要 Logo、不要 UI、不要多余人物、不要重复肢体、不要多只动物、不要畸形手脚、不要错误的五官、不要随意改变人物服装、不要随意改变动物毛色或体型、不要恐怖血浆、不要过度阴暗、不要照片写实风、不要低清晰度、不要把多个镜头拼成一张图（除非明确要求漫画分镜）。
>
> `no text, no gibberish, no subtitles, no speech bubbles, no watermark, no logo, no UI, no duplicate characters, no extra limbs, no deformed hands, no inconsistent costume, no changed animal markings, no gore, no photorealism, no low resolution, no collage unless explicitly requested`

---

## 8. 资产制作顺序与验收

### 阶段 A：先验证画风（不要批量生产）

第一轮只做三项：

1. 主角小鬼差：一张正式的角色概念图，确认 Q 版比例、服装方向和识别特征。
2. 阎罗殿：一张 3D 场景概念图或灰盒场景截图，确认主角放进去的比例与空间感。
3. 一张第一章剧情 CG：建议先做“富态老板成为宠物狗后，对主人冷漠”的画面，验证 2D CG 画风和人物一致性。

三项通过用户验收后，才开始批量做角色和 CG。

### 阶段 B：锁定固定角色

顺序：主角 → 幽灵伙伴 → 上司 → 阎罗王 → 孟婆。每个角色先通过标准设定图，再做表情差分。不要先生成大量表情再倒推角色长相。

### 阶段 C：四个场景

顺序：主角家 → 阎罗殿 → 奈何桥 → 百世殿。第一版只需可读、可交互、气氛正确；不要为装饰物花费大量时间。

### 阶段 D：第一章 CG

按第 6 节清单分批制作。每张 CG 必须在文件名或资产表中标记 `FIRST_LOOP` 或 `SECOND_LOOP_ONLY`。

### 验收检查表

- [ ] 同一角色不同图片中的脸型、发型、年龄、服装与配饰一致。
- [ ] Q 版主角在 3D 场景中比例合理，轮廓清晰。
- [ ] 3D 场景可用于角色移动，不是只能看的概念画。
- [ ] 立绘背景透明，边缘没有明显白边或杂色。
- [ ] CG 画幅统一，重要主体不贴边，适合 16:9 展示。
- [ ] CG 没有模型自动生成的对白、乱码、Logo 或水印。
- [ ] 第一周目资产没有揭露第二周目的青牛秘密。
- [ ] 尚未确认的剧情内容没有被 AI 擅自补完。
- [ ] 通过 Godot 实际导入测试，而不是只在图片预览中验收。

---

## 9. 推荐 GitHub 目录结构

请结合现有仓库结构调整，不要为了套用目录而搬动已有文件。建议新增：

```text
art/
  chapter_01/
    reference/
      chapter1_style_board_v1.png
    characters/
      protagonist/
      ghost_companion/
      supervisor/
      yanluo_king/
      meng_po/
      rich_man/
      poor_man/
      dog/
      ox/
      farmer_family/
    environments/
      protagonist_home/
      yanluo_hall/
      naihe_bridge/
      baishi_hall/
    cg/
      first_loop/
      second_loop_locked/
    ui/
    prompts/
    reports/
```

命名建议：

- 角色设定：`CH01_CHAR_PROTAGONIST_SHEET_v01.png`
- 场景概念：`CH01_ENV_YANLUO_HALL_CONCEPT_v01.png`
- 第一周目 CG：`CH01_CG_002_FIRST_LOOP_DOG_LUXURY_HOME_v01.png`
- 二周目占位：`CH01_NG2_CG_001_LOCKED_PLACEHOLDER.md`

每个正式资产保留生成源提示词或简短生成记录，至少注明：使用的参考图、生成工具、版本、修改次数、验收状态。未经验收的图放在 `drafts` 或 `candidate` 子目录，不要覆盖 `approved` 资产。

---

## 10. 交给 Claude 的可复制执行任务

请复制以下内容给 Claude：

> 请阅读 `docs/第一章_AI美术风格与资产制作说明.md` 及其引用的参考板图片。请严格遵守文档，只针对第一章建立 AI 美术生产流程，不扩写后续章节。
>
> 第一步不要批量生成素材。请先检查仓库现有目录与 Godot 项目结构，提出最小化的资产落地方案，不要移动或覆盖已有文件。
>
> 然后只准备三个风格验证资产的生产任务：
> 1. 主角小鬼差 Q 版 3D 角色概念；
> 2. 阎罗殿 3D 场景概念/灰盒；
> 3. 富态老板变成宠物狗后，在富裕家庭中冷漠拒绝主人的第一章剧情 CG。
>
> 如果当前 Claude 网页/GitHub 工作流没有实际图像生成工具或无法直接写入二进制图片，请不要声称已经生成图片。请先产出可复制的图像提示词、资产清单和目录结构；图片生成完成后再由我提供或上传。
>
> 请特别保护第一周目/第二周目的信息边界：主角没有失忆；青牛隐藏罪孽、男人第二次投胎后青牛为什么不在场等真相只属于第二周目，第一周目不准用画面、台词或提示词提前揭示。贫穷男人具体罪孽尚未定稿，不得自行编造。
>
> 完成后提交一份 `art/chapter_01/reports/ART_PRODUCTION_STATUS.md`，列出资产编号、用途、状态（待生成/候选/待验收/已验收）、文件路径、提示词和剧透等级。只有真实存在并通过检查的文件才能标为已完成。提交 GitHub 前请先检查变更清单，不要删除或覆盖旧资产。

---

## 11. 当前待用户确认事项

这些问题不阻止第一轮风格测试，但在正式锁定角色前需要确认：

- 主角具体外观：帽子/发型/服装颜色/是否有明显幽灵特征。
- 幽灵伙伴的具体形态：小型人形幽灵、团子状幽灵，还是其他原创形象。
- 上司的性别、年龄、发型、服装与外貌特征。
- 阎罗王与孟婆的最终造型。
- ~~第一周目中青牛表层人生展示到什么程度~~：已确认，见 5.2 节正式设定。
- ~~贫穷男人前世具体罪孽~~：已确认，属于第二周目，记录在 `docs/second_loop_locked/`，第一周目资产不得引用。

**当前最优先目标：不是做完第一章所有图片，而是用主角、阎罗殿、一张剧情 CG 验证整套美术方向。**
