/*
	Back2Uo v2.1 - tests for the rank system in back2uo\hud\_back2uo_ranking.gsc (test build only)

	Every test puts changed level values back.
*/

/*
=============
run

Runs all ranking tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("ranking");

	test_getrank();
	test_getrank_extra();
	test_loadout_cvars();
	test_binocular_rankblocked();
	test_binocular_icon_value();
}

/*
=============
test_getrank

back2uo_ranking_getrank(): score below level 2 is rank 1, each threshold starts the next rank.
=============
*/
test_getrank()
{
	saved = back2uo_ranking_save();

	level.back2uo_ranking_level2 = 10;
	level.back2uo_ranking_level3 = 20;
	level.back2uo_ranking_level4 = 30;
	level.back2uo_ranking_level5 = 40;
	level.back2uo_rankextra_active = 0;

	back2uo\test\_assert::assert_eq("getrank negative score", back2uo\hud\_back2uo_ranking::back2uo_ranking_getrank(-5), 1);
	back2uo\test\_assert::assert_eq("getrank 0", back2uo\hud\_back2uo_ranking::back2uo_ranking_getrank(0), 1);
	back2uo\test\_assert::assert_eq("getrank 9", back2uo\hud\_back2uo_ranking::back2uo_ranking_getrank(9), 1);
	back2uo\test\_assert::assert_eq("getrank 10", back2uo\hud\_back2uo_ranking::back2uo_ranking_getrank(10), 2);
	back2uo\test\_assert::assert_eq("getrank 20", back2uo\hud\_back2uo_ranking::back2uo_ranking_getrank(20), 3);
	back2uo\test\_assert::assert_eq("getrank 39", back2uo\hud\_back2uo_ranking::back2uo_ranking_getrank(39), 4);
	back2uo\test\_assert::assert_eq("getrank 40", back2uo\hud\_back2uo_ranking::back2uo_ranking_getrank(40), 5);
	back2uo\test\_assert::assert_eq("getrank 100 without extra ranks", back2uo\hud\_back2uo_ranking::back2uo_ranking_getrank(100), 5);

	back2uo_ranking_restore(saved);
}

/*
=============
test_getrank_extra

With back2uo_rang_overlv_active one extra rank every level.back2uo_ranking_lvextra points above level 5.
=============
*/
test_getrank_extra()
{
	saved = back2uo_ranking_save();

	level.back2uo_ranking_level2 = 10;
	level.back2uo_ranking_level3 = 20;
	level.back2uo_ranking_level4 = 30;
	level.back2uo_ranking_level5 = 40;
	level.back2uo_rankextra_active = 1;
	level.back2uo_ranking_lvextra = 10;

	back2uo\test\_assert::assert_eq("getrank extra 49", back2uo\hud\_back2uo_ranking::back2uo_ranking_getrank(49), 5);
	back2uo\test\_assert::assert_eq("getrank extra 50", back2uo\hud\_back2uo_ranking::back2uo_ranking_getrank(50), 6);
	back2uo\test\_assert::assert_eq("getrank extra 75", back2uo\hud\_back2uo_ranking::back2uo_ranking_getrank(75), 8);

	back2uo_ranking_restore(saved);
}

/*
=============
test_loadout_cvars

The rank loadout arrays hold the back2uo_rank<n>_* cvars for rank 1 to 5.
=============
*/
test_loadout_cvars()
{
	for(i = 1; i <= 5; i++)
	{
		back2uo\test\_assert::assert_eq("rank" + i + " primags", level.back2uo_rank_primags[i], getcvarint("back2uo_rank" + i + "_primags"));
		back2uo\test\_assert::assert_eq("rank" + i + " pistolmags", level.back2uo_rank_pistolmags[i], getcvarint("back2uo_rank" + i + "_pistolmags"));
		back2uo\test\_assert::assert_eq("rank" + i + " frags", level.back2uo_rank_frags[i], getcvarint("back2uo_rank" + i + "_frags"));
		back2uo\test\_assert::assert_eq("rank" + i + " smokes", level.back2uo_rank_smokes[i], getcvarint("back2uo_rank" + i + "_smokes"));
		back2uo\test\_assert::assert_eq("rank" + i + " satchels", level.back2uo_rank_satchels[i], getcvarint("back2uo_rank" + i + "_satchels"));
	}
}

/*
=============
test_binocular_rankblocked

back2uo_binocular_rankblocked(): locked until unlocked; the rank unlocks only on spawn, an
unused artillery strike unlocks at once; once unlocked it stays unlocked (self.pers). Never
locked with onrang 0 or binoculars not allowed.
=============
*/
test_binocular_rankblocked()
{
	saved_onrank = level.back2uo_binocular_onrank;
	saved_allow = level.back2uo_binocular_allow;
	saved_art = game["back2uo_artilleryfx_enable"];

	level.back2uo_binocular_allow = 1;
	level.back2uo_binocular_onrank = 4;
	game["back2uo_artilleryfx_enable"] = 1;

	// Rank: only on spawn
	s = spawnstruct();
	s.pers = [];
	back2uo\test\_assert::assert_eq("bino rank 3 spawn locked", s back2uo\hud\_back2uo_binocular::back2uo_binocular_rankblocked(3, true), true);
	back2uo\test\_assert::assert_eq("bino rank 4 tick still locked", s back2uo\hud\_back2uo_binocular::back2uo_binocular_rankblocked(4, false), true);
	back2uo\test\_assert::assert_eq("bino rank 4 spawn free", s back2uo\hud\_back2uo_binocular::back2uo_binocular_rankblocked(4, true), false);
	back2uo\test\_assert::assert_eq("bino stays free after rank down", s back2uo\hud\_back2uo_binocular::back2uo_binocular_rankblocked(1, false), false);
	back2uo\test\_assert::assert_eq("bino stays free on spawn", s back2uo\hud\_back2uo_binocular::back2uo_binocular_rankblocked(1, true), false);

	// Artillery: at once, stays after the strike is used
	s = spawnstruct();
	s.pers = [];
	s.pers["artillery_save"] = true;
	back2uo\test\_assert::assert_eq("bino free with artillery", s back2uo\hud\_back2uo_binocular::back2uo_binocular_rankblocked(1, false), false);
	s.pers["artillery_save"] = undefined;
	back2uo\test\_assert::assert_eq("bino stays free after strike used", s back2uo\hud\_back2uo_binocular::back2uo_binocular_rankblocked(1, false), false);

	s = spawnstruct();
	s.pers = [];
	s.pers["artillery_save"] = true;
	game["back2uo_artilleryfx_enable"] = 0;
	back2uo\test\_assert::assert_eq("bino locked, artillery off", s back2uo\hud\_back2uo_binocular::back2uo_binocular_rankblocked(1, false), true);
	game["back2uo_artilleryfx_enable"] = 1;

	// Always free
	s = spawnstruct();
	s.pers = [];
	level.back2uo_binocular_onrank = 0;
	back2uo\test\_assert::assert_eq("bino onrank 0 free", s back2uo\hud\_back2uo_binocular::back2uo_binocular_rankblocked(1, false), false);

	level.back2uo_binocular_onrank = 4;
	level.back2uo_binocular_allow = 0;
	back2uo\test\_assert::assert_eq("bino not allowed free", s back2uo\hud\_back2uo_binocular::back2uo_binocular_rankblocked(1, false), false);

	level.back2uo_binocular_onrank = saved_onrank;
	level.back2uo_binocular_allow = saved_allow;
	game["back2uo_artilleryfx_enable"] = saved_art;
}

/*
=============
test_binocular_icon_value

back2uo_binocular_icon_value(): hidden while locked (only with zk_libcod) or not allowed,
otherwise "1" with an unused artillery strike, else "0".
=============
*/
test_binocular_icon_value()
{
	saved_allow = level.back2uo_binocular_allow;
	saved_art = game["back2uo_artilleryfx_enable"];

	level.back2uo_binocular_allow = 1;
	game["back2uo_artilleryfx_enable"] = 1;

	s = spawnstruct();
	s.pers = [];
	locked = "0";
	if(back2uo\_back2uo_libcod::back2uo_libcod_active()) locked = "";
	back2uo\test\_assert::assert_eq("bino icon locked", s back2uo\hud\_back2uo_binocular::back2uo_binocular_icon_value(true), locked);
	back2uo\test\_assert::assert_eq("bino icon no artillery", s back2uo\hud\_back2uo_binocular::back2uo_binocular_icon_value(false), "0");

	s.pers["artillery_save"] = true;
	back2uo\test\_assert::assert_eq("bino icon artillery", s back2uo\hud\_back2uo_binocular::back2uo_binocular_icon_value(false), "1");

	game["back2uo_artilleryfx_enable"] = 0;
	back2uo\test\_assert::assert_eq("bino icon artillery off", s back2uo\hud\_back2uo_binocular::back2uo_binocular_icon_value(false), "0");

	level.back2uo_binocular_allow = 0;
	back2uo\test\_assert::assert_eq("bino icon not allowed", s back2uo\hud\_back2uo_binocular::back2uo_binocular_icon_value(false), "");

	level.back2uo_binocular_allow = saved_allow;
	game["back2uo_artilleryfx_enable"] = saved_art;
}

/*
=============
back2uo_ranking_save / back2uo_ranking_restore

Save and restore the level values the rank tests change.
=============
*/
back2uo_ranking_save()
{
	saved = [];
	saved["level2"] = level.back2uo_ranking_level2;
	saved["level3"] = level.back2uo_ranking_level3;
	saved["level4"] = level.back2uo_ranking_level4;
	saved["level5"] = level.back2uo_ranking_level5;
	saved["extra"] = level.back2uo_rankextra_active;
	saved["lvextra"] = level.back2uo_ranking_lvextra;
	return saved;
}

back2uo_ranking_restore(saved)
{
	level.back2uo_ranking_level2 = saved["level2"];
	level.back2uo_ranking_level3 = saved["level3"];
	level.back2uo_ranking_level4 = saved["level4"];
	level.back2uo_ranking_level5 = saved["level5"];
	level.back2uo_rankextra_active = saved["extra"];
	level.back2uo_ranking_lvextra = saved["lvextra"];
}
