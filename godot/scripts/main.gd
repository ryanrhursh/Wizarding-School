extends Node3D
## Spike scene: builds the room from data, loads the cast, wires camera / UI / conversation.
## Data-driven: which room and which characters come from data/characters.json -> "scene".

var actors: Dictionary = {}
var ui: DialogueUI
var hud: BondHUD
var conversation: Conversation
var camera: Camera3D


func _ready() -> void:
	var scene_def: Dictionary = GameState.content.get("scene", {})
	_build_environment()
	RoomBuilder.build(self, String(scene_def.get("room", "potting_shed")))
	_build_camera(scene_def.get("camera", {}))

	for id: String in scene_def.get("cast", []):
		var a := CharacterActor.new()
		add_child(a)
		a.setup(GameState.character(id))
		actors[id] = a
		print("CAST ", id, " ", a.report)

	ui = DialogueUI.new()
	add_child(ui)
	hud = BondHUD.new()
	add_child(hud)
	for id in actors:
		hud.add_character(id)
	conversation = Conversation.new()
	conversation.ui = ui
	conversation.actors = actors
	add_child(conversation)

	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--capture"):
			var cap: Node = load("res://scripts/spike_capture.gd").new()
			cap.main = self
			cap.args = args
			add_child(cap)
			return
	_loop_conversations(scene_def.get("cast", []))


## Plays each cast member's conversation; after it ends, offers to talk again (so the heart marker can be seen).
func _loop_conversations(cast: Array) -> void:
	while true:
		for id: String in cast:
			await conversation.run(id)
		ui.clear_all()
		ui.show_line("", "(That's the end of the visit. Press Space to talk again.)", "neutral", {})
		await ui.advanced


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101722")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a88c6e")
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _build_camera(cfg: Dictionary) -> void:
	camera = Camera3D.new()
	var p: Array = cfg.get("position", [0.8, 1.7, 4.6])
	var t: Array = cfg.get("look_at", [0.0, 1.1, -1.5])
	camera.fov = float(cfg.get("fov", 40.0))
	add_child(camera)
	camera.position = Vector3(p[0], p[1], p[2])
	camera.look_at(Vector3(t[0], t[1], t[2]))
	camera.current = true
