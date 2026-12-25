extends Node
## Suara turret, salinan audio.js. Efek dan dengung dirender dari versi web oleh tools/export-web-assets.cjs.

var volume := 0.72
var muted := false
var paused := false

var message: Array = []          # klip pesan radio yang sedang atau belum selesai diputar
var queue: Array = []
var speaking := false
var motor_az := false
var motor_el := false

var voice := AudioStreamPlayer.new()
var loops := {}
var levels := {"room": 0.0, "hiss": 0.0, "traverse": 0.0, "elevate": 0.0}
var pool: Array = []
var cursor := 0
var sounds := {}


func _ready() -> void:
	add_child(voice)
	voice.finished.connect(_next_clip)
	for name in levels:
		var stream: AudioStreamWAV = load("res://sfx/%s.wav" % name)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.volume_db = -80.0
		add_child(player)
		player.play()
		loops[name] = player
	for name in ["clunk", "settle", "squelch", "tick", "ram", "click", "latch", "return", "ring", "shot"]:
		sounds[name] = load("res://sfx/%s.wav" % name)
	for i in 8:
		var player := AudioStreamPlayer.new()
		add_child(player)
		pool.append(player)
	_mix()


func audible() -> bool:
	return not muted and not paused and volume > 0.0


func _mix() -> void:
	AudioServer.set_bus_mute(0, not audible())
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))


func _process(delta: float) -> void:
	_fade("room", 0.22 if speaking else 1.0, 0.075, delta)
	_fade("hiss", 1.0 if speaking else 0.0, 0.04, delta)
	_fade("traverse", 1.0 if motor_az else 0.0, 0.16 if motor_az else 0.1, delta)
	_fade("elevate", 1.0 if motor_el else 0.0, 0.12 if motor_el else 0.08, delta)


func _fade(name: String, goal: float, time: float, delta: float) -> void:
	levels[name] = lerpf(levels[name], goal, 1.0 - exp(-delta / time))
	loops[name].volume_db = linear_to_db(maxf(levels[name], 0.0001))


func set_volume(value: float) -> void:
	var was := audible()
	volume = clampf(value, 0.0, 1.0)
	_updated(was)


func set_muted(value: bool) -> void:
	var was := audible()
	muted = value
	_updated(was)


func set_paused(value: bool) -> void:
	var was := audible()
	paused = value
	_updated(was)


func _updated(was: bool) -> void:
	_mix()
	if not audible() and was:
		_interrupt()
	# Pesan yang terpotong diputar lagi dari awal.
	if audible() and not was and not message.is_empty():
		_play_message()


func motor(az: bool, el: bool) -> void:
	motor_az = az
	motor_el = el


func speak(keys: Array) -> void:
	stop_voice()
	if keys.is_empty():
		return
	message = keys.duplicate()
	if audible():
		_play_message()


func _play_message() -> void:
	queue = message.duplicate()
	speaking = true
	effect("squelch")
	_next_clip()


func _next_clip() -> void:
	if queue.is_empty():
		if speaking:
			speaking = false
			message = []
			effect("squelch")
		return
	voice.stream = load("res://audio/%s.mp3" % queue.pop_front())
	voice.play()


func _interrupt() -> void:
	queue = []
	speaking = false
	voice.stop()


func stop_voice() -> void:
	_interrupt()
	message = []


func effect(name: String) -> void:
	if not audible() or not sounds.has(name):
		return
	var player: AudioStreamPlayer = pool[cursor]
	cursor = (cursor + 1) % pool.size()
	player.stream = sounds[name]
	player.volume_db = 0.0
	player.pitch_scale = 1.0
	player.play()


## Bunyi latar ruang turret: pelan dan dengan nada yang diubah (dentuman jauh,
## derit logam, dengung bohlam).
func ambient(name: String, volume_db: float, pitch: float) -> void:
	if not audible() or not sounds.has(name):
		return
	var player: AudioStreamPlayer = pool[cursor]
	cursor = (cursor + 1) % pool.size()
	player.stream = sounds[name]
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func reset() -> void:
	stop_voice()
	motor(false, false)
	for player in pool:
		player.stop()
