class_name Main
extends Node
## Haupt-Controller & Minispiel-Lobby für die Party-Games-Suite mit einheitlicher Couch-UI.
## Nutzt ArcadeHudBar, ArcadeCountdownOverlay, ArcadeAnnouncement, ArcadeAudio und eine Registry.

const BumperBallsSim = preload("res://core/bumper_balls_sim.gd")
const BumperBalls3D = preload("res://presentation/bumper_balls_3d.gd")
const BumperAI = preload("res://core/bumper_ai.gd")

const HexagonHeatSim = preload("res://core/hexagon_heat_sim.gd")
const HexagonHeat3D = preload("res://presentation/hexagon_heat_3d.gd")
const HexagonAI = preload("res://core/hexagon_ai.gd")

const HurdleSim = preload("res://core/hurdle_sim.gd")
const Hurdle3D = preload("res://presentation/hurdle_3d.gd")
const HurdleAI = preload("res://core/hurdle_ai.gd")

const KernelCompilingSim = preload("res://core/kernel_compiling_sim.gd")
const KernelCompiling3D = preload("res://presentation/kernel_compiling_3d.gd")
const KernelCompilingAI = preload("res://core/kernel_compiling_ai.gd")

const EscapeLavaSim = preload("res://core/escape_lava_sim.gd")
const EscapeLava3D = preload("res://presentation/escape_lava_3d.gd")
const EscapeLavaAI = preload("res://core/escape_lava_ai.gd")

const BowlingSim = preload("res://core/bowling_sim.gd")
const Bowling3D = preload("res://presentation/bowling_3d.gd")
const BowlingAI = preload("res://core/bowling_ai.gd")

const HarvestFoodSim = preload("res://core/harvest_food_sim.gd")
const HarvestFood3D = preload("res://presentation/harvest_food_3d.gd")
const HarvestFoodAI = preload("res://core/harvest_food_ai.gd")

const LaserLeapSim = preload("res://core/laser_leap_sim.gd")
const LaserLeap3D = preload("res://presentation/laser_leap_3d.gd")
const LaserLeapAI = preload("res://core/laser_leap_ai.gd")

const SignalFlagSim = preload("res://core/signal_flag_sim.gd")
const SignalFlag3D = preload("res://presentation/signal_flag_3d.gd")
const SignalFlagAI = preload("res://core/signal_flag_ai.gd")

const BoatRallySim = preload("res://core/boat_rally_sim.gd")
const BoatRally3D = preload("res://presentation/boat_rally_3d.gd")
const BoatRallyAI = preload("res://core/boat_rally_ai.gd")

const HauntedDreamsSim = preload("res://core/haunted_dreams_sim.gd")
const HauntedDreams3D = preload("res://presentation/haunted_dreams_3d.gd")
const HauntedDreamsAI = preload("res://core/haunted_dreams_ai.gd")

const BombsAwaySim = preload("res://core/bombs_away_sim.gd")
const BombsAway3D = preload("res://presentation/bombs_away_3d.gd")
const BombsAwayAI = preload("res://core/bombs_away_ai.gd")

const CrazyCutterSim = preload("res://core/crazy_cutter_sim.gd")
const CrazyCutter3D = preload("res://presentation/crazy_cutter_3d.gd")
const CrazyCutterAI = preload("res://core/crazy_cutter_ai.gd")

const ArcadeArenaPicker = preload("res://addons/arcade_ui/arcade_arena_picker.gd")
const ArcadeNav = preload("res://addons/arcade_ui/arcade_nav.gd")
const ArcadeMenuShell = preload("res://addons/arcade_ui/arcade_menu_shell.gd")
const ArcadeLogoIntro = preload("res://addons/arcade_ui/arcade_logo_intro.gd")
const ArcadePlayerCard = preload("res://addons/arcade_ui/arcade_player_card.gd")
const ArcadeNameModal = preload("res://addons/arcade_ui/arcade_name_modal.gd")
const ArcadePauseOverlay = preload("res://addons/arcade_ui/arcade_pause_overlay.gd")
const ArcadeMatchOverOverlay = preload("res://addons/arcade_ui/arcade_match_over_overlay.gd")
const ArcadeTournament = preload("res://addons/arcade_ui/arcade_tournament.gd")
const ArcadeSeriesOverlay = preload("res://addons/arcade_ui/arcade_series_overlay.gd")
const ArcadeRankings = preload("res://addons/arcade_ui/arcade_rankings.gd")
const ArcadeDefaults = preload("res://addons/arcade_ui/arcade_defaults.gd")
const ArcadeTouchOverlay = preload("res://addons/arcade_ui/arcade_touch_overlay.gd")
const ArcadeHudBar = preload("res://addons/arcade_ui/arcade_hud_bar.gd")
const ArcadeCountdownOverlay = preload("res://addons/arcade_ui/arcade_countdown_overlay.gd")
const ArcadeAnnouncement = preload("res://addons/arcade_ui/arcade_announcement.gd")
const ArcadeAudio = preload("res://addons/arcade_ui/arcade_audio.gd")
const PartySoundManager = preload("res://presentation/sound_manager.gd")

enum Mode { LOBBY, BUMPER_BALLS, HEXAGON_HEAT, HURDLE, KERNEL_COMPILING, ESCAPE_LAVA, BOWLING, HARVEST_FOOD, LASER_LEAP, SIGNAL_FLAG, BOAT_RALLY, HAUNTED_DREAMS, BOMBS_AWAY, CRAZY_CUTTER }
enum CtrlMode { KB_WASD, KB_ARROWS, GP0, GP1, GP2, GP3, AI }

const MINIGAMES := [
	{
		"mode": Mode.BUMPER_BALLS,
		"name": "BUMPER BALLS",
		"desc": "Stoße deine Gegner mit deiner Kugel von der rutschigen Plattform. Last Man Standing gewinnt!",
		"tags": ["Physik", "4 Spieler"],
		"stat_key": "bumper",
		"sim": BumperBallsSim,
		"view": BumperBalls3D,
		"ai": BumperAI
	},
	{
		"mode": Mode.HEXAGON_HEAT,
		"name": "HEXAGON HEAT",
		"desc": "19 Kacheln über glühender Lava. Renne rechtzeitig auf die aufgerufene Farbe!",
		"tags": ["Reaktion", "4 Spieler"],
		"stat_key": "hexagon",
		"sim": HexagonHeatSim,
		"view": HexagonHeat3D,
		"ai": HexagonAI
	},
	{
		"mode": Mode.HURDLE,
		"name": "HURDLE",
		"desc": "Renne auf der rasenden Bahn und springe im richtigen Moment über die Hürden!",
		"tags": ["Geschick", "4 Spieler"],
		"stat_key": "hurdle",
		"sim": HurdleSim,
		"view": Hurdle3D,
		"ai": HurdleAI
	},
	{
		"mode": Mode.KERNEL_COMPILING,
		"name": "KERNEL COMPILING",
		"desc": "Reagiere blitzschnell auf die angezeigten Richtungs- und Aktions-Prompts!",
		"tags": ["Reaktion", "4 Spieler"],
		"stat_key": "kernel",
		"sim": KernelCompilingSim,
		"view": KernelCompiling3D,
		"ai": KernelCompilingAI
	},
	{
		"mode": Mode.ESCAPE_LAVA,
		"name": "ESCAPE FROM LAVA",
		"desc": "Finde in jeder Etage die offenen Türen und entkomme der steigenden Lava!",
		"tags": ["Geschick", "4 Spieler"],
		"stat_key": "escape_lava",
		"sim": EscapeLavaSim,
		"view": EscapeLava3D,
		"ai": EscapeLavaAI
	},
	{
		"mode": Mode.BOWLING,
		"name": "NEON BOWLING (1v3)",
		"desc": "P1 rollt Energiekugeln — P2 bis P4 müssen ausweichen und springen!",
		"tags": ["1 vs 3", "Geschick"],
		"stat_key": "bowling",
		"sim": BowlingSim,
		"view": Bowling3D,
		"ai": BowlingAI
	},
	{
		"mode": Mode.HARVEST_FOOD,
		"name": "NEON HARVEST",
		"desc": "Sammle Energiekristalle in der Arena und bringe sie in deine Zielzone!",
		"tags": ["Sammeln", "4 Spieler"],
		"stat_key": "harvest",
		"sim": HarvestFoodSim,
		"view": HarvestFood3D,
		"ai": HarvestFoodAI
	},
	{
		"mode": Mode.LASER_LEAP,
		"name": "LASER LEAP",
		"desc": "Springe im richtigen Moment über den rotierenden Neon-Laserstrahl!",
		"tags": ["Timing", "4 Spieler"],
		"stat_key": "laser_leap",
		"sim": LaserLeapSim,
		"view": LaserLeap3D,
		"ai": LaserLeapAI
	},
	{
		"mode": Mode.SIGNAL_FLAG,
		"name": "SIGNAL FLAG",
		"desc": "Reagiere nur auf echte Kommandos — bei roten Bluffs Finger weg von den Tasten!",
		"tags": ["Reaktion", "4 Spieler"],
		"stat_key": "signal_flag",
		"sim": SignalFlagSim,
		"view": SignalFlag3D,
		"ai": SignalFlagAI
	},
	{
		"mode": Mode.BOAT_RALLY,
		"name": "BOAT RALLY",
		"desc": "Tippe [Space / A] zum Paddeln (oder halte Hoch) & weiche Neon-Minen aus!",
		"tags": ["Rennen", "4 Spieler"],
		"stat_key": "boat_rally",
		"sim": BoatRallySim,
		"view": BoatRally3D,
		"ai": BoatRallyAI
	},
	{
		"mode": Mode.HAUNTED_DREAMS,
		"name": "HAUNTED DREAMS",
		"desc": "Schütze den Traumkern in der Mitte und vertreibe die Neon-Phantome!",
		"tags": ["Arena", "4 Spieler"],
		"stat_key": "haunted_dreams",
		"sim": HauntedDreamsSim,
		"view": HauntedDreams3D,
		"ai": HauntedDreamsAI
	},
	{
		"mode": Mode.BOMBS_AWAY,
		"name": "BOMBS AWAY",
		"desc": "Balanciere auf der schwankenden Insel und weiche den Kanonenkugeln aus!",
		"tags": ["Ausweichen", "4 Spieler"],
		"stat_key": "bombs_away",
		"sim": BombsAwaySim,
		"view": BombsAway3D,
		"ai": BombsAwayAI
	},
	{
		"mode": Mode.CRAZY_CUTTER,
		"name": "CRAZY CUTTER",
		"desc": "Fahre die Neon-Kontur so schnell und genau wie möglich ab!",
		"tags": ["Präzision", "4 Spieler"],
		"stat_key": "crazy_cutter",
		"sim": CrazyCutterSim,
		"view": CrazyCutter3D,
		"ai": CrazyCutterAI
	}
]

const PLAYER_COLORS: Array[Color] = [
	Color(0.92, 0.25, 0.25),
	Color(0.22, 0.55, 0.95),
	Color(0.95, 0.78, 0.20),
	Color(0.25, 0.85, 0.40)
]

var _mode: Mode = Mode.LOBBY
var _selected_minigame_idx: int = 0
var _minigame_pool: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
var _party_mix: bool = false
var _mix_round: int = 0
var _round_over_shown: bool = false
var _waiting_countdown: bool = false
var _last_announcement: String = ""

var _slot_ctrls: Array[CtrlMode] = [CtrlMode.KB_WASD, CtrlMode.AI, CtrlMode.AI, CtrlMode.AI]
var _slot_names: Array[String] = ["P1", "BOT 2", "BOT 3", "BOT 4"]
var _cup_scores: Array[int] = [0, 0, 0, 0]
var _prev_action_a: Array[bool] = [false, false, false, false]

# Aktive Simulation & Präsentation
var _current_sim: MinigameBase
var _current_view: Node3D
var _current_ais: Array = []

# UI Elemente (arcade_ui)
var _canvas: CanvasLayer
var _hud_bar: ArcadeHudBar
var _countdown: ArcadeCountdownOverlay
var _announcement: ArcadeAnnouncement
var _audio: ArcadeAudio
var _sound_manager: PartySoundManager

var _ui_shell: ArcadeMenuShell
var _ui_cards: Array[ArcadePlayerCard] = []
var _ui_arena_picker: ArcadeArenaPicker
var _ui_mix_btn: Button
var _ui_lb_btn: Button
var _ui_lb_label: Label
var _ui_pause: ArcadePauseOverlay
var _ui_match_over: ArcadeMatchOverOverlay
var _series_controls: Dictionary = {}
var _tournament: ArcadeTournament
var _ui_series_overlay: ArcadeSeriesOverlay
var _ui_name_modal: ArcadeNameModal
var _ui_touch: ArcadeTouchOverlay
var _couch_lb: ArcadeRankings
var _rankings_eternal := false
var _fast_forward := false
var _ff_btn: Button

func _ready() -> void:
	var has_qa_shot := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			has_qa_shot = true
			break
	if not has_qa_shot:
		add_child(ArcadeLogoIntro.new())
	_init_slot_defaults()
	_setup_ui()
	_show_lobby()
	_handle_qa_cli_args()


func _handle_qa_cli_args() -> void:
	var shot_path := ""
	var game_idx := -1
	var wait_sec := 1.4
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_path = arg.substr(7)
		elif arg.begins_with("--game="):
			game_idx = int(arg.substr(7))
		elif arg.begins_with("--wait="):
			wait_sec = maxf(0.1, float(arg.substr(7)))
	if shot_path.is_empty():
		return
	for i in range(4):
		_slot_ctrls[i] = CtrlMode.AI
	var idx := posmod(game_idx if game_idx >= 0 else 0, MINIGAMES.size())
	_start_game(MINIGAMES[idx]["mode"])
	await get_tree().create_timer(wait_sec).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		var err := img.save_png(shot_path)
		print("[QA] Saved screenshot to %s (err=%d)" % [shot_path, err])
	get_tree().quit(0)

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
	_audio = ArcadeAudio.new()
	add_child(_audio)
	_sound_manager = PartySoundManager.new()
	_sound_manager.name = "SoundManager"
	add_child(_sound_manager)

	_hud_bar = ArcadeHudBar.new()
	_hud_bar.set_arcade_accent(Color(1.0, 0.78, 0.2))
	_hud_bar.visible = false
	_canvas.add_child(_hud_bar)
	_build_fast_forward_ui()

	_announcement = ArcadeAnnouncement.new()
	_canvas.add_child(_announcement)

	_countdown = ArcadeCountdownOverlay.new()
	_countdown.set_arcade_accent(Color(1.0, 0.85, 0.25))
	_countdown.countdown_finished.connect(func():
		_waiting_countdown = false
		if _current_sim:
			_current_sim.start_round()
	)
	_canvas.add_child(_countdown)

	# --- ArcadeMenuShell ---
	_ui_shell = ArcadeMenuShell.new("YARD PARTY")
	_ui_shell.auto_lobby_music = false  # Spiel spielt eigene Menümusik (sonst laufen zwei Tracks gleichzeitig)
	_ui_shell.apply_theme_preset(ArcadeTheme.Preset.RETRO_GOLD)
	_canvas.add_child(_ui_shell)
	_ui_shell.start_requested.connect(_start_selected_series)
	_ui_shell.music_volume_changed.connect(func(v: float): if _sound_manager: _sound_manager.set_music_volume(v))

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

	# ARENA (= Minispiel-Auswahl aus Registry)
	_ui_arena_picker = ArcadeArenaPicker.new()
	_ui_arena_picker.min_enabled = 0
	var pg_items: Array[Dictionary] = _build_arena_items()
	_ui_arena_picker.set_arenas(pg_items)
	_ui_shell.locale_changed.connect(func(_loc: String) -> void:
		_ui_arena_picker.set_arenas(_build_arena_items())
		_update_arena_ui()
		_update_match_ui()
		_update_summary()
	)
	_ui_arena_picker.arena_focused.connect(func(aid: String) -> void:
		_selected_minigame_idx = int(aid)
		_update_arena_ui()
		_update_summary()
	)
	_ui_arena_picker.pool_changed.connect(func(ids: Array[String]) -> void:
		_minigame_pool.clear()
		for s in ids:
			_minigame_pool.append(int(s))
		if not _minigame_pool.is_empty() and not _minigame_pool.has(_selected_minigame_idx):
			_selected_minigame_idx = _minigame_pool[0]
		_update_arena_ui()
		_update_match_ui()
		_update_summary()
	)
	_ui_shell.arena_box.add_child(_ui_arena_picker)
	_ui_shell.wire_arena_picker(_ui_arena_picker, ArcadeMenuShell.Page.ARENA)

func _build_arena_items() -> Array[Dictionary]:
	const DESC_KEYS := [
		"MG_BUMPER_DESC", "MG_HEX_DESC", "MG_HURDLE_DESC", "MG_KERNEL_DESC",
		"MG_LAVA_DESC", "MG_BOWL_DESC", "MG_HARVEST_DESC", "MG_LASER_DESC",
		"MG_SIGNAL_DESC", "MG_BOAT_DESC", "MG_HAUNTED_DESC", "MG_BOMBS_DESC", "MG_CUTTER_DESC"
	]
	var items: Array[Dictionary] = []
	for i in range(MINIGAMES.size()):
		var mg: Dictionary = MINIGAMES[i]
		var dkey: String = DESC_KEYS[i] if i < DESC_KEYS.size() else ""
		var sub: String = tr(dkey) if (dkey != "" and tr(dkey) != dkey) else str(mg["desc"])
		items.append({
			"id": str(i),
			"title": mg["name"],
			"subtitle": sub,
			"tags": mg["tags"],
			"enabled": _minigame_pool.has(i)
		})
	return items

	# MATCH
	_ui_mix_btn = Button.new()
	_ui_mix_btn.custom_minimum_size = Vector2(420, 44)
	_ui_mix_btn.pressed.connect(func():
		_party_mix = not _party_mix
		_update_match_ui()
		_update_summary()
	)
	_ui_shell.match_box.add_child(_ui_mix_btn)
	_series_controls = ArcadeTournament.build_match_controls(_ui_shell.match_box, ArcadeTournament.Mode.FIXED_ROUNDS, 3, 2, 10, func(_m: int, _t: int): _update_summary())
	_ui_shell.wire_subpage_focus(ArcadeMenuShell.Page.MATCH, [_ui_mix_btn, _series_controls["mode_btn"], _series_controls["target_btn"]])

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

	_ui_shell.enable_help_page("HILFE")
	var help_lbl := RichTextLabel.new()
	help_lbl.bbcode_enabled = true
	help_lbl.scroll_active = true
	help_lbl.custom_minimum_size = Vector2(740, 320)
	help_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	help_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	help_lbl.text = "\n".join([
		"[color=#66aaff][b]STEUERUNG:[/b][/color]",
		"  • [b]Spieler 1:[/b] WASD + Leertaste (Aktion / Sprung)",
		"  • [b]Spieler 2:[/b] Pfeiltasten + Enter (Aktion / Sprung)",
		"  • [b]Gamepad:[/b] Linker Stick / D-Pad + A (Aktion / Sprung)",
		"",
		"[color=#ffaa44][b]SPIELABLAUF:[/b][/color]",
		"  • Wähle unter [b]ARENA / MINISPIEL[/b] ein einzelnes Spiel oder starte ein [b]Best-of-Turnier[/b] unter [b]MATCH[/b].",
		"  • Alle 13 Minispiele (darunter 1v3- und Free-for-All-Disziplinen) zeigen ihre jeweilige Regel kurz beim Rundenstart an.",
		"  • Sind nur noch KI-Bots übrig, kannst du mit [b]Leertaste / A[/b] den 6×-Zeitraffer aktivieren.",
	])
	_ui_shell.help_box.add_child(help_lbl)

	# OVERLAYS
	_ui_pause = ArcadePauseOverlay.new()
	_canvas.add_child(_ui_pause)
	_ui_pause.resumed.connect(func():
		get_tree().paused = false
		for i in range(4):
			_prev_action_a[i] = _read_slot_action_a(i)
	)
	_ui_pause.restarted.connect(func():
		get_tree().paused = false
		_start_game(_mode)
	)
	_ui_pause.returned_to_lobby.connect(func():
		get_tree().paused = false
		_show_lobby()
	)
	_ui_pause.music_volume_changed.connect(func(v: float): if _sound_manager: _sound_manager.set_music_volume(v))
	_ui_pause.music_toggled.connect(func(m: bool): if _sound_manager: _sound_manager.set_music_muted(m))

	_ui_match_over = ArcadeMatchOverOverlay.new()
	_canvas.add_child(_ui_match_over)
	_ui_match_over.rematch_pressed.connect(_start_selected_series)
	_ui_match_over.lobby_pressed.connect(_show_lobby)

	_tournament = ArcadeTournament.new()
	_ui_series_overlay = ArcadeSeriesOverlay.new()
	_canvas.add_child(_ui_series_overlay)
	_ui_series_overlay.next_round_pressed.connect(_on_rematch_or_next)
	_ui_series_overlay.lobby_pressed.connect(_show_lobby)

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
	_ui_touch.pause_pressed.connect(func():
		if _mode != Mode.LOBBY and _ui_pause and not _ui_pause.visible and not (_ui_match_over and _ui_match_over.visible):
			_ui_pause.open()
	)

	_update_arena_ui()
	_update_match_ui()
	_refresh_lb()
	_update_summary()

func _sync_card(card: ArcadePlayerCard, i: int) -> void:
	match _slot_ctrls[i]:
		CtrlMode.KB_WASD: card.set_ctrl_mode(ArcadePlayerCard.CtrlMode.KB_WASD)
		CtrlMode.KB_ARROWS: card.set_ctrl_mode(ArcadePlayerCard.CtrlMode.KB_ARROWS)
		CtrlMode.GP0: card.set_ctrl_mode(ArcadePlayerCard.CtrlMode.GAMEPAD_1)
		CtrlMode.GP1: card.set_ctrl_mode(ArcadePlayerCard.CtrlMode.GAMEPAD_2)
		CtrlMode.GP2: card.set_ctrl_mode(ArcadePlayerCard.CtrlMode.GAMEPAD_3)
		CtrlMode.GP3: card.set_ctrl_mode(ArcadePlayerCard.CtrlMode.GAMEPAD_4)
		CtrlMode.AI: card.set_ctrl_mode(ArcadePlayerCard.CtrlMode.AI_BOT)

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
		_ui_mix_btn.text = "MODUS: %s" % ("PARTY MIX (%d SPIELE)" % _minigame_pool.size() if _party_mix else "EINZEL-MINISPIEL")

func _update_summary() -> void:
	if _ui_shell:
		var gname: String = MINIGAMES[_selected_minigame_idx]["name"]
		var mode_s := "Party Mix" if _party_mix else gname
		_ui_shell.set_summary("4 Spieler | %s" % mode_s)

func _refresh_lb() -> void:
	if _ui_shell and _couch_lb:
		if _ui_lb_btn:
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
		if _rankings_eternal:
			_couch_lb.populate_view(lb_box, "damped_win_rate", {
				"win_rate": "SIEG-%", "wins": "SIEGE", "survived": "ÜBERLEBT"
			}, true, -1, "wins")
		else:
			_couch_lb.populate_view(lb_box, "survived", {
				"wins": "SIEGE", "survived": "ÜBERLEBT",
				"bumper": "BUMPER", "hexagon": "HEXAGON",
				"hurdle": "HURDLE", "kernel": "KERNEL",
				"escape_lava": "LAVA", "bowling": "BOWLING",
				"harvest": "HARVEST", "laser_leap": "LASER", "signal_flag": "SIGNAL"
			}, false, -1, "wins", {"min_wins": 1})

func _find_registry_entry(mode: Mode) -> Dictionary:
	for mg in MINIGAMES:
		if mg["mode"] == mode:
			return mg
	return {}

func _show_lobby() -> void:
	_mode = Mode.LOBBY
	_set_fast_forward(false)
	_clear_current_game()
	if _hud_bar:
		_hud_bar.visible = false
	if _announcement:
		_announcement.visible = false
	if _ui_match_over:
		_ui_match_over.visible = false
	if _ui_series_overlay:
		_ui_series_overlay.visible = false
	if _ui_touch:
		_ui_touch.set_gameplay_active(false)
	if _ui_shell:
		_ui_shell.visible = true
		_ui_shell.show_page(ArcadeMenuShell.Page.MAIN)
	if _sound_manager:
		_sound_manager.play_music("lobby")

func _start_selected_series() -> void:
	_mix_round = 0
	_cup_scores = [0, 0, 0, 0]
	var t_mode: int = (_series_controls["get_mode"] as Callable).call() if _series_controls.has("get_mode") else ArcadeTournament.Mode.SINGLE
	var t_target: int = (_series_controls["get_target"] as Callable).call() if _series_controls.has("get_target") else 1
	if _tournament:
		_tournament.start(_slot_names, [], t_mode, t_target, true)
	var start_mode: Mode = MINIGAMES[_selected_minigame_idx]["mode"]
	if _party_mix and not _minigame_pool.is_empty():
		start_mode = MINIGAMES[_minigame_pool[0]]["mode"]
	_start_game(start_mode)

func _on_rematch_or_next() -> void:
	if _tournament:
		_tournament.advance_round()
	if _party_mix and not _minigame_pool.is_empty():
		_mix_round = (_mix_round + 1) % _minigame_pool.size()
		_start_game(MINIGAMES[_minigame_pool[_mix_round]]["mode"])
	else:
		_start_game(MINIGAMES[_selected_minigame_idx]["mode"])

func _start_game(mode: Mode) -> void:
	var cfg := _find_registry_entry(mode)
	if cfg.is_empty():
		return
	_mode = mode
	_round_over_shown = false
	_last_announcement = ""
	_prev_action_a = [false, false, false, false]
	_clear_current_game()

	if _ui_shell:
		_ui_shell.visible = false
	if _ui_match_over:
		_ui_match_over.visible = false
	if _ui_series_overlay:
		_ui_series_overlay.visible = false
	if _ui_touch:
		_ui_touch.set_gameplay_active(true)
	if _hud_bar:
		_hud_bar.visible = true
		_hud_bar.setup_slots(_slot_names, PLAYER_COLORS, 4)

	var sim: MinigameBase = cfg["sim"].new(4)
	_current_sim = sim
	if _sound_manager:
		_sound_manager.bind_sim(sim)
		_sound_manager.play_music("minigame")
	for i in range(4):
		if _slot_ctrls[i] == CtrlMode.AI:
			_current_ais.append(cfg["ai"].new(i + 1))
	var view: Node3D = cfg["view"].new()
	_current_view = view
	add_child(view)
	view.bind(sim)

	if _announcement:
		_announcement.show_banner(cfg["name"], cfg["desc"], Color(1.0, 0.78, 0.2), 1.6)
	if _countdown:
		_waiting_countdown = true
		_countdown.start(["3", "2", "1", "GO!"], 0.55, _audio)
	else:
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

func _read_slot_action_a(i: int) -> bool:
	match _slot_ctrls[i]:
		CtrlMode.KB_WASD:
			return Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E)
		CtrlMode.KB_ARROWS:
			return Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_SHIFT)
		CtrlMode.GP0, CtrlMode.GP1, CtrlMode.GP2, CtrlMode.GP3:
			var dev := int(_slot_ctrls[i]) - int(CtrlMode.GP0)
			return Input.is_joy_button_pressed(dev, JOY_BUTTON_A)
	return false

func _physics_process(delta: float) -> void:
	if _mode == Mode.LOBBY or _current_sim == null or _waiting_countdown:
		return

	for i in range(4):
		if _slot_ctrls[i] != CtrlMode.AI:
			var act := _read_slot_action_a(i)
			var act_just := act and not _prev_action_a[i]
			_prev_action_a[i] = act
			_current_sim.set_player_input(i + 1, _read_slot_move(i), act, act_just, false)
	var rem := delta
	while rem > 0.0:
		var step := minf(rem, 0.02)
		rem -= step
		for ai in _current_ais:
			ai.update(_current_sim)
		_current_sim.update(step)

	_update_hud()
	_update_fast_forward_state()

func _update_hud() -> void:
	if _current_sim == null:
		return
	if _hud_bar:
		_hud_bar.set_timer(_current_sim.time_remaining_s())
		for i in range(4):
			var id := i + 1
			_hud_bar.set_score(i, _current_sim.get_player_score(id))
			_hud_bar.set_meter(i, _current_sim.get_player_meter(id), true)

	var ann := _current_sim.get_announcement_text()
	if ann != _last_announcement:
		_last_announcement = ann
		if ann != "" and _announcement:
			_announcement.show_banner(ann, "", Color(0.35, 0.85, 1.0), 1.4)

	if _current_sim.state == MinigameBase.State.FINISHED and not _round_over_shown:
		_round_over_shown = true
		_handle_round_over(_current_sim.winners())

func _handle_round_over(winners: Array[int]) -> void:
	_set_fast_forward(false)
	if _ff_btn:
		_ff_btn.visible = false
	if _ui_touch:
		_ui_touch.set_gameplay_active(false)
	if _audio:
		_audio.play_sfx("confirm")
	if _sound_manager:
		_sound_manager.play_music("victory")
	var w_names: Array[String] = []
	for w_id in winners:
		if w_id >= 1 and w_id <= 4:
			_cup_scores[w_id - 1] += 1
			w_names.append(_slot_names[w_id - 1])
	var stat_key := _current_sim.get_stat_key() if _current_sim else ""
	if _couch_lb:
		for i in range(4):
			var id := i + 1
			var survived := _current_sim.get_player_alive(id) if _current_sim else false
			var stats := {"wins": int(winners.has(id)), "survived": int(survived)}
			if stat_key != "":
				stats[stat_key] = 1
			_couch_lb.record_result(_slot_names[i], stats)
		_refresh_lb()

	var title := "UNENTSCHIEDEN!" if w_names.is_empty() else "🏆 SIEGER: %s 🏆" % ", ".join(w_names)
	var winner_first := w_names[0] if not w_names.is_empty() else ""
	if _tournament:
		var res := _tournament.record_round_winner(winner_first, 1)
		if not bool(res["is_series_over"]) and _ui_series_overlay:
			_ui_series_overlay.open(int(res["round"]), res["standings"], _tournament.progress_label())
			return
		var final_standings: Array[Dictionary] = res["standings"] if _tournament.mode != ArcadeTournament.Mode.SINGLE else ([] as Array[Dictionary])
		var champ := _tournament.champion() if (_tournament.mode != ArcadeTournament.Mode.SINGLE and _tournament.champion() != "") else ""
		var final_title := "🏆 CHAMPION: %s 🏆" % champ if champ != "" else title
		if _ui_match_over:
			_ui_match_over.open(final_title, _tournament.progress_label(), "▶ REMATCH", final_standings)
		return
	if _ui_match_over:
		_ui_match_over.open(title, "", "▶ REMATCH")

func _unhandled_input(event: InputEvent) -> void:
	if _mode == Mode.LOBBY:
		return
	if _ui_pause and _ui_pause.visible:
		return
	if _ui_match_over and _ui_match_over.visible:
		return
	if ArcadeNav.is_start(event) or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_set_fast_forward(false)
		if _ui_pause:
			_ui_pause.open()
		return
	if event.is_pressed() and not event.is_echo() and _can_fast_forward():
		var toggle_ff := false
		if event is InputEventKey:
			var k := event as InputEventKey
			var code := k.physical_keycode if k.keycode == 0 else k.keycode
			if code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
				toggle_ff = true
		elif event is InputEventJoypadButton:
			if (event as InputEventJoypadButton).button_index == JOY_BUTTON_A:
				toggle_ff = true
		if toggle_ff:
			_toggle_fast_forward()
			get_viewport().set_input_as_handled()


func _build_fast_forward_ui() -> void:
	_ff_btn = Button.new()
	_ff_btn.name = "FastForwardButton"
	_ff_btn.focus_mode = Control.FOCUS_NONE
	_ff_btn.visible = false
	_ff_btn.anchor_left = 0.5
	_ff_btn.anchor_right = 0.5
	_ff_btn.anchor_top = 1.0
	_ff_btn.anchor_bottom = 1.0
	_ff_btn.offset_left = -210.0
	_ff_btn.offset_right = 210.0
	_ff_btn.offset_top = -62.0
	_ff_btn.offset_bottom = -16.0
	_ff_btn.add_theme_font_size_override("font_size", 18)
	_ff_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.17, 0.88)
	sb.border_color = Color(1.0, 0.78, 0.20, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	_ff_btn.add_theme_stylebox_override("normal", sb)
	_ff_btn.add_theme_stylebox_override("hover", sb)
	_ff_btn.add_theme_stylebox_override("pressed", sb)
	_ff_btn.pressed.connect(_toggle_fast_forward)
	_canvas.add_child(_ff_btn)
	_set_fast_forward(false)


func _can_fast_forward() -> bool:
	if _mode == Mode.LOBBY or _current_sim == null or _waiting_countdown or _round_over_shown:
		return false
	if (_ui_pause and _ui_pause.visible) or (_ui_match_over and _ui_match_over.visible) or (_ui_series_overlay and _ui_series_overlay.visible):
		return false
	if _current_sim.state == MinigameBase.State.FINISHED:
		return false
	var alive_humans := 0
	var total_alive := 0
	for i in range(4):
		var id := i + 1
		if _current_sim.get_player_alive(id):
			total_alive += 1
			if _slot_ctrls[i] != CtrlMode.AI:
				alive_humans += 1
	return alive_humans == 0 and total_alive >= 2


func _set_fast_forward(enabled: bool) -> void:
	_fast_forward = enabled
	Engine.time_scale = 6.0 if _fast_forward else 1.0
	if _ff_btn:
		_ff_btn.text = "⏩ ZEITRAFFER 6× AKTIV  [SPACE / A]" if _fast_forward else "⏩ VORSPULEN (6×)  [SPACE / A]"


func _toggle_fast_forward() -> void:
	if not _can_fast_forward():
		_set_fast_forward(false)
		return
	_set_fast_forward(not _fast_forward)


func _update_fast_forward_state() -> void:
	var can_ff := _can_fast_forward()
	if not can_ff and _fast_forward:
		_set_fast_forward(false)
	if _ff_btn:
		_ff_btn.visible = can_ff
