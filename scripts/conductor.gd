extends Node
## Conductor: reloj musical del juego.
## Calcula la posición exacta de la canción y emite una señal en cada pulso.
## Todo el combate (jugadora y enemigos) se evalúa contra este reloj.

signal beat(beat_index: int)

enum Grade { MISS, GOOD, PERFECT }

const PERFECT_WINDOW := 0.07   # segundos (tiempo de canción) a cada lado del pulso
const GOOD_WINDOW := 0.13

var bpm: float = 140.0
var sec_per_beat: float = 60.0 / 140.0
var song_position: float = 0.0
var beat_index: int = -1
var speed: float = 1.0
var player: AudioStreamPlayer

var _clock: float = 0.0
var _loop_offset: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	add_child(player)
	# Pista provisoria generada por código. Se reemplaza por la canción del grupo con:
	# Conductor.set_track(load("res://audio/tema_nivel1.ogg"), 140.0)
	set_track(_build_placeholder_loop(140.0), 140.0)


func set_track(stream: AudioStream, new_bpm: float) -> void:
	bpm = new_bpm
	sec_per_beat = 60.0 / bpm
	player.stream = stream
	_clock = 0.0
	_loop_offset = 0.0
	song_position = 0.0
	beat_index = -1
	player.play()


func play_default_track() -> void:
	set_track(_build_placeholder_loop(140.0), 140.0)


func set_looping_track(stream: AudioStream, new_bpm: float) -> void:
	var looping := stream.duplicate(true) if stream != null else null
	if looping is AudioStreamWAV:
		looping.loop_mode = AudioStreamWAV.LOOP_FORWARD
		if looping.loop_end <= looping.loop_begin:
			looping.loop_begin = 0
			looping.loop_end = int(looping.get_length() * float(looping.mix_rate))
	set_track(looping, new_bpm)


## Ralentizar: baja el tempo de la música y del juego en la misma proporción,
## así el pulso sigue alineado pero la jugadora tiene más tiempo real para acertar.
func set_speed(new_speed: float) -> void:
	if is_equal_approx(speed, new_speed):
		return
	speed = new_speed
	player.pitch_scale = new_speed
	Engine.time_scale = new_speed


func _process(delta: float) -> void:
	_clock += delta
	var pos := _clock
	if player.playing and DisplayServer.get_name() != "headless":
		pos = player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		# La pista está en loop: acumulamos su duración cada vez que vuelve a empezar.
		if pos + _loop_offset < song_position - sec_per_beat:
			_loop_offset += player.stream.get_length()
		pos += _loop_offset
	song_position = maxf(pos, song_position)

	var b := int(floor(song_position / sec_per_beat))
	if b > beat_index:
		beat_index = b
		beat.emit(beat_index)


## Distancia (con signo) al pulso más cercano, en segundos de canción.
func beat_offset() -> float:
	var phase := fposmod(song_position, sec_per_beat)
	return phase if phase < sec_per_beat * 0.5 else phase - sec_per_beat


## Avance dentro del pulso actual, de 0 a 1.
func beat_phase() -> float:
	return fposmod(song_position, sec_per_beat) / sec_per_beat


func nearest_beat() -> int:
	return int(round(song_position / sec_per_beat))


## Califica una acción según qué tan cerca del pulso ocurrió.
## bonus amplía la ventana (mejora "Oído absoluto" del sistema ARPG).
func evaluate(bonus: float = 0.0) -> int:
	var off := absf(beat_offset())
	if off <= PERFECT_WINDOW + bonus * 0.5:
		return Grade.PERFECT
	if off <= GOOD_WINDOW + bonus:
		return Grade.GOOD
	return Grade.MISS


# --- Pista provisoria: batería y bajo "metal" a 140 BPM (2 compases en loop) ---

func _build_placeholder_loop(loop_bpm: float) -> AudioStreamWAV:
	var rate := 22050
	var spb := 60.0 / loop_bpm
	var sixteenth := spb / 4.0
	var steps := 32
	var n := int(rate * spb * 8.0)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for step in steps:
		var t0 := int(step * sixteenth * rate)
		var on_beat := step % 4 == 0
		var beat_in_bar := int(step / 4.0) % 4
		if on_beat and beat_in_bar % 2 == 0:
			_add_kick(buf, t0, rate, 1.0)
		elif step >= 16 and step % 2 == 0 and not on_beat:
			_add_kick(buf, t0, rate, 0.55)  # doble bombo en el segundo compás
		if on_beat and beat_in_bar % 2 == 1:
			_add_snare(buf, t0, rate)
		if step % 2 == 0:
			_add_hat(buf, t0, rate)
			_add_chug(buf, t0, rate, sixteenth * 1.5)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


func _add_kick(buf: PackedFloat32Array, t0: int, rate: int, vol: float) -> void:
	var length := int(rate * 0.18)
	var ph := 0.0
	for i in length:
		if t0 + i >= buf.size():
			return
		var t := float(i) / rate
		ph += TAU * lerpf(130.0, 45.0, minf(t / 0.08, 1.0)) / rate
		buf[t0 + i] += sin(ph) * exp(-t * 22.0) * 0.9 * vol


func _add_snare(buf: PackedFloat32Array, t0: int, rate: int) -> void:
	var length := int(rate * 0.16)
	for i in length:
		if t0 + i >= buf.size():
			return
		var t := float(i) / rate
		var s := randf_range(-1.0, 1.0) * 0.55 + sin(TAU * 190.0 * t) * 0.35
		buf[t0 + i] += s * exp(-t * 24.0) * 0.8


func _add_hat(buf: PackedFloat32Array, t0: int, rate: int) -> void:
	var length := int(rate * 0.035)
	var prev := 0.0
	for i in length:
		if t0 + i >= buf.size():
			return
		var t := float(i) / rate
		var nz := randf_range(-1.0, 1.0)
		buf[t0 + i] += (nz - prev) * 0.12 * exp(-t * 90.0)
		prev = nz


func _add_chug(buf: PackedFloat32Array, t0: int, rate: int, dur: float) -> void:
	var length := int(rate * dur)
	for i in length:
		if t0 + i >= buf.size():
			return
		var t := float(i) / rate
		var saw := fposmod(t * 82.4, 1.0) * 2.0 - 1.0  # Mi grave
		var dist := clampf(saw * 4.0, -1.0, 1.0)       # distorsión por recorte
		buf[t0 + i] += dist * 0.13 * exp(-t * 9.0)
