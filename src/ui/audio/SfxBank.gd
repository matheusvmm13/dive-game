class_name SfxBank
extends RefCounted

## Placeholder sound effects synthesised in code (sines, noise, square), so the
## game has audio feedback without any asset files. Deterministic per cue.

const MIX_RATE := 22050

const SINE := 0
const SQUARE := 1
const NOISE := 2

## Each cue is a list of segments: [start_hz, end_hz, milliseconds, wave, gain].
const RECIPES := {
	FeedbackCues.SHIFT: [[0, 0, 35, NOISE, 0.55], [180, 120, 40, SQUARE, 0.35]],
	FeedbackCues.MOVE: [[0, 0, 130, NOISE, 0.30]],
	FeedbackCues.CURRENT: [[200, 420, 200, SINE, 0.45]],
	FeedbackCues.GRAB: [[600, 600, 55, SINE, 0.5], [900, 900, 75, SINE, 0.5]],
	FeedbackCues.DROP: [[320, 140, 130, SINE, 0.5]],
	FeedbackCues.O2_RESTORE: [[0, 0, 260, NOISE, 0.35]],
	FeedbackCues.SCAN: [[1200, 1000, 170, SINE, 0.4]],
	FeedbackCues.GADGET: [[500, 500, 60, SQUARE, 0.3], [700, 700, 60, SQUARE, 0.3], [950, 950, 80, SQUARE, 0.3]],
	FeedbackCues.DRAW: [[800, 800, 80, SINE, 0.45], [1100, 1100, 120, SINE, 0.45]],
	FeedbackCues.LOW_OXYGEN: [[70, 50, 140, SINE, 0.7]],
	FeedbackCues.BLACKOUT: [[220, 55, 750, SINE, 0.7]],
	FeedbackCues.EXTRACT: [[520, 520, 90, SINE, 0.45], [660, 660, 90, SINE, 0.45], [780, 780, 90, SINE, 0.45], [1040, 1040, 200, SINE, 0.45]],
	FeedbackCues.DENIED: [[110, 100, 160, SQUARE, 0.35]],
	FeedbackCues.BATTERY: [[700, 1000, 90, SQUARE, 0.3]],
}


static func for_cue(cue: int) -> AudioStreamWAV:
	return _stream(_render(RECIPES[cue]), false)


## A looping double thump, played while oxygen is critical.
static func heartbeat() -> AudioStreamWAV:
	var thump := [[70, 45, 90, SINE, 0.8]]
	var data := _render(thump)
	data.append_array(_silence(100))
	data.append_array(_render(thump))
	data.append_array(_silence(620))
	return _stream(data, true)


static func _stream(data: PackedByteArray, loop: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = data.size() / 2
	return stream


static func _render(segments: Array) -> PackedByteArray:
	var data := PackedByteArray()
	var noise_state := 12345
	for segment in segments:
		var count := int(MIX_RATE * segment[2] / 1000.0)
		var phase := 0.0
		for i in count:
			var progress := float(i) / count
			var frequency := lerpf(segment[0], segment[1], progress)
			phase += TAU * frequency / MIX_RATE
			var value := 0.0
			match segment[3]:
				SINE:
					value = sin(phase)
				SQUARE:
					value = 1.0 if sin(phase) >= 0.0 else -1.0
				NOISE:
					noise_state = (noise_state * 1103515245 + 12345) & 0x7fffffff
					value = (noise_state / float(0x7fffffff)) * 2.0 - 1.0
			var envelope := pow(1.0 - progress, 1.5)
			var sample := int(clampf(value * envelope * segment[4], -1.0, 1.0) * 32767.0)
			data.resize(data.size() + 2)
			data.encode_s16(data.size() - 2, sample)
	return data


static func _silence(milliseconds: int) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(int(MIX_RATE * milliseconds / 1000.0) * 2)
	return data
