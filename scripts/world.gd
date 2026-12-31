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
	["صبر کن صبح شود", "شب است و بی‌بی سکینه خواب است. در خانهٔ رحمان تختخوابی هست؛ آنجا بخواب تا صبح."],
	["به مسجد سرابان برو", "مسجد سرِ کوچهٔ اصلی است؛ بی‌بی سکینه صبح‌ها، از ده صبح تا هشت شب، آنجاست."],
	["با بی‌بی سکینه در مسجد صحبت کن", "او تنها کسی است که هنوز در روستا مانده است."],
	["به خانهٔ بی‌بی سکینه برو", "نشانی را داده: کوچهٔ پشت مسجد، درِ چوبیِ کوتاه. عکس، نوار و کلید را با خود ببر."],
	["به حمام قدیمی برو", "حمام در کوچهٔ فرعیِ شرقی است؛ کلید زنگ‌زده در دستت است."],
	["راز حمام را کشف کن", "کوزه‌ها راه‌های آب را نشان می‌دهند: روز، شب، بی‌نام."],
	["به قنات پایین برو", "چاه خانهٔ رحمان باز است؛ دفترچهٔ دوم راه را نشان می‌دهد."],
	["مسیر قنات را دنبال کن", "به صداهایی که از زیر زمین می‌آیند توجه کن."],
	["راز آب سیاه را کشف کن", "آنچه را مریم و رحمان پنهان کرده‌اند کنار هم بگذار و تصمیم بگیر."]
]

# The muezzin calls from the minaret at these hours (minutes after midnight).
const ADHAN_TIMES := [5.5 * 60.0, 12.0 * 60.0, 16.6 * 60.0, 19.15 * 60.0]
const ADHAN_NAMES := ["اذان صبح", "اذان ظهر", "اذان عصر", "اذان مغرب"]
const WAKE_MINUTES := 10.0 * 60.0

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
	"sekine_mosque": "نشانی خانهٔ بی‌بی سکینه",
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
var shot_spots_day := {} # daytime shots (mosque, Sakineh)
var shot_spots_home := {}
var shot_spots_sleep := {} # night shots: Sakineh asleep at home, door shut
var inventory: Array = []  # ids of physical items the player carries
var sun: DirectionalLight3D      # the village moon/sun (driven by main.gd through the clock)
var sek_mosque: Node3D           # Bi Bi Sakineh, daytime: in the mosque
var sek_home: Node3D             # Bi Bi Sakineh, at home and awake: sitting in her chador
var sek_home_sleep: Node3D       # Bi Bi Sakineh, at home and asleep: lying on her side
var bath_leaves: Array = []      # the two door leaves of the bathhouse entrance
var qanat_hatch: Node3D          # the hinged plank hatch over the qanat shaft
var howz_water: MeshInstance3D   # the water surface of Rahman's howz (drains on first look)
var howz_bed: MeshInstance3D     # the cracked mud bed revealed once the howz is dry
var home_pos := Vector3.ZERO
var home_yaw := 0.0
var mosque_at := Vector3.ZERO
var _sak_tick := -1
var _last_minutes := -1.0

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
	sun = null
	sek_mosque = null
	sek_home = null
	sek_home_sleep = null
	bath_leaves = []
	qanat_hatch = null
	howz_water = null
	howz_bed = null
	_last_minutes = -1.0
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
		if "book2" in found and "sekine" in found:
			idx = 7
		elif "sekine" in found:
			idx = 5
		elif "sekine_mosque" in found:
			idx = 4
		elif "book1" in found:
			idx = 3 if is_daytime() else 1
		else:
			idx = 0
	else:
		match level:
			2: idx = 6
			3: idx = 8
			4: idx = 9
	main.update_objective(idx)

# True between 10:00 and 20:00 — the hours Bi Bi Sakineh is awake.
func is_daytime() -> bool:
	var h := minutes / 60.0
	return h >= 10.0 and h < 20.0

# Before the mosque meeting she spends the day in the mosque; afterwards she
# stays at her house. At night she is always home, asleep.
func sakineh_at_home() -> bool:
	if not is_daytime():
		return true
	return "sekine_mosque" in found

func _set_active(item, on: bool) -> void:
	if item != null and is_instance_valid(item):
		item.collision_layer = 1 if on else 0

# The front door of Bi Bi Sakineh's house. Empty while she is awake; at night
# the door stays shut and says so.
func sakineh_door_gate() -> String:
	if not is_daytime():
		return "در باز نمی‌شود؛ از داخل بسته است.\nبی‌بی الان خوابه. شب‌ها کسی را نمی‌پذیرد — صبح‌ها از ده تا هشت شب بیدار است."
	return ""

# Keeps the Sakineh figures (mosque / sitting at home / asleep at home) in step
# with the clock and the story.
func refresh_sakineh() -> void:
	if level != 1:
		return
	var at_home := sakineh_at_home()
	var awake := is_daytime()
	if is_instance_valid(sek_mosque):
		sek_mosque.visible = not at_home
	if is_instance_valid(sek_home):
		# she sits on the floor of her room whenever she is home and awake
		sek_home.visible = at_home and awake
		sek_home.position = home_pos
		sek_home.rotation = Vector3(0.0, home_yaw, 0.0)
	if is_instance_valid(sek_home_sleep):
		# asleep on her side by the wall
		sek_home_sleep.visible = at_home and not awake
	if items.has("sekine_mosque"):
		_set_active(items["sekine_mosque"], not at_home)
	if items.has("sekine_home"):
		_set_active(items["sekine_home"], at_home)
		if awake:
			items["sekine_home"].prompt = "حرف زدن با بی‌بی سکینه"
		else:
			items["sekine_home"].prompt = "بی‌بی سکینه خوابیده است"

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

# First meeting, in the mosque. She gives Younes her address and the time she is awake.
func talk_mosque() -> void:
	if "sekine_mosque" in found:
		read("سکینه: «نشانی را گفتم، پسرم. کوچهٔ پشت مسجد، درِ چوبیِ کوتاه. هر وقت عکس و نوار و کلید را داشتی بیاورشان خانه‌ام.»")
		return
	if not is_daytime():
		read("بی‌بی سکینه در مسجد نیست. صبح‌ها از ده تا هشت اینجاست؛ شب‌ها در خانه‌اش می‌خوابد.")
		return
	remember("sekine_mosque")
	var text := "بی‌بی سکینه کنار ستون نشسته و تسبیح می‌چرخاند. با دیدن چهره‌ات، تسبیح از دستش می‌افتد.\n\nسکینه: «یونس؟ ... نه. تو نوهٔ رحمانی، مگر نه؟ من چهل سال است چراغ این مسجد را روشن نگه داشته‌ام؛ تنها جایی که این روستا هنوز گرم است.»\n\n«خانه‌ام کوچهٔ پشت مسجد است؛ همان درِ چوبیِ کوتاه که بوی اسپند می‌دهد. عکس خانوادگی‌شان، نوار مادرت و کلید زنگ‌زدهٔ اتاق سرویس را پیدا کن، بیاورشان خانه‌ام و به من نشان بده.»\n\n«اما یادت باشد: من از ده صبح تا هشت شب بیدارم. بعد از آن، خوابم را به هم نزن.»"
	docs["sekine_mosque"] = [DOC_TITLES["sekine_mosque"], text]
	if main and main.audio:
		main.audio.play("objects/paper.ogg", -8.0, 1.0)
	read(text)
	refresh_sakineh()
	refresh_objective()
	save_game()

# The real talk, at her house, once the photo, the tape and the key are in hand.
func talk_home() -> void:
	if not is_daytime():
		read("بی‌بی سکینه خوابیده است. از ده صبح تا هشت شب بیدار می‌شود؛ شب‌ها کسی را نمی‌پذیرد.")
		return
	if "sekine_mosque" not in found:
		read("سکینه: «تو کی هستی؟ ... برو، صبح‌ها در مسجد سرِ کوچه پیدایم.»")
		return
	if "sekine" in found:
		read("سکینه: «حمام در کوچهٔ فرعیِ شرقی است، پشت همان خانه‌های خالی. شب‌ها صدای گریه را دنبال نکن، پسرم.\nو اگر روزی صدای آب را شنیدی، بدان تنها نیستی.»")
		return
	var need := []
	if "photo" not in found:
		need.append("عکس خانوادگی‌شان")
	if "tape1" not in found:
		need.append("نوار مادرت")
	if "key" not in found:
		need.append("کلید زنگ‌زدهٔ اتاق سرویس")
	if need.size() > 0:
		read("سکینه: «گفتم که. اول آن سه چیز را بیاور و نشانم بده:\n" + "، ".join(need) + "\nتوی خانهٔ رحمان‌اند.»")
		return
	ask("سکینه: «شب‌ها نباید آب رو راه بندازیم. نه که آب بد بود؛\nاون ساعت، آب برای ما نبود. اگه صدای گریه شنیدی، دنبالش نرو.»\n\nآیا حرفش را باور می‌کنی؟", [
		["حرفت را باور می‌کنم", func():
			trust = 1
			_after_talk("سکینه: «پس یک دل سیر گوش کن. رحمان آدم بدی نبود؛ فقط یه دختر داشت که دوستش داشت.\nآن شب، بعد از این‌که حمام بسته شد، شیر اصلی را باز کرد.»\n\n«حمام در کوچهٔ فرعیِ شرقی است؛ درِ زنگ‌زده‌اش را با همان کلید باز کن.»")],
		["این‌ها خرافه است", func():
			trust = 0
			_after_talk("سکینه: «خرافه؟ باشد. هرطور دلت راحت است.\nفقط یادت باشد آب، چیزی رو که نباید فراموش می‌شد، به یاد می‌آورد.»\n\n«حمام در کوچهٔ فرعیِ شرقی است؛ درِ زنگ‌زده‌اش را با همان کلید باز کن.»")]])

func _after_talk(text: String) -> void:
	remember("sekine")
	docs["sekine"] = [DOC_TITLES["sekine"], text]
	sfx("doors/key_turn.ogg", player.position, -6.0)
	read(text)
	refresh_sakineh()
	refresh_objective()
	save_game()

# Bed checkpoint: sleep through to the next morning (09:40), when the village wakes.
func sleep_until_morning() -> void:
	minutes = WAKE_MINUTES
	_last_minutes = WAKE_MINUTES
	save_game()
	refresh_sakineh()
	refresh_objective()
	read("چند ساعت خوابیدی. صدای اذان صبح از دور می‌آمد.\nحالا ساعت ده صبح است؛ بی‌بی سکینه بیدار است. بازی ذخیره شد.")

# ---------------------------------------------------------------- adhan

func _adhan_check() -> void:
	if level != 1:
		return
	var m := minutes
	if _last_minutes < 0.0:
		_last_minutes = m
		return
	for i in ADHAN_TIMES.size():
		var t: float = ADHAN_TIMES[i]
		var crossed := false
		if _last_minutes <= m:
			crossed = _last_minutes < t and m >= t
		else:
			crossed = (_last_minutes < t) or (m >= t)
		if crossed:
			_play_adhan(i)
	_last_minutes = m

func _play_adhan(i: int) -> void:
	if main == null or main.audio == null:
		return
	main.audio.play_far("ambience/adhan.ogg", mosque_at, -1.0, 0.98, 170.0, 26.0)
	if main:
		toast("«" + ADHAN_NAMES[i] + "» از منارهٔ مسجد سرابان می‌آید.")

# ---------------------------------------------------------------- doors, hatch, howz

# The bathhouse entrance: the two studded leaves swing inward on their hinges.
func open_bath_door() -> void:
	if bath_leaves.is_empty():
		goto(2)
		return
	sfx("doors/door_open.ogg", Vector3(15.2, 1.2, -25.6), 2.0)
	var tw := create_tween().set_parallel(true)
	for i in bath_leaves.size():
		var leaf: Node3D = bath_leaves[i]
		if not is_instance_valid(leaf):
			continue
		var target: float = (1.75 if i == 0 else -1.75)
		tw.tween_property(leaf, "rotation:y", target, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	await get_tree().create_timer(0.35, false).timeout
	if level == 1:
		goto(2)

# The qanat wellhead: the plank hatch tips back on its hinge and the shaft opens.
func open_qanat_hatch() -> void:
	if not is_instance_valid(qanat_hatch):
		goto(3)
		return
	sfx("supernatural/creak_wood.ogg", qanat_hatch.position, 3.0, 0.8)
	var tw := create_tween()
	tw.tween_property(qanat_hatch, "rotation:x", -1.85, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	await get_tree().create_timer(0.35, false).timeout
	if level == 1:
		goto(3)

# Rahman's howz: after the first look the water pulls away and the bed stays dry.
func drain_howz() -> void:
	flags["howz_dry"] = true
	save_game()
	if main and main.audio:
		main.audio.play("water/water_splash.ogg", -4.0, 0.85)
		main.audio.play("water/water_channel_loop.ogg", -8.0, 0.8)
	if is_instance_valid(howz_bed):
		howz_bed.visible = true
	if not is_instance_valid(howz_water):
		toast("آب حوض کشیده شد و رفت؛ کفِ خشکَش ترک خورد.")
		return
	var tw := create_tween()
	tw.tween_property(howz_water, "position:y", howz_water.position.y - 0.34, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw.finished
	if is_instance_valid(howz_water):
		howz_water.visible = false
	toast("آب حوض کشیده شد و رفت؛ کفِ خشکَش ترک خورد.")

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

# The jumpscare at the threshold of the mosque: as the player steps out through
# the portal a tall wet-black figure lunges at the lens, then is gone.
func _mosque_jumpscare() -> void:
	await get_tree().create_timer(0.18, false).timeout
	if level != 1 or player == null:
		return
	var g: Node3D = Props.jinn()
	g.position = Vector3(0.0, -1.78, -0.88)
	g.rotation = Vector3(0.10, 0.0, 0.05)
	player.camera.add_child(g)
	if main and main.audio:
		main.audio.play("supernatural/jumpscare_demon.ogg", 0.0, 1.0)
		main.audio.play("supernatural/jumpscare_stinger.ogg", -11.0, 0.7)
	for pitch in [0.78, 0.98]:
		var growl := AudioStreamPlayer.new()
		var s: AudioStream = null
		if main and main.audio:
			s = main.audio.stream_of("supernatural/jumpscare_demon.ogg")
		if s != null:
			growl.stream = s
			growl.pitch_scale = pitch
			growl.volume_db = -5.0
			growl.bus = "Ambience"
			g.add_child(growl)
			growl.play()
	var rush := g.create_tween().set_parallel(true)
	rush.tween_property(g, "position:z", -0.52, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	rush.tween_property(g, "position:y", -1.62, 0.7)
	rush.tween_property(g, "rotation:z", -0.12, 0.7)
	await get_tree().create_timer(1.0, false).timeout
	if is_instance_valid(g):
		g.queue_free()
	if level == 1 and player != null:
		sfx("supernatural/whisper.ogg", player.position + Vector3(0.0, 1.4, 0.0), 0.0)
		if main and main.audio:
			main.audio.play("supernatural/gust.ogg", -8.0)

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
	if level == 1:
		_adhan_check()
		if int(time * 2.0) != _sak_tick:
			_sak_tick = int(time * 2.0)
			refresh_sakineh()
			if main and not main.in_menu and not main.document_open:
				refresh_objective()
	_haunt_tick(delta)
	for i in lights.size():
		if is_instance_valid(lights[i]):
			lights[i].light_energy = lights[i].get_meta("base", 1.3) + 0.15 * sin(time * 9.0 + i) * sin(time * 3.7 + i * 2.0)
	# Leaving the mosque after meeting Bi Bi Sakineh: something is waiting in
	# the doorway on the way out.
	if level == 1 and not flags.get("mosque_scare", false):
		if player.position.z < -32.0:
			flags["mosque_in"] = true
		elif flags.get("mosque_in", false) and player.position.z > -29.4 and absf(player.position.x) < 4.5 and "sekine_mosque" in found:
			flags["mosque_scare"] = true
			_mosque_jumpscare()
	# The child in the hammam vanishes when approached.
	if level == 2 and is_instance_valid(ghost) and ghost.visible and player.position.distance_to(ghost.position) < 2.6 and not flags.get("hammam_child", false):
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
