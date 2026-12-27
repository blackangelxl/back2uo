/*
	Back2Uo v2.1 - tests for the rage mode trigger (test build only)

	back2uo\_back2uo_rage: death times in the window, death count, cooldown, the damage scale, the
	enemy check and the melee passthrough. The effects (sprint, reload, screen, scream, the melee
	throw) need a real player and are not tested here.
*/

/*
=============
run

Runs all rage mode tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("rage");

	if(!game["back2uo_rage_enable"])
	{
		back2uo\test\_assert::skip("rage", "back2uo_rage_active is 0");
		return;
	}

	// Fixed settings for the tests, restored at the end
	saved_deaths = level.back2uo_rage_deaths;
	saved_window = level.back2uo_rage_window;
	saved_cooldown = level.back2uo_rage_cooldown;
	saved_damage = level.back2uo_rage_damage;

	level.back2uo_rage_deaths = 3;
	level.back2uo_rage_window = 120;
	level.back2uo_rage_cooldown = 180;
	level.back2uo_rage_damage = 70;

	test_recentdeaths();
	test_qualifies();
	test_damage();
	test_enemies();
	test_melee();
	test_extendedend();

	level.back2uo_rage_deaths = saved_deaths;
	level.back2uo_rage_window = saved_window;
	level.back2uo_rage_cooldown = saved_cooldown;
	level.back2uo_rage_damage = saved_damage;
}

/*
=============
test_recentdeaths

Only times within the window and not in the future are kept.
=============
*/
test_recentdeaths()
{
	list = [];
	list[0] = 1000;
	list[1] = 50000;
	list[2] = 130000;
	list[3] = 999999;

	got = back2uo\_back2uo_rage::back2uo_rage_recentdeaths(list, 140000, 120000);
	back2uo\test\_assert::assert_eq("recentdeaths count", got.size, 2);
	back2uo\test\_assert::assert_eq("recentdeaths first", got[0], 50000);

	got = back2uo\_back2uo_rage::back2uo_rage_recentdeaths(undefined, 140000, 120000);
	back2uo\test\_assert::assert_eq("recentdeaths undefined", got.size, 0);
}

/*
=============
test_qualifies

Three deaths in 120 s start a rage, two do not; a rage 100 s ago blocks the next one.
=============
*/
test_qualifies()
{
	now = 600000;

	deaths = [];
	deaths[0] = now - 100000;
	deaths[1] = now - 50000;

	back2uo\test\_assert::assert_eq("qualifies 2 deaths", back2uo\_back2uo_rage::back2uo_rage_qualifies(deaths, undefined, now), false);

	deaths[2] = now - 1000;
	back2uo\test\_assert::assert_eq("qualifies 3 deaths", back2uo\_back2uo_rage::back2uo_rage_qualifies(deaths, undefined, now), true);
	back2uo\test\_assert::assert_eq("qualifies cooldown", back2uo\_back2uo_rage::back2uo_rage_qualifies(deaths, now - 100000, now), false);
	back2uo\test\_assert::assert_eq("qualifies after cooldown", back2uo\_back2uo_rage::back2uo_rage_qualifies(deaths, now - 200000, now), true);

	deaths[0] = now - 130000;
	back2uo\test\_assert::assert_eq("qualifies old death", back2uo\_back2uo_rage::back2uo_rage_qualifies(deaths, undefined, now), false);

	// back2uo_rage_deaths 0: every spawn, also without any death
	level.back2uo_rage_deaths = 0;
	back2uo\test\_assert::assert_eq("qualifies 0 deaths", back2uo\_back2uo_rage::back2uo_rage_qualifies(undefined, undefined, now), true);
	level.back2uo_rage_deaths = 3;
}

/*
=============
test_damage

70 % damage during a rage, at least 1; full damage otherwise. A struct stands in for the
player (only the field self.back2uo_rage is read).
=============
*/
test_damage()
{
	ent = spawnstruct();

	back2uo\test\_assert::assert_eq("damage no rage", ent back2uo\_back2uo_rage::back2uo_rage_damage(100), 100);

	ent.back2uo_rage = true;
	back2uo\test\_assert::assert_eq("damage rage", ent back2uo\_back2uo_rage::back2uo_rage_damage(100), 70);
	back2uo\test\_assert::assert_eq("damage rage min", ent back2uo\_back2uo_rage::back2uo_rage_damage(1), 1);
}

/*
=============
test_enemies

Different teams are enemies, the same team is not (in dm everyone is an enemy), unknown teams count
as enemies.
=============
*/
test_enemies()
{
	a = spawnstruct();
	b = spawnstruct();
	a.pers = [];
	b.pers = [];
	a.pers["team"] = "axis";
	b.pers["team"] = "allies";

	back2uo\test\_assert::assert_eq("enemies teams", back2uo\_back2uo_rage::back2uo_rage_enemies(a, b), true);

	b.pers["team"] = "axis";
	back2uo\test\_assert::assert_eq("enemies same team", back2uo\_back2uo_rage::back2uo_rage_enemies(a, b), getcvar("g_gametype") == "dm");

	b.pers = [];
	back2uo\test\_assert::assert_eq("enemies unknown team", back2uo\_back2uo_rage::back2uo_rage_enemies(a, b), true);
}

/*
=============
test_melee

Only a melee hit of a raging player changes the damage: other means of death and attackers that
are no player keep the damage. Structs stand in for the players (isPlayer is false for them).
=============
*/
test_melee()
{
	victim = spawnstruct();
	attacker = spawnstruct();
	attacker.back2uo_rage = true;

	back2uo\test\_assert::assert_eq("melee no player", victim back2uo\_back2uo_rage::back2uo_rage_melee(attacker, attacker, 100, 0, "MOD_MELEE", "kar98k_mp", (1, 0, 0), "torso_upper"), 100);
	back2uo\test\_assert::assert_eq("melee bullet", victim back2uo\_back2uo_rage::back2uo_rage_melee(attacker, attacker, 100, 0, "MOD_RIFLE_BULLET", "kar98k_mp", (1, 0, 0), "torso_upper"), 100);
	back2uo\test\_assert::assert_eq("melee undefined mod", victim back2uo\_back2uo_rage::back2uo_rage_melee(attacker, attacker, 100, 0, undefined, "kar98k_mp", (1, 0, 0), "torso_upper"), 100);
}

/*
=============
test_extendedend

A kill adds time up to the longest duration; max 0 is no limit, a small max never shortens.
=============
*/
test_extendedend()
{
	back2uo\test\_assert::assert_eq("extend adds", back2uo\_back2uo_rage::back2uo_rage_extendedend(30000, 10000, 5000, 40000), 35000);
	back2uo\test\_assert::assert_eq("extend capped", back2uo\_back2uo_rage::back2uo_rage_extendedend(48000, 10000, 5000, 40000), 50000);
	back2uo\test\_assert::assert_eq("extend no limit", back2uo\_back2uo_rage::back2uo_rage_extendedend(48000, 10000, 5000, 0), 53000);
	back2uo\test\_assert::assert_eq("extend never shortens", back2uo\_back2uo_rage::back2uo_rage_extendedend(30000, 10000, 5000, 10000), 30000);
}
