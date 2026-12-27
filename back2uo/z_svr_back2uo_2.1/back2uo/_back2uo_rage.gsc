/*
	Back2Uo v2.1 - Rage mode.

	A player who died often in a short time gets a short boost after the next spawn:
	- sprint stamina lasts longer and recovers faster (hud\_back2uo_playerposition.gsc reads
	  self.back2uo_rage_sprint and self.back2uo_rage_recovery)
	- less damage taken (gametype Callback_PlayerDamage via back2uo_rage_damage())
	- melee hits harder and throws the victim back (back2uo_rage_melee(), the throw needs zk_libcod)
	- every kill of an enemy extends the rage by back2uo_rage_killtime seconds, up to a total of
	  back2uo_rage_maxtime seconds (0 = no limit)
	- red pulsing screen edge (HUD only: a shellshock would also make the weapon sway, see
	  swayShellShockScale in the weapon files)
	- rage scream while sprinting: at the start of a sprint and every back2uo_rage_screaminterval
	  seconds while it lasts (aliases back2uo_rage_scream_1 to _4)

	Trigger: back2uo_rage_deaths deaths within back2uo_rage_window seconds (0 = every spawn, for tests).
	When a rage ends, the death count starts at 0 again: deaths during the rage, also the one that
	ends it, do not count. After a rage the player waits back2uo_rage_cooldown seconds before the
	next one can start.
	The rage starts when the spawn protection ends and lasts back2uo_rage_time seconds (longer with
	kills) or until the player dies (back2uo_rage_time 0: always until the death).

	Entry points (all from _back2uo_player.gsc):
	- back2uo_rage_connect()  - resets the rage state of a new client
	- back2uo_rage_killed(attacker, sMeansOfDeath) - counts the death, extends the rage of the killer
	- back2uo_rage_spawn()    - starts the rage if the player qualifies
	- back2uo_rage_damage(iDamage) - damage scale, called by the gametype damage callbacks
	- back2uo_rage_melee(...)  - melee hit of a raging attacker, called by the gametype damage callbacks
	Switch: game["back2uo_rage_enable"] (cvar back2uo_rage_active).
	Player state: self.back2uo_rage_start and self.back2uo_rage_until (start and end time of the
	running rage, ms), self.pers["back2uo_rage_deaths"] (death times, ms), self.pers["back2uo_rage_last"]
	(start time of the last rage, ms), self.pers["back2uo_rage_end"] (end time of the last rage, ms),
	self.back2uo_rage (true while active),
	self.back2uo_rage_sprint and self.back2uo_rage_recovery (stamina and recovery factor while
	active, 1 otherwise).
*/

/*
=============
back2uo_rage_precache

Precaches the screen edge shader.
Called on: level (from _back2uo_main::back2uo_precached)
=============
*/
back2uo_rage_precache()
{
	if(!game["back2uo_rage_enable"]) return;

	// images\back2uo_rage_vignette.iwi in the client .iwd (source: material\src\hud\, tools\png2iwi.py)
	if(level.back2uo_rage_screen) precacheShader("gfx/custom/back2uo_rage_vignette.tga");
}

/*
=============
back2uo_rage_connect

Resets the rage state of a new client.
Called on: self = player
=============
*/
back2uo_rage_connect()
{
	self.back2uo_rage = false;
	self.back2uo_rage_sprint = 1;
	self.back2uo_rage_recovery = 1;
}

/*
=============
back2uo_rage_killed

Counts the death of self and extends the rage of a raging enemy who killed him.
Suicides, team switches and the death that ends a rage do not count.
Called on: self = killed player
Params: attacker - the killer (player, world or undefined), sMeansOfDeath - means of death
=============
*/
back2uo_rage_killed(attacker, sMeansOfDeath)
{
	if(!game["back2uo_rage_enable"]) return;

	if(isdefined(sMeansOfDeath) && sMeansOfDeath == "MOD_SUICIDE") return;
	if(isdefined(attacker) && attacker == self) return;

	// Also for a victim in his own rage, so before the checks below
	if(isdefined(attacker) && isPlayer(attacker) && isdefined(attacker.back2uo_rage) && attacker.back2uo_rage && back2uo_rage_enemies(attacker, self)) attacker back2uo_rage_extend();

	// The death that ends a rage: back2uo_rage_watchend reset the count in this frame (if it runs
	// after this function, it clears this death itself)
	if(isdefined(self.back2uo_rage) && self.back2uo_rage) return;
	if(isdefined(self.pers["back2uo_rage_end"]) && self.pers["back2uo_rage_end"] == getTime()) return;

	deaths = back2uo_rage_recentdeaths(self.pers["back2uo_rage_deaths"], getTime(), level.back2uo_rage_window * 1000);
	deaths[deaths.size] = getTime();
	self.pers["back2uo_rage_deaths"] = deaths;
}

/*
=============
back2uo_rage_extend

A kill of the raging player: the rage lasts back2uo_rage_killtime seconds longer.
Called on: self = killer (from back2uo_rage_killed)
=============
*/
back2uo_rage_extend()
{
	// back2uo_rage_time 0: the rage lasts until the death anyway
	if(level.back2uo_rage_time <= 0 || level.back2uo_rage_killtime <= 0) return;
	if(!isdefined(self.back2uo_rage_until)) return;

	self.back2uo_rage_until = back2uo_rage_extendedend(self.back2uo_rage_until, self.back2uo_rage_start, level.back2uo_rage_killtime * 1000, level.back2uo_rage_maxtime * 1000);
}

/*
=============
back2uo_rage_extendedend

New end time of a rage after a kill: until + add, at most start + max. Never earlier than until
(a max below the normal duration only stops the extension).
Params: until - current end, start - start of the rage, add - extension, max - longest duration
(0 = no limit), all in ms
=============
*/
back2uo_rage_extendedend(until, start, add, max)
{
	result = until + add;

	if(max > 0 && result > start + max) result = start + max;
	if(result < until) result = until;

	return result;
}

/*
=============
back2uo_rage_enemies

True if a and b fight each other: different teams, or deathmatch, or a team is unknown.
Params: a, b - players (or structs with pers["team"])
=============
*/
back2uo_rage_enemies(a, b)
{
	if(getcvar("g_gametype") == "dm") return true;
	if(!isdefined(a.pers) || !isdefined(b.pers) || !isdefined(a.pers["team"]) || !isdefined(b.pers["team"])) return true;

	return a.pers["team"] != b.pers["team"];
}

/*
=============
back2uo_rage_recentdeaths

Returns the death times of list that lie within the last window ms before now. Times after
now (a new map or round restarted the clock) are dropped too.
Params: list - array of times or undefined, now - getTime(), window - ms
=============
*/
back2uo_rage_recentdeaths(list, now, window)
{
	result = [];

	if(!isdefined(list)) return result;

	for(i = 0; i < list.size; i++)
	{
		if(list[i] <= now && now - list[i] <= window) result[result.size] = list[i];
	}

	return result;
}

/*
=============
back2uo_rage_qualifies

True if a player with these death times and this last rage start gets a rage now.
Params: deaths - death times (ms), last - start of the last rage (ms) or undefined, now - getTime()
=============
*/
back2uo_rage_qualifies(deaths, last, now)
{
	recent = back2uo_rage_recentdeaths(deaths, now, level.back2uo_rage_window * 1000);

	if(recent.size < level.back2uo_rage_deaths) return false;

	if(isdefined(last) && last <= now && now - last < level.back2uo_rage_cooldown * 1000) return false;

	return true;
}

/*
=============
back2uo_rage_spawn

Starts the rage for this life if the player qualifies (see back2uo_rage_qualifies).
Called on: self = player (from _back2uo_player::back2uo_player_spawn)
=============
*/
back2uo_rage_spawn()
{
	self.back2uo_rage = false;
	self.back2uo_rage_sprint = 1;
	self.back2uo_rage_recovery = 1;

	if(!game["back2uo_rage_enable"]) return;

	if(!level.back2uo_rage_bots && self back2uo\_back2uo_libcod::back2uo_libcod_isbot()) return;

	if(!back2uo_rage_qualifies(self.pers["back2uo_rage_deaths"], self.pers["back2uo_rage_last"], getTime())) return;

	self thread back2uo_rage_run();
}

/*
=============
back2uo_rage_run

One rage: waits for the end of the spawn protection, switches all effects on, and switches them
off after back2uo_rage_time seconds (plus the extensions by kills) or when the life ends.
Called on: self = player
=============
*/
back2uo_rage_run()
{
	self endon("disconnect");
	self endon("back2uo_life_end");

	// Do not waste the rage on the spawn protection (max. 10 s)
	for(i = 0; i < 100 && isdefined(self.back2uo_antiplay_sp_run) && self.back2uo_antiplay_sp_run; i++) wait 0.1;

	if(!isAlive(self)) return;

	self.pers["back2uo_rage_last"] = getTime();
	self.back2uo_rage_start = getTime();
	self.back2uo_rage_until = getTime() + level.back2uo_rage_time * 1000;
	self.pers["back2uo_rage_deaths"] = [];
	self.back2uo_rage = true;
	self.back2uo_rage_sprint = level.back2uo_rage_sprint;
	self.back2uo_rage_recovery = level.back2uo_rage_recovery;

	back2uo\_back2uo_cvars::back2uo_logevent("rage", "start", back2uo\_back2uo_cvars::back2uo_logplayer(self));

	// The cleanup must also run when the life ends, so it runs in its own thread
	self thread back2uo_rage_watchend();

	if(level.back2uo_rage_screen) self thread back2uo_rage_screen();

	if(level.back2uo_rage_scream) self thread back2uo_rage_scream();

	// back2uo_rage_time 0: no timeout, back2uo_rage_watchend ends the rage with the life
	if(level.back2uo_rage_time <= 0) return;

	// Kills move self.back2uo_rage_until (back2uo_rage_extend)
	while(getTime() < self.back2uo_rage_until) wait 0.05;

	self notify("back2uo_rage_stop");
}

/*
=============
back2uo_rage_watchend

Waits for the end of the rage (timeout, death, spawn, spectator), switches all effects off and
resets the death count, so deaths during the rage do not count for the next one.
Called on: self = player
=============
*/
back2uo_rage_watchend()
{
	self endon("disconnect");

	self thread back2uo_rage_forward("back2uo_life_end");

	self waittill("back2uo_rage_stop");

	self.back2uo_rage = false;
	self.back2uo_rage_sprint = 1;
	self.back2uo_rage_recovery = 1;

	self.pers["back2uo_rage_deaths"] = [];
	self.pers["back2uo_rage_end"] = getTime();

	if(isdefined(self.back2uo_rage_tint)) self.back2uo_rage_tint destroy();

	back2uo\_back2uo_cvars::back2uo_logevent("rage", "end", back2uo\_back2uo_cvars::back2uo_logplayer(self));
}

/*
=============
back2uo_rage_forward

Turns the notify msg into "back2uo_rage_stop".
Called on: self = player
=============
*/
back2uo_rage_forward(msg)
{
	self endon("disconnect");
	self endon("back2uo_rage_stop");

	self waittill(msg);

	self notify("back2uo_rage_stop");
}

/*
=============
back2uo_rage_screen

Red pulsing screen edge for the whole rage, a heartbeat every back2uo_rage_pulse seconds.
Only a HUD element: nothing changes for movement or aiming.
Called on: self = player
=============
*/
back2uo_rage_screen()
{
	self endon("disconnect");
	self endon("back2uo_rage_stop");

	if(!isdefined(self.back2uo_rage_tint))
	{
		self.back2uo_rage_tint = newClientHudElem(self);
		self.back2uo_rage_tint.x = 0;
		self.back2uo_rage_tint.y = 0;
		self.back2uo_rage_tint.horzAlign = "fullscreen";
		self.back2uo_rage_tint.vertAlign = "fullscreen";
		self.back2uo_rage_tint.alignX = "left";
		self.back2uo_rage_tint.alignY = "top";
		self.back2uo_rage_tint.sort = -2;
		self.back2uo_rage_tint.archived = false;
		self.back2uo_rage_tint.alpha = 0;
		self.back2uo_rage_tint setShader("gfx/custom/back2uo_rage_vignette.tga", 640, 480);
	}

	self.back2uo_rage_tint fadeOverTime(1);
	self.back2uo_rage_tint.alpha = 0.55;

	wait 1;

	for(;;)
	{
		// Heartbeat: fast up, slower down
		self.back2uo_rage_tint fadeOverTime(0.15);
		self.back2uo_rage_tint.alpha = 1;

		wait 0.15;

		self.back2uo_rage_tint fadeOverTime(0.6);
		self.back2uo_rage_tint.alpha = 0.55;

		wait level.back2uo_rage_pulse - 0.15;
	}
}

/*
=============
back2uo_rage_scream

Rage scream, only while the player sprints (self.pers["sprinting"], _back2uo_sprint.gsc): at
the start of every sprint, then every back2uo_rage_screaminterval seconds while the sprint lasts
(0 = once per sprint). The screams take turns (aliases back2uo_rage_scream_1 to _4, random start), so the same one never
comes twice in a row. playSound on the player: everyone nearby hears it, a warning for the
enemies too.
Called on: self = player
=============
*/
back2uo_rage_scream()
{
	self endon("disconnect");
	self endon("back2uo_rage_stop");

	scream = randomint(4);
	sprinting = false;
	next = 0;

	for(;;)
	{
		if(isdefined(self.pers["sprinting"]) && self.pers["sprinting"])
		{
			// A new sprint screams at once, a long one again after the interval
			if(!sprinting || (level.back2uo_rage_screaminterval > 0 && getTime() >= next))
			{
				self playSound("back2uo_rage_scream_" + (scream + 1));
				scream = (scream + 1) % 4;
				next = getTime() + level.back2uo_rage_screaminterval * 1000;
			}

			sprinting = true;
		}
		else sprinting = false;

		wait 0.1;
	}
}

/*
=============
back2uo_rage_damage

Returns the damage the player takes during a rage (back2uo_rage_damage percent, at least 1).
Called on: self = damaged player (from the gametype Callback_PlayerDamage)
Params: iDamage - damage before the rage
=============
*/
back2uo_rage_damage(iDamage)
{
	if(!game["back2uo_rage_enable"] || !isdefined(self.back2uo_rage) || !self.back2uo_rage) return iDamage;

	iDamage = int(iDamage * level.back2uo_rage_damage / 100);

	if(iDamage < 1) iDamage = 1;

	return iDamage;
}

/*
=============
back2uo_rage_melee

Melee hit of a raging attacker on an enemy: back2uo_rage_melee percent damage, and the victim
is thrown back with back2uo_rage_meleepush units/s (needs zk_libcod setVelocity). A corpse
cannot be thrown (linkTo is refused, its own physics keeps only about 80 units/s to the side),
so a lethal hit leaves the victim 1 health and back2uo_rage_meleekill() finishes him after the
flight.
Called on: self = victim (from the gametype Callback_PlayerDamage)
Params: the gametype callback parameters; returns the damage for this hit
=============
*/
back2uo_rage_melee(eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, sWeapon, vDir, sHitLoc)
{
	if(!game["back2uo_rage_enable"]) return iDamage;
	if(!isdefined(sMeansOfDeath) || sMeansOfDeath != "MOD_MELEE") return iDamage;
	if(!isdefined(eAttacker) || !isPlayer(eAttacker) || eAttacker == self) return iDamage;
	if(!isdefined(eAttacker.back2uo_rage) || !eAttacker.back2uo_rage) return iDamage;
	if(!back2uo_rage_enemies(eAttacker, self)) return iDamage;

	iDamage = int(iDamage * level.back2uo_rage_melee / 100);

	if(level.back2uo_rage_meleepush <= 0) return iDamage;

	// Away from the attacker, flat; standing on the same spot: the attacker's view direction
	dir = self.origin - eAttacker.origin;
	dir = (dir[0], dir[1], 0);

	if(length(dir) < 1)
	{
		angles = eAttacker getPlayerAngles();
		dir = anglesToForward((0, angles[1], 0));
	}

	dir = vectorNormalize(dir);
	push = level.back2uo_rage_meleepush;

	// The lift (half the push) takes the victim off the ground, otherwise friction stops him at once
	if(!self back2uo\_back2uo_libcod::back2uo_libcod_setvelocity((dir[0] * push, dir[1] * push, push * 0.5))) return iDamage;

	if(iDamage >= self.health && self.health > 1)
	{
		self thread back2uo_rage_meleekill(eInflictor, eAttacker, iDFlags, sWeapon, vDir, sHitLoc);
		iDamage = self.health - 1;
	}

	return iDamage;
}

/*
=============
back2uo_rage_meleekill

Kills the thrown victim of a lethal rage melee hit when he lands (at least 0.15 s, at most
0.7 s after the hit). The kill counts for the attacker as a melee kill. If the attacker left
the server in between, the victim survives with 1 health.
Called on: self = victim
=============
*/
back2uo_rage_meleekill(eInflictor, eAttacker, iDFlags, sWeapon, vDir, sHitLoc)
{
	self endon("disconnect");
	self endon("back2uo_life_end");

	for(i = 0; i < 14; i++)
	{
		wait 0.05;

		if(i >= 2 && self isOnGround()) break;
	}

	if(!isAlive(self) || self.sessionstate != "playing") return;
	if(!isdefined(eAttacker) || !isPlayer(eAttacker)) return;
	if(!isdefined(eInflictor)) eInflictor = eAttacker;

	self finishPlayerDamage(eInflictor, eAttacker, self.health, iDFlags | level.iDFLAGS_NO_KNOCKBACK, "MOD_MELEE", sWeapon, self.origin, vDir, sHitLoc, 0);
}

/*
=============
back2uo_rage_sprintfactor

Factor on the time per stamina step while sprinting: level.back2uo_rage_sprint during a rage, 1 otherwise.
Called on: self = player (from hud\_back2uo_playerposition.gsc)
=============
*/
back2uo_rage_sprintfactor()
{
	if(isdefined(self.back2uo_rage_sprint)) return self.back2uo_rage_sprint;

	return 1;
}

/*
=============
back2uo_rage_recoveryfactor

Stamina steps regained per regeneration step: level.back2uo_rage_recovery during a rage, 1 otherwise.
Called on: self = player (from hud\_back2uo_playerposition.gsc)
=============
*/
back2uo_rage_recoveryfactor()
{
	if(isdefined(self.back2uo_rage_recovery)) return self.back2uo_rage_recovery;

	return 1;
}
