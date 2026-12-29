extends SpringArm3D

@export var maxscroll : float = 13.0
@export var minscroll : float = 0.4
var hidden := false
var tween: Tween

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("ScrollUp"):
		if minscroll >= spring_length:
			return
		else:
			for i in range(50):
				spring_length -= 0.01
	if Input.is_action_just_pressed("ScrollDown"):
		if maxscroll <= spring_length:
			return
		else:
			for i in range(50):
				spring_length += 0.01
	var close := spring_length < 0.8
	if close and not hidden:
		hidebody()
	elif not close and hidden:
		showbody()

func hidebody() -> void:
	hidden = true
	tween = create_tween().set_parallel(true)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(%Body2, "transparency", 1.0, 0.8)
	tween.tween_property(%Head, "transparency", 1.0, 0.8)
	tween.chain().tween_callback(%Head.hide)
	tween.tween_callback(%Body2.hide)

func showbody() -> void:
	hidden = false
	if tween:
		tween.kill()
	%Head.transparency = 0.0
	%Body2.transparency = 0.0
	%Head.show()
	%Body2.show()
