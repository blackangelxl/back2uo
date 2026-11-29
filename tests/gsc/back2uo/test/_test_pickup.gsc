/*
	Back2Uo v2.1 - tests for the pickup loops of health packs and weapons (test build only)

	The pickup loops get the players near the pickup from back2uo_libcod_getplayersbyvieworigininrange
	and release only the players they targeted before. Checked with a health pack placed at a
	playing bot: the bot gets the pack as target (or picks it up when hurt), and the target is
	released once the pack is gone.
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
	test_healthpack_target();
}

/*
=============
test_pickup_helpers

back2uo_pickup_istarget() and back2uo_pickup_inlist() of _back2uo_weaponsystem.gsc.
=============
*/
test_pickup_helpers()
{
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
