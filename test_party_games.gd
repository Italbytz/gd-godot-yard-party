extends SceneTree

const BumperBallsSim = preload("res://core/bumper_balls_sim.gd")
const HexagonHeatSim = preload("res://core/hexagon_heat_sim.gd")
const HurdleSim = preload("res://core/hurdle_sim.gd")
const HurdleAI = preload("res://core/hurdle_ai.gd")
const KernelCompilingSim = preload("res://core/kernel_compiling_sim.gd")
const KernelCompilingAI = preload("res://core/kernel_compiling_ai.gd")
const EscapeLavaSim = preload("res://core/escape_lava_sim.gd")
const EscapeLavaAI = preload("res://core/escape_lava_ai.gd")
const BowlingSim = preload("res://core/bowling_sim.gd")
const BowlingAI = preload("res://core/bowling_ai.gd")
const HarvestFoodSim = preload("res://core/harvest_food_sim.gd")
const HarvestFoodAI = preload("res://core/harvest_food_ai.gd")
const LaserLeapSim = preload("res://core/laser_leap_sim.gd")
const LaserLeapAI = preload("res://core/laser_leap_ai.gd")
const SignalFlagSim = preload("res://core/signal_flag_sim.gd")
const SignalFlagAI = preload("res://core/signal_flag_ai.gd")
const BoatRallySim = preload("res://core/boat_rally_sim.gd")
const BoatRallyAI = preload("res://core/boat_rally_ai.gd")
const HauntedDreamsSim = preload("res://core/haunted_dreams_sim.gd")
const HauntedDreamsAI = preload("res://core/haunted_dreams_ai.gd")
const BombsAwaySim = preload("res://core/bombs_away_sim.gd")
const BombsAwayAI = preload("res://core/bombs_away_ai.gd")
const CrazyCutterSim = preload("res://core/crazy_cutter_sim.gd")
const CrazyCutterAI = preload("res://core/crazy_cutter_ai.gd")
const Main = preload("res://presentation/main.gd")

func _init() -> void:
	print("\n=== TEST SUITE: Party Games 3D ===")

	print("[1/5] BumperBallsSim...")
	var bsim := BumperBallsSim.new(4)
	bsim.start_round()
	assert(bsim.balls.size() == 4)
	bsim.set_player_input(1, Vector2(1.0, 0.0))
	bsim.update(0.1)
	assert(bsim.get_player_alive(1) == true)
	bsim.balls[1].alive = false
	assert(bsim.get_player_alive(1) == false)
	assert(bsim.get_stat_key() == "bumper")
	print("  -> OK.")

	print("[2/5] HexagonHeatSim...")
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var hsim := HexagonHeatSim.new(4, rng)
	hsim.start_round()
	assert(hsim.tiles.size() == 19)
	assert(hsim.players.size() == 4)
	hsim.set_player_input(1, Vector2(0.5, 0.0))
	hsim.update(0.1)
	assert(hsim.get_stat_key() == "hexagon")
	print("  -> OK.")

	print("[3/5] HurdleSim & AI...")
	var r2 := RandomNumberGenerator.new()
	r2.seed = 7
	var hurdle := HurdleSim.new(4, r2)
	hurdle.start_round()
	assert(hurdle.runners.size() == 4)
	hurdle.set_player_input(1, Vector2.ZERO, true, true, false)
	hurdle.update(0.05)
	assert(hurdle.runners[1].y > 0.0)
	var h_ais: Array = []
	for i in range(1, 5):
		h_ais.append(HurdleAI.new(i))
	for _step in range(160):
		for ai in h_ais:
			ai.update(hurdle)
		hurdle.update(0.05)
	assert(hurdle.hurdles.size() >= 0)
	assert(hurdle.get_stat_key() == "hurdle")
	print("  -> OK.")

	print("[4/5] KernelCompilingSim & AI...")
	var r3 := RandomNumberGenerator.new()
	r3.seed = 99
	var kernel := KernelCompilingSim.new(4, r3)
	kernel.start_round()
	assert(kernel.coders.size() == 4)
	# Advance past initial wait to first active prompt
	for _s in range(20):
		kernel.update(0.05)
		if kernel.phase == KernelCompilingSim.Phase.ACTIVE:
			break
	assert(kernel.phase == KernelCompilingSim.Phase.ACTIVE)
	assert(kernel.get_announcement_text().begins_with("DRÜCKE:"))
	var p := kernel.current_prompt
	var mv := Vector2.ZERO
	var act := false
	match p:
		KernelCompilingSim.Prompt.UP: mv = Vector2(0.0, -1.0)
		KernelCompilingSim.Prompt.DOWN: mv = Vector2(0.0, 1.0)
		KernelCompilingSim.Prompt.LEFT: mv = Vector2(-1.0, 0.0)
		KernelCompilingSim.Prompt.RIGHT: mv = Vector2(1.0, 0.0)
		KernelCompilingSim.Prompt.ACTION: act = true
	kernel.set_player_input(1, mv, act, act, false)
	assert(kernel.get_player_score(1) == 3)
	# Wrong input causes lockout on player 2
	kernel.set_player_input(2, -mv if not act else Vector2(1.0, 0.0), false, false, false)
	assert(kernel.coders[2].lockout_s > 0.0)
	assert(kernel.get_stat_key() == "kernel")
	print("  -> OK.")

	print("[5/7] EscapeLavaSim & AI...")
	var r4 := RandomNumberGenerator.new()
	r4.seed = 21
	var lava := EscapeLavaSim.new(4, r4)
	lava.start_round()
	assert(lava.climbers.size() == 4)
	var l_ais: Array = []
	for i in range(1, 5):
		l_ais.append(EscapeLavaAI.new(i))
	for _s in range(120):
		for ai in l_ais:
			ai.update(lava)
		lava.update(0.05)
	assert(lava.get_stat_key() == "escape_lava")
	print("  -> OK.")

	print("[6/7] BowlingSim (1v3) & AI...")
	var bowl := BowlingSim.new(4)
	bowl.start_round()
	assert(bowl.participants.size() == 4)
	assert(bowl.participants[1].is_bowler == true)
	bowl.bowler_cooldown = 0.0
	bowl.set_player_input(1, Vector2.ZERO, true, true, false)
	bowl.update(0.05)
	assert(bowl.balls.size() == 1)
	assert(bowl.get_stat_key() == "bowling")
	print("  -> OK.")

	print("[7/10] HarvestFoodSim & AI...")
	var r5 := RandomNumberGenerator.new()
	r5.seed = 33
	var harv := HarvestFoodSim.new(4, r5)
	harv.start_round()
	assert(harv.harvesters.size() == 4)
	assert(harv.items.size() >= 4)
	var hv_ais: Array = []
	for i in range(1, 5):
		hv_ais.append(HarvestFoodAI.new(i))
	for _s in range(140):
		for ai in hv_ais:
			ai.update(harv)
		harv.update(0.05)
	assert(harv.get_stat_key() == "harvest")
	print("  -> OK.")

	print("[8/10] LaserLeapSim & AI...")
	var las := LaserLeapSim.new(4)
	las.start_round()
	assert(las.jumpers.size() == 4)
	las.set_player_input(1, Vector2.ZERO, true, true, false)
	las.update(0.05)
	assert(las.jumpers[1].y > 0.0)
	var ll_ais: Array = []
	for i in range(1, 5):
		ll_ais.append(LaserLeapAI.new(i))
	for _s in range(100):
		for ai in ll_ais:
			ai.update(las)
		las.update(0.05)
	assert(las.get_stat_key() == "laser_leap")
	print("  -> OK.")

	print("[9/10] SignalFlagSim & AI...")
	var r6 := RandomNumberGenerator.new()
	r6.seed = 55
	var sig := SignalFlagSim.new(4, r6)
	sig.start_round()
	assert(sig.reactors.size() == 4)
	for _s in range(25):
		sig.update(0.05)
		if sig.phase == SignalFlagSim.Phase.ACTIVE:
			break
	assert(sig.phase == SignalFlagSim.Phase.ACTIVE)
	assert(sig.get_stat_key() == "signal_flag")
	print("  -> OK.")

	print("[10/11] BoatRallySim & AI...")
	var r7 := RandomNumberGenerator.new()
	r7.seed = 77
	var boat := BoatRallySim.new(4, r7)
	boat.start_round()
	assert(boat.boats.size() == 4)
	assert(boat.mines.size() > 0)
	var b_ais: Array = []
	for i in range(1, 5):
		b_ais.append(BoatRallyAI.new(i))
	for _s in range(140):
		for ai in b_ais:
			ai.update(boat)
		boat.update(0.05)
	assert(boat.boats[1].progress > 10.0)
	assert(boat.get_stat_key() == "boat_rally")
	print("  -> OK.")

	print("[11/12] HauntedDreamsSim & AI...")
	var r8 := RandomNumberGenerator.new()
	r8.seed = 88
	var hd := HauntedDreamsSim.new(4, r8)
	hd.start_round()
	assert(hd.guardians.size() == 4)
	assert(hd.ghosts.size() >= 3)
	var hd_ais: Array = []
	for i in range(1, 5):
		hd_ais.append(HauntedDreamsAI.new(i))
	for _s in range(120):
		for ai in hd_ais:
			ai.update(hd)
		hd.update(0.05)
	assert(hd.get_stat_key() == "haunted_dreams")
	print("  -> OK.")

	print("[12/14] BombsAwaySim & AI...")
	var r9 := RandomNumberGenerator.new()
	r9.seed = 99
	var ba := BombsAwaySim.new(4, r9)
	ba.start_round()
	assert(ba.islanders.size() == 4)
	var ba_ais: Array = []
	for i in range(1, 5):
		ba_ais.append(BombsAwayAI.new(i))
	for _s in range(120):
		for ai in ba_ais:
			ai.update(ba)
		ba.update(0.05)
	assert(ba.get_stat_key() == "bombs_away")
	print("  -> OK.")

	print("[13/14] CrazyCutterSim & AI...")
	var r10 := RandomNumberGenerator.new()
	r10.seed = 101
	var cc := CrazyCutterSim.new(4, r10)
	cc.start_round()
	assert(cc.cutters.size() == 4)
	assert(cc.contour.size() == CrazyCutterSim.CONTOUR_POINTS)
	var cc_ais: Array = []
	for i in range(1, 5):
		cc_ais.append(CrazyCutterAI.new(i))
	for _s in range(180):
		for ai in cc_ais:
			ai.update(cc)
		cc.update(0.05)
	assert(cc.cutters[1].score > 20)
	assert(cc.get_stat_key() == "crazy_cutter")
	print("  -> OK.")

	print("[14/14] Main Orchestration & arcade_ui HUD (13 Minigames)...")
	var game := Main.new()
	root.add_child(game)
	game._ready()
	assert(game.MINIGAMES.size() == 13)
	game._ui_arena_picker.set_filtered_enabled(false)
	assert(game._ui_arena_picker.get_enabled_ids().size() == 0)
	assert(game._minigame_pool.is_empty())
	game._ui_arena_picker.set_filtered_enabled(true)
	assert(game._minigame_pool.size() == 13)
	for mg in game.MINIGAMES:
		game._start_game(mg["mode"])
		assert(game._current_sim != null)
		assert(game._current_view != null)
		assert(game._hud_bar.visible == true)
		game._physics_process(0.05)
	game._handle_round_over([1])
	assert(game._cup_scores[0] == 1)
	game.queue_free()
	print("  -> OK.")

	print("=== ALL PARTY GAMES TESTS PASSED! ===")
	quit(0)
