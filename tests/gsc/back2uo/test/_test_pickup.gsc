/*
	Back2Uo v2.1 - tests for the pickup loops of health packs and weapons (test build only)

	The pickup loops get the players near the pickup from back2uo_libcod_getplayersbyvieworigininrange
	and release only the players they targeted before. Checked with a health pack placed at a
	playing bot: the bot gets the pack as target (or picks it up when hurt), and the target is
	released once the pack is gone.

	The drop limit (objects\_back2uo_drops.gsc) deletes the oldest dropped model when it is full.
*/

/*
=============
run

Runs all pickup tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("pickup");

	test_pickup_helpers();
	test_drops_limit();
	test_healthpack_target();
}

/*
=============
test_pickup_helpers

back2uo_pickup_inreach(), back2uo_pickup_istarget() and back2uo_pickup_inlist() of
_back2uo_weaponsystem.gsc.
=============
*/
test_pickup_helpers()
{
	back2uo\test\_assert::assert_eq("inreach on the pickup", back2uo\_back2uo_weaponsystem::back2uo_pickup_inreach((10, 20, 30), (10, 20, 30)), true);
	back2uo\test\_assert::assert_eq("inreach 110 to the side", back2uo\_back2uo_weaponsystem::back2uo_pickup_inreach((110, 0, 0), (0, 0, 0)), true);
	back2uo\test\_assert::assert_eq("inreach 120 to the side", back2uo\_back2uo_weaponsystem::back2uo_pickup_inreach((120, 0, 0), (0, 0, 0)), false);
	back2uo\test\_assert::assert_eq("inreach 100 above", back2uo\_back2uo_weaponsystem::back2uo_pickup_inreach((0, 0, 100), (0, 0, 0)), true);
	back2uo\test\_assert::assert_eq("inreach 101 above", back2uo\_back2uo_weaponsystem::back2uo_pickup_inreach((0, 0, 101), (0, 0, 0)), false);
	back2uo\test\_assert::assert_eq("inreach 72 below", back2uo\_back2uo_weaponsystem::back2uo_pickup_inreach((0, 0, -72), (0, 0, 0)), true);
	back2uo\test\_assert::assert_eq("inreach 73 below", back2uo\_back2uo_weaponsystem::back2uo_pickup_inreach((0, 0, -73), (0, 0, 0)), false);

	back2uo\test\_assert::assert_eq("istarget same origin", back2uo\_back2uo_weaponsystem::back2uo_pickup_istarget((1, 2, 3), (1, 2, 3)), true);
	back2uo\test\_assert::assert_eq("istarget other origin", back2uo\_back2uo_weaponsystem::back2uo_pickup_istarget((1, 2, 4), (1, 2, 3)), false);
	back2uo\test\_assert::assert_eq("istarget no target", back2uo\_back2uo_weaponsystem::back2uo_pickup_istarget(undefined, (1, 2, 3)), false);

	a = spawnstruct();
	b = spawnstruct();
	list[0] = a;

	back2uo\test\_assert::assert_eq("inlist found", back2uo\_back2uo_weaponsystem::back2uo_pickup_inlist(list, a), true);
	back2uo\test\_assert::assert_eq("inlist missing", back2uo\_back2uo_weaponsystem::back2uo_pickup_inlist(list, b), false);
	empty = [];
	back2uo\test\_assert::assert_eq("inlist empty", back2uo\_back2uo_weaponsystem::back2uo_pickup_inlist(empty, a), false);
}

/*
=============
test_drops_limit

back2uo_drops_spawnmodel with a limit of 3: the fourth model deletes the first one, the list
keeps the three newest. back2uo_drops_compact drops the deleted models.
=============
*/
test_drops_limit()
{
	saved_drops = level.back2uo_drops;
	saved_max = level.back2uo_drops_max;

	level.back2uo_drops = [];
	level.back2uo_drops_max = 3;

	models = [];
	for(i = 0; i < 4; i++)
	{
		models[i] = back2uo\objects\_back2uo_drops::back2uo_drops_spawnmodel((0, 0, -10000));
		models[i].targetname = "back2uo_test_drop";
	}

	back2uo\test\_assert::assert_true("drops oldest deleted", !isdefined(models[0]));
	back2uo\test\_assert::assert_true("drops newest kept", isdefined(models[1]) && isdefined(models[2]) && isdefined(models[3]));
	back2uo\test\_assert::assert_eq("drops list size", level.back2uo_drops.size, 3);
	back2uo\test\_assert::assert_true("drops list order", level.back2uo_drops[0] == models[1] && level.back2uo_drops[2] == models[3]);

	models[2] delete();
	back2uo\test\_assert::assert_eq("drops compact", back2uo\objects\_back2uo_drops::back2uo_drops_compact(level.back2uo_drops).size, 2);

	for(i = 0; i < models.size; i++)
	{
		if(isdefined(models[i])) models[i] delete();
	}

	level.back2uo_drops = saved_drops;
	level.back2uo_drops_max = saved_max;
}

/*
=============
test_healthpack_target

A health pack at a playing bot: after the first pass the bot targets it (medi_origin), or has
picked it up (hurt bot, auto pickup). After the pack is removed the target is released.
=============
*/
test_healthpack_target()
{
	if(!game["back2uo_medipacks_enable"])
	{
		back2uo\test\_assert::skip("health pack target", "health packs off");
		return;
	}

	bot = undefined;
	players = getentarray("player", "classname");

	for(i = 0; i < players.size; i++)
	{
		// A bot near a real pack keeps that pack as target, so take a bot without one.
		if(players[i] back2uo\_back2uo_libcod::back2uo_libcod_isbot() && players[i].sessionstate == "playing" && !isdefined(players[i].medi_origin))
		{
			bot = players[i];
			break;
		}
	}

	if(!isdefined(bot))
	{
		back2uo\test\_assert::skip("health pack target", "no playing bot without pack target");
		return;
	}

	origin = bot.origin;
	object = spawn("script_model", origin);

	// Heals 0: a hurt bot picks it up without a change of health.
	level thread back2uo\objects\_back2uo_healthpacks::back2uo_healththink(0, 1, object, origin);

	// First pass after 0.1 seconds; the bot moves at most about 30 units in 0.15 seconds.
	wait .15;

	if(!isdefined(bot) || bot.sessionstate != "playing" || distance(bot.origin, origin) >= 60)
	{
		if(isdefined(object)) object delete();
		back2uo\test\_assert::skip("health pack target", "bot died or moved away");
		return;
	}

	if(isdefined(object))
	{
		back2uo\test\_assert::assert_true("bot targets the pack", isdefined(bot.medi_origin) && bot.medi_origin == origin);

		object delete();
	}
	else
	{
		back2uo\test\_assert::assert_true("pack picked up, target released", !isdefined(bot.medi_origin) || bot.medi_origin != origin);
	}

	// Pack gone: the loop ends after its next pass and releases the target.
	wait .25;

	back2uo\test\_assert::assert_true("target released after the pack is gone", !isdefined(bot) || !isdefined(bot.medi_origin) || bot.medi_origin != origin);
}
