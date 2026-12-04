class_name O2Gauge
extends Control

## The O2 pipe on the left wall (ART_BIBLE 10): one cell per breath, filled from the bottom, the
## figure under it and the next drain as a chevron and a number. A previewed turn flashes the
## cells it would burn (or add); with nothing selected the cells the next drain takes pulse.
## A committed turn plays on the pipe: the air it restored rises first, then the drain falls.

signal tip_shown(title: String, body: String, anchor: Rect2)
signal tip_hidden

## A committed turn plays out on the pipe: the air it restored rises first, then the drain
## takes its share, so a Breathe never looks like a no-op next to the drain.
const REFILL_RISE := 0.5
const REFILL_HOLD := 0.2
const REFILL_FALL := 0.5

var _hud: HudModel
var _bar: O2BarModel
var _time: float = 0.0
var _turn_from: int = 0
var _turn_peak: int = 0
var _turn_t: float = -1.0

@onready var frame: Panel = $Frame
@onready var cells: ColorRect = $Cells
@onready var value_label: Label = $ValueLabel
@onready var drain_chevrons: HBoxContainer = $DrainChevrons
@onready var drain_label: Label = $DrainChevrons/DrainLabel
@onready var warning_banner: Label = $WarningBanner


func _ready() -> void:
	mouse_entered.connect(_on_hover)
	mouse_exited.connect(func() -> void: tip_hidden.emit())
	set_process(false)


func set_state(hud: HudModel, bar: O2BarModel) -> void:
	_hud = hud
	_bar = bar
	_apply()
	set_process(_wants_process())


## Plays the turn that just resolved: air `before`, up to `peak` (what the action
## restored), then down to the figure the pipe now holds.
func play_turn(before: int, peak: int) -> void:
	if _bar == null or peak <= _bar.after or before >= peak or not MotionSetting.enabled:
		return
	_turn_from = before
	_turn_peak = peak
	_turn_t = 0.0
	set_process(true)


func is_playing_turn() -> bool:
	return _turn_t >= 0.0


## Air level drawn right now: the real air, or the animated one mid-turn.
func shown_level() -> float:
	if _turn_t < 0.0:
		return float(_bar.current)
	if _turn_t < REFILL_RISE:
		return lerpf(float(_turn_from), float(_turn_peak), _turn_t / REFILL_RISE)
	if _turn_t < REFILL_RISE + REFILL_HOLD:
		return float(_turn_peak)
	return lerpf(float(_turn_peak), float(_bar.after), (_turn_t - REFILL_RISE - REFILL_HOLD) / REFILL_FALL)


func _wants_process() -> bool:
	return _hud != null and (_turn_t >= 0.0 or _hud.warning != TurnaroundWarning.NONE)


func _process(delta: float) -> void:
	_time += delta
	if _turn_t >= 0.0:
		_turn_t += delta
		if _turn_t >= REFILL_RISE + REFILL_HOLD + REFILL_FALL:
			_turn_t = -1.0
	_apply()
	set_process(_wants_process())


func _apply() -> void:
	if _hud == null or _bar == null or not is_node_ready():
		return
	var tone := _tone()
	var playing := _turn_t >= 0.0
	var material := cells.material as ShaderMaterial
	material.set_shader_parameter("cells", float(maxi(_bar.max_o2, 1)))
	material.set_shader_parameter("level", shown_level())
	material.set_shader_parameter("preview", -1.0 if playing or _bar.current == _bar.after else float(_bar.after))
	material.set_shader_parameter("drain_cells", float(_hud.drain))
	material.set_shader_parameter("pulse", 1.0 if MotionSetting.enabled else 0.0)
	material.set_shader_parameter("area_size", cells.size)
	material.set_shader_parameter("tone", tone)
	material.set_shader_parameter("flash_colour", Palette.token("WARN") if not _bar.fatal else Palette.colour("parchment"))
	value_label.text = "%d" % (roundi(shown_level()) if playing else _bar.current)
	drain_label.text = "%d" % _hud.drain
	drain_chevrons.modulate = Palette.token("WARN") if _hud.backpack_used > 0 else Palette.token("DIM")
	warning_banner.visible = _hud.warning != TurnaroundWarning.NONE or _hud.oxygen_level != OxygenAlert.NORMAL
	warning_banner.text = "NO AIR" if _hud.oxygen_level == OxygenAlert.CRITICAL else "LOW AIR"
	var pulse := 0.5 + 0.5 * sin(_time * 8.0) if _hud.warning != TurnaroundWarning.NONE and MotionSetting.enabled else 0.0
	frame.self_modulate = Color.WHITE.lerp(tone.lightened(0.3), 0.55 * pulse)


func _tone() -> Color:
	if _hud.oxygen_level == OxygenAlert.CRITICAL or _bar.fatal:
		return Palette.token("BAD")
	if _hud.oxygen_level == OxygenAlert.LOW or _hud.warning != TurnaroundWarning.NONE:
		return Palette.token("WARN")
	return Palette.token("GOOD")


func _on_hover() -> void:
	var tip := DisplayNames.tip(&"term", "o2")
	var body := String(tip.get("body", ""))
	if _hud != null:
		body += "\n%d of %d now. Next turn costs %d." % [_hud.o2, _hud.max_o2, _hud.drain]
	tip_shown.emit(String(tip.get("title", "Oxygen")), body, get_global_rect())
