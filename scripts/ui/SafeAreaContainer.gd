class_name SafeAreaContainer
extends MarginContainer

## Automatically applies safe-area margins for punch-hole cameras,
## notches, and rounded corners on mobile (Android/iOS, e.g. Poco X6 Pro 20:9),
## while keeping clean base padding on Desktop windows.

@export var base_padding: int = 10

func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

func _apply_safe_area() -> void:
	if not OS.has_feature("mobile"):
		_set_margins(base_padding, base_padding, base_padding, base_padding)
		return

	var screen_size := DisplayServer.screen_get_size()
	var safe_rect := DisplayServer.get_display_safe_area()
	var win_size := get_viewport_rect().size

	if screen_size.x <= 0 or screen_size.y <= 0 or win_size.x <= 0:
		_set_margins(base_padding, base_padding, base_padding, base_padding)
		return

	var scale_x := win_size.x / float(screen_size.x)
	var scale_y := win_size.y / float(screen_size.y)

	var left := maxi(base_padding, int(safe_rect.position.x * scale_x))
	var top := maxi(base_padding, int(safe_rect.position.y * scale_y))
	var right := maxi(base_padding, int((screen_size.x - safe_rect.end.x) * scale_x))
	var bottom := maxi(base_padding, int((screen_size.y - safe_rect.end.y) * scale_y))

	_set_margins(left, top, right, bottom)

func _set_margins(left: int, top: int, right: int, bottom: int) -> void:
	add_theme_constant_override("margin_left", left)
	add_theme_constant_override("margin_top", top)
	add_theme_constant_override("margin_right", right)
	add_theme_constant_override("margin_bottom", bottom)
