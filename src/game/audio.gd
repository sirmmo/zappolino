class_name Audio
extends Node
## The sounds (made by tools/make_sounds.py) and the theme. 2D for the player's own, 3D near
## others; volumes from the options.

const NAMES := ["swing", "clang", "thud", "bolt", "block", "fall", "pickup", "horn", "rally", "drum", "bell", "cheer", "splash"]

var streams := {}
var music: AudioStreamPlayer
var pool: Array[AudioStreamPlayer3D] = []
var pool2d: Array[AudioStreamPlayer] = []
var sfx_db := 0.0
var music_on := true
var sfx_on := true


func _ready() -> void:
	for n in NAMES:
		var s: AudioStream = load("res://assets/sounds/%s.wav" % n)
		if s != null:
			streams[n] = s
	music = AudioStreamPlayer.new()
	var th: AudioStream = load("res://assets/sounds/theme.wav")
	if th is AudioStreamWAV:
		th.loop_mode = AudioStreamWAV.LOOP_FORWARD
		th.loop_end = int(th.get_length() * th.mix_rate)
	music.stream = th
	music.volume_db = -9.0
	add_child(music)
	for i in 14:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 8.0
		p.max_distance = 90.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		pool.append(p)
	for i in 6:
		var p2 := AudioStreamPlayer.new()
		add_child(p2)
		pool2d.append(p2)


func set_music(on: bool) -> void:
	music_on = on
	if on and not music.playing:
		music.play()
	elif not on:
		music.stop()


func play(n: String, at: Variant = null, vol: float = 0.0, pitch: float = 1.0) -> void:
	if not sfx_on or not streams.has(n):
		return
	if at == null:
		for p in pool2d:
			if not p.playing:
				p.stream = streams[n]
				p.volume_db = vol + sfx_db
				p.pitch_scale = pitch
				p.play()
				return
		return
	for p in pool:
		if not p.playing:
			p.stream = streams[n]
			p.global_position = at
			p.volume_db = vol + sfx_db
			p.pitch_scale = pitch * randf_range(0.94, 1.06)
			p.play()
			return
