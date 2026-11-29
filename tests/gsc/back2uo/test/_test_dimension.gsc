/*
	Back2Uo v2.1 - tests for the map bounds cvar cache in back2uo\tools\_back2uo_dimension.gsc
	(test build only)

	Uses a made-up map name, so the cache of the running map stays as it is.
*/

/*
=============
run

Runs all dimension tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("dimension");

	test_cache_roundtrip();
	test_cache_miss();
	test_cache_clear();
}

/*
=============
dimension_save

Returns the current level.back2uo_mapdimo_xMin .. zMax (undefined entries if unset).
=============
*/
dimension_save()
{
	saved = [];
	saved["xmin"] = level.back2uo_mapdimo_xMin;
	saved["xmax"] = level.back2uo_mapdimo_xMax;
	saved["ymin"] = level.back2uo_mapdimo_yMin;
	saved["ymax"] = level.back2uo_mapdimo_yMax;
	saved["zmin"] = level.back2uo_mapdimo_zMin;
	saved["zmax"] = level.back2uo_mapdimo_zMax;
	return saved;
}

/*
=============
dimension_restore

Puts back the values from dimension_save().
=============
*/
dimension_restore(saved)
{
	level.back2uo_mapdimo_xMin = saved["xmin"];
	level.back2uo_mapdimo_xMax = saved["xmax"];
	level.back2uo_mapdimo_yMin = saved["ymin"];
	level.back2uo_mapdimo_yMax = saved["ymax"];
	level.back2uo_mapdimo_zMin = saved["zmin"];
	level.back2uo_mapdimo_zMax = saved["zmax"];
}

/*
=============
test_cache_roundtrip

Bounds saved for a map come back unchanged when that map loads them.
=============
*/
test_cache_roundtrip()
{
	mapname = "b2u_testmap_roundtrip";
	saved = dimension_save();

	level.back2uo_mapdimo_xMin = -3072.5;
	level.back2uo_mapdimo_xMax = 4096;
	level.back2uo_mapdimo_yMin = -1500;
	level.back2uo_mapdimo_yMax = 2500.25;
	level.back2uo_mapdimo_zMin = -256;
	level.back2uo_mapdimo_zMax = 1850;

	back2uo\tools\_back2uo_dimension::back2uo_mapdimension_cachesave(mapname);

	level.back2uo_mapdimo_xMin = 0;
	level.back2uo_mapdimo_xMax = 0;
	level.back2uo_mapdimo_yMin = 0;
	level.back2uo_mapdimo_yMax = 0;
	level.back2uo_mapdimo_zMin = 0;
	level.back2uo_mapdimo_zMax = 0;

	loaded = back2uo\tools\_back2uo_dimension::back2uo_mapdimension_cacheload(mapname);

	back2uo\test\_assert::assert_eq("cache hit after save", loaded, true);
	back2uo\test\_assert::assert_eq("cached xMin", level.back2uo_mapdimo_xMin, -3072.5);
	back2uo\test\_assert::assert_eq("cached xMax", level.back2uo_mapdimo_xMax, 4096);
	back2uo\test\_assert::assert_eq("cached yMin", level.back2uo_mapdimo_yMin, -1500);
	back2uo\test\_assert::assert_eq("cached yMax", level.back2uo_mapdimo_yMax, 2500.25);
	back2uo\test\_assert::assert_eq("cached zMin", level.back2uo_mapdimo_zMin, -256);
	back2uo\test\_assert::assert_eq("cached zMax", level.back2uo_mapdimo_zMax, 1850);

	back2uo\tools\_back2uo_dimension::back2uo_mapdimension_cacheclear(mapname);
	dimension_restore(saved);
}

/*
=============
test_cache_miss

A map that was never saved is no cache hit and leaves the level values alone.
=============
*/
test_cache_miss()
{
	saved = dimension_save();

	level.back2uo_mapdimo_zMax = 777;

	loaded = back2uo\tools\_back2uo_dimension::back2uo_mapdimension_cacheload("b2u_testmap_never_saved");

	back2uo\test\_assert::assert_eq("no cache hit for unknown map", loaded, false);
	back2uo\test\_assert::assert_eq("miss keeps zMax", level.back2uo_mapdimo_zMax, 777);

	dimension_restore(saved);
}

/*
=============
test_cache_clear

After cacheclear() the map traces again (no cache hit).
=============
*/
test_cache_clear()
{
	mapname = "b2u_testmap_clear";
	saved = dimension_save();

	level.back2uo_mapdimo_xMin = 1;
	level.back2uo_mapdimo_xMax = 2;
	level.back2uo_mapdimo_yMin = 3;
	level.back2uo_mapdimo_yMax = 4;
	level.back2uo_mapdimo_zMin = 5;
	level.back2uo_mapdimo_zMax = 6;

	back2uo\tools\_back2uo_dimension::back2uo_mapdimension_cachesave(mapname);
	back2uo\tools\_back2uo_dimension::back2uo_mapdimension_cacheclear(mapname);

	loaded = back2uo\tools\_back2uo_dimension::back2uo_mapdimension_cacheload(mapname);
	back2uo\test\_assert::assert_eq("no cache hit after clear", loaded, false);

	dimension_restore(saved);
}
