class_name Main
extends Node
## Haupt-Controller & Minispiel-Lobby für die Party-Games-Suite mit einheitlicher Couch-UI.
## Die Minispiele (Bumper Balls & Hexagon Heat) übernehmen im ARENA-Tab die Rolle der Maps/Arenen.

const BumperBallsSim = preload("res://core/bumper_balls_sim.gd")
const BumperBalls3D = preload("res://presentation/bumper_balls_3d.gd")
const BumperAI = preload("res://core/bumper_ai.gd")

const HexagonHeatSim = preload("res://core/hexagon_heat_sim.gd")
const HexagonHeat3D = preload("res://presentation/hexagon_heat_3d.gd")
const HexagonAI = preload("res://core/hexagon_ai.gd")
const ArcadeArenaPicker = preload("res://addons/arcade_ui/arcade_arena_picker.gd")

const ArcadeNav = preload("res://addons/arcade_ui/arcade_nav.gd")
const ArcadeMenuShell = preload("res://addons/arcade_ui/arcade_menu_shell.gd")
const ArcadePlayerCard = preload("res://addons/arcade_ui/arcade_player_card.gd")
const ArcadeNameModal = preload("res://addons/arcade_ui/arcade_name_modal.gd")
const ArcadePauseOverlay = preload("res://addons/arcade_ui/arcade_pause_overlay.gd")
const ArcadeMatchOverOverlay = preload("res://addons/arcade_ui/arcade_match_over_overlay.gd")
const ArcadeRankings = preload("res://addons/arcade_ui/arcade_rankings.gd")
const ArcadeDefaults = preload("res://addons/arcade_ui/arcade_defaults.gd")
const ArcadeTouchOverlay = preload("res://addons/arcade_ui/arcade_touch_overlay.gd")

enum Mode { LOBBY, BUMPER_BALLS, HEXAGON_HEAT }
enum CtrlMode { KB_WASD, KB_ARROWS, GP0, GP1, GP2, GP3, AI }

const MINIGAMES := [
	{"mode": Mode.BUMPER_BALLS, "name": "BUMPER BALLS", "desc": "Stoße deine Gegner mit deiner Kugel von der rutschigen Plattform. Last Man Standing gewinnt!"},
	{"mode": Mode.HEXAGON_HEAT, "name": "HEXAGON HEAT", "desc": "19 Kacheln über glühender Lava. Renne rechtzeitig auf die aufgerufene Farbe!"}
]

const PLAYER_COLORS := [
	Color(0.92, 0.25, 0.25),
	Color(0.22, 0.55, 0.95),
	Color(0.95, 0.78, 0.20),
	Color(0.25, 0.85, 0.40)
]

var _mode: Mode = Mode.LOBBY
var _selected_minigame_idx: int = 0
var _minigame_pool: Array[int] = [0, 1]
var _party_mix: bool = false
var _mix_round: int = 0
var _round_over_shown: bool = false

var _slot_ctrls: Array[CtrlMode] = [CtrlMode.KB_WASD, CtrlMode.AI, CtrlMode.AI, CtrlMode.AI]
var _slot_names: Array[String] = ["P1", "BOT 2", "BOT 3", "BOT 4"]
var _cup_scores: Array[int] = [0, 0, 0, 0]

# Aktive Simulation & Präsentation
var _current_sim: MinigameBase
var _current_view: Node3D
var _current_ais: Array = []

# UI Elemente
var _canvas: CanvasLayer
var _hud_time: Label
var _hud_status: RichTextLabel
var _hud_alert: RichTextLabel

var _ui_shell: ArcadeMenuShell
var _ui_cards: Array[ArcadePlayerCard] = []
var _ui_arena_picker: ArcadeArenaPicker
var _ui_mix_btn: Button
var _ui_lb_btn: Button
var _ui_lb_label: Label
var _ui_pause: ArcadePauseOverlay
var _ui_match_over: ArcadeMatchOverOverlay
var _ui_name_modal: ArcadeNameModal
var _ui_touch: ArcadeTouchOverlay
var _couch_lb: ArcadeRankings
var _rankings_eternal := false

func _ready() -> void:
	_init_slot_defaults()
	_setup_ui()
	_show_lobby()

func _init_slot_defaults() -> void:
	var defs := ArcadeDefaults.detect_slot_modes(4)
	for i in range(4):
		if i < defs.size():
			var d: Dictionary = defs[i]
			if d["kind"] == "gamepad":
				_slot_ctrls[i] = (CtrlMode.GP0 + int(d["device"])) as CtrlMode
			elif d["kind"] == "keyboard":
				_slot_ctrls[i] = CtrlMode.KB_WASD if i == 0 else CtrlMode.KB_ARROWS
			else:
				_slot_ctrls[i] = CtrlMode.AI

func _setup_ui() -> void:
	_canvas = CanvasLayer.new()
	add_child(_canvas)

	_couch_lb = ArcadeRankings.new("party_games")

	_hud_time = Label.new()
	_hud_time.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hud_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_time.offset_top = 16
	_hud_time.add_theme_font_size_override("font_size", 28)
	_canvas.add_child(_hud_time)

	_hud_alert = RichTextLabel.new()
	_hud_alert.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hud_alert.bbcode_enabled = true
	_hud_alert.fit_content = true
	_hud_alert.offset_top = 56
	_hud_alert.offset_bottom = 110
	_canvas.add_child(_hud_alert)

	_hud_status = RichTextLabel.new()
	_hud_status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hud_status.bbcode_enabled = true
	_hud_status.fit_content = true
	_hud_status.offset_bottom = -20
	_hud_status.offset_top = -60
	_hud_status.add_theme_font_size_override("normal_font_size", 22)
	_canvas.add_child(_hud_status)

	# --- ArcadeMenuShell ---
	_ui_shell = ArcadeMenuShell.new("PARTY GAMES 3D")
	_ui_shell.apply_theme_preset(ArcadeTheme.Preset.RETRO_GOLD)
	_canvas.add_child(_ui_shell)
	_ui_shell.start_requested.connect(_start_selected_series)

	# PLAYERS
	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 12)
	p_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ui_shell.players_box.add_child(p_row)
	for i in range(4):
		var card := ArcadePlayerCard.new(i, PLAYER_COLORS[i], false)
		card.set_player_name(_slot_names[i])
		_sync_card(card, i)
		var idx := i
		card.control_cycled.connect(func(_s): _cycle_ctrl(idx))
		card.name_clicked.connect(func(_s): _ui_name_modal.open(idx, _slot_names[idx]))
		p_row.add_child(card)
		_ui_cards.append(card)
	_ui_shell.wire_players_cards(_ui_cards)

	# ARENA (= Minispiel-Auswahl)
	_ui_arena_picker = ArcadeArenaPicker.new()
	_ui_arena_picker.min_enabled = 1
	var pg_items: Array[Dictionary] = [
		{"id": "0", "title": MINIGAMES[0]["name"], "subtitle": MINIGAMES[0]["desc"], "tags": ["Physik", "4 Spieler"], "enabled": _minigame_pool.has(0)},
		{"id": "1", "title": MINIGAMES[1]["name"], "subtitle": MINIGAMES[1]["desc"], "tags": ["Reaktion", "4 Spieler"], "enabled": _minigame_pool.has(1)},
	]
	_ui_arena_picker.set_arenas(pg_items)
	_ui_arena_picker.arena_focused.connect(func(aid: String) -> void:
		_selected_minigame_idx = int(aid)
		_update_arena_ui()
		_update_summary()
	)
	_ui_arena_picker.pool_changed.connect(func(ids: Array[String]) -> void:
		_minigame_pool.clear()
		for s in ids:
			_minigame_pool.append(int(s))
		if _minigame_pool.is_empty():
			_minigame_pool = [0]
		if not _minigame_pool.has(_selected_minigame_idx):
			_selected_minigame_idx = _minigame_pool[0]
		_update_arena_ui()
		_update_summary()
	)
	_ui_shell.arena_box.add_child(_ui_arena_picker)
	_ui_shell.wire_arena_picker(_ui_arena_picker, ArcadeMenuShell.Page.ARENA)

	# MATCH
	_ui_mix_btn = Button.new()
	_ui_mix_btn.custom_minimum_size = Vector2(420, 44)
	_ui_mix_btn.pressed.connect(func():
		_party_mix = not _party_mix
		_update_match_ui()
		_update_summary()
	)
	_ui_shell.match_box.add_child(_ui_mix_btn)
	_ui_shell.wire_subpage_focus(ArcadeMenuShell.Page.MATCH, [_ui_mix_btn])

	# EXTRA (Leaderboard)
	var lb_row := HBoxContainer.new()
	lb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lb_row.add_theme_constant_override("separation", 12)
	_ui_shell.extra_box.add_child(lb_row)
	_ui_lb_btn = Button.new()
	_ui_lb_btn.text = "ANSICHT: HIGHSCORES"
	_ui_lb_btn.custom_minimum_size = Vector2(180, 40)
	_ui_lb_btn.pressed.connect(func():
		_rankings_eternal = not _rankings_eternal
		_refresh_lb()
	)
	lb_row.add_child(_ui_lb_btn)
	var lb_reset := Button.new()
	lb_reset.text = "RESET"
	lb_reset.custom_minimum_size = Vector2(150, 40)
	lb_reset.pressed.connect(func():
		_couch_lb.reset_all()
		_refresh_lb()
	)
	lb_row.add_child(lb_reset)
	_ui_lb_label = Label.new()
	_ui_lb_label.custom_minimum_size = Vector2(540, 160)
	_ui_lb_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui_shell.extra_box.add_child(_ui_lb_label)
	ArcadeNav.wire_row_focus([_ui_lb_btn, lb_reset], true)
	_ui_shell.wire_subpage_focus(ArcadeMenuShell.Page.EXTRA, [_ui_lb_btn])

	# OVERLAYS
	_ui_pause = ArcadePauseOverlay.new()
	_canvas.add_child(_ui_pause)
	_ui_pause.resumed.connect(func(): get_tree().paused = false)
	_ui_pause.restarted.connect(func():
		get_tree().paused = false
		_start_selected_series()
	)
	_ui_pause.returned_to_lobby.connect(func():
		get_tree().paused = false
		_show_lobby()
	)

	_ui_match_over = ArcadeMatchOverOverlay.new()
	_canvas.add_child(_ui_match_over)
	_ui_match_over.rematch_pressed.connect(_on_rematch_or_next)
	_ui_match_over.lobby_pressed.connect(_show_lobby)

	_ui_name_modal = ArcadeNameModal.new()
	_canvas.add_child(_ui_name_modal)
	_ui_name_modal.name_confirmed.connect(func(s_idx: int, new_name: String):
		if s_idx >= 0 and s_idx < 4:
			_slot_names[s_idx] = new_name
			_ui_cards[s_idx].set_player_name(new_name)
			_update_summary()
	)

	_ui_touch = ArcadeTouchOverlay.new()
	_canvas.add_child(_ui_touch)
	_ui_touch.set_gameplay_active(false)

	_update_arena_ui()
	_update_match_ui()
	_refresh_lb()
	_update_summary()

func _sync_card(card: ArcadePlayerCard, i: int) -> void:
	match _slot_ctrls[i]:
		CtrlMode.KB_WASD: card.ctrl_btn.text = "HUMAN (WASD)"
		CtrlMode.KB_ARROWS: card.ctrl_btn.text = "HUMAN (Pfeile)"
		CtrlMode.GP0, CtrlMode.GP1, CtrlMode.GP2, CtrlMode.GP3:
			card.ctrl_btn.text = "GAMEPAD %d" % (int(_slot_ctrls[i]) - int(CtrlMode.GP0) + 1)
		CtrlMode.AI: card.ctrl_btn.text = "AI BOT"

func _cycle_ctrl(i: int) -> void:
	var order := [CtrlMode.KB_WASD, CtrlMode.KB_ARROWS, CtrlMode.GP0, CtrlMode.GP1, CtrlMode.AI]
	var cur := order.find(_slot_ctrls[i])
	_slot_ctrls[i] = order[(cur + 1) % order.size()]
	_sync_card(_ui_cards[i], i)
	_update_summary()

func _update_arena_ui() -> void:
	pass

func _update_match_ui() -> void:
	if _ui_mix_btn:
		_ui_mix_btn.text = "MODUS: %s" % ("PARTY MIX (Beide Spiele)" if _party_mix else "EINZEL-MINISPIEL")

func _update_summary() -> void:
	if _ui_shell:
		var gname: String = MINIGAMES[_selected_minigame_idx]["name"]
		var mode_s := "Party Mix" if _party_mix else gname
		_ui_shell.set_summary("4 Spieler | %s" % mode_s)

func _refresh_lb() -> void:
	if _ui_shell and _couch_lb:
		_ui_lb_btn.text = "ANSICHT: EWIG" if _rankings_eternal else "ANSICHT: HIGHSCORES"
		var lb_box := _ui_shell.extra_box.find_child("LbBox", true, false) as VBoxContainer
		if lb_box == null:
			var lb_scroll := ScrollContainer.new()
			lb_scroll.custom_minimum_size = Vector2(680, 220)
			lb_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			lb_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_ui_shell.extra_box.add_child(lb_scroll)
			lb_box = VBoxContainer.new()
			lb_box.name = "LbBox"
			lb_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lb_box.add_theme_constant_override("separation", 6)
			lb_scroll.add_child(lb_box)
		if _ui_lb_label:
			_ui_lb_label.visible = false
		_couch_lb.populate_view(lb_box, "wins", {"wins": "SIEGE", "survived": "ÜBERLEBT", "bumper": "BUMPER", "hexagon": "HEXAGON"}, _rankings_eternal, -1, "survived")

func _show_lobby() -> void:
	_mode = Mode.LOBBY
	_clear_current_game()
	_hud_time.visible = false
	_hud_alert.visible = false
	_hud_status.visible = false
	if _ui_match_over:
		_ui_match_over.visible = false
	if _ui_touch:
		_ui_touch.set_gameplay_active(false)
	if _ui_shell:
		_ui_shell.visible = true
		_ui_shell.show_page(ArcadeMenuShell.Page.MAIN)

func _start_selected_series() -> void:
	_mix_round = 0
	_cup_scores = [0, 0, 0, 0]
	var start_mode: Mode = MINIGAMES[_selected_minigame_idx]["mode"]
	if _party_mix:
		start_mode = MINIGAMES[0]["mode"]
	_start_game(start_mode)

func _on_rematch_or_next() -> void:
	if _party_mix and _mix_round == 0:
		_mix_round = 1
		_start_game(MINIGAMES[1]["mode"])
	else:
		_start_selected_series()

func _start_game(mode: Mode) -> void:
	_mode = mode
	_round_over_shown = false
	_clear_current_game()

	if _ui_shell:
		_ui_shell.visible = false
	if _ui_match_over:
		_ui_match_over.visible = false
	if _ui_touch:
		_ui_touch.set_gameplay_active(true)
	_hud_time.visible = true
	_hud_alert.visible = true
	_hud_status.visible = true

	match _mode:
		Mode.BUMPER_BALLS:
			var sim := BumperBallsSim.new(4)
			_current_sim = sim
			for i in range(4):
				if _slot_ctrls[i] == CtrlMode.AI:
					_current_ais.append(BumperAI.new(i + 1))
			var view := BumperBalls3D.new()
			_current_view = view
			add_child(view)
			view.bind(sim)
			sim.start_round()
		Mode.HEXAGON_HEAT:
			var sim := HexagonHeatSim.new(4)
			_current_sim = sim
			for i in range(4):
				if _slot_ctrls[i] == CtrlMode.AI:
					_current_ais.append(HexagonAI.new(i + 1))
			var view := HexagonHeat3D.new()
			_current_view = view
			add_child(view)
			view.bind(sim)
			sim.start_round()

func _clear_current_game() -> void:
	if _current_view != null:
		_current_view.queue_free()
		_current_view = null
	_current_sim = null
	_current_ais.clear()

func _read_slot_move(i: int) -> Vector2:
	match _slot_ctrls[i]:
		CtrlMode.KB_WASD:
			return PlayerInputSlot.get_move_for_device(PlayerInputSlot.DeviceType.KEYBOARD_WASD)
		CtrlMode.KB_ARROWS:
			return PlayerInputSlot.get_move_for_device(PlayerInputSlot.DeviceType.KEYBOARD_ARROWS)
		CtrlMode.GP0, CtrlMode.GP1, CtrlMode.GP2, CtrlMode.GP3:
			var dev := int(_slot_ctrls[i]) - int(CtrlMode.GP0)
			return PlayerInputSlot.get_move_for_device(PlayerInputSlot.DeviceType.JOYPAD, dev)
	return Vector2.ZERO

func _physics_process(delta: float) -> void:
	if _mode == Mode.LOBBY or _current_sim == null:
		return

	if _mode == Mode.BUMPER_BALLS:
		var sim: BumperBallsSim = _current_sim
		for i in range(4):
			if _slot_ctrls[i] != CtrlMode.AI:
				sim.set_input(i + 1, _read_slot_move(i))
		for ai in _current_ais:
			ai.update(sim)
		sim.update(delta)
	elif _mode == Mode.HEXAGON_HEAT:
		var sim: HexagonHeatSim = _current_sim
		for i in range(4):
			if _slot_ctrls[i] != CtrlMode.AI:
				sim.set_input(i + 1, _read_slot_move(i))
		for ai in _current_ais:
			ai.update(sim)
		sim.update(delta)

	_update_hud()

func _update_hud() -> void:
	var winners: Array[int] = []
	var is_over := false
	if _mode == Mode.BUMPER_BALLS:
		var sim: BumperBallsSim = _current_sim
		_hud_time.text = "★ BUMPER BALLS ★   %d s" % ceili(sim.time_remaining_s())
		_hud_alert.text = ""
		var parts: Array[String] = []
		var cols := ["#e53935", "#1e88e5", "#fdd835", "#43a047"]
		for id in sim.balls:
			var st := "AKTIV" if sim.balls[id].alive else "RAUS"
			parts.append("[color=%s]%s: %s[/color]" % [cols[id - 1], _slot_names[id - 1], st])
		_hud_status.text = "[center]%s[/center]" % "   |   ".join(parts)
		if sim.state == MinigameBase.State.FINISHED:
			is_over = true
			winners = sim.winners()
	elif _mode == Mode.HEXAGON_HEAT:
		var sim: HexagonHeatSim = _current_sim
		_hud_time.text = "★ HEXAGON HEAT ★   %d s" % ceili(sim.time_remaining_s())
		var cname: String = sim.get_color_name(sim.target_color)
		_hud_alert.text = "[center][font_size=26]ZIEL: [b]%s[/b][/font_size][/center]" % cname
		var parts: Array[String] = []
		var cols := ["#e53935", "#1e88e5", "#fdd835", "#43a047"]
		for id in sim.players:
			var st := "AKTIV" if sim.players[id].alive else "RAUS"
			parts.append("[color=%s]%s: %s[/color]" % [cols[id - 1], _slot_names[id - 1], st])
		_hud_status.text = "[center]%s[/center]" % "   |   ".join(parts)
		if sim.state == MinigameBase.State.FINISHED:
			is_over = true
			winners = sim.winners()

	if is_over and not _round_over_shown:
		_round_over_shown = true
		_handle_round_over(winners)

func _handle_round_over(winners: Array[int]) -> void:
	if _ui_touch:
		_ui_touch.set_gameplay_active(false)
	var w_names: Array[String] = []
	for w_id in winners:
		if w_id >= 1 and w_id <= 4:
			_cup_scores[w_id - 1] += 1
			w_names.append(_slot_names[w_id - 1])
	if _couch_lb:
		for i in range(4):
			var id := i + 1
			var survived := false
			if _mode == Mode.BUMPER_BALLS:
				var sim: BumperBallsSim = _current_sim
				survived = sim.balls[id].alive
			elif _mode == Mode.HEXAGON_HEAT:
				var sim: HexagonHeatSim = _current_sim
				survived = sim.players[id].alive
			_couch_lb.record_result(_slot_names[i], {"wins": int(winners.has(id)), "survived": int(survived), "bumper": int(_mode == Mode.BUMPER_BALLS), "hexagon": int(_mode == Mode.HEXAGON_HEAT)})
		_refresh_lb()

	var title := "UNENTSCHIEDEN!" if w_names.is_empty() else "🏆 SIEGER: %s 🏆" % ", ".join(w_names)
	var next_btn := "▶ NÄCHSTES MINISPIEL" if (_party_mix and _mix_round == 0) else "▶ REMATCH"
	if _ui_match_over:
		_ui_match_over.open(title, "Stand: %s:%d | %s:%d | %s:%d | %s:%d" % [
			_slot_names[0], _cup_scores[0], _slot_names[1], _cup_scores[1],
			_slot_names[2], _cup_scores[2], _slot_names[3], _cup_scores[3]
		], next_btn)

func _unhandled_input(event: InputEvent) -> void:
	if _mode != Mode.LOBBY and event.is_action_pressed("ui_cancel"):
		get_tree().paused = true
		if _ui_pause:
			_ui_pause.open()
