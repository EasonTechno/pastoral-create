extends Node
## Folk score in 6/8, field ambience and layered actions.
## The 14 mono samples are rendered from the original src/sound.js synthesis
## at authoring time. All playback, arrangement and mixing run in Godot.

# Instrument sample and untransposed MIDI key.
const SAMPLES := {
	"wood": [preload("res://assets/audio/wood.wav"), 60],
	"tick": [preload("res://assets/audio/tick.wav"), 60],
	"soil": [preload("res://assets/audio/soil.wav"), 60],
	"leaves": [preload("res://assets/audio/leaves.wav"), 60],
	"stream": [preload("res://assets/audio/stream.wav"), 60],
	"bubble": [preload("res://assets/audio/bubble.wav"), 67],
	"bounce": [preload("res://assets/audio/bounce.wav"), 60],
	"pluck": [preload("res://assets/audio/pluck.wav"), 67],
	"bell": [preload("res://assets/audio/bell.wav"), 81],
	"bass": [preload("res://assets/audio/bass.wav"), 47],
	"flute": [preload("res://assets/audio/flute.wav"), 72],
	"breeze": [preload("res://assets/audio/breeze.wav"), 60],
	"bird": [preload("res://assets/audio/bird.wav"), 60],
	"cricket": [preload("res://assets/audio/cricket.wav"), 60],
}

# Each layer contains instrument, MIDI key, volume and optional delay in ms.
const CUES := {
	"click": [["wood", 79, 0.21], ["tick", 67, 0.1]],
	"plant": [["soil", 57, 0.24], ["bubble", 62, 0.31, 42]],
	"harvest": [["leaves", 62, 0.23], ["pluck", 74, 0.28, 20], ["pluck", 81, 0.23, 100]],
	"water": [
		["stream", 60, 0.34], ["bubble", 72, 0.16, 55],
		["bubble", 79, 0.13, 164], ["bubble", 76, 0.11, 301],
	],
	"hoe": [["wood", 47, 0.32], ["soil", 56, 0.38, 19], ["leaves", 54, 0.13, 65]],
	"sell": [["tick", 73, 0.18], ["bell", 83, 0.23], ["bell", 90, 0.16, 94]],
	"craft": [
		["wood", 64, 0.22], ["tick", 61, 0.23, 75],
		["tick", 75, 0.16, 127], ["bell", 78, 0.2, 170],
	],
	"build": [["wood", 43, 0.38], ["soil", 53, 0.26], ["wood", 62, 0.26, 96], ["pluck", 69, 0.18, 118]],
	"remove": [["leaves", 51, 0.25], ["wood", 57, 0.29, 55], ["wood", 49, 0.27, 118]],
	"open": [["tick", 60, 0.16], ["pluck", 69, 0.22], ["pluck", 74, 0.19, 63]],
	"reward": [
		["pluck", 62, 0.24], ["pluck", 66, 0.23, 84],
		["pluck", 69, 0.23, 168], ["bell", 74, 0.21, 257], ["bell", 81, 0.14, 416],
	],
	"mine": [["wood", 50, 0.28], ["tick", 55, 0.31], ["bell", 71, 0.16, 9], ["soil", 72, 0.2, 98]],
	"error": [["wood", 58, 0.29], ["wood", 53, 0.28, 116]],
	"day": [
		["flute", 74, 0.17], ["pluck", 66, 0.22],
		["pluck", 69, 0.21, 160], ["bell", 78, 0.19, 322],
	],
	"jump": [["bounce", 60, 0.29], ["leaves", 67, 0.09]],
	"step": [["soil", 62, 0.14], ["wood", 40, 0.08]],
	"chop": [["wood", 49, 0.37], ["tick", 49, 0.24, 3], ["leaves", 65, 0.19, 42]],
	"fish": [
		["stream", 66, 0.26], ["bubble", 65, 0.26, 76],
		["bubble", 74, 0.23, 173], ["bell", 81, 0.16, 277],
	],
}

# Bass, two broken-chord tones, then the melody on pulses 1, 4 and 6.
const BARS := [
	[50, 57, 64, 66, 69, 71], [47, 54, 62, 74, 0, 69],
	[43, 50, 59, 66, 64, 0], [45, 52, 61, 0, 62, 64],
	[50, 57, 66, 69, 71, 74], [42, 49, 57, 76, 74, 0],
	[43, 50, 59, 71, 69, 66], [45, 52, 59, 64, 0, 0],
	[47, 54, 62, 66, 0, 69], [43, 50, 59, 71, 74, 76],
	[50, 57, 66, 78, 76, 0], [45, 52, 61, 69, 0, 0],
	[43, 50, 59, 71, 66, 64], [47, 54, 62, 66, 69, 0],
	[45, 52, 59, 64, 0, 66], [50, 57, 66, 62, 0, 0],
]

enum Track { DIRECT, MUSIC, CHORD, LEAD, FIELD_LEFT, FIELD_RIGHT }
const VOICE_LIMIT := 32

## Enable this before adding the node for offline renders with AudioEffectCapture.
var render_without_device := false
var _volume := 0.65
var _music := true
var _night := 0.0
var _random := RandomNumberGenerator.new()
var _buses: Array[String] = []
var _voices: Array[AudioStreamPlayer] = []
var _last := {}
var _pending: Array[Array] = []
var _clock := 0.0
var _next_beat := 0.05
var _wind := 0.6
var _wildlife := 2.0
var _pulse := 0


func _ready() -> void:
	if AudioServer.get_driver_name() == "Dummy" and not render_without_device:
		set_process(false)
		return
	_random.randomize()
	# Buses send to earlier buses. Only the music gets the quiet stereo echo.
	_add_bus("Mix", "Master")
	var music_bus := _add_bus("Music", _buses[Track.DIRECT])
	var echo := AudioEffectDelay.new()
	echo.tap1_delay_ms = 147.0
	echo.tap1_level_db = -20.0
	echo.tap1_pan = -0.38
	echo.tap2_delay_ms = 294.0
	echo.tap2_level_db = -28.0
	echo.tap2_pan = 0.38
	echo.feedback_active = false
	AudioServer.add_bus_effect(music_bus, echo)
	_add_bus("Chord", _buses[Track.MUSIC], -0.29)
	_add_bus("Lead", _buses[Track.MUSIC], 0.21)
	_add_bus("West", _buses[Track.DIRECT], -0.45)
	_add_bus("East", _buses[Track.DIRECT], 0.45)
	configure(_volume, _music)


func _add_bus(label: String, send: String, pan: float = 0.0) -> int:
	var bus_name := "Valley%d%s" % [get_instance_id(), label]
	var idx := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, send)
	if pan != 0.0:
		var panner := AudioEffectPanner.new()
		panner.pan = pan
		AudioServer.add_bus_effect(idx, panner)
	_buses.append(bus_name)
	return idx


func _exit_tree() -> void:
	for voice in _voices:
		voice.stop()
		voice.stream = null
	_pending.clear()
	_buses.reverse()
	for bus in _buses:
		var idx := AudioServer.get_bus_index(bus)
		if idx > 0:
			AudioServer.remove_bus(idx)
	_buses.clear()
	request_ready()


## Linear volume from zero to one. Muting the score leaves field sounds on.
func configure(volume: float, music: bool) -> void:
	_volume = clampf(volume, 0.0, 1.0)
	_music = music
	if _buses.is_empty():
		return
	var mix := AudioServer.get_bus_index(_buses[Track.DIRECT])
	AudioServer.set_bus_volume_db(mix, linear_to_db(maxf(0.0001, _volume)))
	AudioServer.set_bus_mute(mix, _volume == 0.0)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(_buses[Track.MUSIC]), not music)
	if _volume == 0.0:
		_pending.clear()
		for voice in _voices:
			voice.stop()
	set_process(_volume > 0.0)


## Change the balance of birds and crickets and slow the score after sunset.
func set_night(t: float) -> void:
	_night = clampf(t, 0.0, 1.0)


## Play an action cue, varying pitch slightly on repeated actions.
func sound(cue: String) -> void:
	if _volume == 0.0 or _buses.is_empty() or not CUES.has(cue):
		return
	var cooldown := 0.19 if cue == "step" else (0.03 if cue == "click" else 0.08)
	if _clock - _last.get(cue, -1.0) < cooldown:
		return
	_last[cue] = _clock
	var detune := (_random.randf() - 0.5) * (4.0 if cue == "step" else 0.5)
	for layer in CUES[cue]:
		var delay: float = layer[3] * 0.001 if layer.size() > 3 else 0.0
		_note(layer[0], layer[1] + detune, layer[2], Track.DIRECT, delay)


# Reuse a small pool of voices. No timer nodes or new audio resources per note.
func _voice() -> AudioStreamPlayer:
	for player in _voices:
		if not player.playing:
			return player
	if _voices.size() >= VOICE_LIMIT:
		return null
	var player := AudioStreamPlayer.new()
	add_child(player)
	_voices.append(player)
	return player


func _note(instrument: String, key: float, gain: float, track: int, delay: float = 0.0) -> void:
	if _buses.is_empty() or _volume<=0.:return
	if delay > 0.0:
		_pending.append([_clock + delay, instrument, key, gain, track])
		return
	var player := _voice()
	if not player:
		return
	var sample_info: Array = SAMPLES[instrument]
	player.stream = sample_info[0]
	player.pitch_scale = pow(2.0, (key - sample_info[1]) / 12.0)
	player.volume_db = linear_to_db(gain)
	player.bus = _buses[track]
	player.play()


func _side() -> int:
	return Track.FIELD_LEFT if _random.randf() < 0.5 else Track.FIELD_RIGHT


func _field_sounds() -> void:
	if _clock >= _wind:
		_note("breeze", _random.randf_range(58.0, 62.0), 0.085 - _night * 0.03, _side())
		_wind = _clock + _random.randf_range(4.0, 7.0)
	if _clock < _wildlife:
		return
	var dark := _random.randf() < _night
	var side := _side()
	var key := _random.randf_range(57.0, 62.0)
	if dark:
		_note("cricket", key, 0.013, side)
		_note("cricket", key, 0.009, side, 0.62)
	else:
		_note("bird", key, 0.021, side)
		_note("bird", key + 3.0, 0.017, side, 0.205)
	_wildlife = _clock + (3.0 if dark else 7.0) + _random.randf() * 8.0


func _beat() -> void:
	var pulse := _pulse % 6
	var bar := floori(_pulse / 6.0)
	var notes: Array = BARS[bar % BARS.size()]
	if pulse == 0:
		_note("bass", notes[0], 0.118, Track.MUSIC)
	elif pulse == 2 or pulse == 4:
		_note("pluck", notes[1 if pulse == 2 else 2], 0.075, Track.CHORD)
	var lead := 0
	match pulse:
		0: lead = notes[3]
		3: lead = notes[4]
		5: lead = notes[5]
	if lead > 0:
		var held := pulse == 0 and bar % 2 == 1
		var flute := held and (bar >= BARS.size() or _night > 0.45)
		var level := (0.12 - _night * 0.032) * (0.76 if pulse == 5 else 1.0)
		_note("flute" if flute else "pluck", lead, level, Track.LEAD)
		if pulse == 0 and bar % 4 == 0:
			_note("bell", lead + 12, 0.036, Track.LEAD)
	_pulse = (_pulse + 1) % (12 * BARS.size())


func _process(delta: float) -> void:
	# Cap the clock step to avoid a burst of missed notes after a long pause.
	_clock += minf(delta, 0.25)
	for i in range(_pending.size() - 1, -1, -1):
		var note := _pending[i]
		if _clock >= note[0]:
			_note(note[1], note[2], note[3], note[4])
			_pending.remove_at(i)
	_field_sounds()
	if not _music:
		_next_beat = _clock + 0.05
	elif _clock >= _next_beat:
		_beat()
		_next_beat += 0.348 + 0.052 * _night

func rail_note(index: int) -> void:
	if _buses.is_empty() or _volume <= 0.:return
	var key = [62,66,69,71,74,78,81,83][posmod(index,8)]
	_note("wood",key-12,.09,Track.DIRECT)
	_note("bell",key,.18,Track.DIRECT,.032)
