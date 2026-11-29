/*
	Back2Uo v2.1 - tests for the mod events in back2uo\_back2uo_events.gsc (test build only)

	Checks that the events arrive under the names the listeners wait for, and that the
	gametype hooks end the per-life loops (notify "back2uo_life_end") on death and spawn.
	The life tests need test bots (back2uo_testbots_active) and are skipped without them.
*/

/*
=============
run

Runs all event tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("events");

	test_warfx_events();
	test_artillery_event();
	test_score_event();
	test_health_event();
	test_life_end_on_death();
}

/*
=============
test_warfx_events

back2uo_event_warfx() sends the level events the war FX controls wait for. Only tracer and
airplane are sent: they are harmless, a mortar barrage would damage the bots.
=============
*/
test_warfx_events()
{
	fx[0] = "tracer";
	fx[1] = "airplane";

	for(i = 0; i < fx.size; i++)
	{
		name = "back2uo_warfx_" + fx[i];
		level.b2utest_levelevent = 0;

		level thread count_level_event(name);
		wait .05;

		back2uo\_back2uo_events::back2uo_event_warfx(fx[i]);
		wait .05;

		level notify("b2utest_events_stop");

		back2uo\test\_assert::assert_eq("warfx event " + name, level.b2utest_levelevent, 1);
	}
}

/*
=============
test_artillery_event

back2uo_artilleryfx_strike_used_up() sends "back2uo_artillery_changed" (the HUD FX icon
redraws on it). Uses a player without an artillery strike, so no state changes.
=============
*/
test_artillery_event()
{
	player = undefined;
	players = getentarray("player", "classname");

	for(i = 0; i < players.size; i++)
	{
		if(!isdefined(players[i].pers["artillery_save"]))
		{
			player = players[i];
			break;
		}
	}

	if(!isdefined(player))
	{
		back2uo\test\_assert::skip("artillery event", "no player without artillery strike");
		return;
	}

	player.b2utest_playerevent = 0;
	player thread count_player_event("back2uo_artillery_changed");
	wait .05;

	player back2uo\warfx\_back2uo_artillery::back2uo_artilleryfx_strike_used_up();
	wait .05;

	player notify("b2utest_events_stop");

	back2uo\test\_assert::assert_eq("artillery used up sends back2uo_artillery_changed", player.b2utest_playerevent, 1);
}

/*
=============
test_score_event

back2uo_losepoints_ofplayer() sends "update_playerhud_score" (the DM score panel redraws on
it). 0 points: score and message stay unchanged.
=============
*/
test_score_event()
{
	players = getentarray("player", "classname");

	if(players.size == 0)
	{
		back2uo\test\_assert::skip("score event", "no player");
		return;
	}

	player = players[0];
	score = player.score;

	player.b2utest_playerevent = 0;
	player thread count_player_event("update_playerhud_score");
	wait .05;

	player back2uo\tools\_back2uo_points::back2uo_losepoints_ofplayer(0);
	wait .05;

	player notify("b2utest_events_stop");

	back2uo\test\_assert::assert_eq("losepoints sends update_playerhud_score", player.b2utest_playerevent, 1);
	back2uo\test\_assert::assert_eq("losepoints 0 keeps the score", player.score, score);
}

/*
=============
test_health_event

"back2uo_health_changed" arrives (the health bar redraws on it), and the fallback heartbeat
of the health bar sends it at least every 0.5 seconds.
=============
*/
test_health_event()
{
	players = getentarray("player", "classname");
	player = undefined;

	for(i = 0; i < players.size; i++)
	{
		if(isdefined(players[i].sessionstate) && players[i].sessionstate == "playing")
		{
			player = players[i];
			break;
		}
	}

	if(!isdefined(player))
	{
		back2uo\test\_assert::skip("health event", "no playing player");
		return;
	}

	player.b2utest_playerevent = 0;
	player thread count_player_event("back2uo_health_changed");
	wait .05;

	// Only the event: the damage hook would start effects and sounds.
	player back2uo\_back2uo_events::back2uo_event_health_changed();
	wait .05;

	// Real events (heartbeat, regeneration, damage) may arrive in between too.
	back2uo\test\_assert::assert_true("health event arrives", player.b2utest_playerevent >= 1);

	if(!game["back2uo_healthbar_enable"])
	{
		player notify("b2utest_events_stop");
		back2uo\test\_assert::skip("health bar heartbeat", "health bar off");
		return;
	}

	// Heartbeat: the player may die in between, then the count says nothing.
	deaths = player.deaths;
	player.b2utest_playerevent = 0;
	wait 1.1;

	if(!isdefined(player) || player.deaths != deaths || player.sessionstate != "playing")
	{
		if(isdefined(player)) player notify("b2utest_events_stop");
		back2uo\test\_assert::skip("health bar heartbeat", "player died during the test");
		return;
	}

	player notify("b2utest_events_stop");

	back2uo\test\_assert::assert_true("health bar heartbeat (" + player.b2utest_playerevent + " in 1.1 s)", player.b2utest_playerevent >= 2);
}

/*
=============
test_life_end_on_death

A per-life loop (endon "back2uo_life_end") on a playing bot ends when the bot dies. A second
loop started while it is dead ends when it spawns again (no leftover loops).
=============
*/
test_life_end_on_death()
{
	if(!game["back2uo_testbots_enable"])
	{
		back2uo\test\_assert::skip("life end on death", "no test bots");
		return;
	}

	bots = playing_bots();

	if(bots.size == 0)
	{
		back2uo\test\_assert::skip("life end on death", "no playing bot");
		return;
	}

	for(i = 0; i < bots.size; i++)
	{
		bots[i].b2utest_deaths = bots[i].deaths;
		bots[i] thread probe_loop();
	}

	// Wait for the first death of a probed bot (the bots fight each other).
	victim = undefined;

	for(t = 0; t < 180 && !isdefined(victim); t++)
	{
		wait .5;

		for(i = 0; i < bots.size; i++)
		{
			if(isdefined(bots[i]) && bots[i].deaths > bots[i].b2utest_deaths)
			{
				victim = bots[i];
				break;
			}
		}
	}

	if(!isdefined(victim))
	{
		back2uo\test\_assert::skip("life end on death", "no bot died within 90 s");
		end_probes(bots);
		return;
	}

	wait .3;

	back2uo\test\_assert::assert_true("loop ends on death", isdefined(victim) && !probe_running(victim));

	// sd: dead players wait for the next round (no respawn to wait for)
	if(getcvar("g_gametype") == "sd")
	{
		back2uo\test\_assert::skip("loop ends on spawn", "no respawn in sd");
		end_probes(bots);
		return;
	}

	if(!isdefined(victim) || victim.sessionstate == "playing")
	{
		back2uo\test\_assert::skip("loop ends on spawn", "bot respawned too fast");
		end_probes(bots);
		return;
	}

	// Leftover loop of the dead bot: the next spawn must end it.
	victim thread probe_loop();
	wait .2;

	for(t = 0; t < 60 && isdefined(victim) && victim.sessionstate != "playing"; t++)
		wait .5;

	if(!isdefined(victim) || victim.sessionstate != "playing")
	{
		// sd: dead players wait for the next round
		back2uo\test\_assert::skip("loop ends on spawn", "bot did not respawn within 30 s");
		end_probes(bots);
		return;
	}

	wait .3;

	back2uo\test\_assert::assert_true("loop ends on spawn", !probe_running(victim));

	end_probes(bots);
}

/*
=============
probe_loop

Stand-in for a per-life loop: stores the time every frame until "back2uo_life_end".
Called on: player
=============
*/
probe_loop()
{
	self endon("disconnect");
	self endon("back2uo_life_end");
	self endon("b2utest_events_stop");

	for(;;)
	{
		self.b2utest_probe_tick = gettime();
		wait .05;
	}
}

/*
=============
probe_running

Returns true if the probe loop of the player stored its time within the last 200 ms.
=============
*/
probe_running(player)
{
	return isdefined(player.b2utest_probe_tick) && gettime() - player.b2utest_probe_tick <= 200;
}

/*
=============
end_probes

Ends the probe loops still running.
=============
*/
end_probes(bots)
{
	for(i = 0; i < bots.size; i++)
	{
		if(isdefined(bots[i])) bots[i] notify("b2utest_events_stop");
	}
}

/*
=============
count_level_event

Counts the level notify name in level.b2utest_levelevent until "b2utest_events_stop".
Called on: level
=============
*/
count_level_event(name)
{
	level endon("b2utest_events_stop");

	for(;;)
	{
		level waittill(name);
		level.b2utest_levelevent++;
	}
}

/*
=============
count_player_event

Counts the player notify name in self.b2utest_playerevent until "b2utest_events_stop".
Called on: player
=============
*/
count_player_event(name)
{
	self endon("disconnect");
	self endon("b2utest_events_stop");

	for(;;)
	{
		self waittill(name);
		self.b2utest_playerevent++;
	}
}

/*
=============
playing_bots

Returns the bots that are alive and in play.
=============
*/
playing_bots()
{
	bots = [];
	players = getentarray("player", "classname");

	for(i = 0; i < players.size; i++)
	{
		if(players[i] back2uo\_back2uo_libcod::back2uo_libcod_isbot() && isdefined(players[i].sessionstate) && players[i].sessionstate == "playing")
			bots[bots.size] = players[i];
	}

	return bots;
}
