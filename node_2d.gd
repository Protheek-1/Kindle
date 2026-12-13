extends Node2D

func _ready() -> void:
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2(42, 52), 7.0, Color.BLACK)   # Left eye dot
	draw_circle(Vector2(86, 52), 7.0, Color.BLACK)   # Right eye dot
	draw_arc(Vector2(64, 66), 14.0, 0.2, PI - 0.2, 24, Color.BLACK, 4.0) # Smile curve
