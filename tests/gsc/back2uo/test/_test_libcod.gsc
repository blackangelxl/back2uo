/*
	Back2Uo v2.1 - tests for the zk_libcod wrappers (test build only)

	The test server runs zk_libcod with z_svr_back2uo_2.1_libcod.iwd, so the zk_libcod version
	of back2uo\_back2uo_libcod.gsc must be loaded and find the "libcod" dvar. The fallbacks of
	back2uo\_back2uo_libcod_fallback.gsc are called directly, on a struct in place of a player.
*/

/*
=============
run

Runs all libcod wrapper tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("libcod");

	test_active();
	test_fallbacks();
	test_stance();
	test_velocity();
	test_playersinrange();
}

/*
=============
test_playersinrange

getPlayersByViewOriginInRange (zk_libcod) and its script fallback must return the same
players, without and with distance and team filter. Both run in the same frame, so the
players do not move in between.
=============
*/
test_playersinrange()
{
	back2uo\test\_assert::assert_eq("teamid none", back2uo\_back2uo_libcod::back2uo_libcod_teamid("none"), 0);
	back2uo\test\_assert::assert_eq("teamid axis", back2uo\_back2uo_libcod::back2uo_libcod_teamid("axis"), 1);
	back2uo\test\_assert::assert_eq("teamid allies", back2uo\_back2uo_libcod::back2uo_libcod_teamid("allies"), 2);
	back2uo\test\_assert::assert_eq("teamid spectator", back2uo\_back2uo_libcod::back2uo_libcod_teamid("spectator"), 3);

	// Empty result far outside the map, in both versions
	far = (100000, 100000, 100000);
	back2uo\test\_assert::assert_eq("players in range none far away", back2uo\_back2uo_libcod::back2uo_libcod_getplayersbyvieworigininrange(far, 100 * 100, undefined).size, 0);
	back2uo\test\_assert::assert_eq("fallback players in range none far away", back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_getplayersbyvieworigininrange(far, 100 * 100, undefined).size, 0);

	// The test bots join after the test start: wait up to 20 seconds for two in play
	players = back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_getplayersbyvieworigininrange((0, 0, 0), undefined, undefined);
	for(i = 0; i < 40 && players.size < 2 && game["back2uo_testbots_enable"]; i++)
	{
		wait .5;
		players = back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_getplayersbyvieworigininrange((0, 0, 0), undefined, undefined);
	}

	back2uo\test\_assert::out("INFO;" + players.size + " players in play for the range tests");

	if(!players.size)
	{
		back2uo\test\_assert::skip("players in range", "no player in play");
		return;
	}

	origin = players[0] getEye();

	compare_inrange("all players", (0, 0, 0), undefined, undefined);
	compare_inrange("within 1500", origin, 1500 * 1500, undefined);
	compare_inrange("axis", (0, 0, 0), undefined, 1);
	compare_inrange("allies", (0, 0, 0), undefined, 2);
	compare_inrange("free", (0, 0, 0), undefined, 0);

	// Real time of one enemy search as bot_find_enemy calls it, x100
	t = back2uo\_back2uo_libcod::back2uo_libcod_getmicroseconds();
	for(n = 0; n < 100; n++) back2uo\_back2uo_libcod::back2uo_libcod_getplayersbyvieworigininrange(origin, 4000 * 4000, 1);
	native = back2uo\test\_test_waypoints::usec_since(t);
	t = back2uo\_back2uo_libcod::back2uo_libcod_getmicroseconds();
	for(n = 0; n < 100; n++) back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_getplayersbyvieworigininrange(origin, 4000 * 4000, 1);
	back2uo\test\_assert::out("INFO;bench players in range x100 (" + players.size + " players): native " + native + " us, script " + back2uo\test\_test_waypoints::usec_since(t) + " us");
}

/*
=============
compare_inrange

Asserts that the wrapper and the script fallback of getPlayersByViewOriginInRange return
the same players (order ignored).
Params: name - test name
		origin, maxdistsq, team - arguments for both
=============
*/
compare_inrange(name, origin, maxdistsq, team)
{
	got = back2uo\_back2uo_libcod::back2uo_libcod_getplayersbyvieworigininrange(origin, maxdistsq, team);
	want = back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_getplayersbyvieworigininrange(origin, maxdistsq, team);

	missing = 0;
	for(i = 0; i < want.size; i++)
	{
		found = false;
		for(j = 0; j < got.size && !found; j++)
			found = (got[j] == want[i]);

		if(!found) missing++;
	}

	back2uo\test\_assert::assert_eq("players in range " + name + " count", got.size, want.size);
	back2uo\test\_assert::assert_eq("players in range " + name + " same players", missing, 0);
}

/*
=============
test_active

back2uo_libcod_active(): true on the zk_libcod test server (false would mean the release stub
or a missing "libcod" dvar).
=============
*/
test_active()
{
	back2uo\test\_assert::assert_true("libcod version loaded", back2uo\_back2uo_libcod::back2uo_libcod_active());
}

/*
=============
test_stance

back2uo_libcod_getstance() (zk_libcod getStance) returns "stand", "crouch" or "prone" for every
playing player, and back2uo_player_stance() adds "sprint". The trace fallback is compared as
info only: it is an estimate and differs e.g. on slopes or next to walls.
=============
*/
test_stance()
{
	// This suite runs early: wait up to 20 s for the test bots to spawn.
	for(t = 0; t < 40 && playing_count() == 0; t++)
		wait .5;

	players = getentarray("player", "classname");
	checked = 0;
	bad = 0;
	same = 0;

	for(i = 0; i < players.size; i++)
	{
		if(!isdefined(players[i].sessionstate) || players[i].sessionstate != "playing") continue;

		stance = players[i] back2uo\_back2uo_libcod::back2uo_libcod_getstance();
		posi = players[i] back2uo\_back2uo_cvars::back2uo_player_stance();
		trace = players[i] back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_getstance();

		checked++;

		if(!isdefined(stance) || (stance != "stand" && stance != "crouch" && stance != "prone"))
		{
			bad++;
			back2uo\test\_assert::out("INFO;getstance returned " + back2uo\test\_assert::str(stance));
		}
		else if(posi != stance && !(posi == "sprint" && stance == "stand"))
		{
			bad++;
			back2uo\test\_assert::out("INFO;player_stance " + posi + " for getstance " + stance);
		}

		if(isdefined(stance) && stance == trace) same++;
	}

	if(checked == 0)
	{
		back2uo\test\_assert::skip("getstance values", "no playing player");
		return;
	}

	back2uo\test\_assert::out("INFO;getstance equals the trace estimate for " + same + " of " + checked + " players");
	back2uo\test\_assert::assert_eq("getstance values (" + checked + " players)", bad, 0);
}

/*
=============
test_velocity

back2uo_libcod_getvelocity() (zk_libcod getVelocity) returns a vector for every playing player,
not faster than any CoD2 movement (2000 units per second); the fallback returns undefined.
=============
*/
test_velocity()
{
	s = spawnstruct();
	back2uo\test\_assert::assert_true("fallback getvelocity undefined", !isdefined(s back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_getvelocity()));

	players = getentarray("player", "classname");
	checked = 0;
	bad = 0;

	for(i = 0; i < players.size; i++)
	{
		if(!isdefined(players[i].sessionstate) || players[i].sessionstate != "playing") continue;

		velocity = players[i] back2uo\_back2uo_libcod::back2uo_libcod_getvelocity();
		checked++;

		if(!isdefined(velocity) || length(velocity) > 2000)
		{
			bad++;
			back2uo\test\_assert::out("INFO;getvelocity returned " + back2uo\test\_assert::str(velocity));
		}
	}

	if(checked == 0)
	{
		back2uo\test\_assert::skip("getvelocity values", "no playing player");
		return;
	}

	back2uo\test\_assert::assert_eq("getvelocity values (" + checked + " players)", bad, 0);
}

/*
=============
playing_count

Returns the number of players in play.
=============
*/
playing_count()
{
	count = 0;
	players = getentarray("player", "classname");

	for(i = 0; i < players.size; i++)
	{
		if(isdefined(players[i].sessionstate) && players[i].sessionstate == "playing") count++;
	}

	return count;
}

/*
=============
test_fallbacks

Fallback values of the functions that need no real player.
=============
*/
test_fallbacks()
{
	s = spawnstruct();

	back2uo\test\_assert::assert_eq("fallback getspeed is g_speed", s back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_getspeed(), getcvarint("g_speed"));
	back2uo\test\_assert::assert_eq("fallback false", s back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_false(), false);

	back2uo\test\_assert::assert_eq("fallback binoculars unset", s back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_isusingbinoculars(), false);
	s.back2uo_bino_up = true;
	back2uo\test\_assert::assert_eq("fallback binoculars up", s back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_isusingbinoculars(), true);

	back2uo\test\_assert::assert_eq("fallback isbot no pers", s back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_isbot(), false);
	s.pers = [];
	s.pers["bots_nosprint"] = "noallow";
	back2uo\test\_assert::assert_eq("fallback isbot test client", s back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_isbot(), true);

	back2uo\test\_assert::assert_true("fallback inactivity undefined", !isdefined(s back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_getinactivitytime()));

	// g_inactivity 0: the engine does not update the value, the wrapper must not read it
	saved = back2uo\test\_assert::cvar_save("g_inactivity");
	setcvar("g_inactivity", "0");
	back2uo\test\_assert::assert_true("inactivity undefined with g_inactivity 0", !isdefined(s back2uo\_back2uo_libcod::back2uo_libcod_getinactivitytime()));
	back2uo\test\_assert::cvar_restore("g_inactivity", saved);

	// g_bulletDrop 0: the wrapper must not call enableBulletDrop (it would fail on a struct)
	saved = back2uo\test\_assert::cvar_save("g_bulletDrop");
	setcvar("g_bulletDrop", "0");
	s back2uo\_back2uo_libcod::back2uo_libcod_setbulletdrop(true);
	back2uo\test\_assert::assert_true("bulletdrop skipped with g_bulletDrop 0", true);
	back2uo\test\_assert::cvar_restore("g_bulletDrop", saved);
}
