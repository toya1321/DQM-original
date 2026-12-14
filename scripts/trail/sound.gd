extends AudioStreamPlayer

var clips: Dictionary = {}


func _ready() -> void:
	volume_db = -11
	clips["select"] = _make([Vector3(420, 680, 0.07)], 0.26)
	clips["alert"] = _make([Vector3(485, 660, 0.085), Vector3(790, 775, 0.14)], 0.27)
	clips["encounter"] = _make([Vector3(180, 320, 0.10), Vector3(270, 570, 0.15), Vector3(390, 195, 0.16)], 0.30)
	clips["heal"] = _make([Vector3(512, 638, 0.075), Vector3(734, 930, 0.13), Vector3(970, 870, 0.14)], 0.23)
	clips["fire"] = _make([Vector3(94, 160, 0.11), Vector3(193, 290, 0.09), Vector3(293, 118, 0.14)], 0.30)
	clips["impact"] = _make([Vector3(210, 80, 0.08)], 0.35)
	clips["join"] = _make([Vector3(400, 490, 0.11), Vector3(525, 650, 0.11), Vector3(710, 820, 0.19)], 0.24)


func cue(id: String) -> void:
	stream = clips.get(id)
	if stream:
		play()


func _make(notes: Array, gain: float) -> AudioStreamWAV:
	const RATE := 22050
	var data := PackedByteArray()
	for note in notes:
		var frames := int(note.z * RATE)
		var phase := 0.0
		var offset := data.size()
		data.resize(offset + frames * 2)
		for frame in frames:
			var progress := float(frame) / frames
			phase += TAU * lerpf(note.x, note.y, progress) / RATE
			var fade := minf(progress * 22, 1.0) * pow(1.0 - progress, 2.0)
			var wave := sin(phase) + sin(phase * 2.1) * 0.20
			data.encode_s16(offset + frame * 2, roundi(wave * fade * gain * 32767))
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	sample.data = data
	return sample
