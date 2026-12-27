/*
	Back2Uo v2.1 - Bot debug view for admins.

	An admin who switched the view on (console command b2u_botdebug:1:<password>, see
	_back2uo_admin.gsc) and follows a test bot as spectator gets a panel at the top left with
	everything the bot AI knows: team, skill, health, position, stance, weapons and ammo, enemy,
	fire / reload / melee state, path and stuck detection. It is updated 4 times a second and goes
	away when the admin follows somebody else or switches the view off.
	The lines are client cvars back2uo_ui_dbg0 .. 9, drawn by ui_mp/hud/botdebug.menu.
	Only the admin who switched it on gets the cvars.
*/

/*
=============
back2uo_botdebug_set

Switches the bot debug view of an admin on or off. The state is kept in self.pers, so it holds
over rounds (back2uo_botdebug_restart starts the loop again).
Called on: self = admin player
Params: on - true / false
=============
*/
back2uo_botdebug_set(on)
{
	self.pers["back2uo_botdebug"] = on;

	self notify("back2uo_botdebug_stop");

	if(on) self thread back2uo_botdebug_loop();
	else self back2uo_botdebug_send(undefined);
}

/*
=============
back2uo_botdebug_restart

Starts the loop again after a round change (the level threads end at the round end) if the
admin has the view switched on.
Called on: self = player (from back2uo_player_spectator)
=============
*/
back2uo_botdebug_restart()
{
	if(!isdefined(self.pers["back2uo_botdebug"]) || !self.pers["back2uo_botdebug"]) return;

	self notify("back2uo_botdebug_stop");
	self thread back2uo_botdebug_loop();
}

/*
=============
back2uo_botdebug_loop

Every 0.25 s: finds the bot the admin follows and sends its info lines to the admin's HUD.
Called on: self = admin player
=============
*/
back2uo_botdebug_loop()
{
	level endon("back2uo_killthreads");
	self endon("disconnect");
	self endon("back2uo_botdebug_stop");

	for(;;)
	{
		bot = self back2uo_botdebug_target();

		// Tell the admin in the chat area what the view sees, whenever that changes.
		state = self back2uo_botdebug_state(bot);
		if(!isdefined(self.back2uo_botdebug_laststate) || self.back2uo_botdebug_laststate != state)
		{
			self.back2uo_botdebug_laststate = state;
			self iprintln("Back2Uo bot debug: " + state);
			back2uo\_back2uo_cvars::back2uo_logevent("botdebug", "state", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " state=" + state + " session=" + self.sessionstate + " spectatorclient=" + self.spectatorclient);
		}

		if(isdefined(bot)) self back2uo_botdebug_send(back2uo_botdebug_lines(bot));
		else self back2uo_botdebug_send(back2uo_botdebug_hint(state));

		wait 0.25;
	}
}

/*
=============
back2uo_botdebug_state

Describes why the view shows a bot or not (for the chat message and the panel).
Called on: self = admin player
Params: bot - result of back2uo_botdebug_target
=============
*/
back2uo_botdebug_state(bot)
{
	if(isdefined(bot)) return "following " + bot.name;

	if(self.sessionstate != "spectator") return "not a spectator (" + self.sessionstate + ")";

	followed = self back2uo_botdebug_followed();

	if(!isdefined(followed)) return "free view, press the fire key to follow a player";

	if(!isdefined(followed.b2ubot)) return "following " + followed.name + ", who is no test bot";

	return "following " + followed.name + ", the bot is not alive";
}

/*
=============
back2uo_botdebug_hint

One panel line with the reason instead of bot info, so the panel shows that the view is on.
Params: state - result of back2uo_botdebug_state
=============
*/
back2uo_botdebug_hint(state)
{
	lines = [];
	lines[0] = "Bot debug: " + state;

	return lines;
}

/*
=============
back2uo_botdebug_target

Returns the living test bot the player follows as spectator, otherwise undefined.
Called on: self = admin player
=============
*/
back2uo_botdebug_target()
{
	followed = self back2uo_botdebug_followed();

	if(isdefined(followed) && isdefined(followed.b2ubot) && isAlive(followed) && followed.sessionstate == "playing") return followed;
}

/*
=============
back2uo_botdebug_followed

Returns the player a spectator follows, otherwise undefined. With zk_libcod from getSpectatorClient,
else (or if that gives nobody) from the spectatorclient number of the script.
Called on: self = admin player
=============
*/
back2uo_botdebug_followed()
{
	if(self.sessionstate != "spectator") return;

	followed = self back2uo\_back2uo_libcod::back2uo_libcod_getspectatorclient();
	if(isdefined(followed)) return followed;

	if(!isdefined(self.spectatorclient) || self.spectatorclient < 0) return;

	players = getentarray("player", "classname");
	for(i = 0; i < players.size; i++)
	{
		if(players[i] getEntityNumber() == self.spectatorclient) return players[i];
	}
}

/*
=============
back2uo_botdebug_send

Sends the lines to the client cvars back2uo_ui_dbg0 .. 9; a cvar is only sent when its text
changed. Without lines (undefined) the panel is cleared.
Called on: self = admin player
Params: lines - array of strings, or undefined
=============
*/
back2uo_botdebug_send(lines)
{
	for(i = 0; i < 10; i++)
	{
		text = "";
		if(isdefined(lines) && i < lines.size) text = lines[i];

		self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_dbg" + i, text);
	}
}

/*
=============
back2uo_botdebug_lines

Builds the 10 info lines of a bot.
Params: bot - living test bot (has self.b2ubot)
Returns: array of 10 strings
=============
*/
back2uo_botdebug_lines(bot)
{
	b = bot.b2ubot;
	now = getTime();
	lines = [];

	team = "none";
	if(isdefined(bot.pers["team"])) team = bot.pers["team"];

	skill = "?";
	if(isdefined(level.back2uo_testbots_skill)) skill = level.back2uo_testbots_skill;

	lines[0] = "BOT " + bot.name + " #" + bot getEntityNumber() + "  team " + team + "  skill " + skill + " (react " + b.skill.reaction + " ms, aim " + b.skill.aimerror + ", turn " + b.skill.turnspeed + ")  attacks " + back2uo_botdebug_yn(back2uo\bots\_back2uo_botai::bot_attacks());

	speed = "?";
	velocity = bot back2uo\_back2uo_libcod::back2uo_libcod_getvelocity();
	if(isdefined(velocity)) speed = int(length(velocity));

	lines[1] = "HP " + bot.health + "  pos " + int(bot.origin[0]) + " " + int(bot.origin[1]) + " " + int(bot.origin[2]) + "  yaw " + int(bot getPlayerAngles()[1]) + "  stance " + b.stance + "  speed " + speed + "  walking " + back2uo_botdebug_yn(b.walking);

	weapon = bot getCurrentWeapon();
	lines[2] = "Weapon " + weapon + " (" + back2uo\bots\_back2uo_botai::bot_weaponkind(weapon) + ")  primary " + back2uo_botdebug_slot(bot, "primary") + "  primaryb " + back2uo_botdebug_slot(bot, "primaryb");

	lines[3] = "Frag grenades " + bot maps\mp\gametypes\_weapons::getFragGrenadeCount() + "  smoke grenades " + bot maps\mp\gametypes\_weapons::getSmokeGrenadeCount() + "  satchel " + back2uo_botdebug_satchel(bot);

	enemy = "none";
	if(isdefined(b.enemy) && isdefined(b.enemy.name)) enemy = b.enemy.name + " dist " + int(distance(bot.origin, b.enemy.origin)) + " for " + ((now - b.enemysince) / 1000) + " s";

	lines[4] = "Enemy " + enemy;

	seen = "none";
	if(isdefined(b.lastseenpos)) seen = int(b.lastseenpos[0]) + " " + int(b.lastseenpos[1]) + " " + int(b.lastseenpos[2]) + " (" + int((now - b.lastseentime) / 1000) + " s ago)";

	lines[5] = "Last seen enemy pos " + seen;

	lines[6] = "Fire " + back2uo_botdebug_yn(b.firing) + "  reload " + back2uo_botdebug_yn(b.reloading) + "  melee " + back2uo_botdebug_yn(b.meleeing) + "  aim " + back2uo_botdebug_yn(b.aiming) + "  strafe " + b.strafe;

	path = "none";
	if(isdefined(b.path)) path = "node " + b.path[b.pathindex] + " (" + (b.pathindex + 1) + " of " + b.path.size + ")  goal " + b.path[b.path.size - 1];
	else if(b.planning) path = "planning";

	wait_s = 0;
	if(b.waituntil > now) wait_s = int((b.waituntil - now) / 100) / 10;

	lines[7] = "Path " + path + "  pause " + wait_s + " s  waypoints " + back2uo_botdebug_wpcount();

	unstuck = "no";
	if(b.unstuckuntil > now) unstuck = "yes";

	lines[8] = "Stuck counter " + b.stuck + "  unstuck " + unstuck + "  jumped " + back2uo_botdebug_yn(b.jumped) + "  avoid nodes " + b.avoid.size;

	sprint = false;
	if(isdefined(bot.pers["sprinting"])) sprint = bot.pers["sprinting"];

	lines[9] = "Score " + bot.score + "  deaths " + bot.deaths + "  sprint " + back2uo_botdebug_yn(sprint);

	return lines;
}

/*
=============
back2uo_botdebug_slot

Returns "weapon clip/stock" of a weapon slot, "-" for an empty slot.
Params: bot - player, slot - "primary" or "primaryb" (the only slots of CoD2)
=============
*/
back2uo_botdebug_slot(bot, slot)
{
	weapon = bot getWeaponSlotWeapon(slot);

	if(!isdefined(weapon) || weapon == "none") return "-";

	return weapon + " " + bot getWeaponSlotClipAmmo(slot) + "/" + bot getWeaponSlotAmmo(slot);
}

back2uo_botdebug_satchel(bot)
{
	if(!isdefined(bot.back2uo_satchels)) return 0;

	return bot.back2uo_satchels;
}

back2uo_botdebug_wpcount()
{
	if(!isdefined(level.back2uo_wp_count)) return 0;

	return level.back2uo_wp_count;
}

back2uo_botdebug_yn(value)
{
	if(isdefined(value) && value) return "yes";

	return "no";
}
