class_name GameplaySfx
extends RefCounted
## Efectos breves generados en memoria para elementos provisionales del nivel.
## Así los pickups y checkpoints tienen respuesta audible sin depender todavía
## de los audios definitivos del equipo de sonido.

const MIX_RATE := 22050


static func pickup(kind: String) -> AudioStreamWAV:
	if kind == "double_jump":
		return _sequence([523.25, 659.25, 987.77], 0.075, 0.012, 0.34)
	return _sequence([659.25, 880.0], 0.09, 0.014, 0.32)


static func checkpoint() -> AudioStreamWAV:
	return _sequence([440.0, 659.25, 880.0], 0.11, 0.018, 0.36)


static func _sequence(notes: Array[float], note_time: float, gap: float, gain: float) -> AudioStreamWAV:
	var note_span := note_time + gap
	var total_time := note_span * notes.size()
	var sample_count := ceili(total_time * MIX_RATE)
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)

	for index in sample_count:
		var time := float(index) / MIX_RATE
		var note_index := mini(int(time / note_span), notes.size() - 1)
		var local_time := time - note_index * note_span
		var value := 0.0
		if local_time < note_time:
			var progress := local_time / note_time
			var attack := minf(progress / 0.12, 1.0)
			var decay := pow(1.0 - progress, 1.6)
			var frequency := notes[note_index]
			value = (sin(TAU * frequency * local_time) + 0.22 * sin(TAU * frequency * 2.0 * local_time))
			value *= attack * decay * gain
		samples.encode_s16(index * 2, int(clampf(value, -1.0, 1.0) * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = samples
	return stream
