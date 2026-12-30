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
	back2uo_weathercontrol.
	Admin entry point: back2uo_weather_force.
	Cvars/flags: game["back2uo_weatherfx_enable"], game["back2uo_rainfx_enable"], game["back2uo_snowfx_enable"],
	game["back2uo_thunderfx_enable"], game["back2uo_rainfog_enable"], level.back2uo_weatherfx_strength,
	level.back2uo_weatherfx_max, level.back2uo_weatherfx_random, level.back2uo_weather_clear, level.back2uo_weather_duration,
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
	thread back2uo_weathersound_control();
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
back2uo_weather_rate

Amount of rain or snow per player for the current intensity. Independent of the player count.
Params: art - "rain" or "snow"
        strength - level.back2uo_weatherfx_strength (1 - 100)
        weather_level - intensity 0 - 1
        max_rate - level.back2uo_weatherfx_max (drops per second; snow gets a fifth of it)
Returns: drops or flakes per second. Rain: 50 (strength 1), 500 (30), 1800 (100).
         Snow: 40 (strength 1), 120 (30), 250 (100).
=============
*/
back2uo_weather_rate(art, strength, weather_level, max_rate)
{
	s = strength * weather_level;
	if(s < 1) s = 1;
	if(s > 100) s = 100;

	low = 50;
	mid = 500;
	high = 1800;

	if(art == "snow")
	{
		low = 40;
		mid = 120;
		high = 250;
		max_rate = max_rate / 5.0;
	}

	if(s <= 30) rate = low + (mid - low) * (s - 1) / 29.0;
	else rate = mid + (high - mid) * (s - 30) / 70.0;

	if(rate > max_rate) rate = max_rate;
	return rate;
}

/*
=============
back2uo_weather_stage

Effect for an amount of rain or snow (key into level.back2uo_effect).
Params: art - "rain" or "snow"
        rate - drops or flakes per second
Returns: "rain_light", "rain", "rain_heavy" or "snow"
=============
*/
back2uo_weather_stage(art, rate)
{
	if(art == "snow")
		return "snow";

	if(rate <= 150) return "rain_light";
	if(rate <= 700) return "rain";
	return "rain_heavy";
}

/*
=============
back2uo_weather_interval

Pause between two effects above the same player. The counts are the "count" values of the
.efx files; keep both in step.
Params: stage - see back2uo_weather_stage
        rate - drops or flakes per second
Returns: seconds
=============
*/
back2uo_weather_interval(stage, rate)
{
	switch(stage)
	{
	case "rain_light":
		count = 25;
		break;
	case "rain":
		count = 80;
		break;
	case "rain_heavy":
		count = 250;
		break;
	default:
		count = 40;
		break;
	}

	return count / (rate * 1.0);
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
back2uo_rain_height

Height for the rain effect above a player. The drops of fx/back2uo/rain*.efx only live 800 ms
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
back2uo_weather_height

Height of the rain or snow effect above a position.
Rain: see back2uo_rain_height. Snow: the map's middle height, or the map ceiling for players
above it (so it is not spawned above roofs of lower areas). Needs the map bounds, which are
set a few seconds after the round start.
Params: art - "rain" or "snow"
        pos - player origin
Returns: z of the effect
=============
*/
back2uo_weather_height(art, pos)
{
	if(art == "rain") return back2uo_rain_height(pos);

	if(pos[2] < level.back2uo_mapdimo_centerz) return level.back2uo_mapdimo_centerz;
	return level.back2uo_mapdimo_zMax;
}

/*
=============
back2uo_weather_wants

True if weather has to be drawn for this player. zk_libcod shows the effects of a player only
to this player and to everybody who spectates him or sees his killcam, so:
- following spectators and killcams get the weather of the player they watch
- bots get weather only while somebody may watch them
Called on: self = player
Params: watched - true while a human player is dead or spectating
Returns: true or false
=============
*/
back2uo_weather_wants(watched)
{
	if(!isdefined(self.sessionstate) || self.sessionstate == "intermission") return false;

	if(self.sessionstate == "spectator")
	{
		// Without zk_libcod the weather of the living players is visible to everybody.
		if(!back2uo\_back2uo_libcod::back2uo_libcod_active()) return false;
		if(isdefined(self.spectatorclient) && self.spectatorclient != -1) return false;
		return true;
	}

	if(!watched && back2uo\_back2uo_libcod::back2uo_libcod_active() && self back2uo\_back2uo_libcod::back2uo_libcod_isbot()) return false;

	return true;
}

/*
=============
back2uo_weather_watched

True while a human player is not playing, so he may watch a bot.
Params: players - all players
Returns: true or false
=============
*/
back2uo_weather_watched(players)
{
	for(i = 0; i < players.size; i++)
	{
		if(!isdefined(players[i]) || !isdefined(players[i].sessionstate)) continue;
		if(players[i].sessionstate == "playing") continue;
		if(!players[i] back2uo\_back2uo_libcod::back2uo_libcod_isbot()) return true;
	}

	return false;
}

/*
=============
back2uo_weatherdraw

Drawing loop. While the cycle has weather, every player gets the rain/snow effect above him at
his own pace (self.back2uo_weather_next), so the density does not depend on the player count.
Amount, effect and pace follow back2uo_weatherfx_str and the intensity (back2uo_weather_rate,
back2uo_weather_stage, back2uo_weather_interval).
With zk_libcod only the player himself sees his effects. Without it everybody nearby does, so
players within 300 units share one effect.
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

	private_fx = back2uo\_back2uo_libcod::back2uo_libcod_active();

	for(;;)
	{
		wait 0.05;

		art = game["weather_art"];

		if(!isdefined(art) || game["weather_level"] <= 0)
		{
			wait 0.5;
			continue;
		}

		// Snow is placed by the map bounds (set a few seconds after the round start).
		if(art == "snow" && (!isdefined(level.back2uo_mapdimo_zMax) || !isdefined(level.back2uo_mapdimo_centerz)))
		{
			wait 0.5;
			continue;
		}

		rate = back2uo_weather_rate(art, level.back2uo_weatherfx_strength, game["weather_level"], level.back2uo_weatherfx_max);
		stage = back2uo_weather_stage(art, rate);
		interval = int(back2uo_weather_interval(stage, rate) * 1000);

		if(!isdefined(level.back2uo_effect[stage])) continue;

		fx = level.back2uo_effect[stage];
		players = getentarray("player", "classname");
		watched = back2uo_weather_watched(players);
		now = getTime();

		for(i = 0; i < players.size; i++)
		{
			player = players[i];

			// A next time far ahead is left over from thinner weather.
			if(isdefined(player.back2uo_weather_next) && player.back2uo_weather_next > now && player.back2uo_weather_next <= now + interval) continue;
			if(!(player back2uo_weather_wants(watched))) continue;

			// First effect: random offset, so the players do not all draw in the same frame.
			if(!isdefined(player.back2uo_weather_next))
			{
				player.back2uo_weather_next = now + randomInt(interval + 1);
				continue;
			}

			// Keep the pace over uneven frames, but do not catch up after a pause.
			player.back2uo_weather_next = player.back2uo_weather_next + interval;
			if(player.back2uo_weather_next <= now || player.back2uo_weather_next > now + interval) player.back2uo_weather_next = now + interval;

			pos = (player.origin[0], player.origin[1], back2uo_weather_height(art, player.origin));
			player back2uo\_back2uo_libcod::back2uo_libcod_playfxforplayer(fx, pos);

			if(private_fx) continue;

			for(j = i + 1; j < players.size; j++)
			{
				if(distance(players[j].origin, player.origin) < 300) players[j].back2uo_weather_next = now + interval;
			}
		}
	}
}

// ---- Rain and wind sounds that follow the weather ----
// 6 s pieces (fade in/out over 1 s), a new one every 5 s overlapping the last, played per player;
// rain is muffled under a roof. Flag: game["back2uo_weathersound_enable"].

/*
=============
back2uo_weathersound_control

Plays the next piece of rain and wind for every human player every 5 seconds.
Called on: level
=============
*/
back2uo_weathersound_control()
{
	if(!game["back2uo_weathersound_enable"]) return;

	level endon("back2uo_killthreads");

	for(;;)
	{
		if(!isdefined(game["weather_art"]) || game["weather_level"] <= 0)
		{
			wait 0.5;
			continue;
		}

		storm = (isdefined(game["weather_storm"]) && game["weather_storm"]);
		rain = back2uo_weathersound_rain(game["weather_art"], level.back2uo_weatherfx_strength * game["weather_level"]);
		wind = back2uo_weathersound_wind(game["weather_art"], level.back2uo_weatherfx_strength * game["weather_level"], storm);

		players = getentarray("player", "classname");

		for(i = 0; i < players.size; i++)
		{
			if(players[i] back2uo\_back2uo_libcod::back2uo_libcod_isbot()) continue;

			if(isdefined(rain))
			{
				alias = rain;
				if(back2uo_weathersound_roof(players[i].origin)) alias = rain + "_roof";
				players[i] back2uo\_back2uo_sounds::back2uo_playlocalsound(alias);
			}

			if(isdefined(wind)) players[i] back2uo\_back2uo_sounds::back2uo_playlocalsound(wind);
		}

		wait 5;
	}
}

/*
=============
back2uo_weathersound_rain

Rain sound alias for a strength.
Params: art - "rain" or "snow"
        s - back2uo_weatherfx_str scaled by the intensity (0 - 100)
Returns: alias or undefined (snow makes no sound)
=============
*/
back2uo_weathersound_rain(art, s)
{
	if(art != "rain") return undefined;

	if(s < 12) return "back2uo_rain_light";
	if(s < 45) return "back2uo_rain_medium";
	return "back2uo_rain_heavy";
}

/*
=============
back2uo_weathersound_wind

Wind sound alias for a strength. Wind blows during storms and snow, and in very strong rain.
Params: art - "rain" or "snow"
        s - back2uo_weatherfx_str scaled by the intensity (0 - 100)
        storm - true during a storm
Returns: alias or undefined (no wind)
=============
*/
back2uo_weathersound_wind(art, s, storm)
{
	if(art == "rain" && !storm && s < 60) return undefined;

	if(s < 45) return "back2uo_wind_light";
	return "back2uo_wind_heavy";
}

/*
=============
back2uo_weathersound_roof

True if something other than the sky is above the position.
Params: pos - player origin
Returns: true or false
=============
*/
back2uo_weathersound_roof(pos)
{
	trace = bulletTrace(pos + (0, 0, 60), pos + (0, 0, 80000), false, undefined);

	return (trace["fraction"] != 1 && trace["surfacetype"] != "default");
}
