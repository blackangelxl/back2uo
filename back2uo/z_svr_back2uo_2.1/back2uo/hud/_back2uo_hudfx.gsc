/*
	Back2Uo v2.1 - Weather/war FX status icons.

	Weather, mortar and air icons only depend on the level state (weather cycle, map
	settings), so they are global HUD elements, created once per map and shown to all
	players. Only the artillery icon is per player (self.pers["artillery_save"]): it is a
	client HUD element on top of the mortar icon while the player owns an artillery strike.
	All icons use archived = false, so spectators and the killcam do not see them.
	Called from _back2uo_player.gsc on spawn, damage and death.
	The update thread ends on level "back2uo_killthreads" and player "disconnect" or
	"back2uo_life_end".
*/

/*
=============
back2uo_hudfx_draw

Creates the global FX status icons (once per map) below the stance icon: weather (snow,
rain, thunder or none), impact (mortar or none) and air (airplanes, flak or none).
Icons are 13x13, placed left to right, 16 pixels apart. The row of three spans the
45 pixel width of the stance icon (x 107 to 152).
Called on: self = player (only used as trigger, the elements are level-wide)
=============
*/
back2uo_hudfx_draw()
{
	if(!game["back2uo_hudfx_enable"]) return;

	// Already created by an earlier spawn.
	if(isDefined(level.hud_weatherfx)) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Hud Fx Icons", "Run");

	// Start position before the first icon; each icon moves 16 px to the right.
	x = 89;
	y = 461;

	// Weather icon
	x = x + 16;

	level.hud_weatherfx = newHudElem();
	level.hud_weatherfx.x = x;
	level.hud_weatherfx.y = y;
	level.hud_weatherfx.horzAlign = "left";
	level.hud_weatherfx.vertAlign = "top";
	level.hud_weatherfx.alpha = 0.9;
	level.hud_weatherfx.sort = 1;
	level.hud_weatherfx.archived = false;

	back2uo_hudfx_weathericon();

	// Impact icon (mortar), only with war FX enabled
	if(game["back2uo_warfx_enable"])
	{
		x = x + 16;

		// The per-player artillery icon uses the same position.
		level.hudfx_impact_x = x;
		level.hudfx_impact_y = y;

		level.hud_impactfx = newHudElem();
		level.hud_impactfx.x = x;
		level.hud_impactfx.y = y;
		level.hud_impactfx.horzAlign = "left";
		level.hud_impactfx.vertAlign = "top";
		level.hud_impactfx.alpha = 0.7;
		level.hud_impactfx.sort = 1;
		level.hud_impactfx.archived = false;

		if(game["back2uo_mortarfx_enable"])
		{
			level.hud_impactfx setShader("gfx/custom/back2uo_hud_mortarfx.tga", 16, 16);
		}
		else
		{
			level.hud_impactfx setShader("gfx/custom/back2uo_hud_nomortarfx.tga", 16, 16);
		}
	}

	// Air icon (airplanes or flak), only with war FX enabled
	if(game["back2uo_warfx_enable"])
	{
		x = x + 16;

		level.hud_airfx = newHudElem();
		level.hud_airfx.x = x;
		level.hud_airfx.y = y;
		level.hud_airfx.horzAlign = "left";
		level.hud_airfx.vertAlign = "top";
		level.hud_airfx.sort = 1;
		level.hud_airfx.alpha = 0.7;
		level.hud_airfx.archived = false;

		if(isdefined(level.back2uo_airplanedimo_allow) && level.back2uo_airplanedimo_allow == 1)
		{
			if(game["back2uo_airplanesfx_enable"] && !game["back2uo_flakfx_enable"])
			{
				level.hud_airfx setShader("gfx/custom/back2uo_hud_airplanefx.tga", 16, 16);
			}
			else if(game["back2uo_flakfx_enable"])
			{
				level.hud_airfx setShader("gfx/custom/back2uo_hud_flakfx.tga", 16, 16);
			}
			else
			{
				level.hud_airfx setShader("gfx/custom/back2uo_hud_noplanefx.tga", 16, 16);
			}
		}
		else
		{
			level.hud_airfx setShader("gfx/custom/back2uo_hud_noplanefx.tga", 16, 16);
		}
	}

	// FX setup is the same for all players: log it once per map.
	airplane = 0;
	if(isdefined(level.back2uo_airplanedimo_allow)) airplane = level.back2uo_airplanedimo_allow;

	weather = back2uo\weatherfx\_back2uo_weather::back2uo_weather_iconkey();

	soldiertype = "none";
	if(isdefined(game["german_soldiertype"])) soldiertype = game["german_soldiertype"];

	back2uo\_back2uo_cvars::back2uo_logevent("hudfx", "init", "weather=" + weather + " soldiertype=" + soldiertype + " warfx=" + game["back2uo_warfx_enable"] + " mortar=" + game["back2uo_mortarfx_enable"] + " airplane=" + airplane + " flak=" + game["back2uo_flakfx_enable"]);
}

/*
=============
back2uo_hudfx_weathericon

Sets the global weather icon to the current weather of the cycle (none, snow, rain or
thunder, see back2uo_weather_iconkey). Called when the icon is created and by the weather
cycle when the weather changes.
Called on: level
=============
*/
back2uo_hudfx_weathericon()
{
	if(!isDefined(level.hud_weatherfx)) return;

	key = "none";
	if(game["back2uo_weatherfx_enable"]) key = back2uo\weatherfx\_back2uo_weather::back2uo_weather_iconkey();

	switch(key)
	{
	case "snow":
		level.hud_weatherfx setShader("gfx/custom/back2uo_hud_snowfx.tga", 16, 16);
		break;
	case "rain":
		level.hud_weatherfx setShader("gfx/custom/back2uo_hud_rainfx.tga", 16, 16);
		break;
	case "thunder":
		level.hud_weatherfx setShader("gfx/custom/back2uo_hud_thunderfx.tga", 16, 16);
		break;
	default:
		level.hud_weatherfx setShader("gfx/custom/back2uo_hud_noweatherfx.tga", 16, 16);
		break;
	}
}

/*
=============
back2uo_hudfx_update

Shows the per-player artillery icon on top of the global mortar icon while the player
owns an artillery strike (self.pers["artillery_save"]) and removes it otherwise.
Redraws on the player event "back2uo_artillery_changed" (see _back2uo_events.gsc), no
polling.
Called on: self = player
=============
*/
back2uo_hudfx_update()
{
	if(!game["back2uo_hudfx_enable"]) return;

	if(!game["back2uo_warfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Hud Fx Icons", "Update");

	level endon("back2uo_killthreads");
	self endon("disconnect");
	self endon("back2uo_life_end");

	for(;;)
	{
		// game[] switches are fixed for the map, so only the artillery state can change.
		if(game["back2uo_artilleryfx_enable"] && isdefined(self.pers["artillery_save"]) && self.pers["artillery_save"] == true)
		{
			// The global impact icon must exist, it defines the position.
			if(!isDefined(self.hud_artilleryfx) && isDefined(level.hudfx_impact_x))
			{
				self.hud_artilleryfx = newClientHudElem(self);
				self.hud_artilleryfx.x = level.hudfx_impact_x;
				self.hud_artilleryfx.y = level.hudfx_impact_y;
				self.hud_artilleryfx.horzAlign = "left";
				self.hud_artilleryfx.vertAlign = "top";
				self.hud_artilleryfx.alpha = 0.9;
				self.hud_artilleryfx.sort = 2;
				self.hud_artilleryfx.archived = false;
				self.hud_artilleryfx setShader("gfx/custom/back2uo_hud_artilleryfx.tga", 16, 16);
			}
		}
		else
		{
			if(isDefined(self.hud_artilleryfx)) self.hud_artilleryfx destroy();
		}

		// Redraw only when the artillery strike is granted or used up.
		self waittill("back2uo_artillery_changed");
	}
}

/*
=============
back2uo_hudfx_clear

Destroys the per-player artillery icon. The global icons stay.
Called on: self = player
=============
*/
back2uo_hudfx_clear()
{
	if(!game["back2uo_hudfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Hud Fx Icons", "Clear");

	if(isDefined(self.hud_artilleryfx))
		self.hud_artilleryfx destroy();
}
