/*
	Back2Uo v2.1 - Weather/war FX status icons.

	Per-player HUD (client HUD elements): global HUD elements cannot be hidden for
	spectators or dead players, so every player gets his own icons. They are destroyed on
	death and when the player becomes spectator (back2uo_hudfx_clear).
	Called from _back2uo_player.gsc on spawn, damage and death.
	The update thread ends on level "back2uo_killthreads" and player "disconnect" or
	"back2uo_life_end".
*/

/*
=============
back2uo_hudfx_draw

Creates the small FX status icons below the stance icon: weather (snow, rain,
thunder or none), impact (mortar or none) and air (airplanes, flak or none).
Icons are 13x13, placed left to right, 16 pixels apart. The row of three spans the
45 pixel width of the stance icon (x 107 to 152).
Called on: self = player
=============
*/
back2uo_hudfx_draw()
{
	if(!game["back2uo_hudfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Hud Fx Icons", "Run");

	back2uo_hudfx_clear();

	// Start position before the first icon; each icon moves 16 px to the right.
	x = 89;
	y = 461;

	// Weather icon
	x = x + 16;

	self.hud_weatherfx = newClientHudElem(self);
	self.hud_weatherfx.x = x;
	self.hud_weatherfx.y = y;
	self.hud_weatherfx.horzAlign = "left";
	self.hud_weatherfx.vertAlign = "top";
	self.hud_weatherfx.alpha = 0.9;
	self.hud_weatherfx.sort = 1;
	self.hud_weatherfx.archived = true;

	self back2uo_hudfx_weathericon();

	// Impact icon (mortar, or artillery while the player owns a strike), only with war FX enabled
	if(game["back2uo_warfx_enable"])
	{
		x = x + 16;

		self.hud_impactfx = newClientHudElem(self);
		self.hud_impactfx.x = x;
		self.hud_impactfx.y = y;
		self.hud_impactfx.horzAlign = "left";
		self.hud_impactfx.vertAlign = "top";
		self.hud_impactfx.alpha = 0.7;
		self.hud_impactfx.sort = 1;
		self.hud_impactfx.archived = true;

		if(game["back2uo_mortarfx_enable"])
		{
			self.hud_impactfx setShader("gfx/custom/back2uo_hud_mortarfx.tga", 16, 16);
		}
		else
		{
			self.hud_impactfx setShader("gfx/custom/back2uo_hud_nomortarfx.tga", 16, 16);
		}

		// Air icon (airplanes or flak)
		x = x + 16;

		self.hud_airfx = newClientHudElem(self);
		self.hud_airfx.x = x;
		self.hud_airfx.y = y;
		self.hud_airfx.horzAlign = "left";
		self.hud_airfx.vertAlign = "top";
		self.hud_airfx.sort = 1;
		self.hud_airfx.alpha = 0.7;
		self.hud_airfx.archived = true;

		if(isdefined(level.back2uo_airplanedimo_allow) && level.back2uo_airplanedimo_allow == 1)
		{
			if(game["back2uo_airplanesfx_enable"] && !game["back2uo_flakfx_enable"])
			{
				self.hud_airfx setShader("gfx/custom/back2uo_hud_airplanefx.tga", 16, 16);
			}
			else if(game["back2uo_flakfx_enable"])
			{
				self.hud_airfx setShader("gfx/custom/back2uo_hud_flakfx.tga", 16, 16);
			}
			else
			{
				self.hud_airfx setShader("gfx/custom/back2uo_hud_noplanefx.tga", 16, 16);
			}
		}
		else
		{
			self.hud_airfx setShader("gfx/custom/back2uo_hud_noplanefx.tga", 16, 16);
		}
	}

	// FX setup is the same for all players: log it once per map.
	if(!isdefined(level.back2uo_log_hudfx_init))
	{
		level.back2uo_log_hudfx_init = true;

		airplane = 0;
		if(isdefined(level.back2uo_airplanedimo_allow)) airplane = level.back2uo_airplanedimo_allow;

		weather = back2uo\weatherfx\_back2uo_weather::back2uo_weather_iconkey();

		soldiertype = "none";
		if(isdefined(game["german_soldiertype"])) soldiertype = game["german_soldiertype"];

		back2uo\_back2uo_cvars::back2uo_logevent("hudfx", "init", "weather=" + weather + " soldiertype=" + soldiertype + " warfx=" + game["back2uo_warfx_enable"] + " mortar=" + game["back2uo_mortarfx_enable"] + " airplane=" + airplane + " flak=" + game["back2uo_flakfx_enable"]);
	}
}

/*
=============
back2uo_hudfx_weathericon

Sets the player's weather icon to the current weather of the cycle (none, snow, rain or
thunder, see back2uo_weather_iconkey). Called on spawn and by the weather cycle when the
weather changes.
Called on: self = player
=============
*/
back2uo_hudfx_weathericon()
{
	if(!isDefined(self.hud_weatherfx)) return;

	key = "none";
	if(game["back2uo_weatherfx_enable"]) key = back2uo\weatherfx\_back2uo_weather::back2uo_weather_iconkey();

	switch(key)
	{
	case "snow":
		self.hud_weatherfx setShader("gfx/custom/back2uo_hud_snowfx.tga", 16, 16);
		break;
	case "rain":
		self.hud_weatherfx setShader("gfx/custom/back2uo_hud_rainfx.tga", 16, 16);
		break;
	case "thunder":
		self.hud_weatherfx setShader("gfx/custom/back2uo_hud_thunderfx.tga", 16, 16);
		break;
	default:
		self.hud_weatherfx setShader("gfx/custom/back2uo_hud_noweatherfx.tga", 16, 16);
		break;
	}
}

/*
=============
back2uo_hudfx_update

Sets the impact icon: the artillery icon while the player owns an artillery strike
(self.pers["artillery_save"]), otherwise mortar/none. Redraws on the player event
"back2uo_artillery_changed" (see _back2uo_events.gsc), no polling.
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
		if(isDefined(self.hud_impactfx))
		{
			// game[] switches are fixed for the map, so only the artillery state can change.
			if(game["back2uo_artilleryfx_enable"] && isdefined(self.pers["artillery_save"]) && self.pers["artillery_save"] == true)
			{
				self.hud_impactfx setShader("gfx/custom/back2uo_hud_artilleryfx.tga", 16, 16);
			}
			else if(game["back2uo_mortarfx_enable"])
			{
				self.hud_impactfx setShader("gfx/custom/back2uo_hud_mortarfx.tga", 16, 16);
			}
			else
			{
				self.hud_impactfx setShader("gfx/custom/back2uo_hud_nomortarfx.tga", 16, 16);
			}
		}

		// Redraw only when the artillery strike is granted or used up.
		self waittill("back2uo_artillery_changed");
	}
}

/*
=============
back2uo_hudfx_clear

Destroys the FX status icons.
Called on: self = player
=============
*/
back2uo_hudfx_clear()
{
	if(!game["back2uo_hudfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Hud Fx Icons", "Clear");

	if(isDefined(self.hud_weatherfx))
		self.hud_weatherfx destroy();

	if(isDefined(self.hud_airfx))
		self.hud_airfx destroy();

	if(isDefined(self.hud_impactfx))
		self.hud_impactfx destroy();
}
