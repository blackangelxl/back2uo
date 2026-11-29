/*
	Back2Uo v2.1 - trace cache generator (test build only)

	Traces the static parts of the current map and writes the results to the game log.
	tools/tcgen.py starts the test server with back2uo_tcgen 1 and turns the lines into
	back2uo\tracecache\_tc_<mapname>.gsc (layout in tools\_back2uo_tracecache.gsc):

		TCGEN;START;<mapname>
		TCGEN;B;<xMin>;<xMax>;<yMin>;<yMax>;<zMin>;<zMax>		map bounds
		TCGEN;A;<key>;<start x>;<start y>;<end x>;<end y>		airplane fly-over
		TCGEN;DONE

	All traces ignore entities, as the cached traces at run time do.
*/

/*
=============
run

Generates the trace cache of the current map.
Called on: level (from _back2uo_test::run with back2uo_tcgen 1)
=============
*/
run()
{
	mapname = getcvar("mapname");
	logPrint("TCGEN;START;" + mapname + "\n");

	// Map bounds, always traced (the cache of this map may be outdated)
	back2uo\tools\_back2uo_dimension::back2uo_mapdimension_trace();

	xMin = level.back2uo_mapdimo_xMin;
	xMax = level.back2uo_mapdimo_xMax;
	yMin = level.back2uo_mapdimo_yMin;
	yMax = level.back2uo_mapdimo_yMax;
	zMin = level.back2uo_mapdimo_zMin;
	zMax = level.back2uo_mapdimo_zMax;

	logPrint("TCGEN;B;" + xMin + ";" + xMax + ";" + yMin + ";" + yMax + ";" + zMin + ";" + zMax + "\n");

	tcgen_airplane(xMin, xMax, yMin, yMax, zMax);

	logPrint("TCGEN;DONE\n");
}

/*
=============
tcgen_airplane

Start and end points of the fly-overs for every heading and formation slot, from the
map center as back2uo_airplanefx_play computes it.
=============
*/
tcgen_airplane(xMin, xMax, yMin, yMax, zMax)
{
	center = (int(int(xMax + xMin) / 2), int(int(yMax + yMin) / 2), zMax - 15);

	for(a = 0; a < 4; a++)
	{
		angle = a * 90;

		for(i = 1; i <= 6; i++)
		{
			opt = back2uo\warfx\_back2uo_airplane::back2uo_airplanefx_staffel(i, angle);
			extra = opt[0];
			stenpos = back2uo\tools\_back2uo_vectors::back2uo_airplane_vectorpos_trace(center, angle, extra);
			key = back2uo\tools\_back2uo_tracecache::back2uo_tc_airkey(center + extra, angle);

			logPrint("TCGEN;A;" + key + ";" + stenpos[0][0] + ";" + stenpos[0][1] + ";" + stenpos[1][0] + ";" + stenpos[1][1] + "\n");
		}

		wait .05;
	}
}
