/*
	Back2Uo v2.1 - build check: only clients with the files of this build can join a team.

	tools/build.py writes the MD5 hash of all client files (the build hash) into this file and
	into the team menus of the client .iwd (ui_mp\scriptmenus\team_*german.menu). A client sends
	the hash of its own files as menu response "b2u_build:<hash>" when the team menu opens, so
	it always arrives before the team choice of the same menu. A team choice without a matching
	hash means old client files (builds before the check send nothing).

	The check finds players with old files by mistake, e.g. an old .iwd in the mod folder that
	hides the downloaded one. It is no cheat protection: a client can send any menu response.

	Handled by back2uo_build_menuresponse() from maps\mp\gametypes\_menus::onMenuResponse.
	Cvar (back2uomod.cfg): back2uo_buildcheck.
*/

/*
=============
back2uo_build_hash

Returns: build hash of the client files this server build belongs to
=============
*/
back2uo_build_hash()
{
	return "B2U_BUILD_HASH";
}

/*
=============
back2uo_build_menuresponse

Stores the build hash the client sends and refuses the team choice of clients with another
or no hash. Test bots have no client files and are not checked.
Called on: self = player (from maps\mp\gametypes\_menus::onMenuResponse)
Params: menu - name of the menu, response - menu response
Returns: true if the menu code has to ignore the response
=============
*/
back2uo_build_menuresponse(menu, response)
{
	if(!isdefined(response)) return false;

	hash = back2uo_build_parse(response);
	if(isdefined(hash))
	{
		self.pers["back2uo_build"] = hash;
		return true;
	}

	if(!game["back2uo_buildcheck"]) return false;

	if(menu != game["menu_team"]) return false;
	if(response != "allies" && response != "axis" && response != "autoassign") return false;

	if(back2uo_build_ok(self.pers["back2uo_build"])) return false;
	if(self back2uo\_back2uo_libcod::back2uo_libcod_isbot()) return false;

	self back2uo_build_refuse();
	return true;
}

/*
=============
back2uo_build_parse

Params: response - menu response
Returns: the hash of "b2u_build:<hash>" (at most 32 characters), undefined for any other response
=============
*/
back2uo_build_parse(response)
{
	prefix = "b2u_build:";

	if(response.size < prefix.size) return;

	for(i = 0; i < prefix.size; i++)
	{
		if(response[i] != prefix[i]) return;
	}

	hash = "";
	for(; i < response.size && hash.size < 32; i++)
		hash += response[i];

	return hash;
}

/*
=============
back2uo_build_ok

Params: hash - build hash sent by the client (undefined if it sent none)
Returns: true if it is the hash of this build
=============
*/
back2uo_build_ok(hash)
{
	return (isdefined(hash) && hash == back2uo_build_hash());
}

/*
=============
back2uo_build_refuse

Closes the team menu and tells the player to update. The texts are no localized strings: old
client files do not have them. With back2uo_buildcheck 2 the player is kicked as well.
Called on: self = player
=============
*/
back2uo_build_refuse()
{
	hash = "none";
	if(isdefined(self.pers["back2uo_build"])) hash = self.pers["back2uo_build"];

	back2uo\_back2uo_cvars::back2uo_logevent("build", "refused", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " client=" + hash + " server=" + back2uo_build_hash());

	self closeMenu();
	self closeInGameMenu();

	self iprintlnbold("^1Your Back2Uo files are outdated.");
	self iprintlnbold("Delete the .iwd files in your back2uo folder and reconnect.");

	if(game["back2uo_buildcheck"] >= 2) self thread back2uo_build_kick();
}

/*
=============
back2uo_build_kick

Kicks the player after a pause to read the message.
Called on: self = player (threaded)
=============
*/
back2uo_build_kick()
{
	self endon("disconnect");

	// Only one kick if the player picks a team several times
	if(isdefined(self.back2uo_build_kicked)) return;
	self.back2uo_build_kicked = true;

	wait 8;

	kick(self getEntityNumber());
}
