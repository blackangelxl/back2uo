/*
	Back2Uo v2.1 - Team score panel: team icons, team scores and alive/dead counts per team.

	One shared panel for all players: 12 level HUD elements (newHudElem) are created once per
	map and updated by one level loop. Everything on the panel is identical for every player
	(upper row always allies, lower row always axis), so no per-player elements and no
	per-player update loops are needed. The number of elements does not grow with the
	number of players.
	Started once from _back2uo_player.gsc (on spawn and on switch to spectator, repeated calls
	do nothing). The update loop ends on level "back2uo_killthreads" (see _back2uo_events.gsc).
*/

/*
=============
back2uo_teamscore_start

Creates the team score panel for team gametypes (one row per team with flag icon, team score
and the number of alive/dead players "alive | dead") and starts the update loop. Only the
first call per map does anything.
Called on: self = player (not used), level state only
=============
*/
back2uo_teamscore_start()
{
	if(!game["back2uo_teamscore_enable"] || getcvar("g_gametype") == "dm") return;

	if(isdefined(level.back2uo_teamscore_started)) return;
	level.back2uo_teamscore_started = true;

	back2uo\_back2uo_cvars::back2uo_logprint("Team Score", "Run");

	// Pick the flag icon for the allied nationality of this map.
	switch(game["allies"])
	{
	case "american":
		game["hudicon_allies"] = "gfx/custom/back2uo_flag_ammis.tga";
		break;

	case "british":
		game["hudicon_allies"] = "gfx/custom/back2uo_flag_british.tga";
		break;

	case "russian":
		game["hudicon_allies"] = "gfx/custom/back2uo_flag_russian.tga";
		break;
	}

	assert(game["axis"] == "german");
	game["hudicon_axis"] = "gfx/custom/back2uo_flag_german.tga";

	// Column header icons: alive and dead
	level.back2uo_ts_lifeicon = back2uo_teamscore_icon(10, 21, "gfx/custom/back2uo_liveicon.tga", 26, 24);
	level.back2uo_ts_deathicon = back2uo_teamscore_icon(35, 21, "gfx/custom/back2uo_deadicon.tga", 26, 24);

	// Allied row (upper): flag icon, team score, alive | dead
	level.back2uo_ts_alliesicon = back2uo_teamscore_icon(12, 42, game["hudicon_allies"], 48, 24);
	level.back2uo_ts_alliesscore = back2uo_teamscore_text(65, 40, 2);
	level.back2uo_ts_alliesalive = back2uo_teamscore_text(19, 62, 1);
	level.back2uo_ts_alliescut = back2uo_teamscore_text(34, 62, 1);
	level.back2uo_ts_alliescut setText(level.cuticon);
	level.back2uo_ts_alliesdead = back2uo_teamscore_text(45, 62, 1);

	// Axis row (lower)
	level.back2uo_ts_axisicon = back2uo_teamscore_icon(12, 75, game["hudicon_axis"], 48, 24);
	level.back2uo_ts_axisscore = back2uo_teamscore_text(65, 73, 2);
	level.back2uo_ts_axisalive = back2uo_teamscore_text(19, 95, 1);
	level.back2uo_ts_axiscut = back2uo_teamscore_text(34, 95, 1);
	level.back2uo_ts_axiscut setText(level.cuticon);
	level.back2uo_ts_axisdead = back2uo_teamscore_text(45, 95, 1);

	thread back2uo_teamscore_update();
}

/*
=============
back2uo_teamscore_icon

Creates one shared (all players) icon element of the panel.
Called on: level
=============
*/
back2uo_teamscore_icon(x, y, shader, width, height)
{
	hud = newHudElem();
	hud.horzAlign = "left";
	hud.vertAlign = "top";
	hud.x = x;
	hud.y = y;
	hud.alpha = level.back2uo_hudscore_alpha;
	hud.archived = true;
	hud setShader(shader, width, height);

	return hud;
}

/*
=============
back2uo_teamscore_text

Creates one shared (all players) number/text element of the panel.
Called on: level
=============
*/
back2uo_teamscore_text(x, y, fontscale)
{
	hud = newHudElem();
	hud.horzAlign = "left";
	hud.vertAlign = "top";
	hud.x = x;
	hud.y = y;
	hud.font = "default";
	hud.fontscale = fontscale;
	hud.alpha = level.back2uo_hudscore_alpha;
	hud.archived = true;
	hud setValue(0);

	return hud;
}

/*
=============
back2uo_teamscore_update

Every 0.1 seconds recounts alive and dead players per team and refreshes the panel.
Called on: level
=============
*/
back2uo_teamscore_update()
{
	level endon("back2uo_killthreads");

	for(;;)
	{
		back2uo_teamscore_count();

		alliedscore = level.back2uo_teamscore_allies;
		axisscore = level.back2uo_teamscore_axis;

		back2uo_teamscore_setvalue(level.back2uo_ts_alliesscore, alliedscore);
		back2uo_teamscore_setvalue(level.back2uo_ts_axisscore, axisscore);

		back2uo_teamscore_setvalue(level.back2uo_ts_alliesalive, level.back2uo_teamscore_allies_alive);
		back2uo_teamscore_setvalue(level.back2uo_ts_alliesdead, level.back2uo_teamscore_allies_dead);

		back2uo_teamscore_setvalue(level.back2uo_ts_axisalive, level.back2uo_teamscore_axis_alive);
		back2uo_teamscore_setvalue(level.back2uo_ts_axisdead, level.back2uo_teamscore_axis_dead);

		// Log team score changes.
		if(back2uo\_back2uo_cvars::back2uo_logactive())
		{
			if(!isdefined(level.back2uo_log_teamscore_allies) || level.back2uo_log_teamscore_allies != alliedscore || level.back2uo_log_teamscore_axis != axisscore)
			{
				level.back2uo_log_teamscore_allies = alliedscore;
				level.back2uo_log_teamscore_axis = axisscore;

				leader = "tie";
				if(alliedscore > axisscore) leader = "allies";
				else if(axisscore > alliedscore) leader = "axis";

				back2uo\_back2uo_cvars::back2uo_logevent("teamscore", "score", "allies=" + alliedscore + " axis=" + axisscore + " leader=" + leader + " allies_alive=" + level.back2uo_teamscore_allies_alive + " allies_dead=" + level.back2uo_teamscore_allies_dead + " axis_alive=" + level.back2uo_teamscore_axis_alive + " axis_dead=" + level.back2uo_teamscore_axis_dead);

				// Leading team switched (a tie in between does not count as a switch).
				if(leader != "tie")
				{
					if(isdefined(level.back2uo_log_teamscore_leader) && level.back2uo_log_teamscore_leader != leader)
					{
						back2uo\_back2uo_cvars::back2uo_logevent("teamscore", "leadchange", "leader=" + leader + " allies=" + alliedscore + " axis=" + axisscore);
					}

					level.back2uo_log_teamscore_leader = leader;
				}
			}
		}

		wait 0.1;
	}
}

/*
=============
back2uo_teamscore_count

Counts alive and dead players per team and caches them together with the team
scores on level.
Called on: level
=============
*/
back2uo_teamscore_count()
{
	level.back2uo_teamscore_allies = getTeamScore("allies");
	level.back2uo_teamscore_axis = getTeamScore("axis");

	alliesalive = 0;
	alliesdead = 0;
	axisalive = 0;
	axisdead = 0;

	// Playing = alive, any other session state = dead.
	players = getentarray("player", "classname");
	for(i = 0; i < players.size; i++)
	{
		player = players[i];
		if(!isdefined(player.pers["team"])) continue;

		if(player.pers["team"] == "allies")
		{
			if(player.sessionstate == "playing") alliesalive++;
			else alliesdead++;
		}
		else if(player.pers["team"] == "axis")
		{
			if(player.sessionstate == "playing") axisalive++;
			else axisdead++;
		}
	}

	level.back2uo_teamscore_allies_alive = alliesalive;
	level.back2uo_teamscore_allies_dead = alliesdead;
	level.back2uo_teamscore_axis_alive = axisalive;
	level.back2uo_teamscore_axis_dead = axisdead;
}

/*
=============
back2uo_teamscore_setvalue

Sets a hud element value only when it changed, to avoid resending unchanged
values every tick.
Called on: level
=============
*/
back2uo_teamscore_setvalue(hud, value)
{
	if(isdefined(hud.back2uo_value) && hud.back2uo_value == value) return;

	hud.back2uo_value = value;
	hud setValue(value);
}
