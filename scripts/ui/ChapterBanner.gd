class_name ChapterBanner
extends CanvasLayer

## Cinematic chapter transition card shown briefly when entering a campaign map.
## Displays the chapter illustration (if generated) with Roman numeral title & subtitle.

const CHAPTER_DATA := {
	1: {"roman": "I", "es": "Bosque de Oakhaven", "en": "Oakhaven Woods", "sub_es": "Donde el silencio guarda las primeras sombras", "sub_en": "Where silence guards the first shadows"},
	2: {"roman": "II", "es": "El Pantano Susurrante", "en": "Whispering Mire", "sub_es": "Niebla antigua y raíces corruptas", "sub_en": "Ancient fog and corrupted roots"},
	3: {"roman": "III", "es": "Catacumbas Olvidadas", "en": "Forgotten Catacombs", "sub_es": "Tumbas de reyes que nunca descansaron", "sub_en": "Tombs of kings who never rested"},
	4: {"roman": "IV", "es": "Criptas Hundidas", "en": "Sunken Crypts", "sub_es": "Ecos de acero bajo piedra húmeda", "sub_en": "Echoes of steel beneath damp stone"},
	5: {"roman": "V", "es": "Plaga Esmeralda", "en": "Emerald Blight", "sub_es": "Esporas que devoran la luz", "sub_en": "Spores that devour the light"},
	6: {"roman": "VI", "es": "Abadía del Reloj", "en": "Clockwork Abbey", "sub_es": "Engranajes rotos miden el fin", "sub_en": "Broken gears count down the end"},
	7: {"roman": "VII", "es": "Forjas de Magma", "en": "Magma Forges", "sub_es": "El corazón ardiente del reino caído", "sub_en": "The burning heart of a fallen realm"},
	8: {"roman": "VIII", "es": "El Bastión Quebrado", "en": "Broken Bastion", "sub_es": "Bajo lluvia eterna resiste la guardia", "sub_en": "Beneath endless rain the watch endures"},
	9: {"roman": "IX", "es": "Murallas de Ceniza", "en": "Ashen Ramparts", "sub_es": "Tormentas sobre la última frontera", "sub_en": "Storms over the final frontier"},
	10: {"roman": "X", "es": "La Ciudadela de Vaeloria", "en": "Citadel of Vaeloria", "sub_es": "El trono aguarda tu veredicto", "sub_en": "The throne awaits your judgment"}
}

var _overlay: ColorRect = null
var _dismissed: bool = false

static func show_for_map(parent: Node, map_idx: int) -> ChapterBanner:
	var b := ChapterBanner.new()
	b.layer = 60
	parent.add_child(b)
	b._build(clampi(map_idx, 1, 10))
	return b

func _build(map_idx: int) -> void:
	var info: Dictionary = CHAPTER_DATA.get(map_idx, CHAPTER_DATA[1])
	var is_es := TranslationServer.get_locale().begins_with("es")

	_overlay = ColorRect.new()
	_overlay.color = Color(0.02, 0.015, 0.03, 0.94)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	var img_path := "res://assets/sprites/chapters/chapter_%02d.png" % map_idx
	if ResourceLoader.exists(img_path):
		var bg := TextureRect.new()
		bg.texture = load(img_path) as Texture2D
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.modulate = Color(0.72, 0.68, 0.76, 0.55)
		_overlay.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	center.add_child(vbox)

	var rom := Label.new()
	rom.text = "— %s —" % String(info["roman"])
	rom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rom.add_theme_font_size_override("font_size", 20)
	rom.add_theme_color_override("font_color", Color(0.95, 0.78, 0.32))
	rom.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.02))
	rom.add_theme_constant_override("outline_size", 4)
	vbox.add_child(rom)

	var title := Label.new()
	title.text = String(info["es" if is_es else "en"])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86))
	title.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.02))
	title.add_theme_constant_override("outline_size", 6)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = String(info["sub_es" if is_es else "sub_en"])
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.82, 0.78, 0.72))
	sub.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.02))
	sub.add_theme_constant_override("outline_size", 3)
	vbox.add_child(sub)

	_overlay.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_dismiss()
		elif ev is InputEventScreenTouch and ev.pressed:
			_dismiss()
	)

	# Auto fade out after 2.1s
	_overlay.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_overlay, "modulate:a", 1.0, 0.35)
	tw.tween_interval(1.75)
	tw.tween_callback(_dismiss)

func _dismiss() -> void:
	if _dismissed:
		return
	_dismissed = true
	if _overlay == null:
		queue_free()
		return
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(_overlay, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)
