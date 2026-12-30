/*
	Back2Uo v2.1 - tests for the damage debug view of the development mode in
	back2uo\tools\_back2uo_damagedebug.gsc (test build only)
*/

/*
=============
run

Runs all damage debug tests. The panel is filled on a playing bot.
=============
*/
run()
{
	back2uo\test\_assert::suite("damagedebug");

	// Victim looks along +x, the damage flies in the given direction
	back2uo\test\_assert::assert_eq("hit from the front", back2uo\tools\_back2uo_damagedebug::back2uo_damagedebug_side((0, 0, 0), (-1, 0, 0)), "front");
	back2uo\test\_assert::assert_eq("hit from behind", back2uo\tools\_back2uo_damagedebug::back2uo_damagedebug_side((0, 0, 0), (1, 0, 0)), "back");
	back2uo\test\_assert::assert_eq("hit from the left", back2uo\tools\_back2uo_damagedebug::back2uo_damagedebug_side((0, 0, 0), (0, -1, 0)), "left");
	back2uo\test\_assert::assert_eq("hit from the right", back2uo\tools\_back2uo_damagedebug::back2uo_damagedebug_side((0, 0, 0), (0, 1, 0)), "right");

	lines = back2uo\tools\_back2uo_damagedebug::back2uo_damagedebug_lines("Al", "Bob", "head", "front", 64, 60, 100, -20, 400, "kar98k_mp", "MOD_RIFLE_BULLET");

	back2uo\test\_assert::assert_eq("hit line", lines[0], "^3Al ^7> Bob^7: ^3head^7 from front, height 162 cm");
	back2uo\test\_assert::assert_eq("damage line of a kill", lines[1], "^7Damage ^1100^7 (base 60), health 100 > 0 ^1KILL^7, 10.1 m, kar98k_mp MOD_RIFLE_BULLET");

	bot = undefined;
	players = getentarray("player", "classname");
	for(i = 0; i < players.size; i++)
	{
		if(players[i] back2uo\_back2uo_libcod::back2uo_libcod_isbot()) bot = players[i];
	}

	if(!isdefined(bot))
	{
		back2uo\test\_assert::skip("damagedebug panel", "no test bot");
		return;
	}

	watchers = back2uo\tools\_back2uo_damagedebug::back2uo_damagedebug_watchers(bot, bot);
	back2uo\test\_assert::assert_true("sees the own hit", back2uo\_back2uo_weaponsystem::back2uo_pickup_inlist(watchers, bot));

	saved = bot.pers["back2uo_damagedebug_lines"];
	bot.pers["back2uo_damagedebug_lines"] = undefined;

	for(i = 0; i < 6; i++)
	{
		lines[0] = "hit " + i;
		bot back2uo\tools\_back2uo_damagedebug::back2uo_damagedebug_add(lines);
	}

	history = bot.pers["back2uo_damagedebug_lines"];
	back2uo\test\_assert::assert_eq("panel keeps 10 lines", history.size, 10);
	back2uo\test\_assert::assert_eq("newest hit on top", history[0], "hit 5");

	// Without the development mode a hit adds nothing
	development = game["back2uo_development_enable"];
	game["back2uo_development_enable"] = 0;
	bot.pers["back2uo_damagedebug_lines"] = undefined;
	bot back2uo\tools\_back2uo_damagedebug::back2uo_damagedebug_hit(bot, 10);
	back2uo\test\_assert::assert_eq("nothing without development mode", isdefined(bot.pers["back2uo_damagedebug_lines"]), false);

	// With it the hit is on the panel one frame later
	game["back2uo_development_enable"] = 1;
	bot back2uo\tools\_back2uo_damagedebug::back2uo_damagedebug_hit(bot, 10);
	history = bot.pers["back2uo_damagedebug_lines"];
	back2uo\test\_assert::assert_eq("hit on the panel", isdefined(history) && history.size == 2, true);

	game["back2uo_development_enable"] = development;
	bot.pers["back2uo_damagedebug_lines"] = saved;
	bot back2uo\tools\_back2uo_damagedebug::back2uo_damagedebug_send();
}
