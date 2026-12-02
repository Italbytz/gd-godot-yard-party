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

	print("[7/7] Main Orchestration & arcade_ui HUD (6 Minigames)...")
	var game := Main.new()
	root.add_child(game)
	game._ready()
	assert(game.MINIGAMES.size() == 6)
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
