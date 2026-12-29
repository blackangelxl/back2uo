/*
	Back2Uo v2.1 - Damage debug view of the development mode.

	With back2uo_development 1 every player gets a panel on the right with the last 5 hits, newest on
	top. It shows the hits the player deals or takes, and while he follows a player as spectator the
	hits of that player.
	Every hit has two lines: attacker, victim, hit location, side and height of the impact; damage
	taken and before all modifiers, health, distance, weapon and means of death.
	The lines are client cvars back2uo_ui_dmg0 .. 9, drawn by ui_mp/hud/damagedebug.menu.
	The hits are kept in self.pers, so they hold over rounds.
*/

/*
=============
back2uo_damagedebug_watchers

Params: attacker, victim - players of a hit
Returns: the players who see this hit
=============
*/
back2uo_damagedebug_watchers(attacker, victim)
{
	watchers = [];
	players = getentarray("player", "classname");

	for(i = 0; i < players.size; i++)
	{
		player = players[i];

		followed = player back2uo\bots\_back2uo_botdebug::back2uo_botdebug_followed();

		own = (player == attacker || player == victim);
		if(isdefined(followed) && (followed == attacker || followed == victim)) own = true;

		if(own) watchers[watchers.size] = player;
	}

	return watchers;
}

/*
=============
back2uo_damagedebug_hit

Adds a hit to the panels of the players who see it (only with back2uo_development 1). The health is read again one frame later, so the
damage shown is the one the victim has really taken (weapon strength, helmet save, friendly fire, ...).
Called on: self = damaged player, threaded before finishPlayerDamage
Params: attacker - attacking entity; iDamage - damage before all modifiers; sMeansOfDeath, sWeapon,
		vPoint, vDir, sHitLoc - as in Callback_PlayerDamage
=============
*/
back2uo_damagedebug_hit(attacker, iDamage, sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc)
{
	if(!game["back2uo_development_enable"] || !isdefined(attacker) || !isPlayer(attacker)) return;

	watchers = back2uo_damagedebug_watchers(attacker, self);
	if(!watchers.size) return;

	self endon("disconnect");

	// Everything but the health as it is at the moment of the hit
	attackername = attacker.name;
	health = self.health;
	units = distance(attacker.origin, self.origin);
	side = back2uo_damagedebug_side(self.angles, vDir);
	height = undefined;
	if(isdefined(vPoint)) height = int(vPoint[2] - self.origin[2]);

	wait 0.05;

	lines = back2uo_damagedebug_lines(attackername, self.name, sHitLoc, side, height, iDamage, health, self.health, units, sWeapon, sMeansOfDeath);

	for(i = 0; i < watchers.size; i++)
	{
		if(isdefined(watchers[i])) watchers[i] back2uo_damagedebug_add(lines);
	}
}

/*
=============
back2uo_damagedebug_add

Puts the two lines of a hit on top of the panel, which keeps 10 lines.
Called on: self = player
Params: lines - result of back2uo_damagedebug_lines
=============
*/
back2uo_damagedebug_add(lines)
{
	history = [];
	history[0] = lines[0];
	history[1] = lines[1];

	old = self.pers["back2uo_damagedebug_lines"];
	if(isdefined(old))
	{
		for(i = 0; i < old.size && history.size < 10; i++) history[history.size] = old[i];
	}

	self.pers["back2uo_damagedebug_lines"] = history;

	self back2uo_damagedebug_send();
}

/*
=============
back2uo_damagedebug_send

Sends the panel to the client cvars back2uo_ui_dmg0 .. 9; a cvar is only sent when its text changed.
Also called on spawn: the client keeps its cvars, so old lines are cleared this way.
Called on: self = player
=============
*/
back2uo_damagedebug_send()
{
	lines = self.pers["back2uo_damagedebug_lines"];

	for(i = 0; i < 10; i++)
	{
		text = "";
		if(isdefined(lines) && i < lines.size) text = lines[i];

		self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_dmg" + i, text);
	}
}

/*
=============
back2uo_damagedebug_lines

Params: attacker, name - names of attacker and victim; hitloc - hit location; side - see back2uo_damagedebug_side; height - impact
		above the feet of the victim in units (may be undefined); basedamage - before all modifiers;
		before, after - health; units - distance to the attacker; weapon, mod - as in the callback
Returns: the two panel lines of a hit
=============
*/
back2uo_damagedebug_lines(attacker, name, hitloc, side, height, basedamage, before, after, units, weapon, mod)
{
	if(!isdefined(hitloc)) hitloc = "none";
	if(!isdefined(weapon)) weapon = "none";
	if(!isdefined(mod)) mod = "none";

	if(after < 0) after = 0;

	lines = [];
	lines[0] = "^3" + attacker + " ^7> " + name + "^7: ^3" + hitloc + "^7 from " + side;

	// 1 unit = 1 inch
	if(isdefined(height)) lines[0] += ", height " + int(height * 2.54) + " cm";

	lines[1] = "^7Damage ^1" + (before - after) + "^7 (base " + basedamage + "), health " + before + " > " + after;
	if(after == 0) lines[1] += " ^1KILL^7";
	lines[1] += ", " + (int(units * 0.254) / 10.0) + " m, " + weapon + " " + mod;

	return lines;
}

/*
=============
back2uo_damagedebug_side

Params: angles - view of the victim; vDir - flight direction of the damage (may be undefined)
Returns: "front", "back", "left" or "right" of the victim, "?" without a direction
=============
*/
back2uo_damagedebug_side(angles, vDir)
{
	if(!isdefined(vDir)) return "?";

	// Horizontal only
	forward = anglestoforward((0, angles[1], 0));
	direction = vectornormalize((vDir[0], vDir[1], 0));
	ahead = vectordot(forward, direction);

	if(ahead <= -0.7) return "front";
	if(ahead >= 0.7) return "back";

	// Flying to the right of the victim: it came from the left
	if(vectordot(anglestoright((0, angles[1], 0)), direction) > 0) return "left";

	return "right";
}
