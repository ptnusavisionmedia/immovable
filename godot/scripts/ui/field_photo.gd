extends Control
## Foto dari regu depan: potongan peta di sekitar titik jatuh yang sebenarnya, hitam-putih.

const Ballistics := preload("res://scripts/ballistics.gd")
const VIEW := Vector2(150, 84)
const SHEET := Vector2(700, 480)
const FILM := "shader_type canvas_item;
void fragment() {
	float g = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = vec3(clamp((g - 0.5) * 1.35 + 0.5, 0.0, 1.0) * 0.82);
}"

var texture: Texture2D = load("res://assets/map.png")
var at := Vector2.ZERO
var goal := Vector2.ZERO
var radius := 10.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	var film := Shader.new()
	film.code = FILM
	var paint := ShaderMaterial.new()
	paint.shader = film
	material = paint
	resized.connect(func(): custom_minimum_size = Vector2(0, roundf(size.x * VIEW.y / VIEW.x)))


func show_shot(shot: Dictionary, def: Dictionary) -> void:
	at = Ballistics.to_map(shot.impact)
	goal = Vector2(def.target[0], def.target[1])
	radius = def.radius / 10.0
	queue_redraw()


func _draw() -> void:
	var k := size.x / VIEW.x
	var origin := at - VIEW / 2.0
	draw_rect(Rect2(Vector2.ZERO, size), Color("#777777"))
	draw_texture_rect(texture, Rect2(-origin * k, SHEET * k), false)
	var target := (goal - origin) * k
	draw_circle(target, radius * k, Color(1, 1, 1, 0.2))
	for i in 24:
		draw_arc(target, radius * k, TAU * i / 24.0, TAU * (i + 0.6) / 24.0, 4, Color.BLACK, 1.5 * k, true)
	var hit := (at - origin) * k
	draw_circle(hit, 5.0 * k, Color("#111111"))
	draw_arc(hit, 5.0 * k, 0.0, TAU, 32, Color.WHITE, 1.2 * k, true)
	for way in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(hit + way * 3.0 * k, hit + way * 9.0 * k, Color.WHITE, 1.4 * k, true)
	draw_line(Vector2(6, VIEW.y - 6) * k, Vector2(26, VIEW.y - 6) * k, Color("#0a0a0a"), 2.5 * k)
