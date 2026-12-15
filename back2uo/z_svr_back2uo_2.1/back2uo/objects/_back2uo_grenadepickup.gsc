/*
	Back2Uo v2.1 - World objects: Grenade pickups dropped by dead players.

	back2uo_grenadepickup() and back2uo_grenadepickup_clear() are threaded from
	maps\mp\gametypes\_weapons.gsc when a dead player's grenades are dropped.
	Split from the former _back2uo_objects.gsc.
*/

/*
=============
back2uo_grenadepickup

Pickup logic for a dropped grenade. When a playing player within 60 units has fewer grenades
of that type than his per-team limit, one grenade is added and the model is removed.
Spawns no entity of its own; ends with the model.
Params: grenadetype - grenade weapon name
		object - the dropped grenade model
		origin - position of the model
		team - team of the grenade type ("allies" or "axis"), selects the limit
		name - display name for the pickup message
=============
*/
back2uo_grenadepickup(grenadetype, object, origin, team, name)
{
	back2uo\_back2uo_cvars::back2uo_logprint("Grenade can pickup", "Run");

	// Polls the players instead of waiting on a trigger: a "waittill trigger" blocks until someone
	// comes by, so a drop nobody walks to kept its trigger and thread for the rest of the map.
	// The loop ends when back2uo_grenadepickup_clear deletes the model.
	while(isdefined(object))
	{
		wait 0.1;

		if(!isdefined(object)) break;

		players = getentarray("player", "classname");

		for(i = 0; i < players.size; i++)
		{
			other = players[i];

			if(other.sessionstate != "playing") continue;

			if(distanceSquared(other.origin, origin) >= 3600) continue;

			grenade_count = other getammocount(grenadetype);

			grenade_countmax = other back2uo_grenadepickup_limit(grenadetype, team);

			if(grenade_count >= grenade_countmax) continue;

			other giveWeapon(grenadetype);

			grenade_count = grenade_count + 1;
			other setWeaponClipAmmo(grenadetype, grenade_count);

			back2uo\_back2uo_cvars::back2uo_logevent("grenadepickup", "pickup", back2uo\_back2uo_cvars::back2uo_logplayer(other) + " weapon=" + grenadetype + " grenadeteam=" + team + " count=" + grenade_count + " max=" + grenade_countmax + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(origin));

			other back2uo\_back2uo_sounds::back2uo_playsound("weap_ammo_pickup");

			// Pickup message
			other iprintln(&"GAME_PICKUP_CLIPONLY_AMMO", name);

			object delete();

			return;
		}
	}
}

/*
=============
back2uo_grenadepickup_limit

Returns the player's pickup limit for a grenade: the smoke allowance for smoke grenades
(weapon names start with "smoke_"), otherwise the frag allowance, each for the given team.
Called on: self = player
Params: grenadetype - grenade weapon name
		team - team of the grenade type ("allies" or "axis")
=============
*/
back2uo_grenadepickup_limit(grenadetype, team)
{
	if(grenadetype[0] == "s")
	{
		if(team == "allies") return self.back2uo_smoke_allow_allies;

		return self.back2uo_smoke_allow_axis;
	}

	if(team == "allies") return self.back2uo_granaten_allow_allies;

	return self.back2uo_granaten_allow_axis;
}

/*
=============
back2uo_grenadepickup_clear

Deletes a dropped grenade model after 40 seconds.
Called on: self = grenade model
=============
*/
back2uo_grenadepickup_clear()
{
	back2uo\_back2uo_cvars::back2uo_logprint("Grenade Pickup", "Clear");

	if(!isDefined(self)) return;

	wait 40;

	if(isDefined(self))
	{
		back2uo\_back2uo_cvars::back2uo_logevent("grenadepickup", "expire", "lifetime=40 pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin));
		self delete();
	}
}
