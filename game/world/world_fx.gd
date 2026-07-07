class_name WorldFx
extends Object

## 월드 공간 연출 헬퍼. 피해 숫자/골드 획득 등 떠오르는 텍스트.


## 폭발: 원이 퍼지며 사라진다.
static func explosion(host: Node, at: Vector2, radius: float, color := Color(1.0, 0.6, 0.25, 0.55)) -> void:
	var circle := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 20:
		points.append(Vector2.RIGHT.rotated(TAU * i / 20.0) * radius)
	circle.polygon = points
	circle.color = color
	circle.z_index = 45
	host.get_tree().current_scene.add_child(circle)
	circle.global_position = at
	circle.scale = Vector2.ONE * 0.25
	var tween := circle.create_tween()
	tween.tween_property(circle, "scale", Vector2.ONE, 0.18)
	tween.parallel().tween_property(circle, "modulate:a", 0.0, 0.3)
	tween.tween_callback(circle.queue_free)


## 레이저 빔: 잠깐 번쩍이고 사라지는 선.
static func laser_beam(host: Node, from: Vector2, to: Vector2, color := Color(1.0, 0.35, 0.35)) -> void:
	var line := Line2D.new()
	line.points = PackedVector2Array([from, to])
	line.width = 4.0
	line.default_color = color
	line.z_index = 45
	host.get_tree().current_scene.add_child(line)
	var tween := line.create_tween()
	tween.tween_property(line, "modulate:a", 0.0, 0.18)
	tween.tween_callback(line.queue_free)


static func float_text(host: Node, at: Vector2, text: String, color := Color(1.0, 0.55, 0.4)) -> void:
	var label := Label.new()
	label.text = text
	label.modulate = color
	label.z_index = 50
	host.get_tree().current_scene.add_child(label)
	label.global_position = at + Vector2(randf_range(-14.0, 14.0), 0.0)
	var tween := label.create_tween()
	tween.tween_property(label, "position", label.position + Vector2(0, -28), 0.6)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.6)
	tween.tween_callback(label.queue_free)
