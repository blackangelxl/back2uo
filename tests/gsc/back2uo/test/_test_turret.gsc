/*
	Back2Uo v2.1 - tests for the MG overheat in back2uo\_back2uo_weaponsystem.gsc
	(test build only)

	back2uo_turret_heatstep() is pure and is tested with whole-second steps, so no float
	rounding gets in the way. The fire block of the zk_libcod extra module
	(server/extra/back2uo_turret.cpp) is checked on the first player, if there is one.
*/

/*
=============
run

Runs all turret overheat tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("turret");

	test_heat_overheat();
	test_heat_cooldown();
	test_heat_partial();
	test_smokeinterval();
	test_stutter();
	test_fireblock();
}

/*
=============
heat_run

Runs back2uo_turret_heatstep steps times with dt 1, firetime 3, cooldown 6.
Returns the last [heat, overheated].
=============
*/
heat_run(heat, overheated, firing, steps)
{
	state = [];
	state[0] = heat;
	state[1] = overheated;

	for(i = 0; i < steps; i++) state = back2uo\_back2uo_weaponsystem::back2uo_turret_heatstep(state[0], state[1], firing, 1, 3, 6);

	return state;
}

/*
=============
test_heat_overheat

Continuous fire overheats the MG exactly after firetime seconds.
=============
*/
test_heat_overheat()
{
	state = heat_run(0, false, true, 2);
	back2uo\test\_assert::assert_eq("heat after 2s fire", state[0], 2);
	back2uo\test\_assert::assert_eq("not overheated after 2s fire", state[1], false);

	state = heat_run(0, false, true, 3);
	back2uo\test\_assert::assert_eq("heat capped at firetime", state[0], 3);
	back2uo\test\_assert::assert_eq("overheated after firetime", state[1], true);

	// Fire key held for 10 s: overheated at 3 s, cooled down at 9 s (fire key ignored
	// meanwhile), fires again in second 10.
	state = heat_run(0, false, true, 10);
	back2uo\test\_assert::assert_eq("fires again after full cycle", state[0], 1);
	back2uo\test\_assert::assert_eq("not overheated after full cycle", state[1], false);
}

/*
=============
test_heat_cooldown

A fully overheated MG stays blocked for exactly cooldown seconds, even while the gunner
keeps the fire key pressed.
=============
*/
test_heat_cooldown()
{
	state = heat_run(3, true, true, 5);
	back2uo\test\_assert::assert_eq("still overheated after 5s", state[1], true);
	back2uo\test\_assert::assert_eq("heat after 5s cooldown", state[0], 0.5);

	state = heat_run(3, true, true, 6);
	back2uo\test\_assert::assert_eq("cooled after cooldown", state[1], false);
	back2uo\test\_assert::assert_eq("heat 0 after cooldown", state[0], 0);

	state = heat_run(3, true, false, 6);
	back2uo\test\_assert::assert_eq("cooled after cooldown, no fire", state[1], false);
}

/*
=============
test_heat_partial

Short bursts: heat cools down while not firing and never goes below 0.
=============
*/
test_heat_partial()
{
	state = heat_run(2, false, false, 1);
	back2uo\test\_assert::assert_eq("partial heat cools", state[0], 1.5);
	back2uo\test\_assert::assert_eq("partial heat not overheated", state[1], false);

	state = heat_run(0, false, false, 3);
	back2uo\test\_assert::assert_eq("heat not below 0", state[0], 0);
}

/*
=============
test_smokeinterval

Smoke only from 60 % heat, denser the hotter, densest while overheated.
=============
*/
test_smokeinterval()
{
	back2uo\test\_assert::assert_eq("no smoke when cold", back2uo\_back2uo_weaponsystem::back2uo_turret_smokeinterval(0, false), 0);
	back2uo\test\_assert::assert_eq("no smoke below 60%", back2uo\_back2uo_weaponsystem::back2uo_turret_smokeinterval(0.5, false), 0);
	back2uo\test\_assert::assert_eq("light smoke at 60%", back2uo\_back2uo_weaponsystem::back2uo_turret_smokeinterval(0.6, false), 1);

	hot = back2uo\_back2uo_weaponsystem::back2uo_turret_smokeinterval(1, false);
	back2uo\test\_assert::assert_true("denser smoke at 100%", hot > 0.39 && hot < 0.41);

	back2uo\test\_assert::assert_eq("dense smoke when overheated", back2uo\_back2uo_weaponsystem::back2uo_turret_smokeinterval(0.3, true), 0.2);
}

/*
=============
test_stutter

Never below the start heat or with start 0; 2 of 10 steps blocked at the start heat, 7 at full
heat; the blocked steps of one cycle are spread, not in a row.
=============
*/
test_stutter()
{
	w = back2uo\_back2uo_weaponsystem::back2uo_turret_stutter(0.5, 0, 80);
	back2uo\test\_assert::assert_eq("no stutter below the start heat", w, false);
	w = back2uo\_back2uo_weaponsystem::back2uo_turret_stutter(1, 0, 0);
	back2uo\test\_assert::assert_eq("no stutter when off", w, false);

	start = 0;
	full = 0;
	for(s = 0; s < 10; s++)
	{
		if(back2uo\_back2uo_weaponsystem::back2uo_turret_stutter(0.8, s, 80)) start++;
		if(back2uo\_back2uo_weaponsystem::back2uo_turret_stutter(1, s, 80)) full++;
	}

	back2uo\test\_assert::assert_eq("2 steps blocked at the start heat", start, 2);
	back2uo\test\_assert::assert_eq("7 steps blocked at full heat", full, 7);

	// Steps 0 and 1 of the order: 0 is blocked, 1 is not
	back2uo\test\_assert::assert_true("steps are spread", back2uo\_back2uo_weaponsystem::back2uo_turret_stutter(0.8, 0, 80) && !back2uo\_back2uo_weaponsystem::back2uo_turret_stutter(0.8, 1, 80));
}

/*
=============
test_fireblock

setTurretFireBlocked / isTurretFireBlocked of the extra module on a player.
=============
*/
test_fireblock()
{
	if(!back2uo\_back2uo_libcod::back2uo_libcod_active())
	{
		back2uo\test\_assert::skip("turret fireblock", "zk_libcod not active");
		return;
	}

	players = getentarray("player", "classname");
	if(players.size == 0)
	{
		back2uo\test\_assert::skip("turret fireblock", "no player");
		return;
	}

	player = players[0];

	player back2uo\_back2uo_libcod::back2uo_libcod_setturretfireblocked(true);
	back2uo\test\_assert::assert_eq("fireblock on", player isTurretFireBlocked(), true);

	player back2uo\_back2uo_libcod::back2uo_libcod_setturretfireblocked(false);
	back2uo\test\_assert::assert_eq("fireblock off", player isTurretFireBlocked(), false);
}
