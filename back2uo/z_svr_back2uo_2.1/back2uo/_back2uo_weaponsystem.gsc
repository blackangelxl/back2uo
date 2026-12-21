/*
	Back2Uo v2.1 - weapon system

	Weapon availability (scr_allow_* cvars), per-weapon damage scaling
	(level.back2uo_weaponstrength[], read by the gametype damage callbacks), hit
	location / distance messages, unlimited pistol ammo, sniper/shotgun count limits,
	the dropped-weapon pickup system (use key, ammo top-up, HUD icon) and the turret
	proximity check used to block sprinting near MGs.
	Started from _back2uo_player.gsc, maps\mp\gametypes\_weapons.gsc and the gametype
	Callback_PlayerKilled hooks.
*/

/*
=============
back2uo_weapon_limitiert

Writes the scr_allow_* cvars (and marks them serverinfo) for pistols, shotguns,
Panzerschreck, scoped G43 and binoculars from the mod's allow settings.
Called on: level (from _back2uo_player.gsc)
=============
*/
back2uo_weapon_limitiert()
{
	if(!game["back2uo_weaponsystem_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Weapon Limit", "Run");

	// Pistols
	if(level.back2uo_pistel_allow)
	{
		setCvar("scr_allow_colt", "1");
		makeCvarServerInfo("scr_allow_colt", "1");
		setCvar("scr_allow_webley", "1");
		makeCvarServerInfo("scr_allow_webley", "1");
		setCvar("scr_allow_luger", "1");
		makeCvarServerInfo("scr_allow_luger", "1");
		setCvar("scr_allow_TT30", "1");
		makeCvarServerInfo("scr_allow_TT30", "1");
	}
	else
	{
		setCvar("scr_allow_colt", "0");
		makeCvarServerInfo("scr_allow_colt", "0");
		setCvar("scr_allow_webley", "0");
		makeCvarServerInfo("scr_allow_webley", "0");
		setCvar("scr_allow_luger", "0");
		makeCvarServerInfo("scr_allow_luger", "0");
		setCvar("scr_allow_TT30", "0");
		makeCvarServerInfo("scr_allow_TT30", "0");
	}

	// Shotguns (both teams)
	if(level.back2uo_shotgunteam_allow)
	{
		setCvar("scr_allow_shotgun_axis", "1");
		makeCvarServerInfo("scr_allow_shotgun_axis", "1");
		setCvar("scr_allow_shotgun_allies", "1");
		makeCvarServerInfo("scr_allow_shotgun_allies", "1");
	}
	else
	{
		setCvar("scr_allow_shotgun_axis", "0");
		makeCvarServerInfo("scr_allow_shotgun_axis", "0");
		setCvar("scr_allow_shotgun_allies", "0");
		makeCvarServerInfo("scr_allow_shotgun_allies", "0");
	}

	// Rocket launcher
	if(level.back2uo_rocketl_allow)
	{
		setCvar("scr_allow_panzerschreck", "1");
		makeCvarServerInfo("scr_allow_panzerschreck", "1");

		// Disabled: Panzerfaust is not used by the mod.
		//setCvar("scr_allow_panzerfaust", "1");
		//makeCvarServerInfo("scr_allow_panzerfaust", "1");
	}
	else
	{
		setCvar("scr_allow_panzerschreck", "0");
		makeCvarServerInfo("scr_allow_panzerschreck", "0");

		// Disabled: Panzerfaust is not used by the mod.
		//setCvar("scr_allow_panzerfaust", "0");
		//makeCvarServerInfo("scr_allow_panzerfaust", "0");
	}

	// Scoped G43
	if(level.back2uo_g43sniper_allow)
	{
		setCvar("scr_allow_g43sniper", "1");
		makeCvarServerInfo("scr_allow_g43sniper", "1");
	}
	else
	{
		setCvar("scr_allow_g43sniper", "0");
		makeCvarServerInfo("scr_allow_g43sniper", "0");
	}

	// Binoculars
	if(level.back2uo_binocular_allow)
	{
		setCvar("scr_allow_binocular", "1");
		makeCvarServerInfo("scr_allow_binocular", "1");
	}
	else
	{
		setCvar("scr_allow_binocular", "0");
		makeCvarServerInfo("scr_allow_binocular", "0");
	}

	back2uo\_back2uo_cvars::back2uo_logevent("weapon", "allow", "pistol=" + level.back2uo_pistel_allow + " shotgun=" + level.back2uo_shotgunteam_allow + " rocket=" + level.back2uo_rocketl_allow + " g43sniper=" + level.back2uo_g43sniper_allow + " binocular=" + level.back2uo_binocular_allow);
}

/*
=============
back2uo_weapon_optimizer

Reads the per-weapon damage cvars (back2uo_weaponstr_*, percent 1-100, default 100)
into level.back2uo_weaponstrength[weaponname]. The gametype damage callbacks multiply
damage by value / 100. Also reads level.back2uo_melee_strength.
Called on: level (from _back2uo_player.gsc)
=============
*/
back2uo_weapon_optimizer()
{
	if(!game["back2uo_weaponsystem_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Weapon Optimize", "Run");

	// Melee damage scale in percent.
	level.back2uo_melee_strength = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_melee_strength", 100, 1, 100, "int");

	level.back2uo_weaponstrength = [];

	// Mounted MGs: all stances share one value.
	level.back2uo_weaponstrength["mg42_bipod_stand_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_mg42", 100, 1, 100, "int");
	level.back2uo_weaponstrength["mg42_bipod_duck_mp"] = level.back2uo_weaponstrength["mg42_bipod_stand_mp"];
	level.back2uo_weaponstrength["mg42_bipod_prone_mp"] = level.back2uo_weaponstrength["mg42_bipod_stand_mp"];
	level.back2uo_weaponstrength["30cal_stand_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_mg30cal", 100, 1, 100, "int");
	level.back2uo_weaponstrength["30cal_duck_mp"] = level.back2uo_weaponstrength["30cal_stand_mp"];
	level.back2uo_weaponstrength["30cal_prone_mp"] = level.back2uo_weaponstrength["30cal_stand_mp"];

	// Frag grenades
	level.back2uo_weaponstrength["frag_grenade_american_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_frag_american", 100, 1, 100, "int");
	level.back2uo_weaponstrength["frag_grenade_british_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_frag_british", 100, 1, 100, "int");
	level.back2uo_weaponstrength["frag_grenade_german_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_frag_german", 100, 1, 100, "int");
	level.back2uo_weaponstrength["frag_grenade_russian_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_frag_russian", 100, 1, 100, "int");

	// Special frag grenades (back2uo_spezial_grenade_active) use the same cvars as the normal ones.
	nations[0] = "american";
	nations[1] = "british";
	nations[2] = "german";
	nations[3] = "russian";

	for(i = 0; i < nations.size; i++)
	{
		frag = "frag_grenade_" + nations[i] + "_mp";
		level.back2uo_weaponstrength[frag + "_special1"] = level.back2uo_weaponstrength[frag];
		level.back2uo_weaponstrength[frag + "_special2"] = level.back2uo_weaponstrength[frag];
	}

	// Pistols
	level.back2uo_weaponstrength["colt_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_colt", 100, 1, 100, "int");
	level.back2uo_weaponstrength["webley_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_webley", 100, 1, 100, "int");
	level.back2uo_weaponstrength["TT30_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_TT30", 100, 1, 100, "int");
	level.back2uo_weaponstrength["luger_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_luger", 100, 1, 100, "int");

	// Special weapons (the rocket launcher is panzerschreck_mp)
	level.back2uo_weaponstrength["g43_sniper_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_g43scoped", 100, 1, 100, "int");
	level.back2uo_weaponstrength["panzerschreck_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_rocketlancher", 100, 1, 100, "int");

	// Weapons shared by several nations
	level.back2uo_weaponstrength["shotgun_mp_allies"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_shotgun_allies", 100, 1, 100, "int");
	level.back2uo_weaponstrength["shotgun_mp_axis"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_shotgun_axis", 100, 1, 100, "int");
	level.back2uo_weaponstrength["thompson_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_thompson", 100, 1, 100, "int");
	level.back2uo_weaponstrength["m1garand_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_m1garand", 100, 1, 100, "int");

	// German weapons
	level.back2uo_weaponstrength["mp40_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_mp40", 100, 1, 100, "int");
	level.back2uo_weaponstrength["kar98k_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_kar98k", 100, 1, 100, "int");
	level.back2uo_weaponstrength["g43_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_g43", 100, 1, 100, "int");
	level.back2uo_weaponstrength["kar98k_sniper_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_kar98k_sniper", 100, 1, 100, "int");
	level.back2uo_weaponstrength["mp44_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_mp44", 100, 1, 100, "int");

	// American weapons
	level.back2uo_weaponstrength["greasegun_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_greasegun", 100, 1, 100, "int");
	level.back2uo_weaponstrength["m1carbine_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_m1carbine", 100, 1, 100, "int");
	level.back2uo_weaponstrength["springfield_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_springfield", 100, 1, 100, "int");
	level.back2uo_weaponstrength["bar_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_bar", 100, 1, 100, "int");

	// British weapons
	level.back2uo_weaponstrength["sten_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_sten", 100, 1, 100, "int");
	level.back2uo_weaponstrength["enfield_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_enfield", 100, 1, 100, "int");
	level.back2uo_weaponstrength["enfield_scope_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_enfield_sniper", 100, 1, 100, "int");
	level.back2uo_weaponstrength["bren_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_bren", 100, 1, 100, "int");

	// Russian weapons (array keys are case-sensitive: the stock names are PPS42_mp and SVT40_mp)
	level.back2uo_weaponstrength["PPS42_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_pps42", 100, 1, 100, "int");
	level.back2uo_weaponstrength["mosin_nagant_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_mosin_nagant", 100, 1, 100, "int");
	level.back2uo_weaponstrength["SVT40_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_svt40", 100, 1, 100, "int");
	level.back2uo_weaponstrength["mosin_nagant_sniper_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_mosin_nagant_sniper", 100, 1, 100, "int");
	level.back2uo_weaponstrength["ppsh_mp"] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weaponstr_ppsh", 100, 1, 100, "int");

	back2uo\_back2uo_cvars::back2uo_logevent("weapon", "strength", "melee=" + level.back2uo_melee_strength);
}

/*
=============
back2uo_hit_distance

Tells the attacker where the victim was hit and from how far (in meters). Melee hits
show only the hit location; explosive kills and self kills show nothing.
Called on: victim player (from the gametype Callback_PlayerKilled hooks)
Params: attacker - killing entity
		sMeansOfDeath - MOD_* string
		sWeapon - weapon name
		sHitLoc - hit location name
=============
*/
back2uo_hit_distance(attacker, sMeansOfDeath, sWeapon, sHitLoc)
{
	if(!game["back2uo_hit_distance_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Hit Distance", "Run");

	if(isplayer(attacker) && attacker != self && sMeansOfDeath != "MOD_EXPLOSIVE")
	{
		// Disabled: skipped the message for grenade and Panzerschreck kills.
		//if(sWeapon == "frag_grenade_american_mp" || sWeapon == "frag_grenade_german_mp" || sWeapon == "frag_grenade_british_mp" || sWeapon == "frag_grenade_russian_mp") return;
		//if(sWeapon == "frag_grenade_american_mp_special1" || sWeapon == "frag_grenade_german_mp_special1" || sWeapon == "frag_grenade_british_mp_special1" || sWeapon == "frag_grenade_russian_mp_special1") return;
		//if(sWeapon == "frag_grenade_american_mp_special2" || sWeapon == "frag_grenade_german_mp_special2" || sWeapon == "frag_grenade_british_mp_special2" || sWeapon == "frag_grenade_russian_mp_special2") return;
		//if(sWeapon == "panzerschreck_mp") return;

		// Map the hit location to a localized name; "none" (e.g. splash damage) gives distance only.
		hitposi = &"none";

		// Head area
		if(sHitLoc == "helmet") hitposi = &"BACK2UOMOD_HIT_HELMET";
		if(sHitLoc == "head") hitposi = &"BACK2UOMOD_HIT_HEAD";
		if(sHitLoc == "neck") hitposi = &"BACK2UOMOD_HIT_NECK";

		// Torso
		if(sHitLoc == "torso_upper") hitposi = &"BACK2UOMOD_HIT_TORSO_UPPER";
		if(sHitLoc == "torso_lower") hitposi = &"BACK2UOMOD_HIT_TORSO_LOWER";

		// Left arm
		if(sHitLoc == "left_arm_upper") hitposi = &"BACK2UOMOD_HIT_LEFT_ARM_UPPER";
		if(sHitLoc == "left_arm_lower") hitposi = &"BACK2UOMOD_HIT_LEFT_ARM_LOWER";

		// Right arm
		if(sHitLoc == "right_arm_upper") hitposi = &"BACK2UOMOD_HIT_RIGHT_ARM_UPPER";
		if(sHitLoc == "right_arm_lower") hitposi = &"BACK2UOMOD_HIT_RIGHT_ARM_LOWER";

		// Hands
		if(sHitLoc == "left_hand") hitposi = &"BACK2UOMOD_HIT_LEFT_HAND";
		if(sHitLoc == "right_hand") hitposi = &"BACK2UOMOD_HIT_RIGHT_HAND";

		// Left leg
		if(sHitLoc == "left_leg_upper") hitposi = &"BACK2UOMOD_HIT_LEFT_LEG_UPPER";
		if(sHitLoc == "left_leg_lower") hitposi = &"BACK2UOMOD_HIT_LEFT_LEG_LOWER";

		// Right leg
		if(sHitLoc == "right_leg_upper") hitposi = &"BACK2UOMOD_HIT_RIGHT_LEG_UPPER";
		if(sHitLoc == "right_leg_lower") hitposi = &"BACK2UOMOD_HIT_RIGHT_LEG_LOWER";

		// Feet
		if(sHitLoc == "left_foot") hitposi = &"BACK2UOMOD_HIT_LEFT_FOOT";
		if(sHitLoc == "right_foot") hitposi = &"BACK2UOMOD_HIT_RIGHT_FOOT";

		// Game units are inches: * 2.5 (approx. cm per inch) / 100 gives meters.
		distance = distance(attacker.origin , self.origin);
		distance_mr = int(int(distance * 2.5) / 100);

		if(hitposi != &"none")
		{
			if(sMeansOfDeath != "MOD_MELEE")
			{
				attacker iprintln("^7( ^3", distance_mr, &"BACK2UOMOD_HIT_METER", hitposi, " ^7)");
			}
			else
			{
				attacker iprintln("^7( ^3", hitposi, " ^7)");
			}
		}
		else
		{
			attacker iprintln("^7( ^3", distance_mr, &"BACK2UOMOD_HIT_METER2", " ^7)");
		}

		if(back2uo\_back2uo_cvars::back2uo_logactive())
		{
			weapon = "none";
			if(isdefined(sWeapon)) weapon = sWeapon;
			hitloc = "none";
			if(isdefined(sHitLoc)) hitloc = sHitLoc;
			mod = "none";
			if(isdefined(sMeansOfDeath)) mod = sMeansOfDeath;

			back2uo\_back2uo_cvars::back2uo_logevent("weapon", "hitdistance", back2uo\_back2uo_cvars::back2uo_logplayer(attacker) + " victim=" + self getEntityNumber() + " weapon=" + weapon + " mod=" + mod + " hitloc=" + hitloc + " meters=" + distance_mr + " units=" + int(distance));
		}
	}

	// Debug log for missing callback arguments.
	if(!isdefined(attacker) || !isdefined(sMeansOfDeath) || !isdefined(sWeapon) || !isdefined(sHitLoc))
	{
		if(back2uo\_back2uo_cvars::back2uo_logactive())
		{
			back2uo\_back2uo_cvars::back2uo_logevent("weapon", "error", "func=hitdistance reason=undefinedarg victim=" + self getEntityNumber() + " attacker=" + isdefined(attacker) + " mod=" + isdefined(sMeansOfDeath) + " weapon=" + isdefined(sWeapon) + " hitloc=" + isdefined(sHitLoc));
		}
	}
}

/*
=============
back2uo_pistel_unlimtedammo

In pistol-only mode (back2uo_weapons_allow 4) with back2uo_pistolonly_unammo on, records
the spawn reserve ammo of both weapon slots and starts a refill thread for each.
Called on: player (at spawn, from _back2uo_player.gsc)
=============
*/
back2uo_pistel_unlimtedammo()
{
	if(level.back2uo_weapon_limit != 4) return;

	if(level.back2uo_pistel_unammo == 0) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Weapon Pistel Unlimited Ammo", "Run");

	self.pers["pri_pistel_ammo_pri"] = self getweaponslotammo("primary");

	thread back2uo_pistel_ammo_slot("primary", self.pers["pri_pistel_ammo_pri"]);

	self.pers["pri_pistel_ammo_prib"] = self getweaponslotammo("primaryb");

	thread back2uo_pistel_ammo_slot("primaryb", self.pers["pri_pistel_ammo_prib"]);

	back2uo\_back2uo_cvars::back2uo_logevent("weapon", "pistolammo", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " primary=" + self.pers["pri_pistel_ammo_pri"] + " primaryb=" + self.pers["pri_pistel_ammo_prib"]);
}

/*
=============
back2uo_pistel_ammo_slot

Keeps the reserve ammo of a weapon slot at least at the given value, checked every
0.1 seconds until the player dies or disconnects.
Called on: player
Params: slot - "primary" or "primaryb"
		ammo - reserve ammo amount to maintain
=============
*/
back2uo_pistel_ammo_slot(slot, ammo)
{
	back2uo\_back2uo_cvars::back2uo_logprint("Weapon Pistol Ammo in Slot", "Run");

	level endon("back2uo_killthreads");
	self endon("disconnect");
	self endon("back2uo_life_end");

	for(;;)
	{
		inslot_ammo = self getweaponslotammo(slot);

		if(inslot_ammo < ammo)
		{
			self setweaponslotammo(slot, ammo);
		}

		wait 0.1;
	}
}

/*
=============
back2uo_weaponlimit_get

Returns how many players may carry a weapon at the same time (cvars back2uo_*_lmd), or
undefined if the weapon has no limit or the limits are off (back2uo_weapons_lmd_active 0).
Params: weapon - weapon name
=============
*/
back2uo_weaponlimit_get(weapon)
{
	if(!isdefined(game["back2uo_weaponlimit_enable"]) || !game["back2uo_weaponlimit_enable"]) return undefined;

	switch(weapon)
	{
	case "springfield_mp":
		return level.back2uo_springfield_limit;
	case "mosin_nagant_sniper_mp":
		return level.back2uo_nagantsniper_limit;
	case "enfield_scope_mp":
		return level.back2uo_enfieldsniper_limit;
	case "kar98k_sniper_mp":
		return level.back2uo_kar98sniper_limit;
	case "shotgun_mp_allies":
		return level.back2uo_shotgun_allies_limit;
	case "shotgun_mp_axis":
		return level.back2uo_shotgun_axis_limit;
	}

	return undefined;
}

/*
=============
back2uo_snipershotgun_limiter

With back2uo_weaponlimit_enable on, counts every 0.5 seconds how many team players have
chosen each sniper rifle / shotgun. When a weapon reaches its limit (level.back2uo_*_limit)
it is marked full in level.back2uo_weaponlimit_full[weapon]: the weapon menu shows it as
not allowed (ui_allow_*) and maps\mp\gametypes\_weapons::restrictWeaponByServerCvars() refuses
it for everyone except the players who already have it. The admin's scr_allow_* cvars are
never changed.
Called on: level (from _back2uo_player.gsc)
=============
*/
back2uo_snipershotgun_limiter()
{
	if(!game["back2uo_weaponlimit_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Weapon Sniper & Shotgun Limit", "Run");

	level endon("back2uo_killthreads");

	// Limited weapons and their limit (players per weapon)
	names[0] = "springfield_mp";
	names[1] = "mosin_nagant_sniper_mp";
	names[2] = "enfield_scope_mp";
	names[3] = "kar98k_sniper_mp";
	names[4] = "shotgun_mp_allies";
	names[5] = "shotgun_mp_axis";

	limits = [];
	for(n = 0; n < names.size; n++)
		limits[n] = back2uo_weaponlimit_get(names[n]);

	level.back2uo_weaponlimit_full = [];

	for(;;)
	{
		counts = [];

		for(n = 0; n < names.size; n++)
			counts[names[n]] = 0;

		// Every player of a team counts, also while dead (the weapon is kept for the respawn).
		players = getentarray("player", "classname");

		for(i = 0; i < players.size; i++)
		{
			player = players[i];

			if(!isdefined(player.pers["team"]) || (player.pers["team"] != "allies" && player.pers["team"] != "axis")) continue;
			if(!isdefined(player.pers["weapon"]) || !isdefined(counts[player.pers["weapon"]])) continue;

			counts[player.pers["weapon"]]++;
		}

		for(n = 0; n < names.size; n++)
		{
			// Full as soon as the limit is reached (not only when it is exceeded)
			full = (counts[names[n]] >= limits[n]);

			if(!isdefined(level.back2uo_weaponlimit_full[names[n]]) || level.back2uo_weaponlimit_full[names[n]] != full)
			{
				level.back2uo_weaponlimit_full[names[n]] = full;

				if(full) limit_event = "full";
				else limit_event = "free";
				back2uo\_back2uo_cvars::back2uo_logevent("weaponlimit", limit_event, "weapon=" + names[n] + " count=" + counts[names[n]] + " limit=" + limits[n]);

				// Refresh the weapon menu of all players
				if(isdefined(level.weapons) && isdefined(level.weapons[names[n]]))
					maps\mp\gametypes\_weapons::updateAllowedAllClients(names[n]);
			}
		}

		wait 0.5;
	}
}

/*
=============
back2uo_weaponpickup

Handles one dropped weapon. All players within reach (back2uo_pickup_inreach) are checked every
0.1 seconds; within 60 units a player who does not carry this weapon sees the pickup icon (client cvar
back2uo_ui_weaponpickup_object) and can swap it in with the use key. A player who already
holds the same weapon gets its ammo added instead. Ends when the weapon model is deleted
(picked up or removed by back2uo_weaponclear). Only active with the sprint system enabled.
Called on: the dropping player (from _weapons.gsc dropWeapon hook)
Params: weapon - weapon name
		clipammo - ammo in the clip
		slotammo - reserve ammo
		object - the dropped script_model
		origin - position of the dropped weapon
		slotmaxammo - spawn reserve ammo of the weapon, used as ammo top-up cap
		currentslot - slot the weapon was dropped from ("primary" / "primaryb")
=============
*/
back2uo_weaponpickup(weapon, clipammo, slotammo, object, origin, slotmaxammo, currentslot)
{
	if(!game["back2uo_sprint_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Weapon Pickup", "Run");

	// [1] = HUD icon index, [2] = display name
	weaponinfo = back2uo_weaponpickup_icon(weapon);

	if(back2uo\_back2uo_cvars::back2uo_logactive())
	{
		maxammo = "none";
		if(isdefined(slotmaxammo)) maxammo = slotmaxammo;
		slot = "none";
		if(isdefined(currentslot)) slot = currentslot;

		back2uo\_back2uo_cvars::back2uo_logevent("weapon", "drop", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " weapon=" + weapon + " clip=" + clipammo + " ammo=" + slotammo + " maxammo=" + maxammo + " slot=" + slot + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(origin));
	}

	// Players that target this weapon (other.weapon_origin == origin) after the last pass.
	targets = [];

	// Every player within reach is handled each pass.
	while(isdefined(object))
	{
		wait 0.1;

		// Only players near the weapon: zk_libcod filters in C++, without it a script loop.
		// 200 units around the eye cover the whole reach cylinder (radius 100, height 100).
		players = back2uo\_back2uo_libcod::back2uo_libcod_getplayersbyvieworigininrange(origin, 200 * 200, undefined);
		touching = [];

		for(i = 0; i < players.size; i++)
		{
			other = players[i];

			if(other.sessionstate != "playing" || !back2uo_pickup_inreach(other.origin, origin)) continue;

			touching[touching.size] = other;

			if(back2uo_weaponpickup_player(other, weapon, clipammo, slotammo, object, origin, slotmaxammo, currentslot, weaponinfo))
			{
				// Picked up: ends this thread.
				if(isdefined(object)) object delete();
				break;
			}
		}

		// Out of reach, died, spectating or disconnected: release this weapon as pickup target.
		for(i = 0; i < targets.size; i++)
		{
			if(isdefined(targets[i]) && back2uo_pickup_istarget(targets[i].weapon_origin, origin) && !back2uo_pickup_inlist(touching, targets[i]))
				targets[i] back2uo_weaponpickup_release();
		}

		targets = [];

		for(i = 0; i < touching.size; i++)
		{
			if(back2uo_pickup_istarget(touching[i].weapon_origin, origin)) targets[targets.size] = touching[i];
		}
	}

	// Weapon is gone: release every player that still targets it.
	for(i = 0; i < targets.size; i++)
	{
		if(isdefined(targets[i]) && back2uo_pickup_istarget(targets[i].weapon_origin, origin))
			targets[i] back2uo_weaponpickup_release();
	}
}

/*
=============
back2uo_pickup_inreach

Returns true if a player at pos can reach the pickup at origin: the area of the former
trigger_radius (radius 100, height 100 above origin), widened by the player's box (15 units to
the side, 72 units high). Replaces the trigger, so a pickup is one entity, not two.
Params: pos - player origin
		origin - origin of the pickup
=============
*/
back2uo_pickup_inreach(pos, origin)
{
	dz = pos[2] - origin[2];
	if(dz > 100 || dz < -72) return false;

	dx = pos[0] - origin[0];
	dy = pos[1] - origin[1];

	return (dx * dx + dy * dy <= 115 * 115);
}

/*
=============
back2uo_pickup_istarget

Returns true if a player's pickup target is the pickup at origin. Callers check
isdefined(player) first (a disconnected player); the entity of a disconnected player can be
reused by a new one, which has no target yet.
Params: target - the player's pickup target origin (weapon_origin / medi_origin)
		origin - origin of the pickup
=============
*/
back2uo_pickup_istarget(target, origin)
{
	return (isdefined(target) && target == origin);
}

/*
=============
back2uo_pickup_inlist

Returns true if the player is in the list.
Params: list - array of players
		player - player entity
=============
*/
back2uo_pickup_inlist(list, player)
{
	for(i = 0; i < list.size; i++)
	{
		if(list[i] == player) return true;
	}

	return false;
}

/*
=============
back2uo_weaponpickup_player

One pass of back2uo_weaponpickup for one player within reach: shows or hides the pickup
icon, swaps the weapon in on a fresh use key press, or adds its ammo if the player holds the same weapon.
Params: other - player within reach
		weapon .. currentslot - see back2uo_weaponpickup
		weaponinfo - result of back2uo_weaponpickup_icon(weapon)
Returns: true if the player took the weapon or its ammo, otherwise false
=============
*/
back2uo_weaponpickup_player(other, weapon, clipammo, slotammo, object, origin, slotmaxammo, currentslot, weaponinfo)
{
	other.pers["weapon_exist"] = false;

	// Initialize the per-player pickup state on first contact.
	if(!isdefined(other.pers["weapon_pickupwait"])) other.pers["weapon_pickupwait"] = false;
	if(!isdefined(other.pers["weapon_dopple"])) other.pers["weapon_dopple"] = false;
	if(!isdefined(other.pers["usebutton_holdpress"])) other.pers["usebutton_holdpress"] = false;
	if(!isdefined(other.pers["weaponpickup_msg"])) other.pers["weaponpickup_msg"] = false;
	if(!isdefined(other.back2uo_playerdo)) other.back2uo_playerdo = "none";

	// With several weapons in range, only the one the player is already targeting
	// (other.weapon_origin) is handled. A target out of reach (or already gone) is released,
	// otherwise the player could not pick up any weapon for the rest of the map.
	if(isdefined(other.weapon_origin) && other.weapon_origin != origin)
	{
		if(distance(other.origin, other.weapon_origin) < 60) return false;

		other.weapon_origin = undefined;
	}

	// Short cooldown (1 second) after the player just picked up a weapon.
	if(other.pers["weapon_pickupwait"] == true)
	{
		if(isdefined(other.back2uo_pickupwait_end) && gettime() < other.back2uo_pickupwait_end) return false;

		other.pers["weapon_pickupwait"] = false;
	}

	// "dopple" (double): the player's other slot already holds this weapon (both
	// shotgun variants count as the same). The pickup would replace the current slot.
	if(other getWeaponSlotWeapon("primary") == other getcurrentweapon())
	{
		other.pers["weapon_dopple"] = false;
		other.pers["weaponpickup_slot"] = "primary";

		if(other getWeaponSlotWeapon("primaryb") == weapon) other.pers["weapon_dopple"] = true;

		if(other getWeaponSlotWeapon("primaryb") == "shotgun_mp_allies" && weapon == "shotgun_mp_axis") other.pers["weapon_dopple"] = true;
		if(other getWeaponSlotWeapon("primaryb") == "shotgun_mp_axis" && weapon == "shotgun_mp_allies") other.pers["weapon_dopple"] = true;
	}
	else
	{
		other.pers["weapon_dopple"] = false;
		other.pers["weaponpickup_slot"] = "primaryb";

		if(other getWeaponSlotWeapon("primary") == weapon) other.pers["weapon_dopple"] = true;

		if(other getWeaponSlotWeapon("primary") == "shotgun_mp_allies" && weapon == "shotgun_mp_axis") other.pers["weapon_dopple"] = true;
		if(other getWeaponSlotWeapon("primary") == "shotgun_mp_axis" && weapon == "shotgun_mp_allies") other.pers["weapon_dopple"] = true;
	}

	// "exist": the weapon in hand is the same weapon -> ammo pickup instead of swap.
	if(other getcurrentweapon() != weapon)
	{
		other.pers["weapon_exist"] = false;

		if(other getcurrentweapon() == "shotgun_mp_allies" && weapon == "shotgun_mp_axis") other.pers["weapon_exist"] = true;
		if(other getcurrentweapon() == "shotgun_mp_axis" && weapon == "shotgun_mp_allies") other.pers["weapon_exist"] = true;
	}
	else
	{
		other.pers["weapon_exist"] = true;
	}

	// Show the pickup icon when the weapon can be swapped in.
	if(other.pers["weapon_exist"] == false && other.pers["weapon_dopple"] == false && distance(other.origin, origin) < 60)
	{
		// Not while sprinting or busy (planting, defusing, on a turret).
		if(isdefined(other.pers["sprinting"]) && other.pers["sprinting"] == false && other.back2uo_playerdo == "none")
		{
			// The hint text is created on first use (see back2uo_weaponpickup_hud_draw).
			other back2uo\hud\_back2uo_weaponpickup::back2uo_weaponpickup_hud_draw();
			if(isdefined(other.back2uo_weaponpickup)) other.back2uo_weaponpickup.alpha = 0.8;
			other back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_weaponpickup_object", weaponinfo[1]);

			// Lock this weapon as the player's pickup target.
			other.weapon_origin = origin;
		}
		else
		{
			if(isdefined(other.back2uo_weaponpickup)) other.back2uo_weaponpickup.alpha = 0;
			other back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_weaponpickup_object", 0);
		}
	}
	else
	{
		other back2uo_weaponpickup_release();
	}

	// Require the use key to be released between actions, and treat it as held
	// while planting/defusing so the bomb use press does not pick up a weapon.
	if(!other usebuttonpressed() && other.pers["usebutton_holdpress"] == true)
	{
		other.pers["usebutton_holdpress"] = false;
	}
	else if(other.back2uo_playerdo == "plant" || other.back2uo_playerdo == "defuse")
	{
		other.pers["usebutton_holdpress"] = true;
	}

	// Swap: fresh use key press near the weapon.
	if(other.pers["weapon_exist"] == false && other.pers["weapon_dopple"] == false && distance(other.origin, origin) < 60 && other usebuttonpressed() && other.pers["usebutton_holdpress"] == false && other.back2uo_playerdo == "none")
	{
		if(!(isdefined(other.planting) && other.planting) && !(isdefined(other.defuse) && other.defuse))
		{
			if(isdefined(other.pers["sprinting"]) && other.pers["sprinting"] == false)
			{
				if(!isDefined(object)) return false;

					other.pers["usebutton_holdpress"] = true;

				back2uo\_back2uo_cvars::back2uo_logevent("weapon", "pickup", back2uo\_back2uo_cvars::back2uo_logplayer(other) + " old=" + other getcurrentweapon() + " new=" + weapon + " slot=" + other.pers["weaponpickup_slot"] + " clip=" + clipammo + " ammo=" + slotammo + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(origin));

				// Drop the current weapon first (spawns its own pickup), then put the
				// new weapon into the freed slot.
				other maps\mp\gametypes\_weapons::dropWeapon();

				if(other.pers["weaponpickup_slot"] == "primary")
				{
					other setweaponslotweapon("primary", weapon);
					other setweaponslotammo("primary", slotammo);
					other setweaponslotclipammo("primary", clipammo);
				}
				else
				{
					other setweaponslotweapon("primaryb", weapon);
					other setweaponslotammo("primaryb", slotammo);
					other setweaponslotclipammo("primaryb", clipammo);
				}

				other switchToWeapon(weapon);

				other back2uo\_back2uo_sounds::back2uo_playsound("weap_pickup");

				other back2uo_weaponpickup_release();

				// Remember the max reserve ammo for later ammo top-ups of this slot.
				if(other.pers["weaponpickup_slot"] == "primary")
				{
					other.pers["back2uo_weaponspawn_prislotammo"] = slotmaxammo;
				}
				else
				{
					other.pers["back2uo_weaponspawn_pribslotammo"] = slotmaxammo;
				}

				other.pers["weapon_pickupwait"] = true;
				other.back2uo_pickupwait_end = gettime() + 1000;
				other.pers["weapon_pickupsprintwait"] = true;

				return true;
			}
		}
	}

	// Ammo pickup: the player holds the same weapon; add its ammo if below the cap.
	if(other.pers["weapon_exist"] == true && distance(other.origin, origin) < 60)
	{
		if(!isDefined(object)) return false;

		// Ammo cap: spawn reserve of the slot the weapon was dropped from.
		if(isdefined(currentslot) && currentslot == "primary")
			weapon_maxslotammo = other.pers["back2uo_weaponspawn_prislotammo"];
		else
			weapon_maxslotammo = other.pers["back2uo_weaponspawn_pribslotammo"];

		slot = other.pers["weaponpickup_slot"];

		if(other getweaponslotammo(slot) < weapon_maxslotammo)
		{
			other.pers["weaponpickup_ammo"] = other getweaponslotammo(slot);
			other.pers["weaponpickup_clipammo"] = other getweaponslotclipammo(slot);

			other setweaponslotammo(slot, other.pers["weaponpickup_ammo"] + slotammo);
			other setweaponslotclipammo(slot, other.pers["weaponpickup_clipammo"] + clipammo);

			back2uo\_back2uo_cvars::back2uo_logevent("weapon", "ammo", back2uo\_back2uo_cvars::back2uo_logplayer(other) + " weapon=" + weapon + " slot=" + slot + " before=" + other.pers["weaponpickup_ammo"] + " added=" + slotammo + " clipbefore=" + other.pers["weaponpickup_clipammo"] + " clipadded=" + clipammo + " max=" + weapon_maxslotammo);

			other back2uo\_back2uo_sounds::back2uo_playsound("weap_ammo_pickup");

			other iprintln(&"GAME_PICKUP_AMMO", weaponinfo[2]);

			other back2uo_weaponpickup_release();

			return true;
		}
	}

	return false;
}

/*
=============
back2uo_weaponpickup_release

Clears the player's weapon pickup target and hides the pickup icon.
Called on: self = player
=============
*/
back2uo_weaponpickup_release()
{
	self.weapon_origin = undefined;
	if(isdefined(self.back2uo_weaponpickup)) self.back2uo_weaponpickup.alpha = 0;
	self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_weaponpickup_object", 0);
}

/*
=============
back2uo_weaponclear

Deletes a dropped weapon model after 40 seconds; this also ends its
back2uo_weaponpickup thread.
Called on: the dropped weapon script_model
=============
*/
back2uo_weaponclear()
{
	back2uo\_back2uo_cvars::back2uo_logprint("Pickup Weapon", "Clear");

	if(!isDefined(self)) return;

	wait 40;

	if(isDefined(self))
	{
		back2uo\_back2uo_cvars::back2uo_logevent("weapon", "expire", "lifetime=40 pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin));
		self delete();
	}
}

/*
=============
back2uo_weaponpickup_icon

Looks up the HUD pickup icon index (matched by the client hud.menu via the
back2uo_ui_weaponpickup_object cvar) and the display name of a weapon.
Params: weapon - weapon name
Returns: array [1] = icon index (0 = none), [2] = display name; 0 if weapon is undefined
=============
*/
back2uo_weaponpickup_icon(weapon)
{
	if(!isdefined(weapon)) return 0;

	weaponinfo = [];

	switch(weapon)
	{
	default:
		weaponinfo[1] = 0;
		weaponinfo[2] = "Unknow";
		break;

	case "TT30_mp":
		weaponinfo[1] = 1;
		weaponinfo[2] = "TT30";
		break;

	case "luger_mp":
		weaponinfo[1] = 2;
		weaponinfo[2] = "Luger";
		break;

	case "colt_mp":
		weaponinfo[1] = 3;
		weaponinfo[2] = "Colt.45";
		break;

	case "webley_mp":
		weaponinfo[1] = 4;
		weaponinfo[2] = "Webley";
		break;

	case "bar_mp":
		weaponinfo[1] = 5;
		weaponinfo[2] = &"WEAPON_BAR";
		break;

	case "bren_mp":
		weaponinfo[1] = 6;
		weaponinfo[2] = &"WEAPON_BREN";
		break;

	case "enfield_mp":
		weaponinfo[1] = 7;
		weaponinfo[2] = &"WEAPON_LEEENFIELD";
		break;

	case "enfield_scope_mp":
		weaponinfo[1] = 8;
		weaponinfo[2] = &"WEAPON_SCOPEDLEEENFIELD";
		break;

	case "g43_mp":
		weaponinfo[1] = 9;
		weaponinfo[2] = &"WEAPON_G43";
		break;

	case "g43_sniper_mp":
		weaponinfo[1] = 10;
		weaponinfo[2] = &"WEAPON_SCOPEDG43";
		break;

	case "greasegun_mp":
		weaponinfo[1] = 11;
		weaponinfo[2] = &"WEAPON_GREASEGUN";
		break;

	case "kar98k_mp":
		weaponinfo[1] = 12;
		weaponinfo[2] = &"WEAPON_KAR98K";
		break;

	case "m1carbine_mp":
		weaponinfo[1] = 13;
		weaponinfo[2] = &"WEAPON_M1A1CARBINE";
		break;

	case "m1garand_mp":
		weaponinfo[1] = 14;
		weaponinfo[2] = &"WEAPON_M1GARAND";
		break;

	case "mp40_mp":
		weaponinfo[1] = 15;
		weaponinfo[2] = &"WEAPON_MP40";
		break;

	case "mp44_mp":
		weaponinfo[1] = 16;
		weaponinfo[2] = &"WEAPON_MP44";
		break;

	case "PPS42_mp":
		weaponinfo[1] = 17;
		weaponinfo[2] = &"WEAPON_PPS42";
		break;

	case "ppsh_mp":
		weaponinfo[1] = 18;
		weaponinfo[2] = &"WEAPON_PPSH";
		break;

	case "kar98k_sniper_mp":
		weaponinfo[1] = 19;
		weaponinfo[2] = &"WEAPON_SCOPEDKAR98K";
		break;

	case "springfield_mp":
		weaponinfo[1] = 20;
		weaponinfo[2] = &"WEAPON_SPRINGFIELD";
		break;

	case "shotgun_mp":
	case "shotgun_mp_allies":
	case "shotgun_mp_axis":
		weaponinfo[1] = 21;
		weaponinfo[2] = &"WEAPON_SHOTGUN";
		break;

	case "sten_mp":
		weaponinfo[1] = 22;
		weaponinfo[2] = &"WEAPON_STEN";
		break;

	case "SVT40_mp":
		weaponinfo[1] = 23;
		weaponinfo[2] = &"WEAPON_SVT40";
		break;

	case "thompson_mp":
		weaponinfo[1] = 24;
		weaponinfo[2] = &"WEAPON_THOMPSON";
		break;

	case "mosin_nagant_mp":
		weaponinfo[1] = 25;
		weaponinfo[2] = &"WEAPON_MOSINNAGANT";
		break;

	case "mosin_nagant_sniper_mp":
		weaponinfo[1] = 26;
		weaponinfo[2] = &"WEAPON_SCOPEDMOSINNAGANT";
		break;

	case "panzerschreck_mp":
		weaponinfo[1] = 27;
		weaponinfo[2] = &"WEAPON_PANZERSCHRECK";
		break;
	}

	return weaponinfo;
}

/*
=============
back2uo_turret_inradius

Starts back2uo_turret_trigger on every misc_turret and misc_mg42 entity. Consecutive
entities at the same origin are skipped so a turret is only handled once.
Called on: level (from _back2uo_player.gsc)
=============
*/
back2uo_turret_inradius()
{
	if(!game["back2uo_sprint_enable"]) return;

	if(level.back2uo_turret_allow != 1) return;

	weapon_turret = getentarray("misc_turret", "classname");
	level.back2uo_misc_turret_origin = (0,0,0);

	for (t=0; t < weapon_turret.size; t++)
	{
		if(weapon_turret[t].origin != level.back2uo_misc_turret_origin)
		{
			level.back2uo_misc_turret_origin = weapon_turret[t].origin;

			weapon_turret[t] thread back2uo_turret_trigger();
		}
	}

	weapon_mg42 = getentarray("misc_mg42", "classname");
	level.back2uo_misc_mg42_origin = (0,0,0);

	for (t=0; t < weapon_mg42.size; t++)
	{
		if(weapon_mg42[t].origin != level.back2uo_misc_mg42_origin)
		{
			level.back2uo_misc_mg42_origin = weapon_mg42[t].origin;

			weapon_mg42[t] thread back2uo_turret_trigger();
		}
	}

	back2uo\_back2uo_cvars::back2uo_logevent("turret", "init", "misc_turret=" + weapon_turret.size + " misc_mg42=" + weapon_mg42.size);
}

/*
=============
back2uo_turret_trigger

Spawns a trigger_radius (radius 200, height 100) around a turret and marks players
standing in its use position with back2uo_playerdo = "turret_use" (blocks sprinting and
weapon pickup). Reset to "none" when they leave that position.
Called on: turret entity
=============
*/
back2uo_turret_trigger()
{
	trigger = spawn("trigger_radius", self.origin, 0, 200, 100);
	other = "";

	back2uo\_back2uo_cvars::back2uo_logprint("Turret Trigger", "Spawn");

	if(back2uo\_back2uo_cvars::back2uo_logactive())
	{
		turret_weapon = "none";
		if(isdefined(self.weaponinfo)) turret_weapon = self.weaponinfo;

		back2uo\_back2uo_cvars::back2uo_logevent("turret", "spawn", "weapon=" + turret_weapon + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin));
	}

	while(isdefined(self))
	{
		wait 0.1;

		trigger waittill("trigger", other);

		if(isdefined(other) && isAlive(other) && other.sessionstate == "playing")
		{
			if(!isdefined(other.back2uo_playerdo)) other.back2uo_playerdo = "none";

			// Only switch between "none" and "turret_use"; never overwrite plant/defuse etc.
			if(other.back2uo_playerdo != "none" && other.back2uo_playerdo != "turret_use") continue;

			// Dot product of the turret facing and the turret-to-player direction:
			// negative = player is behind the gun, where the operator stands.
			dotforward = anglestoforward(self.angles);
			angles = vectortoangles(other.origin - self.origin);
			forward = anglestoforward(angles);

			playerdistance = distance(other.origin, self.origin);
			playerangles = vectordot(dotforward,forward);

			// The .30 cal needs the player more directly behind it.
			if(self.weaponinfo == "30cal_prone_mp" || self.weaponinfo == "30cal_stand_mp") playerangles_max = -0.75;
			else playerangles_max = -0.55;

			// Behind the gun at 47-130 units, or very close (35-46 units) from any side.
			// Previous state, to log only changes
			playerdo_old = other.back2uo_playerdo;

			if(playerdistance < 131 && playerdistance > 46 && playerangles < playerangles_max)
			{
				other.back2uo_playerdo = "turret_use";
			}
			else if(playerdistance < 47 && playerdistance > 34)
			{
				other.back2uo_playerdo = "turret_use";
			}
			else
			{
				if(other.back2uo_playerdo == "turret_use") other.back2uo_playerdo = "none";
			}

			if(other.back2uo_playerdo != playerdo_old)
			{
				if(other.back2uo_playerdo == "turret_use") turret_event = "use";
				else turret_event = "leave";
				back2uo\_back2uo_cvars::back2uo_logevent("turret", turret_event, back2uo\_back2uo_cvars::back2uo_logplayer(other) + " distance=" + int(playerdistance) + " angle=" + playerangles + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin));
			}
		}
	}
}

/*
=============
back2uo_turret_overheat_init

MG overheat: an MG fires at most back2uo_turret_firetime seconds in a row, then it stops
and smoke rises from it until it has cooled down for back2uo_turret_cooldown seconds. From
back2uo_turret_stutter percent heat the MG stutters before it stops: the fire key is blocked for
a part of every second, the hotter the more (back2uo_turret_stutter). No HUD.
The heat belongs to the MG position, not to the player: all turret entities at the same
origin (stand/duck/prone variants) share one heat value, a new gunner gets a hot MG.
Needs zk_libcod (getTurretOwner and the fire block of server/extra/back2uo_turret.cpp);
without it the feature stays off.
Called on: level (from _back2uo_player.gsc)
=============
*/
back2uo_turret_overheat_init()
{
	if(!level.back2uo_turret_allow || !level.back2uo_turret_overheat) return;

	if(!back2uo\_back2uo_libcod::back2uo_libcod_active())
	{
		back2uo\_back2uo_cvars::back2uo_logevent("turret", "overheat", "state=off reason=nolibcod");
		return;
	}

	turrets = getentarray("misc_turret", "classname");
	mg42 = getentarray("misc_mg42", "classname");
	for(i = 0; i < mg42.size; i++) turrets[turrets.size] = mg42[i];

	// Group by origin; the first turret of a group holds the shared heat.
	leaders = [];
	for(i = 0; i < turrets.size; i++)
	{
		leader = undefined;
		for(l = 0; l < leaders.size; l++)
		{
			if(leaders[l].origin == turrets[i].origin)
			{
				leader = leaders[l];
				break;
			}
		}

		if(!isdefined(leader))
		{
			leader = turrets[i];
			leader.back2uo_turretgroup = [];
			leaders[leaders.size] = leader;
		}

		leader.back2uo_turretgroup[leader.back2uo_turretgroup.size] = turrets[i];
	}

	for(l = 0; l < leaders.size; l++) leaders[l] thread back2uo_turret_overheat();

	back2uo\_back2uo_cvars::back2uo_logevent("turret", "overheat", "state=on positions=" + leaders.size + " firetime=" + level.back2uo_turret_firetime + " cooldown=" + level.back2uo_turret_cooldown);
}

/*
=============
back2uo_turret_heatstep

One step of the MG heat. heat is in seconds of continuous fire (0 .. firetime). Firing adds
dt; otherwise the MG cools down at firetime/cooldown per second, so a fully hot MG needs
exactly cooldown seconds. Once heat reaches firetime the MG is overheated and stays so until
heat is back at 0. Returns [0] = new heat, [1] = overheated.
=============
*/
back2uo_turret_heatstep(heat, overheated, firing, dt, firetime, cooldown)
{
	if(!overheated && firing)
	{
		heat += dt;

		if(heat >= firetime)
		{
			heat = firetime;
			overheated = true;
		}
	}
	else
	{
		heat -= dt * firetime / cooldown;

		if(heat <= 0)
		{
			heat = 0;
			overheated = false;
		}
	}

	result = [];
	result[0] = heat;
	result[1] = overheated;
	return result;
}

/*
=============
back2uo_turret_kickgunner

Waits delay seconds, then takes the player off the MG with stopUseTurret, but only if the
player still uses one of the turrets of this MG position by then.
Called on: self = player; mg = first turret entity of the MG position (back2uo_turretgroup)
=============
*/
back2uo_turret_kickgunner(mg, delay)
{
	self endon("disconnect");
	self endon("killed_player");

	wait delay;

	if(!isdefined(mg) || !isAlive(self)) return;

	for(i = 0; i < mg.back2uo_turretgroup.size; i++)
	{
		turret = mg.back2uo_turretgroup[i];
		if(!isdefined(turret)) continue;

		owner = turret back2uo\_back2uo_libcod::back2uo_libcod_getturretowner();
		if(isdefined(owner) && owner == self)
		{
			self back2uo\_back2uo_libcod::back2uo_libcod_stopuseturret();
			return;
		}
	}
}

/*
=============
back2uo_turret_overheat

Heat loop of one MG position (every 0.1 s). Finds the gunner of the group with
getTurretOwner, counts the time the fire key is held, blocks the fire key while overheated
(and takes the gunner off the MG with stopUseTurret 3 s after the block starts) and plays the smoke from 60 % heat (denser the hotter, see back2uo_turret_smokeinterval)
and a hissing loop (mg_overheat_hiss) for the whole cooldown.
The block is taken back from a gunner who leaves the MG or once it has cooled down.
Called on: first turret entity of an MG position (back2uo_turretgroup)
=============
*/
back2uo_turret_overheat()
{
	dt = 0.1;
	heat = 0;
	overheated = false;
	blocked = undefined;	// player whose fire key this MG blocks
	smoketime = 0;
	stutterblocked = undefined;	// player whose fire key is blocked for the stutter
	stutterstep = 0;	// 0.1 s step within the stutter cycle
	lastfiring = false;
	hiss = undefined;	// script_origin with the hissing loop while overheated
	aim = self.angles;	// barrel direction, from the gunner's view while manned

	while(isdefined(self))
	{
		wait dt;

		gunner = undefined;
		for(i = 0; i < self.back2uo_turretgroup.size; i++)
		{
			turret = self.back2uo_turretgroup[i];
			if(!isdefined(turret)) continue;

			owner = turret back2uo\_back2uo_libcod::back2uo_libcod_getturretowner();
			if(isdefined(owner) && isplayer(owner) && isAlive(owner))
			{
				gunner = owner;
				break;
			}
		}

		firing = (isdefined(gunner) && gunner attackButtonPressed());

		// A key blocked for the stutter reads as released: it still counts as held.
		if(isdefined(stutterblocked) && isdefined(gunner) && stutterblocked == gunner) firing = lastfiring;
		lastfiring = firing;

		was_overheated = overheated;

		step = back2uo_turret_heatstep(heat, overheated, firing, dt, level.back2uo_turret_firetime, level.back2uo_turret_cooldown);
		heat = step[0];
		overheated = step[1];

		if(overheated && !was_overheated)
		{
			gunner_name = "none";
			if(isdefined(gunner)) gunner_name = back2uo\_back2uo_cvars::back2uo_logplayer(gunner);
			back2uo\_back2uo_cvars::back2uo_logevent("turret", "overheated", gunner_name + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin));
		}
		else if(!overheated && was_overheated)
		{
			back2uo\_back2uo_cvars::back2uo_logevent("turret", "cooled", "pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin));
		}

		// Stutter: a part of the 1 s cycle the fire key is blocked, more of it the hotter the barrel is.
		stutterwant = undefined;
		if(!overheated && isdefined(gunner) && back2uo_turret_stutter(heat / level.back2uo_turret_firetime, stutterstep, level.back2uo_turret_stutter)) stutterwant = gunner;

		stutterstep++;
		if(stutterstep >= 10) stutterstep = 0;

		if(isdefined(stutterblocked) && (!isdefined(stutterwant) || stutterblocked != stutterwant))
		{
			stutterblocked back2uo\_back2uo_libcod::back2uo_libcod_setturretfireblocked(false);
			stutterblocked = undefined;
		}

		if(isdefined(stutterwant) && !isdefined(stutterblocked))
		{
			stutterwant back2uo\_back2uo_libcod::back2uo_libcod_setturretfireblocked(true);
			stutterblocked = stutterwant;
		}

		// Fire block: only the current gunner, only while overheated.
		want = undefined;
		if(overheated) want = gunner;

		if(isdefined(blocked) && (!isdefined(want) || blocked != want))
		{
			blocked back2uo\_back2uo_libcod::back2uo_libcod_setturretfireblocked(false);
			blocked = undefined;
		}

		if(isdefined(want) && !isdefined(blocked))
		{
			want back2uo\_back2uo_libcod::back2uo_libcod_setturretfireblocked(true);
			want thread back2uo_turret_kickgunner(self, 3);
			blocked = want;
		}

		// The barrel follows the gunner's aim. An unmanned MG keeps its yaw and tips back
		// (muzzle up) by 45 degrees.
		if(isdefined(gunner)) aim = gunner getPlayerAngles();
		else aim = (self.angles[0] - 45, aim[1], 0);

		smokeorigin = self.origin + maps\mp\_utility::vectorScale(anglestoforward(aim), 16) + (0,0,10);

		// Hissing barrel in a loop for the whole cooldown.
		if(overheated)
		{
			if(!isdefined(hiss))
			{
				hiss = spawn("script_origin", smokeorigin);
				hiss back2uo\_back2uo_sounds::back2uo_playloopsound("mg_overheat_hiss");
			}
			else if(hiss.origin != smokeorigin)
			{
				hiss.origin = smokeorigin;
			}
		}
		else if(isdefined(hiss))
		{
			hiss stopLoopSound();
			hiss delete();
			hiss = undefined;
		}

		ratio = heat / level.back2uo_turret_firetime;
		smokeinterval = back2uo_turret_smokeinterval(ratio, overheated);

		// Smoke from the barrel jacket: starts as a warning at 60 % heat and gets denser
		// the hotter the barrel is.
		if(smokeinterval > 0)
		{
			smoketime -= dt;
			if(smoketime <= 0)
			{
				playfx(level.back2uo_effect["turret_overheat"], smokeorigin);
				smoketime = smokeinterval;
			}
		}
		else
		{
			smoketime = 0;
		}
	}

	if(isdefined(hiss))
	{
		hiss stopLoopSound();
		hiss delete();
	}
}

/*
=============
back2uo_turret_stutter

Whether the MG skips shots in this 0.1 s step of a 1 s cycle. Below start percent heat never. From
there on 2 of the 10 steps are blocked, up to 7 at full heat; the blocked steps are spread over the
cycle, so the MG stutters instead of pausing.
Params: ratio - heat / firetime, 0 .. 1
		step - 0 .. 9, step within the cycle
		start - heat in percent from which it stutters, 0 = never
=============
*/
back2uo_turret_stutter(ratio, step, start)
{
	if(start <= 0 || ratio * 100 < start) return false;

	// Order in which the 10 steps get blocked
	order = [];
	order[0] = 0; order[1] = 7; order[2] = 3; order[3] = 9; order[4] = 5;
	order[5] = 1; order[6] = 8; order[7] = 4; order[8] = 2; order[9] = 6;

	blocked = 2;
	if(start < 100) blocked = 2 + int((ratio * 100 - start) / (100 - start) * 5);
	if(blocked > 7) blocked = 7;

	return (order[step] < blocked);
}

/*
=============
back2uo_turret_smokeinterval

Seconds between two smoke puffs for a heat ratio (heat / firetime, 0 .. 1). Below 60 % no
smoke (returns 0). From 60 % to 100 % the interval goes from 1.0 s down to 0.4 s, an
overheated barrel smokes every 0.2 s.
=============
*/
back2uo_turret_smokeinterval(ratio, overheated)
{
	if(overheated) return 0.2;
	if(ratio < 0.6) return 0;

	return 1.0 - (ratio - 0.6) * 1.5;
}

/*
=============
back2uo_create_turret

Not in use (its only call in _back2uo_cvars.gsc is commented out). Spawns an MG42
turret at self's origin and angles.
Called on: entity providing origin and angles
=============
*/
back2uo_create_turret()
{
	turret = spawnTurret ("misc_turret", self.origin, "mg42_bipod_stand_mp");
	turret setmodel("xmodel/weapon_mg42");
	turret.name = "MG";
	turret.angles = self.angles;
	turret show();

	back2uo\_back2uo_cvars::back2uo_logevent("turret", "create", "pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin));

	// Disabled: limits for the turret's firing arc in degrees.
	//turret SetTopArc(40);
	//turret SetBottomArc(30);
	//turret SetLeftArc(45);
	//turret SetRightArc(45);
}
