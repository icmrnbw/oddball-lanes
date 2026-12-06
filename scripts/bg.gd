extends ColorRect
## Full-screen animated page background.
func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bg.gdshader")
	material = m
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(func(): m.set_shader_parameter("size", size))
	m.set_shader_parameter("size", size)
