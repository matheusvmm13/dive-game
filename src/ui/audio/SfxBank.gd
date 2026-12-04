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

## The 25 events of GDD 8.3 as recipes (REQ-AUDIO-001). The `SfxDef` file of an event carries the
## volume and the haptic; its stream stays empty until real files exist and this recipe fills it.
const EVENT_RECIPES := {
	&"card_play": RECIPES[FeedbackCues.SHIFT],
	&"belt_slide": [[0, 0, 90, NOISE, 0.22]],
	&"flush": [[300, 150, 120, SQUARE, 0.3], [0, 0, 60, NOISE, 0.3]],
	&"power_cell_gain": RECIPES[FeedbackCues.BATTERY],
	&"power_cell_spend": [[1000, 600, 90, SQUARE, 0.3]],
	&"tool_play": RECIPES[FeedbackCues.GADGET],
	&"relic_pickup": RECIPES[FeedbackCues.GRAB],
	&"tier_reveal": RECIPES[FeedbackCues.SCAN],
	&"coral_smash": [[0, 0, 110, NOISE, 0.7], [140, 70, 90, SQUARE, 0.4]],
	&"vent_hiss": [[0, 0, 320, NOISE, 0.28]],
	&"current_push": RECIPES[FeedbackCues.CURRENT],
	&"cable_snag_tug": [[90, 60, 150, SQUARE, 0.5]],
	&"toxic_pocket_hiss": [[0, 0, 250, NOISE, 0.4], [200, 120, 120, SINE, 0.25]],
	&"sealed_case_open": [[400, 800, 100, SINE, 0.4], [1000, 1000, 100, SINE, 0.4]],
	&"low_o2_alarm": RECIPES[FeedbackCues.LOW_OXYGEN],
	&"blackout": RECIPES[FeedbackCues.BLACKOUT],
	&"surface": RECIPES[FeedbackCues.EXTRACT],
	&"archive_stamp": [[120, 60, 80, SQUARE, 0.8], [0, 0, 50, NOISE, 0.5]],
	&"scrap": [[300, 100, 160, SQUARE, 0.35]],
	&"bench_confirm": [[500, 500, 70, SQUARE, 0.3], [750, 750, 110, SQUARE, 0.3]],
	&"quota_met_stamp": [[110, 55, 110, SQUARE, 0.8], [520, 520, 90, SINE, 0.45], [780, 780, 90, SINE, 0.45], [1040, 1040, 220, SINE, 0.45]],
	&"ui_move": [[900, 900, 25, SINE, 0.25]],
	&"ui_confirm": [[700, 900, 50, SINE, 0.35]],
	&"ui_back": [[600, 400, 60, SINE, 0.3]],
	&"codex_new": [[800, 800, 70, SINE, 0.4], [1000, 1000, 70, SINE, 0.4], [1300, 1300, 140, SINE, 0.4]],
}


static func event_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for key in EVENT_RECIPES:
		ids.append(key)
	return ids


static func for_event(event: StringName) -> AudioStreamWAV:
	return _stream(_render(EVENT_RECIPES[event]), false)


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
