extends Node3D
# Story state, level management, saving, endings. UI and player live in main.gd.

const Props := preload("res://scripts/world/props.gd")
const Village := preload("res://scripts/world/village.gd")
const Hammam := preload("res://scripts/world/hammam.gd")
const Qanat := preload("res://scripts/world/qanat.gd")
const BlackWater := preload("res://scripts/world/black_water.gd")
const Kit := preload("res://scripts/world/kit.gd")
const InteractableScript := preload("res://scripts/interactable.gd")
const SAVE := "user://save.cfg"

const TITLES := ["", "بازگشت به سرابان", "روستایی که حرف نمی‌زند", "حمام خاموش", "قنات بی‌انتها", "آب سیاه"]

# Current objective shown in the tracker (title, detail).
const OBJECTIVES := [
	["خانهٔ پدربزرگ را پیدا کن", "در کوچه‌های سرابان به دنبال خانهٔ قدیمی رحمان بگرد."],
	["با بی‌بی سکینه صحبت کن", "او تنها کسی است که هنوز در روستا مانده است."],
	["به حمام قدیمی برو", "کلید زنگ‌زده در دستت است؛ حمام پشت کوچه‌های شمالی روستا است."],
	["راز حمام را کشف کن", "کوزه‌ها راه‌های آب را نشان می‌دهند: روز، شب، بی‌نام."],
	["به قنات پایین برو", "چاه خانهٔ رحمان باز است؛ دفترچهٔ دوم راه را نشان می‌دهد."],
	["مسیر قنات را دنبال کن", "به صداهایی که از زیر زمین می‌آیند توجه کن."],
	["راز آب سیاه را کشف کن", "آنچه را مریم و رحمان پنهان کرده‌اند کنار هم بگذار و تصمیم بگیر."]
]

# Titles used by the notebook for collected clues.
const DOC_TITLES := {
	"book1": "دفترچهٔ اول رحمان",
	"photo": "عکس خانوادگی",
	"tape1": "نوار مریم",
	"key": "کلید زنگ‌زده",
	"clue": "کتیبهٔ حمام",
	"book2": "دفترچهٔ دوم رحمان",
	"tape2": "نوار دوم مریم",
	"confession": "یادداشت بی‌بی سکینه",
	"echo": "صدای مادر",
	"book3": "آخرین دفترچهٔ رحمان",
	"letter": "نامهٔ مریم",
	"basin": "حوض خانه",
	"boiler": "دریچهٔ دیگ",
	"sekine": "گفت‌وگوی بی‌بی سکینه",
	"valve-1": "دریچهٔ فرعی غربی",
	"valve1": "دریچهٔ فرعی شرقی",
	"journal": "دفترچهٔ متصدی حمام سرابان",
	"flashlight": "چراغ‌قوه",
}

var main: Node
var player: CharacterBody3D
var world: Node3D
var lights: Array = []
var items := {}
var docs := {}            # id -> [title, text] (filled by note() as levels build)
var found: Array = []
var level := 0
var trust := 0
var mercy := 0
var jars := [1, 2, 0]
var ending := ""
var time := 0.0
var minutes := 21.0 * 60.0
var spawn := ""
var flags := {}
var ghost: Node3D
var shot_spots := {}     # level -> [[from, look_at], ...] for the dev screenshot hook
var inventory: Array = []  # ids of physical items the player carries

const ITEM_INFO := {
	"flashlight": "چراغ‌قوهٔ قدیمی یونس. با دکمهٔ L روشن و خاموش می‌شود.",
	"key": "کلیدی آهنی و زنگ‌زده. روی گرده‌اش با میخ خراشیده شده: «حمام — اتاق سرویس».",
	"photo": "عکسی قدیمی و محو از رحمان، مریم و کودکی که چهره‌اش پیدا نیست. پشت عکس با خط مریم نوشته شده: «پیش از آنکه آب فراموش کند.»",
	"tape1": "نوار کاستی که روی آن با دست نوشته شده: «برای رحمان». صدای مریم روی نوار: «تو قول داده بودی دیگر آب را باز نکنی. من هنوز صدایشان را می‌شنوم.»",
	"tape2": "نوار دوم مریم: «فکر نمی‌کنم آن‌ها بخواهند وارد دنیای ما شوند. آن شب، ما وارد دنیای آن‌ها شدیم. آب فقط مسیر بود.»",
}

var _haunt_t := 14.0
var _haunt_rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_haunt_rng.randomize()

# ---------------------------------------------------------------- flow

func start_new_game() -> void:
	found.clear()
	docs.clear()
	flags.clear()
	inventory = ["flashlight"]
	trust = 0
	mercy = 0
	jars = [1, 2, 0]
	ending = ""
	minutes = 21.0 * 60.0
	spawn = ""
	load_level(1)
	save_game()

func goto(index: int, where := "") -> void:
	spawn = where
	load_level(index)
	save_game()

func load_level(index: int) -> void:
	index = clampi(index, 1, 4)
	if world:
		remove_child(world)
		world.queue_free()
		world = null
	level = index
	world = Node3D.new()
	world.name = "Level%d" % index
	add_child(world)
	items.clear()
	lights.clear()
	ghost = null
	match index:
		1: Village.new().build(self)
		2: Hammam.new().build(self)
		3: Qanat.new().build(self)
		4: BlackWater.new().build(self)
	main.on_level_started(index, TITLES[index])
	refresh_objective()

func refresh_objective() -> void:
	if not main:
		return
	var idx := 0
	if level == 1:
		if "sekine" in found:
			idx = 2 if "book1" in found else 1
		elif "book1" in found:
			idx = 1
		elif "book2" in found:
			idx = 4
	else:
		match level:
			2: idx = 3
			3: idx = 5
			4: idx = 6
	if "book2" in found and level == 1 and "sekine" in found:
		idx = 4
	main.update_objective(idx)

func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 3)
	for key in ["level", "found", "trust", "mercy", "minutes", "spawn", "jars", "flags", "docs", "ending", "inventory"]:
		cfg.set_value("game", key, get(key))
	cfg.save(SAVE)

func has_save() -> bool:
	return FileAccess.file_exists(SAVE)

func load_game() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) != OK:
		return false
	for key in ["found", "trust", "mercy", "minutes", "spawn", "jars", "flags", "docs", "ending", "inventory"]:
		set(key, cfg.get_value("game", key, get(key)))
	load_level(int(cfg.get_value("game", "level", 1)))
	return true

func clear_save() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)

# ---------------------------------------------------------------- helpers for level builders

func remember(id: String) -> void:
	if id not in found:
		found.append(id)

func box(pos: Vector3, size: Vector3, color: Color, body: StaticBody3D = null) -> StaticBody3D:
	if body == null:
		body = StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	shape.material = Kit.surface(color, 32, 16)
	mesh.mesh = shape
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = size
	body.add_child(col)
	body.position = pos
	if world and body.get_parent() == null:
		world.add_child(body)
	return body

func glow(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	return mat

func lamp(pos: Vector3, color: Color, light_range := 8.0) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.omni_range = light_range
	light.shadow_enabled = false
	world.add_child(light)
	lights.append(light)
	return light

func dust(extent: Vector3, amount := 90, col := Color(0.8, 0.75, 0.6)) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extent
	p.position.y = 1.2
	p.gravity = Vector3(0.03, 0.01, 0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.012, 0.012)
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = col
	quad.material = mat
	p.mesh = quad
	world.add_child(p)
	return p

func sfx(rel: String, pos: Vector3, vol := 0.0, pitch := 1.0, max_dist := 28.0) -> void:
	if main and main.audio:
		main.audio.play_at(rel, pos, vol, pitch, max_dist)

# Creates an interactable object (box mesh + collision) and connects its action.
func use(id: String, pos: Vector3, size: Vector3, color: Color, prompt: String, action: Callable) -> Interactable:
	var item: Interactable = InteractableScript.new()
	item.prompt = prompt
	item.used.connect(action)
	box(pos, size, color, item)
	if Props.item(item, id):
		item.get_child(0).hide()
	items[id] = item
	return item

# A document, letter or recording: shows its text and remembers it once.
func note(id: String, pos: Vector3, size: Vector3, prompt: String, text: String, after := Callable()) -> Interactable:
	docs[id] = [DOC_TITLES.get(id, id), text]
	if id in found:
		return null
	return use(id, pos, size, Color(0.75, 0.62, 0.38), prompt, func():
		remember(id)
		if id == "clue" or id == "letter":
			sfx("objects/pickup.ogg", pos, -4.0)
		else:
			sfx("objects/book_open.ogg", pos, -4.0)
		_consume(id)
		read(text)
		refresh_objective()
		if after.is_valid():
			after.call())

# A physical item the character picks up into the inventory (key, photo, tapes...).
func pickup_item(id: String, pos: Vector3, size: Vector3, prompt: String, text: String, after := Callable()) -> Interactable:
	docs[id] = [DOC_TITLES.get(id, id), text]
	if id in found:
		return null
	return use(id, pos, size, Color(0.75, 0.62, 0.38), prompt, func():
		remember(id)
		if id not in inventory:
			inventory.append(id)
		sfx("objects/pickup.ogg", pos, -3.0)
		toast("به کوله‌پشتی اضافه شد: " + DOC_TITLES.get(id, id))
		_consume(id)
		read(text)
		refresh_objective()
		save_game()
		if after.is_valid():
			after.call())

func _consume(id: String) -> void:
	if items.has(id):
		var n = items[id]
		items.erase(id)
		if is_instance_valid(n):
			n.queue_free()

func listen(id: String, text: String) -> void:
	if id not in found:
		mercy += 1
		found.append(id)
	docs[id] = [DOC_TITLES.get(id, id), text]
	if main and main.audio:
		main.audio.play("supernatural/whisper.ogg", -9.0, 1.0)
	read(text)
	refresh_objective()

func read(text: String) -> void:
	main.show_document("آب سیاه", text)

func ask(text: String, options: Array) -> void:
	main.show_choice("آب سیاه", text, options)

func toast(text: String) -> void:
	main._show_toast(text)

# ---------------------------------------------------------------- chapter 2: Bi Bi Sakineh

func talk() -> void:
	if not ("photo" in found and "tape1" in found and "key" in found):
		var need := []
		if "photo" not in found:
			need.append("عکس خانوادگی‌شان")
		if "tape1" not in found:
			need.append("نوار مادرت")
		if "key" not in found:
			need.append("کلید زنگ‌زدهٔ اتاق سرویس")
		read("سکینه: « قبل از هر حرفی، اول اون سه چیز رو بیار به من نشون بده:\n" + "، ".join(need) + "\nتوی خانهٔ رحمان‌اند.»")
		return
	if "sekine" in found:
		read("سکینه: «حمام، سمت شمال روستا است. شب‌ها صدای گریه را دنبال نکن، پسرم.\nو اگر روزی صدای آب را شنیدی، بدان تنها نیستی.»")
		return
	ask("سکینه: «شب‌ها نباید آب رو راه بندازیم. نه که آب بد بود؛\nاون ساعت، آب برای ما نبود. اگه صدای گریه شنیدی، دنبالش نرو.\"\n\nآیا حرفش را باور می‌کنی؟", [
		["حرفت را باور می‌کنم", func():
			trust = 1
			_after_talk("سکینه: «پس یک دل سیر گوش کن. رحمان آدم بدی نبود؛ فقط یه دختر داشت که دوستش داشت.\nآن شب، بعد از این‌که حمام بسته شد، شیر اصلی را باز کرد.»")],
		["این‌ها خرافه است", func():
			trust = 0
			_after_talk("سکینه: «خرافه؟ باشد. هرطور دلت راحت است.\nفقط یادت باشد آب، چیزی رو که نباید فراموش می‌شد، به یاد می‌آورد.»")]])

func _after_talk(text: String) -> void:
	remember("sekine")
	docs["sekine"] = [DOC_TITLES["sekine"], text]
	sfx("doors/key_turn.ogg", player.position, -6.0)
	read(text)
	refresh_objective()
	save_game()

# ---------------------------------------------------------------- chapter 5: the decision

func knowledge() -> int:
	return ["book1", "tape1", "book2", "tape2", "confession", "book3", "letter"].filter(func(id): return id in found).size()

func decide() -> void:
	if "book3" not in found:
		read("هنوز آخرین حرف رحمان را نخوانده‌ای. کنار حوض سیاه، دفترچه‌اش را پیدا کن.")
		return
	var options := [
		["دست نزدن به شیر و رفتن", finish.bind("سکوت", "سال‌ها بعد، از سینکِ بسته صدای آب می‌آید.\nدر انعکاس یک لیوان آب، راهرویی تاریک دیده می‌شود.\n\n«بعضی صداها، فاصله نمی‌شناسند.»")],
		["باز کردن شیر اصلی", finish.bind("بازگشت آب", "صدای گریه قطع می‌شود و پشت سرت قدم برمی‌دارند.\nدیگر معلوم نیست سرابان کدام سوی مرز است.\n\nدر انعکاس پنجره‌ها، خانه‌ها خالی‌اند.")]
	]
	if trust > 0 and mercy >= 2 and knowledge() >= 5 and "valve-1" in found and "valve1" in found:
		options.append(["بازسازی مسیر قدیمی", finish.bind("رهایی", "آب آرام در جوی‌های روستا جاری می‌شود. صدای گریه آرام می‌گیرد.\nمریم: «شاید بعضی چیزها هرگز نباید برای همیشه پنهان بمانند.\nفقط باید یاد می‌گرفتیم چطور با آن‌ها زندگی کنیم.»")])
	if mercy >= 3 and ["tape1", "tape2", "letter", "photo"].all(func(id): return id in found):
		options.append(["برداشتن کلید و ماندن", finish.bind("وارث", "کلید را برمی‌داری و وارد اتاق سرویس حمام می‌شوی.\nماه‌ها بعد، چراغ خانهٔ رحمان روشن است.\n\nدر «دفترچهٔ متصدی حمام سرابان» می‌نویسی:\n«از امشب، نوبت من است.»\n\nزنگی به صدا درمی‌آید.")])
	ask("دو جهان منتظر تصمیم تو هستند.\n\nمسیر قدیمی قنات، شیرها و آنچه شنیده‌ای، همه به یک تصمیم می‌رسند.", options)

func finish(title: String, text: String) -> void:
	ending = title
	clear_save()
	if main and main.audio:
		main.audio.stop_music(0.5)
		main.audio.play("music/ending_theme.ogg", -8.0, 1.0, "Music")
	main.show_ending(title, text)

# ---------------------------------------------------------------- per-frame world logic

func _haunt_tick(delta: float) -> void:
	if main == null or main.in_menu or main.is_paused or main.document_open or main.notebook_open or main.ending_open:
		return
	_haunt_t -= delta
	if _haunt_t > 0.0:
		return
	_haunt_t = _haunt_rng.randf_range(16.0, 40.0)
	if player == null or main.audio == null:
		return
	var ang := _haunt_rng.randf_range(0.0, TAU)
	var dist := _haunt_rng.randf_range(7.0, 15.0)
	var pos := player.position + Vector3(cos(ang) * dist, _haunt_rng.randf_range(-0.6, 1.6), sin(ang) * dist)
	var cues: Array
	match level:
		1:
			cues = ["supernatural/cry_child_distant.ogg", "supernatural/whisper.ogg", "supernatural/gust.ogg", "supernatural/knock.ogg", "supernatural/bell.ogg", "doors/door_open.ogg", "supernatural/creak_wood.ogg"]
		2:
			cues = ["water/water_drip.ogg", "supernatural/whisper.ogg", "supernatural/cry_child_distant.ogg", "water/stone_slide.ogg", "supernatural/knock.ogg", "supernatural/creak_wood.ogg", "supernatural/whisper_crowd.ogg"]
		3:
			cues = ["supernatural/cry_child_distant.ogg", "supernatural/whisper.ogg", "supernatural/knock.ogg", "water/water_drip.ogg", "supernatural/breath.ogg", "supernatural/whisper_crowd.ogg", "supernatural/creak_wood.ogg"]
		_:
			cues = ["supernatural/breath.ogg", "supernatural/whisper.ogg", "supernatural/cry_child_distant.ogg", "supernatural/whisper_crowd.ogg", "supernatural/knock.ogg"]
	var cue: String = cues[_haunt_rng.randi() % cues.size()]
	var vol := _haunt_rng.randf_range(-12.0, -4.0)
	var pitch := _haunt_rng.randf_range(0.8, 1.08)
	main.audio.play_at(cue, pos, vol, pitch, 34.0)
	if level == 1 and cue == "supernatural/bell.ogg":
		toast("صدای زنگ... از سمت حمام.")

func _process(delta: float) -> void:
	time += delta
	minutes = fmod(minutes + delta, 1440.0)
	_haunt_tick(delta)
	for i in lights.size():
		if is_instance_valid(lights[i]):
			lights[i].light_energy = lights[i].get_meta("base", 1.3) + 0.15 * sin(time * 9.0 + i) * sin(time * 3.7 + i * 2.0)
	# The child in the hammam vanishes when approached.
	if level == 2 and is_instance_valid(ghost) and ghost.visible and player.position.z < -1.0 and not flags.get("hammam_child", false):
		flags["hammam_child"] = true
		ghost.visible = false
		sfx("supernatural/whisper.ogg", ghost.position, -2.0)
		if main and main.audio:
			main.audio.play("supernatural/cry_child_distant.ogg", -6.0)
	# Footsteps behind the qanat wall, once.
	if level == 3 and not flags.get("qanat_steps", false) and player.position.z < -6.0:
		flags["qanat_steps"] = true
		for i in 4:
			if i > 0:
				await get_tree().create_timer(i * 0.65, false).timeout
			if level == 3:
				sfx("footsteps/step_stone_%d.ogg" % (1 + i), Vector3(2.9, 0.2, player.position.z - 3.0), 4.0, 0.85, 30.0)
	# Whispers of memory deep in the qanat.
	if level == 3:
		if player.position.z < -9.0 and not flags.get("qanat_m1", false):
			flags["qanat_m1"] = true
			toast("«یونس، شب‌ها با آب بازی نکن.»")
			if main and main.audio:
				main.audio.play("supernatural/whisper.ogg", -8.0)
		if player.position.z < -26.0 and not flags.get("qanat_m2", false):
			flags["qanat_m2"] = true
			toast("زنگی از دور... مثل شب‌های کودکی.")
		if player.position.z < -40.0 and not flags.get("qanat_m3", false):
			flags["qanat_m3"] = true
			toast("صدای گریه از جایی می‌آید که هنوز نرفته‌ای.")
			if main and main.audio:
				main.audio.play("supernatural/cry_child_distant.ogg", -10.0)
	# First night-event in the village after reading the first notebook: the dry basin sounds of water.
	if level == 1 and "book1" in found and not flags.get("night_event", false):
		flags["night_event"] = true
		if main and main.audio:
			main.audio.play("water/water_channel_loop.ogg", -5.0, 1.0)
		toast("صدای آب می‌آید... اما حوض خشک است.")
