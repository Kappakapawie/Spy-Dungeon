extends Control
## Entry point. For now it only shows the title; later slices route to HQ.

@onready var title_label: Label = $TitleLabel


func _ready() -> void:
	title_label.text = GameInfo.TITLE
	get_window().title = "%s %s" % [GameInfo.TITLE, GameInfo.VERSION]
