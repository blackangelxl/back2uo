/*
	Back2Uo v2.1 - Dynamic rain/snow: weather cycle per map, rain fog and per-player drawing.

	The weather comes and goes during a map in a cycle of four phases:
		clear -> rise (weather builds up) -> full -> fall (weather fades) -> clear -> ...
	After each clear phase (and at map start) back2uo_weatherfx_random decides in percent whether
	weather starts; otherwise another clear phase follows. The phase lengths are random around
	back2uo_weather_clear, back2uo_weather_duration and back2uo_weather_change (50 - 150 %).
	The weather type follows the map: winter maps (game["german_soldiertype"] is "winterlight"
	or "winterdark") get snow, all other maps get rain. Rain spells can be storms (thunder, see
	_back2uo_thunder.gsc) and bring fog (back2uo_rainfog_active).

	The state lives in game[] so it continues across rounds (sd):
		game["weather_phase"]  "clear", "rise", "full" or "fall"
		game["weather_left"]   seconds left in the phase
		game["weather_total"]  length of the phase in seconds
		game["weather_art"]    "rain", "snow" or undefined (clear)
		game["weather_storm"]  true while the current rain spell is a storm
		game["weather_level"]  intensity 0 - 1
	level.back2uo_weatherart mirrors game["weather_art"] for the current round.

	Level entry points (from _back2uo_player::back2uo_start_gametype): back2uo_weather_randomallow,
	back2uo_weathercontrol. Player entry point (from back2uo_player_spawn): back2uo_weather_startup.
	Admin entry point: back2uo_weather_force.
	Cvars/flags: game["back2uo_weatherfx_enable"], game["back2uo_rainfx_enable"], game["back2uo_snowfx_enable"],
	game["back2uo_thunderfx_enable"], game["back2uo_rainfog_enable"], level.back2uo_weatherfx_strength,
	level.back2uo_weatherfx_random, level.back2uo_weather_clear, level.back2uo_weather_duration,
	level.back2uo_weather_change.
*/

/*
=============
back2uo_weather_mapart

Weather type of the current map, if that type is enabled.
Returns: "snow" (winter map), "rain" (other maps) or undefined (type disabled)
=============
*/
back2uo_weather_mapart()
{
	if(game["german_soldiertype"] == "winterlight" || game["german_soldiertype"] == "winterdark")
	{
		if(!game["back2uo_snowfx_enable"]) return;
		return "snow";
	}

	if(!game["back2uo_rainfx_enable"]) return;
	return "rain";
}

/*
=============
back2uo_weather_randomallow

Sets up the weather cycle once per map (first round): rolls back2uo_weatherfx_random whether
the map starts with full weather or clear. Later rounds of the same map keep the running cycle.
Called on: level
=============
*/
back2uo_weather_randomallow()
{
	if(!game["back2uo_weatherfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Weather Random Allow", "Run");

	if(isdefined(game["weather_phase"]))
	{
		back2uo\_back2uo_cvars::back2uo_logevent("weather", "keep", "phase=" + game["weather_phase"] + " left=" + game["weather_left"]);
		return;
	}

	map_art = back2uo_weather_mapart();
	weather_roll = randomInt(100);

	if(isdefined(map_art) && weather_roll < level.back2uo_weatherfx_random)
	{
		game["weather_storm"] = back2uo_weather_stormroll(map_art);
		back2uo_weather_setphase("full", map_art, back2uo_weather_randtime(level.back2uo_weather_duration));
	}
	else
	{
		back2uo_weather_setphase("clear", undefined, back2uo_weather_randtime(level.back2uo_weather_clear));
	}

	back2uo\_back2uo_cvars::back2uo_logevent("weather", "roll", "roll=" + weather_roll + " chance=" + level.back2uo_weatherfx_random + " phase=" + game["weather_phase"] + " left=" + game["weather_left"]);
}

/*
=============
back2uo_weathercontrol

Starts the weather cycle and the drawing loop for this round and restores the weather of the
previous round at once (fog without fade).
Called on: level
=============
*/
back2uo_weathercontrol()
{
	if(!game["back2uo_weatherfx_enable"] || !isdefined(game["weather_phase"])) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Weather Control", "Run");

	level.back2uo_weatherart = game["weather_art"];

	back2uo\_back2uo_cvars::back2uo_logevent("weather", "start", "phase=" + game["weather_phase"] + " left=" + game["weather_left"] + " level=" + game["weather_level"] + " strength=" + level.back2uo_weatherfx_strength + " soldiertype=" + game["german_soldiertype"]);

	back2uo_rainfog_update(0);

	thread back2uo_weathercycle();
	thread back2uo_weatherdraw();
}

/*
=============
back2uo_weathercycle

Ticks the weather cycle once per second: counts the phase down, moves to the next phase,
updates the intensity, the fog and the HUD weather icons.
Called on: level
=============
*/
back2uo_weathercycle()
{
	level endon("back2uo_killthreads");

	iconkey = back2uo_weather_iconkey();

	for(;;)
	{
		wait 1;

		game["weather_left"] = game["weather_left"] - 1;

		if(game["weather_left"] <= 0) back2uo_weather_advance();

		game["weather_level"] = back2uo_weather_level(game["weather_phase"], game["weather_left"], game["weather_total"]);

		back2uo_rainfog_update(5);

		newkey = back2uo_weather_iconkey();
		if(newkey != iconkey)
		{
			iconkey = newkey;
			back2uo_weather_icons();
		}
	}
}

/*
=============
back2uo_weather_advance

Moves the cycle to the next phase (see back2uo_weather_phase_next) with a new random length.
Called on: level
=============
*/
back2uo_weather_advance()
{
	map_art = back2uo_weather_mapart();
	next = back2uo_weather_phase_next(game["weather_phase"], randomInt(100), level.back2uo_weatherfx_random, isdefined(map_art));

	switch(next)
	{
	case "rise":
		game["weather_storm"] = back2uo_weather_stormroll(map_art);
		back2uo_weather_setphase("rise", map_art, back2uo_weather_randtime(level.back2uo_weather_change));
		break;

	case "full":
		back2uo_weather_setphase("full", game["weather_art"], back2uo_weather_randtime(level.back2uo_weather_duration));
		break;

	case "fall":
		back2uo_weather_setphase("fall", game["weather_art"], back2uo_weather_randtime(level.back2uo_weather_change));
		break;

	default:
		back2uo_weather_setphase("clear", undefined, back2uo_weather_randtime(level.back2uo_weather_clear));
		break;
	}
}

/*
=============
back2uo_weather_setphase

Sets a phase of the cycle. Clear ends the storm.
Params: phase - "clear", "rise", "full" or "fall"
        art - "rain", "snow" or undefined
        seconds - length of the phase
=============
*/
back2uo_weather_setphase(phase, art, seconds)
{
	game["weather_phase"] = phase;
	game["weather_left"] = seconds;
	game["weather_total"] = seconds;
	game["weather_art"] = art;
	level.back2uo_weatherart = art;

	if(phase == "clear") game["weather_storm"] = false;

	game["weather_level"] = back2uo_weather_level(phase, seconds, seconds);

	storm = 0;
	if(isdefined(game["weather_storm"]) && game["weather_storm"]) storm = 1;
	art_name = "none";
	if(isdefined(art)) art_name = art;

	back2uo\_back2uo_cvars::back2uo_logevent("weather", "phase", "phase=" + phase + " art=" + art_name + " storm=" + storm + " seconds=" + seconds);
}

/*
=============
back2uo_weather_force

Admin command: starts full weather of the given type at once, or clears the weather.
The cycle continues from there (the forced weather fades out normally later).
Params: art - "rain", "snow" or undefined (clear)
=============
*/
back2uo_weather_force(art)
{
	if(!isdefined(art))
	{
		back2uo_weather_setphase("clear", undefined, back2uo_weather_randtime(level.back2uo_weather_clear));
	}
	else
	{
		game["weather_storm"] = back2uo_weather_stormroll(art);
		back2uo_weather_setphase("full", art, back2uo_weather_randtime(level.back2uo_weather_duration));
	}

	back2uo_rainfog_update(5);
	back2uo_weather_icons();
}

/*
=============
back2uo_weather_phase_next

Phase after the given one.
Params: phase - current phase
        roll - random 0 - 99
        chance - back2uo_weatherfx_random in percent
        can_weather - false if the map's weather type is disabled
Returns: "rise" or "clear" after clear, then "full", "fall", "clear"
=============
*/
back2uo_weather_phase_next(phase, roll, chance, can_weather)
{
	switch(phase)
	{
	case "clear":
		if(can_weather && roll < chance) return "rise";
		return "clear";
	case "rise":
		return "full";
	case "full":
		return "fall";
	}

	return "clear";
}

/*
=============
back2uo_weather_level

Intensity of the weather: 0 when clear, 1 when full, rising during rise and falling during fall.
Params: phase - current phase
        left - seconds left in the phase
        total - length of the phase
Returns: 0 - 1
=============
*/
back2uo_weather_level(phase, left, total)
{
	if(phase == "full") return 1;
	if(phase == "clear" || total <= 0) return 0;

	f = left / (total * 1.0);
	if(f < 0) f = 0;
	if(f > 1) f = 1;

	if(phase == "rise") return 1 - f;
	return f;
}

/*
=============
back2uo_weather_randtime

Random phase length around an average.
Params: avg - average in seconds
Returns: 50 - 150 % of avg in whole seconds, at least 10
=============
*/
back2uo_weather_randtime(avg)
{
	half = int(avg / 2);
	seconds = half + randomInt(half * 2 + 1);

	if(seconds < 10) seconds = 10;
	return seconds;
}

/*
=============
back2uo_weather_stormroll

Rolls whether a new rain spell is a storm: 50 % with thunder enabled, never for snow.
Params: art - "rain", "snow" or undefined
Returns: true or false
=============
*/
back2uo_weather_stormroll(art)
{
	if(!isdefined(art) || art != "rain" || !game["back2uo_thunderfx_enable"]) return false;
	return (randomInt(100) < 50);
}

/*
=============
back2uo_weather_stormy

True while a storm is strong enough for thunder (rain storm at 60 % intensity or more).
Returns: true or false
=============
*/
back2uo_weather_stormy()
{
	if(!isdefined(game["weather_art"]) || game["weather_art"] != "rain") return false;
	if(!isdefined(game["weather_storm"]) || !game["weather_storm"]) return false;

	return (game["weather_level"] >= 0.6);
}

/*
=============
back2uo_weather_curstr

Effective strength of the drawing loop: back2uo_weatherfx_str scaled by the intensity.
Params: strength - level.back2uo_weatherfx_strength
        weather_level - intensity 0 - 1
Returns: at least 1
=============
*/
back2uo_weather_curstr(strength, weather_level)
{
	s = strength * weather_level;
	if(s < 1) s = 1;
	return s;
}

/*
=============
back2uo_weather_iconkey

HUD weather icon for the current weather.
Returns: "none", "snow", "rain" or "thunder"
=============
*/
back2uo_weather_iconkey()
{
	if(!isdefined(game["weather_art"])) return "none";
	if(game["weather_art"] == "snow") return "snow";
	if(isdefined(game["weather_storm"]) && game["weather_storm"]) return "thunder";
	return "rain";
}

/*
=============
back2uo_weather_icons

Updates the HUD weather icon of all players.
=============
*/
back2uo_weather_icons()
{
	players = getentarray("player", "classname");
	for(i = 0; i < players.size; i++)
	{
		if(isdefined(players[i])) players[i] back2uo\hud\_back2uo_hudfx::back2uo_hudfx_weathericon();
	}
}

/*
=============
back2uo_rainfog_density

Density of the rain fog for setExpFog at full intensity. The map fog of mp_dawnville_cl is
0.00025 for comparison.
Params: strength - level.back2uo_weatherfx_strength (1 - 100)
Returns: 0.0002 (strength 1) - 0.0007 (strength 100), clamped outside 1 - 100
=============
*/
back2uo_rainfog_density(strength)
{
	f = (strength - 1) / 99.0;
	if(f < 0) f = 0;
	if(f > 1) f = 1;

	return 0.0002 + 0.0005 * f;
}

/*
=============
back2uo_rainfog_update

Sets the grey-blue rain fog to the current intensity. Only sends a new fog when the density
changed by more than 10 %. The map's own fog cannot be read back, so when the rain fog clears
the map has no fog for the rest of the round; the next round sets the map fog again.
level.back2uo_rainfog_density holds the density sent last (undefined = no rain fog).
Called on: level
Params: transition - fade time in seconds
=============
*/
back2uo_rainfog_update(transition)
{
	if(!isdefined(game["back2uo_rainfog_enable"]) || !game["back2uo_rainfog_enable"]) return;

	want = 0;
	if(isdefined(game["weather_art"]) && game["weather_art"] == "rain")
		want = back2uo_rainfog_density(level.back2uo_weatherfx_strength) * game["weather_level"];

	if(want < 0.00002)
	{
		if(!isdefined(level.back2uo_rainfog_density)) return;

		setExpFog(0.00001, 0.45, 0.48, 0.52, transition);
		level.back2uo_rainfog_density = undefined;

		back2uo\_back2uo_cvars::back2uo_logevent("weather", "fog", "off");
		return;
	}

	if(isdefined(level.back2uo_rainfog_density))
	{
		diff = want - level.back2uo_rainfog_density;
		if(diff < 0) diff = 0 - diff;
		if(diff <= level.back2uo_rainfog_density * 0.1) return;
	}

	setExpFog(want, 0.45, 0.48, 0.52, transition);
	level.back2uo_rainfog_density = want;
}

/*
=============
back2uo_weather_startup

Search and Destroy only: plays rain/snow above the freshly spawned player every 0.5 seconds
until back2uo_weatherdraw has completed a pass and clears level.rain_startup.
Only while the cycle has weather.
Called on: self = player
=============
*/
back2uo_weather_startup()
{
	if(!game["back2uo_weatherfx_enable"] || !isdefined(game["weather_art"]) || game["weather_level"] <= 0) return;

	if(getCvar("g_gametype") != "sd") return;

	back2uo\_back2uo_cvars::back2uo_logprint("Weather Startup", "Run");

	level endon("back2uo_killthreads");
	self endon("back2uo_killplayerthreads");
	self endon("disconnect");

	is_rain = (game["weather_art"] == "rain");
	back2uo_weathertyp = level.back2uo_effect[game["weather_art"]];

	// Cleared by back2uo_weatherdraw.
	level.rain_startup = true;

	while(level.rain_startup)
	{
		if(isdefined(self.origin) && isdefined(back2uo_weathertyp))
		{
			// Snow: fixed height of 600 units above the world origin plane.
			startup_z = 600;
			if(is_rain) startup_z = back2uo_rain_height(self.origin);

			playfx(back2uo_weathertyp, (self.origin[0], self.origin[1], startup_z));
		}

		wait 0.5;
	}
}

/*
=============
back2uo_rain_height

Height for the rain effect above a player. The drops of fx/back2uo/rain.efx only live 800 ms
and fade out after about 600 ms, so they must start close enough to be seen at the player.
A height derived from the map bounds fails on maps with a high sky (mp_dawnville_cl: 1850+
units above every spawnpoint), so this traces up from the player instead:
- open sky: 600 units above the player, but below the sky
- roof: at least 128 units above the roof, so the drops land on it and stay out of the building
Needs no map bounds, so it also works before back2uo_mapdimension has finished.
Surface "default" is the sky (see back2uo_getpositarget).
Params: pos - player origin
Returns: z of the effect
=============
*/
back2uo_rain_height(pos)
{
	rain_z = pos[2] + 600;

	trace = bulletTrace(pos + (0, 0, 60), pos + (0, 0, 80000), false, undefined);
	if(trace["fraction"] == 1) return rain_z;

	hit_z = trace["position"][2];

	if(trace["surfacetype"] == "default")
	{
		if(rain_z > hit_z - 8) rain_z = hit_z - 8;
		return rain_z;
	}

	if(rain_z < hit_z + 128) rain_z = hit_z + 128;

	// A roof close to the sky: stay inside the map (bounds are unset during the first seconds).
	if(isdefined(level.back2uo_mapdimo_zMax) && rain_z > level.back2uo_mapdimo_zMax - 8) rain_z = level.back2uo_mapdimo_zMax - 8;

	return rain_z;
}

/*
=============
back2uo_weatherdraw

Drawing loop. While the cycle has weather it plays the rain/snow effect above every living
player, spread over at most 5 effect spawns per pass. The pause between passes follows the
intensity (back2uo_weather_curstr), so the weather starts as a drizzle and gets denser.
Rain height comes from back2uo_rain_height. Snow: players below the map's middle height get
the effect at middle height (so it is not spawned above roofs/ceilings of lower areas),
players above it get it at the map ceiling.
Only one loop runs at a time: a new call ends the previous one.
Called on: level
=============
*/
back2uo_weatherdraw()
{
	if(!game["back2uo_weatherfx_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Weather Draw", "Run");

	level notify("back2uo_weatherdraw_single");
	level endon("back2uo_weatherdraw_single");
	level endon("back2uo_killthreads");

	while(1)
	{
		art = game["weather_art"];

		if(!isdefined(art) || game["weather_level"] <= 0 || !isdefined(level.back2uo_effect[art]))
		{
			wait 0.5;
			continue;
		}

		is_rain = (art == "rain");

		// Snow is placed by the map bounds (set a few seconds after the round start).
		if(!is_rain && (!isdefined(level.back2uo_mapdimo_zMax) || !isdefined(level.back2uo_mapdimo_centerz)))
		{
			wait 0.5;
			continue;
		}

		fx = level.back2uo_effect[art];
		players = getentarray("player", "classname");

		if(players.size > 0)
		{
			// Budget of 5 effect spawns per pass, split across all players (can be < 1).
			max_nodes = 5;
			max_nodes_per_player = max_nodes / players.size;

			for(ii=0; ii < max_nodes_per_player; ii++)
			{
				for(i=0; i < players.size; i++)
				{
					player = players[i];

					// Players can disconnect during the waits below.
					if(!isdefined(player) || !isAlive(player)) continue;

					if(is_rain)
					{
						playfx(fx, (player.origin[0], player.origin[1], back2uo_rain_height(player.origin)));
					}
					else if(player.origin[2] < level.back2uo_mapdimo_centerz)
					{
						playfx(fx, (player.origin[0], player.origin[1], level.back2uo_mapdimo_centerz));
					}
					else
					{
						playfx(fx, (player.origin[0], player.origin[1], level.back2uo_mapdimo_zMax));
					}

					// Spread the effect spawns over several frames.
					wait 0.12;
				}
			}

			// Higher strength and intensity = shorter pause = denser weather.
			wait (2 / back2uo_weather_curstr(level.back2uo_weatherfx_strength, game["weather_level"]));
		}

		// First pass done: stop the per-player startup weather (back2uo_weather_startup).
		if(isdefined(level.rain_startup) && level.rain_startup == true) level.rain_startup = false;

		wait 0.1;
	}
}
