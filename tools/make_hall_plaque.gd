extends SceneTree
## 生成阎罗殿牌匾贴图：黑漆底、双道细金线内框、正楷金字「阎罗殿」（上亮下暗的金色，带一点压暗的投影）。
## 字不用概念图上的字，用开源字体重新排。
##
## 用法（要有显示环境，不能加 --headless）：
##   godot --path . -s res://tools/make_hall_plaque.gd -- <字体.ttf>
## 字体：LXGW WenKai Medium（霞鹜文楷 v1.530，SIL Open Font License 1.1，https://github.com/lxgw/LxgwWenKai）。
## 字体文件很大（25 MB），不进仓库；生成的 PNG 进仓库。规范见 docs/production/YANLUO_HALL_SPEC.md。

const TEXT := "阎罗殿"
const SIZE := Vector2i(1764, 472)        # 牌匾正面 2.69 × 0.72 米的比例（2026-12-12 精修后）；长宽都是 4 的倍数，方便 VRAM 压缩
const OUT := "res://art/chapter_01/environments/yanluo_hall/textures/CH01_ENV_YANLUO_HALL_PLAQUE_v01.png"
const FONT_SIZE := 300
const GLYPH_GAP := 80                    # 字间距（像素）
const BG := Color(0.06, 0.055, 0.065)     # 和 location_builder.gd 的 BLACK_LACQUER 一致
const GOLD_TOP := Color(0.92, 0.76, 0.42)
const GOLD_BOTTOM := Color(0.64, 0.47, 0.2)
const LINE := Color(0.6, 0.46, 0.2)       # DARK_GOLD
const SHADOW := Vector2i(4, 5)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("用法：godot --path . -s res://tools/make_hall_plaque.gd -- <字体.ttf>")
		quit(1)
		return
	_run.call_deferred(args[0])


func _run(font_path: String) -> void:
	var font := FontFile.new()
	if font.load_dynamic_font(font_path) != OK:
		push_error("读不了字体：%s" % font_path)
		quit(1)
		return
	var fv := FontVariation.new()
	fv.base_font = font
	fv.spacing_glyph = GLYPH_GAP
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = SIZE
	vp.add_child(bg)
	var l := Label.new()
	l.text = TEXT
	l.add_theme_font_override("font", fv)
	l.add_theme_font_size_override("font_size", FONT_SIZE)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = SIZE
	vp.add_child(l)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var mask := vp.get_texture().get_image()
	# 字的实际外框，用来把字摆到正中（Label 按行高居中，汉字会略偏上）
	var lo := Vector2i(SIZE.x, SIZE.y)
	var hi := Vector2i(-1, -1)
	for y in SIZE.y:
		for x in SIZE.x:
			if mask.get_pixel(x, y).r > 0.5:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	if hi.x < 0:
		push_error("字没画出来（字体里没有这几个字？）")
		quit(1)
		return
	var off := SIZE / 2 - (lo + hi) / 2
	var top := lo.y + off.y
	var bottom := hi.y + off.y
	var img := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
	var c := Vector2(SIZE) / 2.0
	for y in SIZE.y:
		for x in SIZE.x:
			var d := (Vector2(x, y) - c) / c
			var col := BG * (1.12 - 0.22 * clampf(d.length_squared(), 0.0, 1.0))      # 中间略亮、四边略暗
			col.a = 1.0
			if _on_frame(x, y, 24, 6) or _on_frame(x, y, 38, 2):                     # 双道金线内框
				col = LINE.darkened(0.12)
			var s := _mask(mask, x - off.x - SHADOW.x, y - off.y - SHADOW.y)
			col = col.lerp(Color(0.01, 0.01, 0.012), s * 0.85)
			var t := _mask(mask, x - off.x, y - off.y)
			if t > 0.0:
				var g := GOLD_TOP.lerp(GOLD_BOTTOM, clampf(float(y - top) / float(bottom - top), 0.0, 1.0))
				col = col.lerp(g, t)
			img.set_pixel(x, y, col)
	var out_abs := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())
	img.save_png(out_abs)
	print("[plaque] 字外框 %s–%s，偏移 %s，已存 %s" % [lo, hi, off, OUT])
	quit()


static func _mask(m: Image, x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= m.get_width() or y >= m.get_height():
		return 0.0
	return m.get_pixel(x, y).r


## 离图边 inset 像素、宽 w 像素的一圈线
static func _on_frame(x: int, y: int, inset: int, w: int) -> bool:
	var inside_outer := x >= inset and y >= inset and x < SIZE.x - inset and y < SIZE.y - inset
	var inside_inner := x >= inset + w and y >= inset + w and x < SIZE.x - inset - w and y < SIZE.y - inset - w
	return inside_outer and not inside_inner
