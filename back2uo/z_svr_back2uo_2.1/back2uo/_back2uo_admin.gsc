/*
	Back2Uo v2.1 - admin commands from the player console.

	rcon cannot tell which player sent a command, so the admin commands are typed in the
	admin's own client console and checked against a password (cvar back2uo_admin_password,
	empty = commands disabled). After 3 wrong passwords the player is locked out:
		/openscriptmenu -1 b2u_artillery:<password>
			grants one artillery strike to the player who typed it
		/openscriptmenu -1 b2u_airplanes:<count>:<password>
			starts one airplane fly-over with 1-6 planes (0 = count from back2uo_airplanes_max_count)
		/openscriptmenu -1 b2u_mortar:<password>
			starts one mortar barrage
		/openscriptmenu -1 b2u_ambtracer:<password>
			starts one wave of ambient anti-air tracers
		/openscriptmenu -1 b2u_thunderfx:<password>
			plays one lightning flash with thunder
		/openscriptmenu -1 b2u_rainfx:<password>, b2u_snowfx:<password>
			turns rain / snow on or off for the current round (replaces the other weather)
		/openscriptmenu -1 b2u_botattack:<0|1>:<password>
			test bots attack (1) or only walk the map (0); sets cvar back2uo_testbots_attack
		/openscriptmenu -1 b2u_botskill:<1-3>:<password>
			test bot skill 1 easy, 2 normal, 3 hard, also for living bots; sets cvar back2uo_testbots_skill
		/openscriptmenu -1 b2u_botjoin:<count>:<password>
			adds <count> test bots (1-64, as many as there are free slots), each to the team with fewer players
		/openscriptmenu -1 b2u_botdebug:<0|1>:<password>
			bot debug panel for the admin (1) or off (0): while following a test bot as spectator it shows
			the bot's state, weapons, enemy, path and stuck detection (_back2uo_botdebug.gsc)
		/openscriptmenu -1 b2u_demo:<0|1>:<password>
			while recording a demo (1): no feedback messages of these commands for this admin, so they
			are not in the recording; 0 shows them again. Wrong password messages always show.
	Handled by back2uo_admin_menuresponse() from maps\mp\gametypes\_menus::onMenuResponse.
	Results are written to the server log as "B2U;admin;..." (back2uo_logprint 1).
*/

/*
=============
back2uo_admin_menuresponse

Handles the admin console commands sent with /openscriptmenu. Wrong passwords are counted
per player (self.pers, so it holds over respawns); from 3 on every command is refused.
Called on: self = player (from maps\mp\gametypes\_menus::onMenuResponse)
Params: response - menu response, e.g. "b2u_artillery:secret"
Returns: true if the response was an admin command (the menu code then ignores it)
=============
*/
back2uo_admin_menuresponse(response)
{
	command = back2uo_admin_command(response);
	if(!isdefined(command)) return false;

	if(!isdefined(self.pers["back2uo_admin_fails"])) self.pers["back2uo_admin_fails"] = 0;

	if(self.pers["back2uo_admin_fails"] >= 3)
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "command", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " cmd=" + command["name"] + " result=locked");
		self iprintln("Back2Uo: admin commands locked (too many wrong passwords)");
		return true;
	}

	if(!back2uo_admin_password_ok(command["password"]))
	{
		self.pers["back2uo_admin_fails"]++;
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "command", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " cmd=" + command["name"] + " result=badpassword fails=" + self.pers["back2uo_admin_fails"]);
		self iprintln("Back2Uo: wrong admin password");
		return true;
	}

	self.pers["back2uo_admin_fails"] = 0;

	switch(command["name"])
	{
	case "b2u_artillery": self back2uo_admin_artillery(); break;
	case "b2u_airplanes": self back2uo_admin_airplanes(command["value"]); break;
	case "b2u_mortar": self back2uo_admin_mortar(); break;
	case "b2u_ambtracer": self back2uo_admin_ambtracer(); break;
	case "b2u_thunderfx": self back2uo_admin_thunder(); break;
	case "b2u_rainfx": self back2uo_admin_weather("rain"); break;
	case "b2u_snowfx": self back2uo_admin_weather("snow"); break;
	case "b2u_botattack": self back2uo_admin_botattack(command["value"]); break;
	case "b2u_botskill": self back2uo_admin_botskill(command["value"]); break;
	case "b2u_botjoin": self back2uo_admin_botjoin(command["value"]); break;
	case "b2u_botdebug": self back2uo_admin_botdebug(command["value"]); break;
	case "b2u_demo": self back2uo_admin_demo(command["value"]); break;
	}

	return true;
}

/*
=============
back2uo_admin_command

Splits an admin command at ":": "<name>:<password>" or "<name>:<value>:<password>"
(b2u_airplanes, b2u_botattack, b2u_botskill, b2u_botjoin, b2u_botdebug, b2u_demo).
The password is the rest of the line, so it may contain ":" itself.
Params: response - menu response
Returns: array ["name"], ["value"] ("" for commands without a value), ["password"];
		undefined if it is no admin command
=============
*/
back2uo_admin_command(response)
{
	if(!isdefined(response)) return;

	name = "";
	for(i = 0; i < response.size; i++)
	{
		if(response[i] == ":") break;
		name += response[i];
	}

	switch(name)
	{
	case "b2u_artillery":
	case "b2u_airplanes":
	case "b2u_mortar":
	case "b2u_ambtracer":
	case "b2u_thunderfx":
	case "b2u_rainfx":
	case "b2u_snowfx":
	case "b2u_botattack":
	case "b2u_botskill":
	case "b2u_botjoin":
	case "b2u_botdebug":
	case "b2u_demo":
		break;

	default:
		return;
	}

	// Skip the ":" after the name.
	i++;

	value = "";
	if(name == "b2u_airplanes" || name == "b2u_botattack" || name == "b2u_botskill" || name == "b2u_botjoin" || name == "b2u_botdebug" || name == "b2u_demo")
	{
		for(; i < response.size; i++)
		{
			if(response[i] == ":") break;
			value += response[i];
		}

		i++;
	}

	password = "";
	for(; i < response.size; i++)
		password += response[i];

	command["name"] = name;
	command["value"] = value;
	command["password"] = password;

	return command;
}

/*
=============
back2uo_admin_password_ok

Params: password - password sent by the player
Returns: true if it matches back2uo_admin_password; always false while that cvar is empty
=============
*/
back2uo_admin_password_ok(password)
{
	admin_password = getcvar("back2uo_admin_password");

	if(admin_password == "") return false;

	return (password == admin_password);
}

/*
=============
back2uo_admin_artillery

Grants one artillery strike to the admin (binoculars + Use key, like the ranking reward).
Only while alive in a team.
Called on: self = player
=============
*/
back2uo_admin_artillery()
{
	if(!game["back2uo_artilleryfx_enable"])
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "artillery", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=disabled");
		self back2uo_admin_print("Back2Uo: artillery is disabled");
		return;
	}

	if(self.sessionstate != "playing" || !isdefined(self.pers["team"]) || (self.pers["team"] != "allies" && self.pers["team"] != "axis"))
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "artillery", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=notplaying");
		self back2uo_admin_print("Back2Uo: artillery only while alive in a team");
		return;
	}

	back2uo\_back2uo_cvars::back2uo_logevent("admin", "artillery", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=granted");
	self back2uo_admin_print("Back2Uo: artillery strike granted (binoculars + Use)");

	self thread back2uo\warfx\_back2uo_artillery::back2uo_artilleryfx_control();
}

/*
=============
back2uo_admin_airplanes

Starts one airplane fly-over. Uses the same checks as the random fly-overs (airplanes
enabled, map large enough, no other fly-over running), see back2uo_airplanefx_play.
Called on: self = player (gets the messages)
Params: value - plane count as string
=============
*/
back2uo_admin_airplanes(value)
{
	count = back2uo_admin_airplanes_count(value);

	if(!isdefined(count))
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "airplanes", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " value=" + value + " result=invalid");
		self back2uo_admin_print("Back2Uo: airplane count must be 0-6");
		return;
	}

	if(!game["back2uo_airplanesfx_enable"])
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "airplanes", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=disabled");
		self back2uo_admin_print("Back2Uo: airplanes are disabled");
		return;
	}

	if(level.back2uo_airplanedimo_allow == 0)
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "airplanes", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=mapsize");
		self back2uo_admin_print("Back2Uo: map is too small for airplanes");
		return;
	}

	if(isdefined(level.back2uo_airplanefx_running) && level.back2uo_airplanefx_running)
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "airplanes", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=running");
		self back2uo_admin_print("Back2Uo: an airplane fly-over is already running");
		return;
	}

	back2uo\_back2uo_cvars::back2uo_logevent("admin", "airplanes", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " count=" + count);

	if(count == 0) self back2uo_admin_print("Back2Uo: airplane fly-over started");
	else self back2uo_admin_print("Back2Uo: airplane fly-over started (" + count + " planes)");

	if(count == 0) level thread back2uo\warfx\_back2uo_airplane::back2uo_airplanefx_play();
	else level thread back2uo\warfx\_back2uo_airplane::back2uo_airplanefx_play(count);
}

/*
=============
back2uo_admin_mortar

Starts one mortar barrage (same as the random barrages, shell count from back2uo_mortar_max_count).
Called on: self = player (gets the messages)
=============
*/
back2uo_admin_mortar()
{
	if(!game["back2uo_mortarfx_enable"])
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "mortar", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=disabled");
		self back2uo_admin_print("Back2Uo: mortar is disabled");
		return;
	}

	back2uo\_back2uo_cvars::back2uo_logevent("admin", "mortar", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=started");
	self back2uo_admin_print("Back2Uo: mortar barrage started");

	level thread back2uo\warfx\_back2uo_mortar::back2uo_mortarfx_play();
}

/*
=============
back2uo_admin_ambtracer

Starts one wave of ambient anti-air tracers (count from back2uo_ambtracer_max_count).
Called on: self = player (gets the messages)
=============
*/
back2uo_admin_ambtracer()
{
	if(!game["back2uo_ambtracerfx_enable"])
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "ambtracer", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=disabled");
		self back2uo_admin_print("Back2Uo: ambient tracers are disabled");
		return;
	}

	back2uo\_back2uo_cvars::back2uo_logevent("admin", "ambtracer", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=started");
	self back2uo_admin_print("Back2Uo: ambient tracers started");

	level thread back2uo\warfx\_back2uo_ambtracer::back2uo_ambtracerfx_play();
}

/*
=============
back2uo_admin_thunder

Plays one lightning flash with thunder, also on maps without weather and on winter maps.
Called on: self = player (gets the messages)
=============
*/
back2uo_admin_thunder()
{
	if(!game["back2uo_weatherfx_enable"] || !game["back2uo_thunderfx_enable"])
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "thunder", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=disabled");
		self back2uo_admin_print("Back2Uo: thunder is disabled");
		return;
	}

	if(!isdefined(level.back2uo_playerdimo_xMin) || !isdefined(level.back2uo_playerdimo_yMin) || !isdefined(level.back2uo_mapdimo_zMax))
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "thunder", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=nodimension");
		self back2uo_admin_print("Back2Uo: thunder not possible, map dimension unknown");
		return;
	}

	back2uo\_back2uo_cvars::back2uo_logevent("admin", "thunder", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=started");
	self back2uo_admin_print("Back2Uo: lightning flash started");

	level thread back2uo\weatherfx\_back2uo_thunder::back2uo_lightningflash();
}

/*
=============
back2uo_admin_weather

Turns rain or snow on or off. If this weather is running it is cleared at once, otherwise
full weather of this type starts at once (replacing the running weather, if any).
The weather cycle continues from there (see _back2uo_weather.gsc): forced weather fades out
normally after its full phase, a cleared sky can bring weather again later.
Called on: self = player (gets the messages)
Params: type - "rain" or "snow"
=============
*/
back2uo_admin_weather(type)
{
	if(!game["back2uo_weatherfx_enable"] || !game["back2uo_" + type + "fx_enable"])
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "weather", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " type=" + type + " result=disabled");
		self back2uo_admin_print("Back2Uo: " + type + " is disabled");
		return;
	}

	running = false;
	if(isdefined(level.back2uo_weatherart) && level.back2uo_weatherart == type) running = true;

	if(running)
	{
		back2uo\weatherfx\_back2uo_weather::back2uo_weather_force(undefined);

		back2uo\_back2uo_cvars::back2uo_logevent("admin", "weather", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " type=" + type + " result=off");
		self back2uo_admin_print("Back2Uo: " + type + " off");
		return;
	}

	back2uo\weatherfx\_back2uo_weather::back2uo_weather_force(type);

	back2uo\_back2uo_cvars::back2uo_logevent("admin", "weather", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " type=" + type + " result=on");
	self back2uo_admin_print("Back2Uo: " + type + " on");
}

/*
=============
back2uo_admin_botattack

Turns the attacks of the test bots on (1) or off (0, bots only walk the map). Also sets the
cvar back2uo_testbots_attack, so it holds over rounds and map changes until the config is
executed again.
Called on: self = player (gets the messages)
Params: value - "0" or "1"
=============
*/
back2uo_admin_botattack(value)
{
	on = back2uo_admin_toint(value);

	if(!isdefined(on) || on > 1)
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "botattack", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " value=" + value + " result=invalid");
		self back2uo_admin_print("Back2Uo: bot attack must be 0 or 1");
		return;
	}

	if(!game["back2uo_testbots_enable"])
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "botattack", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=disabled");
		self back2uo_admin_print("Back2Uo: test bots are disabled");
		return;
	}

	setcvar("back2uo_testbots_attack", on);
	back2uo\bots\_back2uo_botai::back2uo_bot_setattack(on);

	back2uo\_back2uo_cvars::back2uo_logevent("admin", "botattack", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " attack=" + on);

	if(on) self back2uo_admin_print("Back2Uo: bots attack");
	else self back2uo_admin_print("Back2Uo: bots do not attack");
}

/*
=============
back2uo_admin_botskill

Sets the test bot skill (1 easy, 2 normal, 3 hard), also for the bots alive right now. Also
sets the cvar back2uo_testbots_skill, so it holds over rounds and map changes until the
config is executed again.
Called on: self = player (gets the messages)
Params: value - "1", "2" or "3"
=============
*/
back2uo_admin_botskill(value)
{
	skill = back2uo_admin_toint(value);

	if(!isdefined(skill) || skill < 1 || skill > 3)
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "botskill", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " value=" + value + " result=invalid");
		self back2uo_admin_print("Back2Uo: bot skill must be 1-3");
		return;
	}

	if(!game["back2uo_testbots_enable"])
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "botskill", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=disabled");
		self back2uo_admin_print("Back2Uo: test bots are disabled");
		return;
	}

	setcvar("back2uo_testbots_skill", skill);
	back2uo\bots\_back2uo_botai::back2uo_bot_setskill(skill);

	back2uo\_back2uo_cvars::back2uo_logevent("admin", "botskill", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " skill=" + skill);

	names[1] = "easy";
	names[2] = "normal";
	names[3] = "hard";
	self back2uo_admin_print("Back2Uo: bot skill " + skill + " (" + names[skill] + ")");
}

/*
=============
back2uo_admin_botjoin

Adds test bots during the game, each to the team with fewer players (see
maps\mp\gametypes\_teams::back2uo_addtestclients). Stops early when the server is full.
Does not change the cvar back2uo_testbots: the next map starts with the configured count again.
Called on: self = player (gets the messages)
Params: value - bot count as string, "1" - "64"
=============
*/
back2uo_admin_botjoin(value)
{
	count = back2uo_admin_toint(value);

	if(!isdefined(count) || count < 1 || count > 64)
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "botjoin", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " value=" + value + " result=invalid");
		self back2uo_admin_print("Back2Uo: bot count must be 1-64");
		return;
	}

	if(!game["back2uo_testbots_enable"])
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "botjoin", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " result=disabled");
		self back2uo_admin_print("Back2Uo: test bots are disabled");
		return;
	}

	added = maps\mp\gametypes\_teams::back2uo_addtestclients(count);

	back2uo\_back2uo_cvars::back2uo_logevent("admin", "botjoin", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " count=" + count + " added=" + added);

	if(added == 0) self back2uo_admin_print("Back2Uo: no bot added, server is full");
	else if(added < count) self back2uo_admin_print("Back2Uo: " + added + " of " + count + " bots added, server is full");
	else self back2uo_admin_print("Back2Uo: " + added + " bots added");
}

/*
=============
back2uo_admin_botdebug

Switches the bot debug panel of the admin on (1) or off (0). While the admin follows a test bot as
spectator it shows the state of the bot (see _back2uo_botdebug.gsc).
Called on: self = player (gets the messages)
Params: value - "0" or "1"
=============
*/
back2uo_admin_botdebug(value)
{
	on = back2uo_admin_toint(value);

	if(!isdefined(on) || on > 1)
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "botdebug", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " value=" + value + " result=invalid");
		self back2uo_admin_print("Back2Uo: bot debug must be 0 or 1");
		return;
	}

	self back2uo\bots\_back2uo_botdebug::back2uo_botdebug_set(on);

	back2uo\_back2uo_cvars::back2uo_logevent("admin", "botdebug", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " on=" + on);

	if(on) self back2uo_admin_print("Back2Uo: bot debug on, follow a bot as spectator");
	else self back2uo_admin_print("Back2Uo: bot debug off");
}

/*
=============
back2uo_admin_demo

Demo recording of the admin on (1) or off (0): while on, back2uo_admin_print shows nothing. The
server cannot see "record" on a client, so the key that starts the recording sends this command.
Silent when it works, the answer would be in the recording. Kept in self.pers until the map ends.
Called on: self = player
Params: value - "0" or "1"
=============
*/
back2uo_admin_demo(value)
{
	on = back2uo_admin_toint(value);

	if(!isdefined(on) || on > 1)
	{
		back2uo\_back2uo_cvars::back2uo_logevent("admin", "demo", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " value=" + value + " result=invalid");
		self iprintln("Back2Uo: demo must be 0 or 1");
		return;
	}

	self.pers["back2uo_admin_demo"] = on;

	back2uo\_back2uo_cvars::back2uo_logevent("admin", "demo", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " on=" + on);
}

/*
=============
back2uo_admin_print

Feedback of an admin command, not shown while the admin records a demo (b2u_demo).
Called on: self = player
Params: message - text
=============
*/
back2uo_admin_print(message)
{
	if(isdefined(self.pers["back2uo_admin_demo"]) && self.pers["back2uo_admin_demo"]) return;

	self iprintln(message);
}

/*
=============
back2uo_admin_airplanes_count

Params: value - plane count as string
Returns: count clamped to 1-6 (the formation has 6 slots), 0 for "0", undefined if not a number
=============
*/
back2uo_admin_airplanes_count(value)
{
	count = back2uo_admin_toint(value);
	if(!isdefined(count)) return;

	if(count > 6) count = 6;

	return count;
}

/*
=============
back2uo_admin_toint

Params: value - string
Returns: the value as int if it has only digits (max 4), otherwise undefined
=============
*/
back2uo_admin_toint(value)
{
	if(!isdefined(value) || value.size == 0 || value.size > 4) return;

	digits = "0123456789";
	num = 0;

	for(i = 0; i < value.size; i++)
	{
		digit = undefined;

		for(d = 0; d < digits.size; d++)
		{
			if(value[i] == digits[d])
			{
				digit = d;
				break;
			}
		}

		if(!isdefined(digit)) return;

		num = num * 10 + digit;
	}

	return num;
}
