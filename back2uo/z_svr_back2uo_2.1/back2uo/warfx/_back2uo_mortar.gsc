/*
	Back2Uo v2.1 - Mortar effects: random mortar waves with flying shell, impact FX and sound.

	back2uo_mortarfx_control() is started from _back2uo_player::back2uo_start_gametype.
	Split from the former _back2uo_warfx.gsc. All loops end on level notify "back2uo_killthreads".
*/

/*
=============
back2uo_mortarfx_control

Waits for the level event "back2uo_warfx_mortar" (sent by _back2uo_warfx.gsc) and starts
one mortar barrage per event.
Called on: level
=============
*/
back2uo_mortarfx_control()
{
	if(!game["back2uo_warfx_enable"] || !game["back2uo_mortarfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Mortar Fx Control", "Run");

	level endon("back2uo_killthreads");

	for(;;)
	{
		level waittill("back2uo_warfx_mortar");

		thread back2uo_mortarfx_play();
	}
}

/*
=============
back2uo_mortarfx_play

Plays one mortar barrage: an optional "incoming mortar" voice alert, then a series of
shells 2.2 seconds apart. Shell count is level.back2uo_mortar_count, or 5-9 if that is 0.
Called on: level
=============
*/
back2uo_mortarfx_play()
{
	if(!game["back2uo_mortarfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Mortar Fx Play", "Run");

	level endon("back2uo_killthreads");

	thread back2uo_mortar_sound();

	mortar_starttime = getTime();

	// Short random delay between the voice alert and the first shell.
	wait randomfloat(4) + 0.5;
	mortarcount = 0;

	// 0 = random shell count.
	if(level.back2uo_mortar_count == 0)
	{
		level.back2uo_mortar_count2 = 5 + randomint(5);
	}
	else
	{
		level.back2uo_mortar_count2 = level.back2uo_mortar_count;
	}

	back2uo\_back2uo_cvars::back2uo_logevent("mortar", "start", "shells=" + level.back2uo_mortar_count2 + " count=" + level.back2uo_mortar_count + " alert=" + level.back2uo_mortar_alert + " damage=" + level.back2uo_mortar_damage + " radius=" + level.back2uo_mortar_radius + " strength=" + level.back2uo_mortar_strength + " quake=" + level.back2uo_mortar_quake + " delay_ms=" + (getTime() - mortar_starttime));

	while(mortarcount < level.back2uo_mortar_count2)
	{
		thread back2uo_mortar_draw();

		mortarcount++;

		wait randomfloatrange(1.9, 2.3);
	}

	back2uo\_back2uo_cvars::back2uo_logevent("mortar", "end", "shells=" + mortarcount + " time_ms=" + (getTime() - mortar_starttime));
}

/*
=============
back2uo_mortar_draw

Drops a single mortar shell at a random point inside the player area: plays the
incoming whistle, moves a shell model down to the ground, then plays a surface
dependent impact effect and explosion sound. Optionally deals radius damage
(level.back2uo_mortar_damage) and shakes the screen (level.back2uo_mortar_quake).
Params: wert - optional entity; its x/y are read but then overwritten by the random position
=============
*/
back2uo_mortar_draw(wert)
{
	if(!game["back2uo_mortarfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Mortar Fx Draw", "Run");

	// Note: x/y from wert are overwritten below, so the parameter has no effect.
	if(isdefined(wert))
	{
		x = wert.origin[0];
		y = wert.origin[1];
	}

	// Random x/y inside the area where players spawn/move (player dimension box).
	if(!isdefined(level.back2uo_playerdimo_xMin) || !isdefined(level.back2uo_playerdimo_yMin) || !isdefined(level.back2uo_mapdimo_zMax))
	{
		back2uo\_back2uo_cvars::back2uo_logevent("mortar", "skip", "reason=nodimension");
		return;
	}
	x = level.back2uo_playerdimo_xMin + randomintrange(1, level.back2uo_playerdimo_breite);
	y = level.back2uo_playerdimo_yMin + randomintrange(1, level.back2uo_playerdimo_laenge);

	// Start height: map ceiling on low maps, otherwise 600-799 units.
	if(level.back2uo_mapdimo_zMax < 1000) z = level.back2uo_mapdimo_zMax;
	else z = 600 + randomintrange(1, 200);

	// Ground target is a random point below the start position (see back2uo_calcshellpos).
	startposition = (x, y, z);
	endposition = back2uo\tools\_back2uo_vectors::back2uo_calcshellpos(startposition);

	// Shell model, nose pointing down, hidden until the whistle has started.
	mortar = spawn("script_model", startposition);
	mortar setModel("xmodel/prop_mortar_ammunition");
	mortar.origin = startposition;
	mortar.angles = (90, 0, 0);
	mortar hide();

	// Trace to the ground to get the impact point and surface type.
	trace = bulletTrace(startposition, endposition, false, undefined);

	// Map the hit surface to one of the level.back2uo_effect["mortar_*"] impact effects.
	mortarfx = "dirt";

	switch(trace["surfacetype"])
	{
	case "beach":
	case "sand":
		mortarfx = "beach";
		break;

	case "asphalt":
	case "metal":
		mortarfx = "concrete";
		break;

	case "mud":
	case "dirt":
	case "grass":
		mortarfx = "dirt";
		break;

	case "snow":
		mortarfx = "snow";
		break;

	case "wood":
		mortarfx = "wood";
		break;

	case "water":
		mortarfx = "water";
		break;
	}

	wait 0.05;

	// Incoming whistle; the sound alias picks one of its variants (soundaliases/_back2uo.csv).
	mortar back2uo\_back2uo_sounds::back2uo_playsound("moerser_fallincome");

	// Let the whistle play before the shell becomes visible.
	wait 1;

	// Fall time scales with the drop height, minimum 0.5 seconds.
	fall_distance = distance(startposition, trace["position"]);
	fall_time = (fall_distance / 1000) / 4;

	if(fall_time < 0.5) fall_time = 0.5;

	mortar show();

	mortar moveto(trace["position"], fall_time);

	mortar thread back2uo_mortar_rotate();

	wait fall_time;

	// Impact effect for the surface type.
	playfx(level.back2uo_effect["mortar_" + mortarfx], trace["position"]);

	// Explosion sound; the sound alias picks one of its variants (soundaliases/_back2uo.csv).
	mortar back2uo\_back2uo_sounds::back2uo_playsound("moerser_explod");

	mortar hide();

	// Stops back2uo_mortar_rotate.
	mortar notify("end_mortarfly");

	back2uo\_back2uo_cvars::back2uo_logevent("mortar", "impact", "pos=" + back2uo\_back2uo_cvars::back2uo_logvec(trace["position"]) + " start=" + back2uo\_back2uo_cvars::back2uo_logvec(startposition) + " surface=" + trace["surfacetype"] + " fx=" + mortarfx + " falltime=" + fall_time);

	// Damage origin is lifted 12 units so the trace is not blocked by the ground.
	if(level.back2uo_mortar_damage)
	{
		mortar back2uo_mortar_damage(trace["position"] + (0,0,12));
	}

	// Screen shake: scale 0.25, 2 seconds, radius 1250 units.
	if(level.back2uo_mortar_quake)
	{
		earthquake(randomfloatrange(0.25, 0.45), 2, trace["position"], 1000 + randomintrange(1, 250));
	}

	mortar delete();
}

/*
=============
back2uo_mortar_damage

Blast damage of one mortar shell, in place of radiusDamage: radiusDamage has no attacker, so
the spawn protection of the gametype damage hooks (isPlayer(eAttacker)) never applied, and the
"wrong place" branch of Callback_PlayerKilled took a point from the victim. Here spawn-protected
players are skipped and the hit is stamped (back2uo_mortar_killed), so the death costs no point.
Same falloff as radiusDamage: full damage at the impact, 0 at back2uo_mortar_radius; a wall
between impact and chest blocks the blast.
Called on: self = mortar shell (inflictor and attacker of the damage)
Params: position - impact position
=============
*/
back2uo_mortar_damage(position)
{
	radius = level.back2uo_mortar_radius;
	players = getentarray("player", "classname");

	for(i = 0; i < players.size; i++)
	{
		player = players[i];

		if(player.sessionstate != "playing" || !isAlive(player)) continue;

		// back2uo_antiplay_sp_run = spawn protection active (back2uo\antiplay\_back2uo_spawnprotection.gsc)
		if(isdefined(player.back2uo_antiplay_sp_run) && player.back2uo_antiplay_sp_run) continue;

		dist = distance(player.origin, position);
		if(dist > radius) continue;

		trace = bulletTrace(position, player.origin + (0,0,40), false, undefined);
		if(trace["fraction"] != 1) continue;

		iDamage = int(level.back2uo_mortar_strength * (radius - dist) / radius);
		if(iDamage < 1) continue;

		player.back2uo_mortar_hittime = gettime();

		player finishPlayerDamage(self, self, iDamage, 0, "MOD_EXPLOSIVE", "none", position, vectornormalize(player.origin - position), "none", 0);

		if(isdefined(player) && isAlive(player)) player back2uo\_back2uo_events::back2uo_event_health_changed();

		back2uo\_back2uo_cvars::back2uo_logevent("mortar", "hit", back2uo\_back2uo_cvars::back2uo_logplayer(player) + " damage=" + iDamage + " dist=" + int(dist));
	}
}

/*
=============
back2uo_mortar_killed

True if the player died from a mortar hit of this or the last server second. The gametype
Callback_PlayerKilled hooks use it to skip the "wrong place" point.
Called on: self = player
=============
*/
back2uo_mortar_killed()
{
	return isdefined(self.back2uo_mortar_hittime) && gettime() - self.back2uo_mortar_hittime <= 1000;
}

/*
=============
back2uo_mortar_rotate

Spins the falling shell model around its roll axis until "end_mortarfly" is notified.
Note: randomint(2) always returns 0, so only the positive roll (case 0) is ever used.
Called on: entity (mortar shell model)
=============
*/
back2uo_mortar_rotate()
{
	level endon("back2uo_killthreads");
	self endon("end_mortarfly");

	back2uo\_back2uo_cvars::back2uo_logprint("Mortar Fx Rotate", "Run");

	for(;;)
	{
		switch(randomint(2))
		{
		default:
			break;

		case 1:

			// Full roll in 0.8 seconds, half the time accelerating and half decelerating.
			self rotateroll(360, 0.8, 0.8 / 2, 0.8 / 2);

			wait 0.8;

			break;

		case 2:

			self rotateroll(-360, 0.8, 0.8 / 2, 0.8 / 2);

			wait 0.8;

			break;
		}

		wait 0.1;
	}
}

/*
=============
back2uo_mortar_sound

Plays a random "incoming mortar" voice line to all players if level.back2uo_mortar_alert is set.
The alias prefix depends on the caller's team nationality (US_, UK_, RU_, GE_).
Called on: level (from back2uo_mortarfx_play). Level has no origin/team, so this
always falls through to the "GE_" voice set.
=============
*/
back2uo_mortar_sound()
{
	if(!game["back2uo_mortarfx_enable"]) return;

	if(!level.back2uo_mortar_alert) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Mortar Fx Sound", "Run");

	level endon("back2uo_killthreads");
	self endon("back2uo_killplayerthreads");
	self endon("disconnect");

	// Sound alias nationality prefix.
	nat="";

	if(isdefined(self.origin) && self.pers["team"] == "allies")
	{
		switch(game["allies"])
		{
		case "american":
			nat = "US_";
			break;

		case "british":
			nat = "UK_";
			break;

		case "russian":
			nat = "RU_";
			break;
		}
	}
	else if(isdefined(self.origin) && self.pers["team"] == "axis")
	{
		switch(game["axis"])
		{
		case "german":
			nat = "GE_";
			break;
		}
	}
	else
	{
		nat = "GE_";
	}

	// Pick voice variant 0-3.
	num = randomInt(4);

	// Alias e.g. "GE_1_inform_incoming_mortar".
	alias = nat + num + "_inform_incoming_mortar";

	level thread back2uo\_back2uo_sounds::back2uo_soundonplayers(alias);
}
