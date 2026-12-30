/*
	Back2Uo v2.1 - tests for the shell arc in back2uo\warfx\_back2uo_artillery.gsc (test build only)
*/

/*
=============
run

Runs all artillery tests. The arc is checked far below the map, where the traces hit nothing.
=============
*/
run()
{
	back2uo\test\_assert::suite("artillery");

	ground = (0, 0, -20000);
	direction = (1, 0, 0);

	start = back2uo\warfx\_back2uo_artillery::back2uo_artillery_arcpoint(ground, direction, 1000, 0);
	end = back2uo\warfx\_back2uo_artillery::back2uo_artillery_arcpoint(ground, direction, 1000, 1);

	back2uo\test\_assert::assert_eq("arc starts on the side of the caller", int(start[0]), -870);
	back2uo\test\_assert::assert_eq("arc starts at the height", int(start[2]), -19000);
	back2uo\test\_assert::assert_eq("arc ends on the impact point", distance(end, ground) < 1, true);

	path = back2uo\warfx\_back2uo_artillery::back2uo_artillery_path(ground, direction, 1000);
	points = path["points"];

	first = vectornormalize(points[1] - points[0]);
	last = vectornormalize(points[points.size - 1] - points[points.size - 2]);

	back2uo\test\_assert::assert_eq("path has all pieces", points.size, 11);
	back2uo\test\_assert::assert_true("shell gets steeper", last[2] < first[2]);
	back2uo\test\_assert::assert_true("shell hits at a slant", last[0] > 0.4 && last[2] < -0.8);
}
