extends Node
# Central audio manager: cached streams, 2D one-shots, 3D positional sounds,
# looping ambience beds and the pause-menu music. Missing files fail silently so
# the game still runs if the pack is incomplete.

const BASE := "res://assets/audio/"

var _streams := {}
var _loops := {}            # name -> AudioStreamPlayer (2D ambience beds)
var _loop_moods := {}       # name -> AudioStreamPlayer3D (level-local loops)
var music: AudioStreamPlayer
var ambience_bus := -1
var music_bus := -1
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	ambience_bus = AudioServer.get_bus_index("Ambience")
	music_bus = AudioServer.get_bus_index("Music")
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	add_child(music)

func stream_of(rel: String) -> AudioStream:
	if _streams.has(rel):
		return _streams[rel]
	var s: AudioStream = null
	var path := BASE + rel
	if ResourceLoader.exists(path):
		s = load(path)
	_streams[rel] = s
	return s

func play(rel: String, vol_db := 0.0, pitch := 1.0, bus := "Ambience") -> AudioStreamPlayer:
	var s := stream_of(rel)
	if s == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.bus = bus
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p

func play_at(rel: String, pos: Vector3, vol_db := 0.0, pitch := 1.0, max_dist := 28.0) -> AudioStreamPlayer3D:
	var s := stream_of(rel)
	if s == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.bus = "Ambience"
	p.unit_size = 4.0
	p.max_distance = max_dist
	p.position = pos
	get_parent().add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p

# A far-carrying 3D sound such as the adhan from the minaret: big unit size, long reach.
func play_far(rel: String, pos: Vector3, vol_db := 0.0, pitch := 1.0, max_dist := 140.0, unit := 20.0) -> AudioStreamPlayer3D:
	var s := stream_of(rel)
	if s == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.bus = "Ambience"
	p.unit_size = unit
	p.max_distance = max_dist
	p.position = pos
	get_parent().add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p

func play_stuttering(rel: String, pos: Vector3, repeats := 3, gap := 0.6, vol_db := 0.0) -> void:
	# A sound that seems to come from the wrong place: each repeat is offset.
	for i in repeats:
		var offset := Vector3(_rng.randf_range(-0.6, 0.6), 0.0, _rng.randf_range(-0.6, 0.6))
		if i > 0:
			await get_tree().create_timer(i * gap, false).timeout
		play_at(rel, pos + offset, vol_db - i * 2.0, _rng.randf_range(0.92, 1.06))

func loop(rel: String, vol_db := -12.0, fade := 1.5, pitch := 1.0) -> void:
	if _loops.has(rel):
		fade_to(rel, vol_db, fade)
		return
	var s := stream_of(rel)
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = "Ambience"
	p.volume_db = -60.0
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	_loops[rel] = p
	var tw := create_tween()
	tw.tween_property(p, "volume_db", vol_db, fade)

func unloop(rel: String, fade := 1.2) -> void:
	if not _loops.has(rel):
		return
	var p: AudioStreamPlayer = _loops[rel]
	_loops.erase(rel)
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -60.0, fade)
	tw.tween_callback(p.queue_free)

func unloop_all(fade := 1.0) -> void:
	for rel in _loops.keys():
		unloop(rel, fade)

func fade_to(rel: String, vol_db: float, fade := 1.0) -> void:
	if not _loops.has(rel):
		return
	var p: AudioStreamPlayer = _loops[rel]
	var tw := create_tween()
	tw.tween_property(p, "volume_db", vol_db, fade)

func footstep(surface: String, pos: Vector3) -> void:
	var n := 1 + _rng.randi() % 4
	play_at("footsteps/step_%s_%d.ogg" % [surface, n], pos - Vector3(0, 1.2, 0), -7.0, _rng.randf_range(0.94, 1.08), 10.0)

func ui(kind := "click") -> void:
	play("ui/ui_%s.ogg" % kind, -8.0, 1.0, "Master")

func start_music(rel := "music/menu_theme.ogg", vol_db := -6.0, fade := 1.2) -> void:
	var s := stream_of(rel)
	if s == null:
		return
	if music.playing and music.stream == s:
		return
	music.stream = s
	music.volume_db = -40.0
	music.play()
	var tw := create_tween()
	tw.tween_property(music, "volume_db", vol_db, fade)

func stop_music(fade := 0.8) -> void:
	if not music.playing:
		return
	var tw := create_tween()
	tw.tween_property(music, "volume_db", -60.0, fade)
	tw.tween_callback(music.stop)
