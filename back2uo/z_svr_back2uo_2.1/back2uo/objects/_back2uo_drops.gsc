/*
	Back2Uo v2.1 - World objects: limit for the models dropped by players.

	Dropped weapons, grenades, health packs and popped helmets are script_models that stay for
	20 to 40 seconds. With many players they filled the entity limit of the engine (1024, about
	half of it taken by the map's spawn points and the players), and the next spawn() ended the
	server with "G_Spawn: no free entities". Every such model is spawned through
	back2uo_drops_spawnmodel(): when level.back2uo_drops_max models are in the world, the oldest
	one is deleted first. Its pickup and clear threads end on their own (they check isdefined).

	State: level.back2uo_drops (the dropped models, oldest first) and level.back2uo_drops_max
	(the limit), both set on the first drop of a map.
*/

/*
=============
back2uo_drops_spawnmodel

Spawns a script_model for a dropped object and registers it; deletes the oldest dropped
models first if the limit is reached.
Params: origin - spawn position
Returns: the new script_model
=============
*/
back2uo_drops_spawnmodel(origin)
{
	if(!isdefined(level.back2uo_drops)) level.back2uo_drops = [];

	// Each pickup is one entity (no trigger), so 150 keep about 300 entities free for the war
	// effects, sounds and the temp entities of the engine
	if(!isdefined(level.back2uo_drops_max)) level.back2uo_drops_max = 150;

	level.back2uo_drops = back2uo_drops_compact(level.back2uo_drops);

	while(level.back2uo_drops.size >= level.back2uo_drops_max)
	{
		oldest = level.back2uo_drops[0];
		level.back2uo_drops = back2uo_drops_removefirst(level.back2uo_drops);

		if(!isdefined(oldest)) continue;

		if(back2uo\_back2uo_cvars::back2uo_logactive())
		{
			name = "none";
			if(isdefined(oldest.targetname)) name = oldest.targetname;

			back2uo\_back2uo_cvars::back2uo_logevent("drops", "evict", "targetname=" + name + " max=" + level.back2uo_drops_max + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(oldest.origin));
		}

		oldest delete();
	}

	model = spawn("script_model", origin);
	level.back2uo_drops[level.back2uo_drops.size] = model;

	return model;
}

/*
=============
back2uo_drops_compact

Returns the list without the models that are gone (picked up or expired), order kept.
Params: list - array of entities, entries may be undefined
=============
*/
back2uo_drops_compact(list)
{
	result = [];

	for(i = 0; i < list.size; i++)
	{
		if(isdefined(list[i])) result[result.size] = list[i];
	}

	return result;
}

/*
=============
back2uo_drops_removefirst

Returns the list without its first entry.
Params: list - array
=============
*/
back2uo_drops_removefirst(list)
{
	result = [];

	for(i = 1; i < list.size; i++)
	{
		result[result.size] = list[i];
	}

	return result;
}
