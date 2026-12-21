/*
	Back2Uo v2.1 - World objects: Dropped health packs: drop, pickup (auto or use key) and cleanup.

	back2uo_dropHealthPacks() is threaded from _back2uo_player.gsc on death.
	Uses game["back2uo_medipacks_enable"], level.back2uo_medipacks_health1/2/3,
	level.back2uo_medipacks_hide (lifetime in seconds), level.back2uo_medipacks_pickup
	(0 = auto, 1 = use key) and the client cvar back2uo_ui_medicicon.
	Split from the former _back2uo_objects.gsc.
*/

/*
=============
back2uo_dropHealthPacks

Drops a health pack near the player, placed on the ground via a downward bullet trace.
The size (small/medium/large) is chosen randomly (60/30/10%) and determines the amount it heals.
Called on: self = player (usually the killed player)
Params: iDamage - damage of the hit (defaults to 45, only used for logging)
=============
*/
back2uo_dropHealthPacks(iDamage)
{
	if(!game["back2uo_medipacks_enable"]) return;

	// Drop chance in percent (back2uo_medipacks_chance); sometimes no pack at all
	if(RandomInt(100) >= level.back2uo_medipacks_chance) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Healthpack Drop", "Run");

	if(!isdefined(iDamage)) iDamage = 45;

	// Random offset up to 30 units, then trace 1000 units down to find the floor
	trace_posi = self.origin + (RandomIntRange(1, 30), RandomIntRange(1, 30), 50);
	trace_endposi = trace_posi + (0, 0, -1000);
	trace = bulletTrace(trace_posi , trace_endposi, false, undefined);

	medipack_model = "xmodel/health_medium";
	medihealth_vol = level.back2uo_medipacks_health1;

	// Pack size by weighted chance: 60% small, 30% medium, 10% large.
	// (The damage of the killing hit is almost always > 90, so it is not usable as a size criterion.)
	roll = RandomInt(100);
	if(roll < 60) medi_case = 1;
	else if(roll < 90) medi_case = 2;
	else medi_case = 3;

	switch(medi_case)
	{
	// Small
	case 1:

		medipack_model = "xmodel/health_small";
		medihealth_vol = level.back2uo_medipacks_health1;

		break;

	// Medium
	case 2:

		medipack_model = "xmodel/health_medium";
		medihealth_vol = level.back2uo_medipacks_health2;

		break;

	// Large
	case 3:

		medipack_model = "xmodel/health_large";
		medihealth_vol = level.back2uo_medipacks_health3;

		break;
	}

	// Spawn hidden at the world origin, move into place, then show (avoids a visible jump)
	item_health = back2uo\objects\_back2uo_drops::back2uo_drops_spawnmodel((0,0,0));
	item_health setModel(medipack_model);
	item_health.targetname = "item_healths";
	item_health hide();
	item_health.origin = trace["position"];
	item_health.angles = (0, RandomIntRange(1, 360), 0);
	item_health show();

	back2uo\_back2uo_cvars::back2uo_logevent("healthpack", "drop", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " damage=" + iDamage + " size=" + medi_case + " heal=" + medihealth_vol + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(item_health.origin));

	// Pickup logic and timed removal
	thread back2uo_healththink(medihealth_vol, medi_case, item_health, item_health.origin);
	item_health thread back2uo_healthclear();
}

/*
=============
back2uo_healththink

Pickup logic for one health pack. All players within reach (back2uo_pickup_inreach: radius 100,
height 100, no trigger entity) are checked every 0.1 seconds; within 60 units the player sees
the medic icon (client cvar back2uo_ui_medicicon) and can take the pack if hurt. The player stores the pack origin in
medi_origin so the icon of another nearby pack does not flicker.
Params: medihealth_vol - health added on pickup
		meditype - 1 small, 2 medium, 3 large (sound and pickup message)
		object - the health pack script_model
		origin - position of the pack
=============
*/
back2uo_healththink(medihealth_vol, meditype, object, origin)
{
	if(!game["back2uo_medipacks_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Healthpacks Health Think", "Run");

	name = "Medium";

	// Players that target this pack (other.medi_origin == origin) after the last pass.
	targets = [];

	// Runs until the pack is picked up or removed by back2uo_healthclear().
	// Every player within reach is handled each pass.
	while(isdefined(object))
	{
		wait 0.1;

		// Only players near the pack: zk_libcod filters in C++, without it a script loop.
		// 200 units around the eye cover the whole reach cylinder (radius 100, height 100).
		players = back2uo\_back2uo_libcod::back2uo_libcod_getplayersbyvieworigininrange(origin, 200 * 200, undefined);
		touching = [];

		for(i = 0; i < players.size; i++)
		{
			if(players[i].sessionstate == "playing" && back2uo\_back2uo_weaponsystem::back2uo_pickup_inreach(players[i].origin, origin)) touching[touching.size] = players[i];
		}

		// Out of reach, died, spectating or disconnected: release this pack.
		for(i = 0; i < targets.size; i++)
		{
			if(isdefined(targets[i]) && back2uo\_back2uo_weaponsystem::back2uo_pickup_istarget(targets[i].medi_origin, origin) && !back2uo\_back2uo_weaponsystem::back2uo_pickup_inlist(touching, targets[i]))
			{
				targets[i] back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_medicicon", 0);
				targets[i].medi_origin = undefined;
			}
		}

		targets = [];

		for(i = 0; i < touching.size; i++)
		{
			other = touching[i];

			// Player is already near a different pack: ignore this one. A pack out of reach
			// (or already gone) is released, otherwise the lock would stay for the rest of the map.
			if(isdefined(other.medi_origin) && other.medi_origin != origin)
			{
				if(distance(other.origin, other.medi_origin) < 60) continue;

				other.medi_origin = undefined;
			}

			// Show the medic icon only within 60 units
			if(distance(other.origin, origin) < 60 )
			{
				other back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_medicicon", 1);

				other.medi_origin = origin;
				targets[targets.size] = other;
			}
			else
			{
				other back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_medicicon", 0);

				other.medi_origin = undefined;
			}

			// Pick up: close enough, hurt, and pickup condition met (use key or auto)
			if(distance(other.origin, origin) < 60 && other.health < other.maxhealth && other back2uo_health_buttonpress())
			{
				if(!isDefined(object)) break;

				health_before = other.health;

				other.health += 1 * medihealth_vol;

				if(other.health > other.maxhealth) other.health = other.maxhealth;

				other back2uo\_back2uo_events::back2uo_event_health_changed();

				back2uo\_back2uo_cvars::back2uo_logevent("healthpack", "pickup", back2uo\_back2uo_cvars::back2uo_logplayer(other) + " size=" + meditype + " heal=" + (other.health - health_before) + " healvol=" + medihealth_vol + " before=" + health_before + " after=" + other.health + " max=" + other.maxhealth + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(origin));

				// Small pack sound is local to the player, larger ones are heard by others too
				if(meditype == 1)
				{
					other back2uo\_back2uo_sounds::back2uo_playlocalsound("health_pickup_small");
					name = &"BACK2UOMOD_HEALTHPACK_SMALL";
				}
				else if(meditype == 2)
				{
					other back2uo\_back2uo_sounds::back2uo_playsound("health_pickup_medium");
					name = &"BACK2UOMOD_HEALTHPACK_MEDIUM";
				}
				else
				{
					other back2uo\_back2uo_sounds::back2uo_playsound("health_pickup_large");
					name = &"BACK2UOMOD_HEALTHPACK_LARGE";
				}

				// Pickup message
				other iprintln(&"GAME_PICKUP_HEALTH", name);

				other back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_medicicon", 0);

				other.medi_origin = undefined;

				if(isDefined(object)) object delete();

				return;
			}
		}
	}

	// Pack is gone (expired or removed by the drop limit): release every player that still targets it
	for(i = 0; i < targets.size; i++)
	{
		if(isdefined(targets[i]) && back2uo\_back2uo_weaponsystem::back2uo_pickup_istarget(targets[i].medi_origin, origin))
		{
			targets[i] back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_medicicon", 0);
			targets[i].medi_origin = undefined;
		}
	}
}

/*
=============
back2uo_health_buttonpress

Checks the pickup condition for health packs.
Called on: self = player
Returns: true if the use key is pressed (back2uo_medipacks_pickup 1),
		 otherwise true while the player is playing (auto pickup)
=============
*/
back2uo_health_buttonpress()
{
	if(level.back2uo_medipacks_pickup == 1)
	{
		buttoninfo = self usebuttonpressed();
	}
	else
	{
		buttoninfo = self.sessionstate == "playing";
	}

	return buttoninfo;
}

/*
=============
back2uo_healthclear

Deletes the health pack after level.back2uo_medipacks_hide seconds (1 to 120).
Every pack has a lifetime: each one is a model and a polling thread, and packs that stayed
until pickup filled the entity limit (1024) on long maps (see also objects\_back2uo_drops.gsc). 0 or less counts as 120.
Called on: self = health pack script_model
=============
*/
back2uo_healthclear()
{
	back2uo\_back2uo_cvars::back2uo_logprint("Healthpacks", "Clear");

	if(!isDefined(self)) return;

	lifetime = level.back2uo_medipacks_hide;
	if(lifetime <= 0 || lifetime > 120) lifetime = 120;

	wait lifetime;

	if(isDefined(self))
	{
		back2uo\_back2uo_cvars::back2uo_logevent("healthpack", "expire", "lifetime=" + lifetime + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin));
		self delete();
	}
}
