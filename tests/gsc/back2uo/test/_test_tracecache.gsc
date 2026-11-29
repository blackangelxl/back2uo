/*
	Back2Uo v2.1 - tests for the trace cache in back2uo\tools\_back2uo_tracecache.gsc
	(test build only)

	Compares the cache of the current map with live traces, so an outdated cache file
	(map, its entities or the airplane formations changed) fails here: run tools/tcgen.py
	again. Use run_tests.py --map for another map. Mismatches are printed as INFO lines.
*/

/*
=============
run

Runs all trace cache tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("tracecache");

	if(!isdefined(level.back2uo_tc_mapscript))
	{
		back2uo\test\_assert::skip("trace cache", "no cache file for " + getcvar("mapname"));
		return;
	}

	back2uo\test\_assert::assert_true("cache loaded", isdefined(level.back2uo_tc_ready) && level.back2uo_tc_ready);
	if(!isdefined(level.back2uo_tc_ready) || !level.back2uo_tc_ready) return;

	test_bounds();
	test_airplane();
}

/*
=============
test_bounds

The map bounds in use come from the cache file and equal freshly traced bounds.
=============
*/
test_bounds()
{
	b = back2uo\tools\_back2uo_tracecache::back2uo_tc_bounds();

	back2uo\test\_assert::assert_true("bounds cached", isdefined(b));
	if(!isdefined(b)) return;

	back2uo\test\_assert::assert_eq("mapdimension uses cached zMax", level.back2uo_mapdimo_zMax, b[5]);

	// Trace again (one frame per entity); overwrites the level values with the same bounds
	start = gettime();
	back2uo\tools\_back2uo_dimension::back2uo_mapdimension_trace();
	ents = getentarray();
	back2uo\test\_assert::out("INFO;bench map bounds: traced " + (ents.size - 1) * 6 + " traces over " + (gettime() - start) + " ms, cache file at once");

	back2uo\test\_assert::assert_true("cached xMin current", near(b[0], level.back2uo_mapdimo_xMin, 1));
	back2uo\test\_assert::assert_true("cached xMax current", near(b[1], level.back2uo_mapdimo_xMax, 1));
	back2uo\test\_assert::assert_true("cached yMin current", near(b[2], level.back2uo_mapdimo_yMin, 1));
	back2uo\test\_assert::assert_true("cached yMax current", near(b[3], level.back2uo_mapdimo_yMax, 1));
	back2uo\test\_assert::assert_true("cached zMin current", near(b[4], level.back2uo_mapdimo_zMin, 1));
	back2uo\test\_assert::assert_true("cached zMax current", near(b[5], level.back2uo_mapdimo_zMax, 1));
}

/*
=============
test_airplane

Cached fly-over start/end points equal live traces for both headings and every slot.
=============
*/
test_airplane()
{
	center = (level.back2uo_mapdimo_centerx, level.back2uo_mapdimo_centery, level.back2uo_mapdimo_zMax - 15);

	checked = 0;
	missing = 0;
	bad = 0;

	for(a = 1; a <= 2; a++)
	{
		angle = 90 * a;

		for(i = 1; i <= 6; i++)
		{
			opt = back2uo\warfx\_back2uo_airplane::back2uo_airplanefx_staffel(i, angle);
			cached = back2uo\tools\_back2uo_tracecache::back2uo_tc_airplane(center + opt[0], angle);
			live = back2uo\tools\_back2uo_vectors::back2uo_airplane_vectorpos_trace(center, angle, opt[0]);

			checked++;

			if(!isdefined(cached))
			{
				missing++;
				continue;
			}

			if(!near(cached[0][0], live[0][0], 1) || !near(cached[0][1], live[0][1], 1) || !near(cached[1][0], live[1][0], 1) || !near(cached[1][1], live[1][1], 1))
			{
				bad++;
				back2uo\test\_assert::out("INFO;fly-over mismatch angle " + angle + " slot " + i + ": cache " + cached[0] + " -> " + cached[1] + ", trace " + live[0] + " -> " + live[1]);
			}
		}
	}

	back2uo\test\_assert::assert_eq("airplane fly-overs cached (" + checked + ")", missing, 0);
	back2uo\test\_assert::assert_eq("cached fly-overs equal live traces", bad, 0);
}

/*
=============
near

Returns: true if a and b differ by at most tolerance
=============
*/
near(a, b, tolerance)
{
	d = a - b;
	if(d < 0) d = 0 - d;
	return d <= tolerance;
}
