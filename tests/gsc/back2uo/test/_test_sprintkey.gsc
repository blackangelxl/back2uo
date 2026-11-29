/*
	Back2Uo v2.1 - tests for the sprint key (test build only)

	back2uo\_back2uo_sprint::back2uo_sprintsystem_keypressed: with back2uo_sprint_key 1 only
	Hold Breath (zk_libcod holdBreathButtonPressed), with 0 the Use key. Runs on a bot, because
	the button functions need a real player. The client side (bind "+holdbreath") cannot be
	tested here.
*/

/*
=============
run

Runs all sprint key tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("sprintkey");

	bot = find_bot();

	if(!isdefined(bot))
	{
		back2uo\test\_assert::skip("sprint key", "no bot on the server");
		return;
	}

	test_holdbreath(bot);
	test_keypressed(bot);
}

/*
=============
find_bot

Returns the first bot on the server, or undefined.
=============
*/
find_bot()
{
	players = getentarray("player", "classname");

	for(i = 0; i < players.size; i++)
	{
		if(players[i] back2uo\_back2uo_libcod::back2uo_libcod_isbot()) return players[i];
	}

	return undefined;
}

/*
=============
test_holdbreath

The zk_libcod wrapper resolves holdBreathButtonPressed and returns a boolean; bots do not
press Hold Breath.
=============
*/
test_holdbreath(bot)
{
	back2uo\test\_assert::assert_eq("bot holdbreath not pressed", bot back2uo\_back2uo_libcod::back2uo_libcod_holdbreathbuttonpressed(), false);
}

/*
=============
test_keypressed

back2uo_sprint_key 1: Hold Breath only; 0: the Use key.
=============
*/
test_keypressed(bot)
{
	saved = level.back2uo_sprint_key;

	// Key 1: only Hold Breath, which the bot does not press.
	level.back2uo_sprint_key = 1;
	back2uo\test\_assert::assert_eq("key 1 holdbreath only", bot back2uo\_back2uo_sprint::back2uo_sprintsystem_keypressed(), false);

	level.back2uo_sprint_key = 0;
	back2uo\test\_assert::assert_eq("key 0 equals use", bot back2uo\_back2uo_sprint::back2uo_sprintsystem_keypressed(), bot useButtonPressed());

	level.back2uo_sprint_key = saved;
}
