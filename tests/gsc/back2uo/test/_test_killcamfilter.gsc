/*
	Back2Uo v2.1 - tests for the killcam color filter in back2uo\hud\_back2uo_killcamfilter.gsc
	(test build only)

	Every test puts changed game[] / level. values back.
*/

/*
=============
run

Runs all killcam filter tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("killcamfilter");

	test_color();
	test_draw_clear();
}

/*
=============
test_color

back2uo_killcamfilter_color(): 1 = grey, 2 = sepia, off and unknown values give no color.
Floats count like ints, because back2uo_setconfig() returns a float for a set cvar.
=============
*/
test_color()
{
	back2uo\test\_assert::assert_eq("color grey", back2uo\hud\_back2uo_killcamfilter::back2uo_killcamfilter_color(1), (0.25, 0.25, 0.25));
	back2uo\test\_assert::assert_eq("color sepia", back2uo\hud\_back2uo_killcamfilter::back2uo_killcamfilter_color(2), (0.32, 0.23, 0.13));
	back2uo\test\_assert::assert_eq("color float 2.0 is sepia", back2uo\hud\_back2uo_killcamfilter::back2uo_killcamfilter_color(2.0), (0.32, 0.23, 0.13));
	back2uo\test\_assert::assert_true("color off is undefined", !isdefined(back2uo\hud\_back2uo_killcamfilter::back2uo_killcamfilter_color(0)));
	back2uo\test\_assert::assert_true("color unknown is undefined", !isdefined(back2uo\hud\_back2uo_killcamfilter::back2uo_killcamfilter_color(7)));
	back2uo\test\_assert::assert_true("color undefined is undefined", !isdefined(back2uo\hud\_back2uo_killcamfilter::back2uo_killcamfilter_color(undefined)));
}

/*
=============
test_draw_clear

back2uo_killcamfilter_draw() on a player: overlay with the filter color and the alpha from
back2uo_killcam_filter_alpha; nothing with filter 0 or alpha 0; clear() removes it again.
=============
*/
test_draw_clear()
{
	player = undefined;
	players = getentarray("player", "classname");

	for(i = 0; i < players.size; i++)
	{
		// A player in the killcam already has an overlay; take one without.
		if(!isdefined(players[i].back2uo_killcamfilter))
		{
			player = players[i];
			break;
		}
	}

	if(!isdefined(player))
	{
		back2uo\test\_assert::skip("killcam filter draw", "no player without killcam filter");
		return;
	}

	saved_filter = game["back2uo_killcam_filter"];
	saved_alpha = level.back2uo_killcam_filter_alpha;

	game["back2uo_killcam_filter"] = 2;
	level.back2uo_killcam_filter_alpha = 0.6;

	player back2uo\hud\_back2uo_killcamfilter::back2uo_killcamfilter_draw();
	back2uo\test\_assert::assert_true("draw creates overlay", isdefined(player.back2uo_killcamfilter));

	if(isdefined(player.back2uo_killcamfilter))
	{
		// The engine keeps color and alpha as bytes (0-255), so read back values are only close.
		color = player.back2uo_killcamfilter.color;
		back2uo\test\_assert::assert_true("draw uses filter color", near(color[0], 0.32) && near(color[1], 0.23) && near(color[2], 0.13));
		back2uo\test\_assert::assert_true("draw fades to filter alpha", near(player.back2uo_killcamfilter.alpha, 0.6));
		back2uo\test\_assert::assert_eq("draw not archived", player.back2uo_killcamfilter.archived, false);
	}

	player back2uo\hud\_back2uo_killcamfilter::back2uo_killcamfilter_clear();
	back2uo\test\_assert::assert_true("clear removes overlay", !isdefined(player.back2uo_killcamfilter));

	game["back2uo_killcam_filter"] = 0;
	player back2uo\hud\_back2uo_killcamfilter::back2uo_killcamfilter_draw();
	back2uo\test\_assert::assert_true("filter 0 draws nothing", !isdefined(player.back2uo_killcamfilter));

	game["back2uo_killcam_filter"] = 1;
	level.back2uo_killcam_filter_alpha = 0;
	player back2uo\hud\_back2uo_killcamfilter::back2uo_killcamfilter_draw();
	back2uo\test\_assert::assert_true("alpha 0 draws nothing", !isdefined(player.back2uo_killcamfilter));

	// In case one of the off checks failed
	player back2uo\hud\_back2uo_killcamfilter::back2uo_killcamfilter_clear();

	game["back2uo_killcam_filter"] = saved_filter;
	level.back2uo_killcam_filter_alpha = saved_alpha;
}

/*
=============
near

Returns: true if a and b differ by less than 0.01 (one color byte is about 0.004)
=============
*/
near(a, b)
{
	if(!isdefined(a)) return false;

	d = a - b;
	if(d < 0) d = 0 - d;

	return (d < 0.01);
}
