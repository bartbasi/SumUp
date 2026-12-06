extends "res://tests/base_test.gd"
## Version 2 on the board (docs/ARCHITECTURE.md 18.6, GDD D-49, AT-172 on):
## the chain reward while dragging, play_reward with the merge and never
## waited on, cut_reward on run_started, and no new click.

const F := preload("res://tests/core/core_fixtures.gd")
const BF := preload("res://tests/board/board_fixtures.gd")

## Four tiles on Board P: sum 16, chain bonus 2 (level 1 and up).
const FOUR: Array[Vector2i] = [Vector2i(1, 6), Vector2i(2, 6), Vector2i(3, 6), Vector2i(2, 5)]
const PAIR: Array[Vector2i] = [Vector2i(1, 6), Vector2i(2, 6)]

var rig: BF.Rig = null
## Every chain_reward_changed: the reward or null.
var _rewards: Array = []


func after_each() -> void:
	if rig != null:
		rig.free_all()


func _on_reward(reward: ChainReward) -> void:
	_rewards.append(reward)


func _watch() -> void:
	rig.board.chain_reward_changed.connect(_on_reward)


func test_the_view_gets_the_level_after_every_change_of_the_chain() -> void:
	rig = BF.rig(F.board_p(), 0)
	_watch()
	rig.drag_cells(FOUR)
	var levels: Array = rig.view().chain_rewards
	assert_eq(levels.size(), 4, "one call per tile entered")
	assert_eq(levels[0], [0, 0], "one tile: no reward")
	assert_eq(levels[1], [0, 0], "two tiles: no reward yet")
	var last: Array = levels.back()
	assert_true(last[0] >= 1, "four tiles have reached level 1 or more")
	assert_eq(_rewards.size(), 4, "the signal comes with every change")
	assert_null(_rewards[0], "one tile gives null")
	assert_not_null(_rewards.back(), "four tiles give a reward")
	assert_eq(_rewards.back().level, last[0], "the signal and the view agree")


func test_backtracking_lowers_the_level_again() -> void:
	rig = BF.rig(F.board_p(), 0)
	_watch()
	rig.drag_cells(FOUR)
	rig.move(Vector2i(3, 6))
	assert_eq(rig.view().chain_rewards.back(), [0, 0], "three tiles: level 0 again")
	assert_eq(_rewards.size(), 5, "the backtrack is a change too")


func test_commit_and_cancel_clear_the_reward() -> void:
	rig = BF.rig(F.board_p(), 0)
	_watch()
	rig.play(FOUR)
	assert_eq(rig.view().chain_rewards.back(), [0, 0], "commit clears the view")
	assert_null(_rewards.back(), "and the signal sends null")
	rig.forget()
	_rewards.clear()
	rig.drag_cells(PAIR)
	rig.board.cancel_drag()
	assert_eq(rig.view().chain_rewards.back(), [0, 0], "cancel clears the view")
	assert_null(_rewards.back(), "and the signal sends null")


func test_a_skin_switch_mid_drag_gives_the_new_view_the_level() -> void:
	rig = BF.rig(F.board_p(), 0)
	rig.drag_cells(FOUR)
	var level: int = rig.view().chain_rewards.back()[0]
	assert_true(level >= 1, "setup: the chain has a level")
	rig.board.set_skin(rig.skin)
	assert_eq(rig.view().chain_rewards, [[level, rig.view().chain_rewards.back()[1]]] as Array, "the new view got the level once")


func test_an_accepted_chain_plays_the_reward_with_the_merge() -> void:
	rig = BF.rig(F.board_p(), 0)
	rig.play(FOUR)
	var plays: Array = rig.view().rewards
	assert_eq(plays.size(), 1, "one reward")
	assert_eq((plays[0][0] as ChainReward).level, 1, "level 1")
	assert_eq(plays[0][1], FOUR, "the chain in drag order")
	assert_eq(plays[0][2], Vector2i(2, 5), "the result cell")
	var effects: PackedStringArray = rig.view().effects
	assert_eq(effects.find("play_merge") + 1, effects.find("play_reward"), "it starts right after the merge call")


func test_no_reward_below_level_one() -> void:
	rig = BF.rig(F.board_p(), 0)
	rig.play(PAIR)
	assert_eq(rig.view().rewards.size(), 0, "a pair earns no reward")


func test_the_reward_never_adds_to_the_move() -> void:
	var base: Dictionary[StringName, float] = {&"play_merge": 0.30, &"play_fall": 0.20, &"play_spawn": 0.20, &"play_clear": 0.1}
	var long: Dictionary[StringName, float] = base.duplicate()
	long[&"play_reward"] = 9.0
	rig = BF.rig(F.board_p(), 0, base)
	rig.play(FOUR)
	var plain: float = rig.settle()
	var plain_effects: int = rig.view().effects.size()
	assert_eq(rig.finished, 1, "finished")
	rig.free_all()
	rig = BF.rig(F.board_p(), 0, long)
	rig.play(FOUR)
	assert_eq(rig.view().rewards.size(), 1, "the reward was called")
	assert_true(rig.board.is_animating(), "the move is playing")
	var with_reward: float = rig.settle()
	assert_eq(rig.finished, 1, "finished")
	assert_eq(rig.started, 1, "move_started once")
	assert_near(with_reward, plain, 0.0001, "the same time with a 9 second reward")
	assert_true(with_reward < 2.0, "far below the reward's length")
	assert_eq(rig.view().effects.size(), plain_effects, "the same calls, the reward's length changes nothing")


func test_the_reward_waits_for_the_show_gate_like_every_effect() -> void:
	rig = BF.rig(F.board_p(), 0)
	var open: Array[bool] = [false]
	rig.board.set_show_gate(func() -> bool: return open[0])
	rig.play(FOUR)
	assert_eq(rig.view().rewards.size(), 0, "nothing while the gate is closed")
	open[0] = true
	rig.advance(0.016)
	assert_eq(rig.view().rewards.size(), 1, "it plays once the gate opens")


func test_run_started_cuts_the_reward_first() -> void:
	rig = BF.rig(F.board_p(), 0)
	rig.session.start_new_run()
	assert_eq(rig.view().cuts, 1, "a new run cuts")
	rig.session.resume(RunState.create(F.board_p(), BigNum.zero()))
	assert_eq(rig.view().cuts, 2, "a resumed run cuts")
	rig.play(FOUR)
	assert_eq(rig.view().cuts, 2, "a chain does not")


func test_a_rewarded_chain_makes_no_new_click() -> void:
	rig = BF.rig(F.board_p(), 0)
	rig.play(FOUR)
	assert_eq(rig.clicks(), 5, "four tiles and the commit, nothing for the reward")
	assert_true(rig.view().rewards.size() == 1, "setup: the chain was rewarded")
