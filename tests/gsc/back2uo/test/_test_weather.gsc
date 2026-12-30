/*
	Back2Uo v2.1 - tests for back2uo\weatherfx\_back2uo_weather.gsc (test build only):
	weather cycle, rain fog and rain height.

	The drops only live 800 ms, so the rain must start within reach of the player on every map.
	Checked from all spawnpoints of the current map; use run_tests.py --map for another map.
	Whether the weather looks right needs a game client.
*/

/*
=============
run

Runs all weather tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("weather");

	test_rain_height();
	test_rainfog_density();
	test_phase_next();
	test_weather_level();
	test_randtime();
	test_rate();
	test_weather_force();
}

/*
=============
test_rainfog_density

back2uo_rainfog_density(): 0.0002 (strength 1) to 0.0007 (strength 100), rising with the
strength, clamped outside 1 - 100.
=============
*/
test_rainfog_density()
{
	back2uo\test\_assert::assert_eq("fog density strength 1", back2uo\weatherfx\_back2uo_weather::back2uo_rainfog_density(1), 0.0002);
	back2uo\test\_assert::assert_eq("fog density strength 100", back2uo\weatherfx\_back2uo_weather::back2uo_rainfog_density(100), 0.0007);
	back2uo\test\_assert::assert_eq("fog density clamped above 100", back2uo\weatherfx\_back2uo_weather::back2uo_rainfog_density(500), 0.0007);
	back2uo\test\_assert::assert_eq("fog density clamped below 1", back2uo\weatherfx\_back2uo_weather::back2uo_rainfog_density(0), 0.0002);

	bad = 0;
	last = 0;
	for(s = 1; s <= 100; s++)
	{
		d = back2uo\weatherfx\_back2uo_weather::back2uo_rainfog_density(s);
		if(d < last) bad++;
		last = d;
	}
	back2uo\test\_assert::assert_eq("fog density rises with strength", bad, 0);
}

/*
=============
test_phase_next

back2uo_weather_phase_next(): clear -> rise on a hit roll, clear -> clear on a miss or a
disabled weather type, then rise -> full -> fall -> clear.
=============
*/
test_phase_next()
{
	back2uo\test\_assert::assert_eq("clear, roll hits", back2uo\weatherfx\_back2uo_weather::back2uo_weather_phase_next("clear", 19, 20, true), "rise");
	back2uo\test\_assert::assert_eq("clear, roll misses", back2uo\weatherfx\_back2uo_weather::back2uo_weather_phase_next("clear", 20, 20, true), "clear");
	back2uo\test\_assert::assert_eq("clear, type disabled", back2uo\weatherfx\_back2uo_weather::back2uo_weather_phase_next("clear", 0, 100, false), "clear");
	back2uo\test\_assert::assert_eq("rise -> full", back2uo\weatherfx\_back2uo_weather::back2uo_weather_phase_next("rise", 99, 0, false), "full");
	back2uo\test\_assert::assert_eq("full -> fall", back2uo\weatherfx\_back2uo_weather::back2uo_weather_phase_next("full", 99, 0, false), "fall");
	back2uo\test\_assert::assert_eq("fall -> clear", back2uo\weatherfx\_back2uo_weather::back2uo_weather_phase_next("fall", 0, 100, true), "clear");
}

/*
=============
test_weather_level

back2uo_weather_level(): 0 when clear, 1 when full, rise goes 0 -> 1 and fall 1 -> 0 over the phase.
=============
*/
test_weather_level()
{
	back2uo\test\_assert::assert_eq("level clear", back2uo\weatherfx\_back2uo_weather::back2uo_weather_level("clear", 50, 100), 0);
	back2uo\test\_assert::assert_eq("level full", back2uo\weatherfx\_back2uo_weather::back2uo_weather_level("full", 50, 100), 1);
	back2uo\test\_assert::assert_eq("level rise start", back2uo\weatherfx\_back2uo_weather::back2uo_weather_level("rise", 100, 100), 0);
	back2uo\test\_assert::assert_eq("level rise half", back2uo\weatherfx\_back2uo_weather::back2uo_weather_level("rise", 50, 100), 0.5);
	back2uo\test\_assert::assert_eq("level rise end", back2uo\weatherfx\_back2uo_weather::back2uo_weather_level("rise", 0, 100), 1);
	back2uo\test\_assert::assert_eq("level fall start", back2uo\weatherfx\_back2uo_weather::back2uo_weather_level("fall", 100, 100), 1);
	back2uo\test\_assert::assert_eq("level fall end", back2uo\weatherfx\_back2uo_weather::back2uo_weather_level("fall", 0, 100), 0);
	back2uo\test\_assert::assert_eq("level total 0", back2uo\weatherfx\_back2uo_weather::back2uo_weather_level("rise", 0, 0), 0);
}

/*
=============
test_randtime

back2uo_weather_randtime(): 50 - 150 % of the average, at least 10 seconds.
=============
*/
test_randtime()
{
	bad = 0;
	for(i = 0; i < 200; i++)
	{
		t = back2uo\weatherfx\_back2uo_weather::back2uo_weather_randtime(300);
		if(t < 150 || t > 450) bad++;
	}
	back2uo\test\_assert::assert_eq("randtime 300 within 150 - 450", bad, 0);

	bad = 0;
	for(i = 0; i < 50; i++)
	{
		if(back2uo\weatherfx\_back2uo_weather::back2uo_weather_randtime(4) < 10) bad++;
	}
	back2uo\test\_assert::assert_eq("randtime at least 10", bad, 0);
}

/*
=============
test_rate

back2uo_weather_rate(): grows with strength and intensity, never above the limit.
back2uo_weather_stage() / back2uo_weather_interval(): every rate has a loaded effect and a pace
the drawing loop can keep (0.1 - 1 second).
=============
*/
test_rate()
{
	back2uo\test\_assert::assert_true("rain rate strength 1", back2uo_test_near(back2uo\weatherfx\_back2uo_weather::back2uo_weather_rate("rain", 1, 1, 1800), 50));
	back2uo\test\_assert::assert_true("rain rate strength 30", back2uo_test_near(back2uo\weatherfx\_back2uo_weather::back2uo_weather_rate("rain", 30, 1, 1800), 500));
	back2uo\test\_assert::assert_true("rain rate strength 100", back2uo_test_near(back2uo\weatherfx\_back2uo_weather::back2uo_weather_rate("rain", 100, 1, 1800), 1800));
	back2uo\test\_assert::assert_true("rain rate limited", back2uo_test_near(back2uo\weatherfx\_back2uo_weather::back2uo_weather_rate("rain", 100, 1, 400), 400));
	back2uo\test\_assert::assert_true("snow rate strength 100", back2uo_test_near(back2uo\weatherfx\_back2uo_weather::back2uo_weather_rate("snow", 100, 1, 1800), 250));
	back2uo\test\_assert::assert_true("snow rate limited", back2uo_test_near(back2uo\weatherfx\_back2uo_weather::back2uo_weather_rate("snow", 100, 1, 500), 100));
	back2uo\test\_assert::assert_eq("stage drizzle", back2uo\weatherfx\_back2uo_weather::back2uo_weather_stage("rain", 50), "rain_light");
	back2uo\test\_assert::assert_eq("stage rain", back2uo\weatherfx\_back2uo_weather::back2uo_weather_stage("rain", 300), "rain");
	back2uo\test\_assert::assert_eq("stage downpour", back2uo\weatherfx\_back2uo_weather::back2uo_weather_stage("rain", 1800), "rain_heavy");
	back2uo\test\_assert::assert_eq("stage snow", back2uo\weatherfx\_back2uo_weather::back2uo_weather_stage("snow", 120), "snow");

	arts[0] = "rain";
	arts[1] = "snow";
	bad_pace = 0;
	bad_fx = 0;
	bad_order = 0;

	for(a = 0; a < arts.size; a++)
	{
		last = 0;
		for(s = 1; s <= 100; s++)
		{
			rate = back2uo\weatherfx\_back2uo_weather::back2uo_weather_rate(arts[a], s, 1, 1800);
			stage = back2uo\weatherfx\_back2uo_weather::back2uo_weather_stage(arts[a], rate);
			pause = back2uo\weatherfx\_back2uo_weather::back2uo_weather_interval(stage, rate);

			if(rate < last) bad_order++;
			if(pause < 0.1 || pause > 1.01) bad_pace++;
			if(!isdefined(level.back2uo_effect[stage])) bad_fx++;
			last = rate;
		}
	}

	back2uo\test\_assert::assert_eq("rate rises with strength", bad_order, 0);
	back2uo\test\_assert::assert_eq("pace within 0.1 - 1 s", bad_pace, 0);
	back2uo\test\_assert::assert_eq("every stage has an effect", bad_fx, 0);
}

/*
=============
back2uo_test_near

True if two numbers differ by less than 0.5.
=============
*/
back2uo_test_near(got, want)
{
	diff = got - want;
	return (diff < 0.5 && diff > -0.5);
}

/*
=============
test_weather_force

back2uo_weather_force(): rain starts full at once (with fog and the matching icon), clear
ends weather, storm and fog. Restores the cycle state afterwards.
=============
*/
test_weather_force()
{
	if(!game["back2uo_weatherfx_enable"] || !game["back2uo_rainfx_enable"] || !isdefined(game["weather_phase"]))
	{
		back2uo\test\_assert::skip("weather force", "weather or rain disabled");
		return;
	}

	saved_phase = game["weather_phase"];
	saved_left = game["weather_left"];
	saved_total = game["weather_total"];
	saved_art = game["weather_art"];
	saved_storm = game["weather_storm"];
	saved_level = game["weather_level"];

	back2uo\weatherfx\_back2uo_weather::back2uo_weather_force("rain");
	back2uo\test\_assert::assert_eq("force rain phase", game["weather_phase"], "full");
	back2uo\test\_assert::assert_eq("force rain art", game["weather_art"], "rain");
	back2uo\test\_assert::assert_eq("force rain level mirror", level.back2uo_weatherart, "rain");
	back2uo\test\_assert::assert_eq("force rain intensity", game["weather_level"], 1);

	icon = "rain";
	if(game["weather_storm"]) icon = "thunder";
	back2uo\test\_assert::assert_eq("force rain icon", back2uo\weatherfx\_back2uo_weather::back2uo_weather_iconkey(), icon);
	back2uo\test\_assert::assert_eq("force rain stormy", back2uo\weatherfx\_back2uo_weather::back2uo_weather_stormy(), game["weather_storm"]);

	if(game["back2uo_rainfog_enable"])
		back2uo\test\_assert::assert_true("force rain fog on", isdefined(level.back2uo_rainfog_density));

	back2uo\weatherfx\_back2uo_weather::back2uo_weather_force(undefined);
	back2uo\test\_assert::assert_eq("force clear phase", game["weather_phase"], "clear");
	back2uo\test\_assert::assert_true("force clear art", !isdefined(game["weather_art"]));
	back2uo\test\_assert::assert_eq("force clear intensity", game["weather_level"], 0);
	back2uo\test\_assert::assert_eq("force clear icon", back2uo\weatherfx\_back2uo_weather::back2uo_weather_iconkey(), "none");
	back2uo\test\_assert::assert_true("force clear no storm", !back2uo\weatherfx\_back2uo_weather::back2uo_weather_stormy());
	back2uo\test\_assert::assert_true("force clear fog off", !isdefined(level.back2uo_rainfog_density));

	game["weather_phase"] = saved_phase;
	game["weather_left"] = saved_left;
	game["weather_total"] = saved_total;
	game["weather_art"] = saved_art;
	game["weather_storm"] = saved_storm;
	game["weather_level"] = saved_level;
	level.back2uo_weatherart = saved_art;
	back2uo\weatherfx\_back2uo_weather::back2uo_rainfog_update(0);
}

/*
=============
test_rain_height

back2uo_rain_height() from every spawnpoint: under open sky within reach of the player and
below the sky, under a roof above that roof.
=============
*/
test_rain_height()
{
	classes[0] = "mp_dm_spawn";
	classes[1] = "mp_tdm_spawn";
	classes[2] = "mp_ctf_spawn_allied";
	classes[3] = "mp_ctf_spawn_axis";
	classes[4] = "mp_sd_spawn_attacker";
	classes[5] = "mp_sd_spawn_defender";

	open_total = 0;
	open_bad = 0;
	roof_total = 0;
	roof_bad = 0;

	for(c = 0; c < classes.size; c++)
	{
		spawns = getentarray(classes[c], "classname");

		for(i = 0; i < spawns.size; i++)
		{
			pos = spawns[i].origin;
			rain_z = back2uo\weatherfx\_back2uo_weather::back2uo_rain_height(pos);
			trace = bulletTrace(pos + (0, 0, 60), pos + (0, 0, 80000), false, undefined);

			if(trace["fraction"] == 1 || trace["surfacetype"] == "default")
			{
				open_total++;

				drop = rain_z - pos[2];
				if(drop < 72 || drop > 600) open_bad++;
				else if(trace["fraction"] != 1 && rain_z >= trace["position"][2]) open_bad++;
			}
			else
			{
				roof_total++;

				if(rain_z <= trace["position"][2]) roof_bad++;
			}
		}
	}

	if(open_total == 0)
	{
		back2uo\test\_assert::skip("rain height", "no spawnpoint under open sky");
		return;
	}

	back2uo\test\_assert::assert_eq("rain within reach under open sky (" + open_total + " spawnpoints)", open_bad, 0);
	back2uo\test\_assert::assert_eq("rain above the roof (" + roof_total + " spawnpoints)", roof_bad, 0);
}
