/*
	Back2Uo v2.1 - tests for the death icon limit (test build only)

	maps\mp\gametypes\_deathicons: a list holds at most level.back2uo_deathicon_limit icons, the oldest
	one goes first, and the order by age survives a removal. Works with own lists, so the result
	does not depend on back2uo_deathicon or on deaths of the test bots.
*/

/*
=============
run

Runs all death icon tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("deathicons");

	saved_lists = level.deathicons;
	saved_limit = level.back2uo_deathicon_limit;

	level.deathicons = [];
	level.deathicons["allies"] = spawnstruct();
	level.deathicons["allies"].array = [];
	level.deathicons["axis"] = spawnstruct();
	level.deathicons["axis"].array = [];
	level.deathicons["spectator"] = spawnstruct();
	level.deathicons["spectator"].array = [];
	level.back2uo_deathicon_limit = 4;

	test_limit();
	test_remove();

	// Destroys the rest of the test icons
	for(id = 1; id <= 6; id++)
		maps\mp\gametypes\_deathicons::removeDeathIcon(id);
	back2uo\test\_assert::assert_eq("deathicons all removed", ids("allies") + ids("spectator"), "");

	level.deathicons = saved_lists;
	level.back2uo_deathicon_limit = saved_limit;
}

/*
=============
test_limit

Six deaths leave the four newest icons, in order; the other team's list stays untouched.
=============
*/
test_limit()
{
	for(id = 1; id <= 6; id++)
	{
		add_icon("allies", id);
		add_icon("spectator", id);
	}

	back2uo\test\_assert::assert_eq("deathicons limit team", ids("allies"), "3456");
	back2uo\test\_assert::assert_eq("deathicons limit spectator", ids("spectator"), "3456");
	back2uo\test\_assert::assert_eq("deathicons limit other team", ids("axis"), "");
}

/*
=============
test_remove

Removing an icon keeps the order. An id that was already replaced removes nothing.
=============
*/
test_remove()
{
	maps\mp\gametypes\_deathicons::removeDeathIcon(1);
	back2uo\test\_assert::assert_eq("deathicons remove replaced id", ids("allies"), "3456");

	maps\mp\gametypes\_deathicons::removeDeathIcon(4);
	back2uo\test\_assert::assert_eq("deathicons remove middle team", ids("allies"), "356");
	back2uo\test\_assert::assert_eq("deathicons remove middle spectator", ids("spectator"), "356");
}

/*
=============
add_icon

Adds an icon the way addDeathIcon does, without shader and position.
Params: team - "allies", "axis" or "spectator"
		id - owner id
=============
*/
add_icon(team, id)
{
	maps\mp\gametypes\_deathicons::back2uo_deathicon_makeroom(team);

	icon = newTeamHudElem(team);
	icon.id = id;
	icon.alpha = 0;
	level.deathicons[team].array[level.deathicons[team].array.size] = icon;
}

/*
=============
ids

Returns: the owner ids of a list as one string, oldest first
=============
*/
ids(team)
{
	result = "";

	for(i = 0; i < level.deathicons[team].array.size; i++)
		result = result + level.deathicons[team].array[i].id;

	return result;
}
