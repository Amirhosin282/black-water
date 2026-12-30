extends AudioStreamPlayer
# Original drone generated in code, played only while the pause menu is open.

const RATE := 22050
const LENGTH := 16
var fade: Tween

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    if AudioServer.get_bus_index("Music") == -1:
        AudioServer.add_bus()
        AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
    bus = "Music"
    var count := RATE * LENGTH
    var data := PackedByteArray()
    data.resize(count * 2)
    var notes := [[1.0, 220.0], [5.0, 233.08], [9.5, 164.81], [13.0, 174.61]]
    for i in count:
        var t := float(i) / RATE
        # Whole cycles per loop, so the loop has no click.
        var swell := 0.7 + 0.3 * sin(TAU * t * 2.0 / LENGTH)
        var v := (sin(TAU * 55.0 * t) * 0.35 + sin(TAU * 58.25 * t) * 0.2 + sin(TAU * 82.5 * t) * 0.12) * swell
        for n in notes:
            var age: float = t - n[0]
            if age > 0.0:
                v += sin(TAU * n[1] * age) * exp(-age * 1.8) * minf(age * 60.0, 1.0) * 0.14
        data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 20000))
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = RATE
    wav.data = data
    wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
    wav.loop_end = count
    stream = wav
    volume_db = -60.0

func set_active(active: bool) -> void:
    if fade:
        fade.kill()
    fade = create_tween()
    if active:
        if not playing:
            play()
        fade.tween_property(self, "volume_db", -6.0, 1.5)
    else:
        fade.tween_property(self, "volume_db", -60.0, 0.8)
        fade.tween_callback(stop)
