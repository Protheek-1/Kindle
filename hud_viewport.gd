extends SubViewport

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	get_tree().root.size_changed.connect(_sync_size)
	_sync_size

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _sync_size() -> void:
	size = get_tree().root.get_visible_rect().size
