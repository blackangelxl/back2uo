/*
	Back2Uo v2.1 - Player-called artillery: binocular targeting, shells, damage and shell shock.

	back2uo_artilleryfx_control() is started from the ranking code in hud\_back2uo_ranking.gsc;
	the player then marks a target with the binoculars + Use key.
	Split from the former _back2uo_warfx.gsc. All loops end on level notify "back2uo_killthreads".
*/

/*
=============
back2uo_artilleryfx_control

Grants the player one artillery strike (ranking reward). Marks it in
self.pers["artillery_save"] so it survives a respawn, shows a message, plays the
"artillery ready" voice and starts waiting for binocular use.
Called on: self = player (from hud\_back2uo_ranking.gsc)
=============
*/
back2uo_artilleryfx_control()
{
	if(!game["back2uo_artilleryfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Artillery Fx Control", "Run");

	self endon("disconnect");
	self endon("killed_player");

	// Persistent flag: the strike is still available after death/respawn
	// (hud\_back2uo_ranking.gsc restarts back2uo_artilleryfx_binowaituse when it is set).
	self.pers["artillery_save"] = true;
	back2uo\_back2uo_events::back2uo_event_artillery_changed();

	// Only one active artillery grant per player.
	if(!isdefined(self.back2uo_artillery_go)) self.back2uo_artillery_go = false;
	if(self.back2uo_artillery_go)
	{
		back2uo\_back2uo_cvars::back2uo_logevent("artillery", "skip", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " reason=already_granted");
		return;
	}

	self.back2uo_artillery_go = true;

	back2uo\_back2uo_cvars::back2uo_logevent("artillery", "grant", back2uo\_back2uo_cvars::back2uo_logplayer(self));

	if(self.back2uo_artillery_go)
	{
		self thread back2uo_artilleryfx_binowaituse();

		// Binoculars up already: no "binocular_enter" will come, the Use key must work right away.
		if(isdefined(self.back2uo_bino_up) && self.back2uo_bino_up) self thread back2uo_artilleryfx_binousing();

		self iprintlnbold(&"BACK2UOMOD_ARTILLERY_GO");

		// Nation specific "artillery ready" voice, e.g. "artillery_german_ready".
		land = back2uo\tools\_back2uo_names::back2uo_teams(self);
		sound = "artillery_" + land + "_ready";
		back2uo\_back2uo_sounds::back2uo_soundonplayer(sound, self);
	}
}

/*
=============
back2uo_artilleryfx_binowaituse

Waits for the player to raise the binoculars ("binocular_enter" notify from
hud\_back2uo_ranking.gsc) and then starts the target selection. Ends once the strike
was called in ("end_waitforuse") or the player dies.
Called on: self = player
=============
*/
back2uo_artilleryfx_binowaituse()
{
	if(!game["back2uo_artilleryfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Artillery Fx Binocular Use", "Run");

	self endon("back2uo_killplayerthreads");
	self endon("end_waitforuse");
	self endon("killed_player");

	for (;;)
	{
		self waittill("binocular_enter");

		self thread back2uo_artilleryfx_binousing();

		wait 0.2;
	}
}

/*
=============
back2uo_artilleryfx_binousing

While the binoculars are up, checks every 0.2 seconds for the Use key. On Use, traces
the view direction for a target; a valid target fires the strike, an invalid one plays
the "target invalid" voice (if level.back2uo_artillery_order is 1).
Called on: self = player
=============
*/
back2uo_artilleryfx_binousing()
{
	back2uo\_back2uo_cvars::back2uo_logprint("Artillery Fx Binocular Using", "Run");

	// Only one instance per player. Own notify: a fake "binocular_exit" would also fire
	// the binocular HUD clear thread and remove the distance/artillery display.
	self notify("back2uo_artbinousing_start");
	self endon("back2uo_artbinousing_start");
	self endon("binocular_exit");

	self endon("back2uo_killplayerthreads");
	self endon("artillery_fired");
	self endon("killed_player");

	for (;;)
	{
		if(isPlayer(self) && self useButtonPressed())
		{
			// Ground position the player is looking at, undefined if sky/out of range.
			binopositarget = back2uo\_back2uo_cvars::back2uo_getpositarget();

			if(isdefined(binopositarget))
			{
				self thread back2uo_artilleryfx_fire(binopositarget, self.origin[0], self.origin[1]);

				// Stop both the wait-for-use loop and this thread.
				self notify("end_waitforuse");
				self notify ("artillery_fired");
			}
			else
			{
				back2uo\_back2uo_cvars::back2uo_logevent("artillery", "invalid", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin));

				// "Target invalid" radio voice.
				if(level.back2uo_artillery_order == 1)
				{
					if(self.pers["team"] == "allies")
					{
						back2uo\_back2uo_sounds::back2uo_soundonplayer("artillery_allies_targetfalse", self);
					}
					else
					{
						back2uo\_back2uo_sounds::back2uo_soundonplayer("artillery_axis_targetfalse", self);
					}
				}
			}
		}

		wait .2;
	}
}

/*
=============
back2uo_artilleryfx_fire

Confirms the target, warns the player if the target is closer than
level.back2uo_artillery_danger, removes the artillery HUD icon, starts the strike and
consumes the player's artillery grant.
Called on: self = player
Params: binopositarget - target position
		selftarget_x, selftarget_y - player x/y; shells are launched from above this point
=============
*/
back2uo_artilleryfx_fire(binopositarget, selftarget_x, selftarget_y)
{
	back2uo\_back2uo_cvars::back2uo_logprint("Artillery Fx Fire", "Run");

	if(isdefined(binopositarget))
	{
		// "Target confirmed" radio voice.
		if(level.back2uo_artillery_order == 1)
		{
			if(self.pers["team"] == "allies")
			{
				back2uo\_back2uo_sounds::back2uo_soundonplayer("artillery_allies_targettrue", self);
			}
			else
			{
				back2uo\_back2uo_sounds::back2uo_soundonplayer("artillery_axis_targettrue", self);
			}
		}

		dangerdist = distance( self.origin, binopositarget );

		// Log only: 1 = danger-close warning shown.
		dangerclose = 0;

		// Danger-close warning (0 disables it).
		if(isdefined(level.back2uo_artillery_danger) && level.back2uo_artillery_danger != 0 && dangerdist < level.back2uo_artillery_danger)
		{
			self iprintlnbold(&"BACK2UOMOD_ARTILLERY_DANGER");

			dangerclose = 1;
		}

		dangerlimit = 0;
		if(isdefined(level.back2uo_artillery_danger)) dangerlimit = level.back2uo_artillery_danger;

		back2uo\_back2uo_cvars::back2uo_logevent("artillery", "fire", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " target=" + back2uo\_back2uo_cvars::back2uo_logvec(binopositarget) + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin) + " dist=" + int(dangerdist) + " danger=" + dangerclose + " dangerlimit=" + dangerlimit);

		if(isdefined(self.back2uo_artuseing)) self.back2uo_artuseing destroy();

		// Hide the artillery icon in the client UI.
		self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_icon", 0);

		// The caller's team at fire time decides friendly fire (not the team at impact)
		thread back2uo_artilleryfx_play(binopositarget, selftarget_x, selftarget_y, self.pers["team"]);

		self iprintlnbold(&"BACK2UOMOD_ARTILLERY_FIRING");

		thread back2uo_artilleryfx_strike_used_up();

		return;
	}

	return;
}

/*
=============
back2uo_artilleryfx_strike_used_up

The artillery strike used up
=============
*/
back2uo_artilleryfx_strike_used_up()
{
	back2uo\_back2uo_cvars::back2uo_logevent("artillery", "usedup", back2uo\_back2uo_cvars::back2uo_logplayer(self));

	self.pers["artillery_save"] = undefined;
	self.back2uo_artillery_go = false;

	back2uo\_back2uo_events::back2uo_event_artillery_changed();
}

/*
=============
back2uo_artilleryfx_play

Runs the artillery strike: incoming voice alert, a launch sound after 4-5 seconds, then
three salvos 3 seconds apart. Salvo 2 and 3 are shifted around the target to spread the
impacts. Shells per salvo is level.back2uo_artillery_count, or 4-7 if that is 0.
Called on: self = player who called the strike
Params: binopositarget - target position
		selftarget_x, selftarget_y - launch x/y (player position when firing)
		callerteam - team of the caller when the strike was fired
=============
*/
back2uo_artilleryfx_play(binopositarget, selftarget_x, selftarget_y, callerteam)
{
	if(!game["back2uo_artilleryfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Artillery Fx Play", "Run");

	self endon("back2uo_killplayerthreads");
	self endon("disconnect");

	thread back2uo_artillery_sound();

	// Smoke marker on the marked spot, stays until the first shell hits.
	flare = undefined;
	if(level.back2uo_artillery_marker)
	{
		flare = spawn("script_origin", binopositarget);
		level thread back2uo_artillery_flare(flare, binopositarget, self.origin);
	}

	// Salvo counter.
	art_wait = 0;

	// Log only: shells dropped in this strike.
	art_shells = 0;
	art_starttime = getTime();

	back2uo\_back2uo_cvars::back2uo_logevent("artillery", "start", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " callerteam=" + callerteam + " target=" + back2uo\_back2uo_cvars::back2uo_logvec(binopositarget) + " count=" + level.back2uo_artillery_count + " alert=" + level.back2uo_artillery_alert);

	wait (4 + randomfloatrange(1, 2));

	// Launch sound; the sound alias picks one of its variants (soundaliases/_back2uo.csv).
	self thread back2uo\_back2uo_sounds::back2uo_soundonplayers("artillery_launch");

	// Shell flight time before the first impacts.
	wait 4 + randomfloatrange(1, 4);

	// 2 or 3 salvos (randomintrange excludes its upper bound)
	salvos = randomintrange(2, 4);
	while(art_wait < salvos)
	{
		// Shift the aim point for salvo 2 (+0..99) and salvo 3 (-100..-199 from that).
		if(art_wait == 1) binopositarget = binopositarget + (randomintrange(1, 100), randomintrange(1, 100), 0);
		else if(art_wait == 2) binopositarget = binopositarget - (100 + randomintrange(1, 100), 100 + randomintrange(1, 100), 0);

		artillerycount = 0;

		// 0 = random shell count.
		if(level.back2uo_artillery_count == 0)
		{
			level.back2uo_artillery_count2 = randomintrange(1, 4);
		}
		else
		{
			// 3 up to the set count; a count below 3 fires exactly that many
			if(level.back2uo_artillery_count <= 3) level.back2uo_artillery_count2 = level.back2uo_artillery_count;
			else level.back2uo_artillery_count2 = randomintrange(3, level.back2uo_artillery_count + 1);
		}

		back2uo\_back2uo_cvars::back2uo_logevent("artillery", "salvo", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " salvo=" + (art_wait + 1) + " shells=" + level.back2uo_artillery_count2 + " target=" + back2uo\_back2uo_cvars::back2uo_logvec(binopositarget));

		while(artillerycount < level.back2uo_artillery_count2)
		{
			thread back2uo_artillery_draw(binopositarget, selftarget_x, selftarget_y, callerteam, flare);

			artillerycount++;
			art_shells++;

			wait randomfloatrange(0.5, 0.7);
		}

		art_wait++;

		wait randomfloatrange(2, 4);
	}

	back2uo\_back2uo_cvars::back2uo_logevent("artillery", "end", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " salvos=" + art_wait + " shells=" + art_shells + " time_ms=" + (getTime() - art_starttime));
}

/*
=============
back2uo_artillery_flare

After a short moment drops a smoke grenade from the sky onto the marked spot (with a smoke trail).
It bounces twice and vanishes, then this keeps the marker smoke and a glowing ember on the spot up until the first shell of the
strike hits (the shell deletes the flare entity). Visible to all players.
Gives up after 30 seconds if no shell ever arrives (caller left during the strike).
Called on: level
Params: flare - script_origin of this strike, its existence keeps the smoke going
		target - marked position
		viewerorigin - caller position, moves a mark on a wall clear of the surface

The grenade lands on the highest surface above the mark (roof), never inside a building.
=============
*/
back2uo_artillery_flare(flare, target, viewerorigin)
{
	// A marked wall: step 16 units towards the caller, the grenade lands at its foot.
	toviewer = vectornormalize((viewerorigin[0] - target[0], viewerorigin[1] - target[1], 0));
	above = target + back2uo\_back2uo_cvars::back2uo_vecscale(toviewer, 16) + (0,0,16);

	// Land like the shells: on the first surface seen from the sky, so never inside a building.
	ground = back2uo_artillery_landing(above) + (0,0,4);

	// A short moment between the call and the marker.
	wait 1.2;
	if(!isdefined(flare)) return;

	// Drop from up to 600 units, lower below the sky.
	top = bulletTrace(ground + (0,0,4), ground + (0,0,604), false, undefined);
	start = top["position"] - (0,0,8);

	// 250 units per second, position updated every server frame.
	steps = int(distance(start, ground) / 12.5) + 1;
	step = back2uo\_back2uo_cvars::back2uo_vecscale(ground - start, 1 / steps);

	grenade = spawn("script_model", start);
	grenade setModel("xmodel/projectile_us_smoke_grenade");

	for(i = 0; i < steps && isdefined(flare); i++)
	{
		grenade.origin = start + back2uo\_back2uo_cvars::back2uo_vecscale(step, i);
		grenade.angles = (i * 25, 0, i * 10);

		playfx(level.back2uo_effect["artillery_marker_trail"], grenade.origin);

		wait 0.05;
	}

	// Two bounces, each one a parabola: 72 units in 0.8 seconds, then 24 units in 0.45. The trail
	// goes on, the small grenade alone is hard to see from a distance.
	height = 72;
	frames = 16;
	for(bounce = 0; bounce < 2 && isdefined(flare); bounce++)
	{
		for(i = 1; i <= frames && isdefined(flare); i++)
		{
			s = i / (frames * 1.0);
			grenade.origin = ground + (0, 0, height * 4 * s * (1 - s));
			grenade.angles = (s * 360, 0, s * 180);

			playfx(level.back2uo_effect["artillery_marker_trail"], grenade.origin);

			wait 0.05;
		}

		height = height / 3;
		frames = 9;
	}

	// Landed: the grenade itself disappears, the smoke and the ember stay.
	grenade delete();

	for(i = 0; i < 30 && isdefined(flare); i++)
	{
		playfx(level.back2uo_effect["artillery_marker"], ground);

		// Glowing ember on the exact target point
		playfx(level.back2uo_effect["artillery_marker_glow"], ground);

		// Look for the impact every frame, so no new effect starts after it.
		for(f = 0; f < 20 && isdefined(flare); f++) wait 0.05;
	}

	if(isdefined(flare)) flare delete();
}

/*
=============
back2uo_artillery_landing

Traces down from the map ceiling to find the highest surface above (or at) a position,
e.g. the roof of a building the position is in. Surface "default" is the sky (see
back2uo_getpositarget): on maps with a lower sky the start can be above it, then the
trace continues below the hit.
Params: position - marked position
Returns: position on the surface
=============
*/
back2uo_artillery_landing(position)
{
	// Map bounds are unset during the first seconds of a round.
	z = position[2] + 2000;
	if(isdefined(level.back2uo_mapdimo_zMax) && level.back2uo_mapdimo_zMax - 8 > position[2]) z = level.back2uo_mapdimo_zMax - 8;

	bottom = (position[0], position[1], position[2] - 10000);
	trace = bulletTrace((position[0], position[1], z), bottom, false, undefined);

	// Bounded: skip the sky brushes only.
	for(i = 0; i < 8 && trace["surfacetype"] == "default" && trace["position"][2] - 16 > position[2]; i++)
	{
		trace = bulletTrace(trace["position"] - (0,0,16), bottom, false, undefined);
	}

	return trace["position"];
}

/*
=============
back2uo_artillery_draw

Drops a single artillery shell: a shell model comes in on a falling arc from the direction
of the caller (see back2uo_artillery_arcpoint) toward a random point around the target, then plays a surface dependent impact
effect, explosion sound, screen shake and radius damage credited to the caller.
Called on: self = player who called the strike (damage attacker)
Params: binopositarget - target position
		selftarget_x, selftarget_y - caller position when firing, the side the shells come from
		callerteam - team of the caller when the strike was fired
		flare - smoke marker entity of the strike, deleted at the impact
=============
*/
back2uo_artillery_draw(binopositarget, selftarget_x, selftarget_y, callerteam, flare)
{
	if(!game["back2uo_artilleryfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Artillery Fx Draw", "Run");

	// No player endon here: a running shell must always reach its delete() below,
	// even if the caller disconnects.

	// Ground point scattered randomly around the target.
	endposition = back2uo\tools\_back2uo_vectors::back2uo_calcshellpos(binopositarget);

	// Horizontal direction of flight: from the caller's side to the target, the same for all shells.
	direction = (binopositarget[0] - selftarget_x, binopositarget[1] - selftarget_y, 0);
	if(distance(direction, (0,0,0)) < 1) direction = (1, 0, 0);
	direction = vectornormalize(direction);

	// Start as high as the map ceiling.
	height = 600;
	if(isdefined(level.back2uo_mapdimo_zMax) && level.back2uo_mapdimo_zMax - endposition[2] > height) height = level.back2uo_mapdimo_zMax - endposition[2];

	// The arc up to the first surface on it; this is also where the shell hits.
	path = back2uo_artillery_path(endposition, direction, height);
	points = path["points"];
	trace = path["trace"];
	startposition = points[0];

	// Shell model, nose pointing along the flight path, hidden until the whistle has started.
	artillery = spawn("script_model", startposition);
	artillery setModel("xmodel/vehicle_halftrack_rockets_shell_d");
	artillery.origin = startposition;
	artillery.angles = vectortoangles(vectornormalize(points[1] - startposition));
	artillery hide();

	// Map the hit surface to one of the level.back2uo_effect["artillery_*"] impact effects.
	artilleryfx = "dirt";

	switch(trace["surfacetype"])
	{
	case "beach":
	case "sand":
	case "mud":
		artilleryfx = "beach";
		break;

	case "asphalt":
	case "metal":
		artilleryfx = "concrete";
		break;

	case "snow":
		artilleryfx = "snow";
		break;

	case "wood":
	case "grass":
	case "dirt":
		artilleryfx = "wood";
		break;

	case "water":
		artilleryfx = "water";
		break;
	}

	wait 0.05;

	// Incoming whistle; the sound alias picks one of its variants (soundaliases/_back2uo.csv).
	artillery back2uo\_back2uo_sounds::back2uo_playsound("artillery_fallincome");

	wait 0.3;

	artillery show();

	// Fall time scales with the flight distance.
	fall_distance = 0;
	for(i = 1; i < points.size; i++) fall_distance += distance(points[i - 1], points[i]);
	fall_time = (fall_distance / 1000) / 4;

	// At least 2 server frames
	if(fall_time < 0.1) fall_time = 0.1;

	// One straight move per piece of the arc, the nose follows it. moveto() needs at least one frame.
	for(i = 1; i < points.size; i++)
	{
		step_time = fall_time * distance(points[i - 1], points[i]) / fall_distance;
		if(step_time < 0.05) step_time = 0.05;

		artillery.angles = vectortoangles(vectornormalize(points[i] - points[i - 1]));
		artillery moveto(points[i], step_time);

		wait step_time;
	}

	// The first impact ends the smoke marker.
	if(isdefined(flare)) flare delete();

	// Impact effect for the surface type.
	playfx(level.back2uo_effect["artillery_" + artilleryfx], trace["position"]);

	// Explosion sound; the sound alias picks one of its variants (soundaliases/_back2uo.csv).
	artillery back2uo\_back2uo_sounds::back2uo_playsound("artillery_explod");

	artillery hide();

	back2uo\_back2uo_cvars::back2uo_logevent("artillery", "impact", "pos=" + back2uo\_back2uo_cvars::back2uo_logvec(trace["position"]) + " target=" + back2uo\_back2uo_cvars::back2uo_logvec(binopositarget) + " surface=" + trace["surfacetype"] + " fx=" + artilleryfx + " falltime=" + fall_time);

	thread back2uo_artillery_damage(trace["position"], self, callerteam);

	thread back2uo_artillery_earthquake(trace["position"]);

	artillery delete();
}

/*
=============
back2uo_artillery_arcpoint

A point of the falling half of a shell's flight. The shell covers the ground evenly and falls
faster and faster: it enters 30 degrees below the horizontal and hits at 60 degrees.
Params: ground - impact point on flat ground
		direction - horizontal direction of flight (length 1)
		height - height of the start above the impact point
		s - 0 = start, 1 = impact point
=============
*/
back2uo_artillery_arcpoint(ground, direction, height, s)
{
	// Ground distance of the arc: 0.87 * height gives the 60 degrees at the impact.
	back = height * 0.87 * (1 - s);
	up = height * (1 - s) * (1 + 0.5 * s);

	return ground + (0 - direction[0] * back, 0 - direction[1] * back, up);
}

/*
=============
back2uo_artillery_path

Follows the arc and stops at the first surface, so a shell can hit a roof or a wall on the side of
the caller but never flies through it. Surface "default" high above the ground is the sky (see
back2uo_artillery_landing), which the shell passes.
Params: ground, direction, height - see back2uo_artillery_arcpoint
Returns: path["points"] - the arc from the start to the impact, path["trace"] - trace of the impact
=============
*/
back2uo_artillery_path(ground, direction, height)
{
	pieces = 10;
	points = [];
	points[0] = back2uo_artillery_arcpoint(ground, direction, height, 0);

	for(i = 1; i <= pieces; i++)
	{
		next = back2uo_artillery_arcpoint(ground, direction, height, i / (pieces * 1.0));

		// The last piece reaches a little into the ground.
		if(i == pieces) next = next - (0, 0, 16);

		trace = bulletTrace(points[i - 1], next, false, undefined);

		if(trace["fraction"] < 1 && !(trace["surfacetype"] == "default" && trace["position"][2] > ground[2] + 200))
		{
			points[i] = trace["position"];
			break;
		}

		points[i] = next;
	}

	// Nothing hit (no ground at the end of the arc): the shell explodes where it is.
	trace["position"] = points[points.size - 1];

	path = [];
	path["points"] = points;
	path["trace"] = trace;

	return path;
}

/*
=============
back2uo_artillery_earthquake

Screen shake for one shell impact, layered like a real detonation (1 unit ~ 1 inch):
- blast jolt: short and hard, only close to the impact (~30 m)
- ground tremor: weaker but longer rolling shake that is still felt far away (~100 m)
- aftershock: faint settling rumble after the debris comes down
earthquake() fades the scale linearly towards the radius edge and over the duration.
Params: position - impact position
=============
*/
back2uo_artillery_earthquake(position)
{
	// Blast jolt from the pressure wave.
	earthquake(0.7, randomfloatrange(0.3, 0.5), position, 1200);

	// Ground tremor through the soil.
	earthquake(0.3, randomfloatrange(1.2, 1.8), position, 4000);

	// Debris and settling ground.
	wait randomfloatrange(0.4, 0.7);
	earthquake(0.15, randomfloatrange(1.0, 1.5), position, 2000);
}

/*
=============
back2uo_artillery_damage

Applies artillery damage to all living players within 600 units of the impact. Damage falls off
quadratically with distance (max 300) and is reduced to 2 percent if the line from the
impact to the player's chest is blocked. Players under spawn protection are skipped.
Teammates of the caller follow scr_friendlyfire like normal weapons: 0 = no damage,
1 = damage, 2 = half the damage goes to the caller instead, 3 = caller and teammate take half each.
Params: endposition - impact position
		attacker - player who called the strike
		callerteam - team of the caller when the strike was fired
=============
*/
back2uo_artillery_damage(endposition, attacker, callerteam)
{
	back2uo\_back2uo_cvars::back2uo_logprint("Artillery Fx Damage", "Run");

	// Caller left the server or changed the team since firing: the strike does no damage.
	if(!isdefined(attacker) || !isPlayer(attacker))
	{
		back2uo\_back2uo_cvars::back2uo_logevent("artillery", "skip", "reason=caller_left pos=" + back2uo\_back2uo_cvars::back2uo_logvec(endposition));
		return;
	}
	if(isdefined(callerteam) && attacker.pers["team"] != callerteam)
	{
		back2uo\_back2uo_cvars::back2uo_logevent("artillery", "skip", back2uo\_back2uo_cvars::back2uo_logplayer(attacker) + " reason=team_changed callerteam=" + callerteam + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(endposition));
		return;
	}

	teambased = (getcvar("g_gametype") != "dm");

	damage_radius = 600;
	damage_strength = 300;

	players = getEntArray("player", "classname");

	for(i=0; i < players.size; i++)
	{
		player = players[i];

		// Only living players (no spectators, no dead players waiting for respawn)
		if(player.sessionstate != "playing" || !isAlive(player)) continue;

		// back2uo_antiplay_sp_run = spawn protection active (back2uo\antiplay\_back2uo_spawnprotection.gsc).
		if(isdefined(player.back2uo_antiplay_sp_run) && player.back2uo_antiplay_sp_run) continue;

		dist = distance(player.origin, endposition);
		if(dist > damage_radius) continue;

		// Quadratic falloff: full damage at the impact, 0 at the radius edge.
		damage_percent = (damage_radius - dist) / damage_radius;
		iDamage = (damage_strength * damage_percent) * damage_percent;

		// Cover check from the impact to the player's chest (40 units up).
		trace = bulletTrace(endposition, player.origin + (0,0,40), false, undefined);

		// Log only: 1 = player was behind cover.
		cover = 0;
		if(trace["fraction"] != 1)
		{
			iDamage = iDamage * 0.02;
			cover = 1;
		}

		victims = [];
		victims[0] = player;

		// Log only: enemy, self, team (teammate hit) or reflect (caller hit instead).
		hittype = "enemy";
		if(player == attacker) hittype = "self";

		// Friendly fire on a teammate of the caller
		if(teambased && player != attacker && isdefined(player.pers["team"]) && player.pers["team"] == attacker.pers["team"])
		{
			hittype = "team";

			if(level.friendlyfire == "0")
			{
				continue;
			}
			else if(level.friendlyfire == "2")
			{
				// Reflect: the caller takes half of the damage instead of the teammate
				iDamage = iDamage * 0.5;
				victims[0] = attacker;
				hittype = "reflect";
			}
			else if(level.friendlyfire == "3")
			{
				// Shared: teammate and caller take half each
				iDamage = iDamage * 0.5;
				if(isAlive(attacker) && attacker.sessionstate == "playing") victims[1] = attacker;
			}
		}

		for(v = 0; v < victims.size; v++)
		{
			victim = victims[v];

			if(!isAlive(victim) || victim.sessionstate != "playing") continue;

			// Direct damage call, bypassing the gametype Callback_PlayerDamage.
			victim finishPlayerDamage(victim, attacker, int(iDamage), 1, "MOD_EXPLOSIVE", "artillery_mp", undefined, undefined, "none", victim.psOffsetTime);
			victim back2uo\_back2uo_events::back2uo_event_health_changed();
			victim thread maps\mp\gametypes\_damagefeedback::updateDamageFeedback();
			victim thread back2uo_artillery_shellshockOnDamage(iDamage);
			victim playrumble("damage_heavy");

			if(back2uo\_back2uo_cvars::back2uo_logactive())
			{
				killed = 0;
				if(!isAlive(victim)) killed = 1;

				back2uo\_back2uo_cvars::back2uo_logevent("artillery", "hit", back2uo\_back2uo_cvars::back2uo_logplayer(victim) + " attacker=" + attacker getEntityNumber() + " type=" + hittype + " damage=" + int(iDamage) + " dist=" + int(dist) + " cover=" + cover + " killed=" + killed + " health=" + victim.health);
			}
		}
	}
}

/*
=============
back2uo_artillery_shellshockOnDamage

Applies the "default" shellshock with a duration based on the damage taken
(>10: 1s, >=25: 2s, >=50: 3s, >=90: 4s).
Called on: self = player
Params: damage - damage dealt by the artillery hit
=============
*/
back2uo_artillery_shellshockOnDamage(damage)
{
	time = 0;

	if(damage >= 90)
		time = 4;
	else if(damage >= 50)
		time = 3;
	else if(damage >= 25)
		time = 2;
	else if(damage > 10)
		time = 1;

	if(time) self shellshock("default", time);
}

/*
=============
back2uo_artillery_sound

Plays a random "incoming artillery" voice line to all players if level.back2uo_artillery_alert
is set. All nationalities map to the "GE_" voice set.
Called on: self = player who called the strike
=============
*/
back2uo_artillery_sound()
{
	if(!game["back2uo_artilleryfx_enable"]) return;

	if(!level.back2uo_artillery_alert) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Artillery Fx Sound", "Run");

	self endon("back2uo_killplayerthreads");
	self endon("disconnect");

	// Sound alias nationality prefix (only the German voice set is used).
	nat="";

	if(isdefined(self.origin) && self.pers["team"] == "allies")
	{
		switch(game["allies"])
		{
		case "american":
			nat = "GE_";
			break;

		case "british":
			nat = "GE_";
			break;

		case "russian":
			nat = "GE_";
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

	// Alias e.g. "GE_1_inform_incoming_artillery".
	alias = nat + num + "_inform_incoming_artillery";

	thread back2uo\_back2uo_sounds::back2uo_soundonplayers(alias);
}
