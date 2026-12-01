## Synthwave music, ambience and sound effects. Everything was synthesized by
## code (seed 7) and saved as WAV files in assets/audio.
##
## The music is one 16-bar loop at 105 BPM in A minor (Am – F – C – G), split
## into layers of exactly the same length that fade in as the board powers up:
## pad, bass, drums, arpeggio. Two ambient loops follow the board: static
## (fades as power returns) and an electric hum (follows the streams).
extends Node

const DIR := "res://assets/audio/"
const LAYERS := ["pad", "bass", "drums", "arp", "static", "hum"]

var _layers: Array[AudioStreamPlayer] = []
var _vol := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
## Player's volume setting, 0..1.
var master := 1.0
var _rng := Rng.new(0xA0D10)
var _drip_t := 0.0
## Seconds until the next burst of sparks, and the sparks still due in this one.
var _spark_t := 4.0
var _spark_queue: Array[float] = []
var _cache := {}
var _pool: Array[AudioStreamPlayer] = []


func _stream(name: String) -> AudioStream:
	if not _cache.has(name):
		_cache[name] = load(DIR + name + ".wav")
	return _cache[name]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Started together: the music layers have the same length, so they stay in step.
	for name in LAYERS:
		var s: AudioStreamWAV = _stream(name).duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = -80.0
		add_child(p)
		_layers.append(p)
	for p in _layers:
		p.play()
	for _i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)


func _once(name: String, volume: float) -> void:
	for p in _pool:
		if not p.playing:
			p.stream = _stream(name)
			p.volume_db = linear_to_db(maxf(volume * master, 0.0001))
			p.play()
			return


## Ease the layers toward their targets. `alive` goes from 0 to 5 as the board powers up.
func update(dt: float, alive: int, water_cells: int, ending: bool) -> void:
	var a := float(alive)
	var target := [
		0.30 + 0.04 * a, # pad
		0.5 if ending else (0.2 + 0.05 * a if alive >= 1 else 0.0), # bass joins at the first awakening
		0.5 if ending else (0.18 + 0.05 * a if alive >= 2 else 0.0), # drums at the second
		0.55 if ending else minf(0.09 * a, 0.45), # arpeggio grows with each awakening
		maxf(0.35 - 0.05 * a, 0.10), # static fades as power returns
		minf(water_cells / 50.0, 1.0) * 0.3, # the hum follows the streams
	]
	for k in _layers.size():
		_vol[k] += (target[k] - _vol[k]) * minf(dt * 0.6, 1.0)
		_layers[k].volume_db = linear_to_db(maxf(_vol[k] * master, 0.0001))
	_drip_t -= dt
	# Sparks: once a place lives, a burst of 1 to 3 every few seconds.
	if alive > 0 and water_cells > 0 and not ending:
		_spark_t -= dt
		if _spark_t <= 0.0 and _spark_queue.is_empty():
			_spark_t = _rng.range_f(3.0, 8.0)
			var at := 0.0
			for _i in 1 + _rng.below(3):
				_spark_queue.append(at)
				at += _rng.range_f(0.08, 0.3)
	for k in _spark_queue.size():
		_spark_queue[k] -= dt
	while not _spark_queue.is_empty() and _spark_queue.min() <= 0.0:
		_spark_queue.remove_at(_spark_queue.find(_spark_queue.min()))
		_once("spark%d" % _rng.below(4), 0.15)


func set_master(v: float) -> void:
	master = clampf(v, 0.0, 1.0)


## A short bleep for menus.
func click() -> void:
	_once("drip1", 0.3)


## A stream grew by a cell (throttled so fast strokes stay gentle).
func drip() -> void:
	if _drip_t <= 0.0:
		_drip_t = 0.09
		_once("drip%d" % _rng.below(4), 0.22)


func blocked() -> void:
	if _drip_t <= 0.0:
		_drip_t = 0.35
		_once("tock", 0.3)


func connect_sound() -> void:
	_once("connect", 0.5)


func awaken() -> void:
	_once("awaken", 0.55)


func undo() -> void:
	_once("undo", 0.35)


## The jump along a laser beam to another stage.
func splash() -> void:
	_once("splash", 0.5)


func finale() -> void:
	_once("finale", 0.6)
