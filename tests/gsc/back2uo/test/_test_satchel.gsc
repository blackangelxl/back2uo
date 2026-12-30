/*
	Back2Uo v2.1 - tests for the satchel charge in back2uo\objects\_back2uo_satchel.gsc (test build only)

	Uses a living test bot, because the weapons and the throw need a real player. The key of the charge
	(bind 3 "openscriptmenu ingame satchel") is sent as the menu response it causes.
*/

/*
=============
run

Runs all satchel charge tests.
=============
*/
run()
{
	back2uo\test\_assert::suite("satchel");

	if(!isdefined(level.back2uo_satchel_weapon))
	{
		back2uo\test\_assert::skip("satchel", "no rank has satchel charges");
		return;
	}

	test_quake();
	test_flat();

	bot = undefined;
	for(t = 0; t < 200 && !isdefined(bot); t++)
	{
		players = getentarray("player", "classname");
		for(i = 0; i < players.size; i++)
		{
			if(isAlive(players[i]) && players[i].sessionstate == "playing" && players[i] back2uo\_back2uo_libcod::back2uo_libcod_isbot()) bot = players[i];
		}

		wait 0.05;
	}

	if(!isdefined(bot))
	{
		back2uo\test\_assert::skip("satchel", "no living test bot");
		return;
	}

	// The bot AI must not throw a charge on its own meanwhile
	attack = level.back2uo_testbots_attack;
	back2uo\bots\_back2uo_botai::back2uo_bot_setattack(0);
	wait 0.5;

	health = bot.health;
	bot.health = 100000;

	bot test_slot();
	bot test_throw();

	if(isAlive(bot)) bot test_rankup();
	if(isAlive(bot)) bot test_drop();

	if(isAlive(bot))
	{
		bot back2uo\objects\_back2uo_satchel::back2uo_satchel_give(0);
		bot.health = health;
	}

	level.back2uo_testbots_attack = attack;
}

/*
=============
test_flat

A lying pack has its thin axis (left-right) along the ground normal, on flat ground and on slopes.
=============
*/
test_flat()
{
	normals = [];
	normals[0] = (0, 0, 1);
	normals[1] = vectorNormalize((0.5, 0, 1));
	normals[2] = vectorNormalize((-0.3, 0.6, 1));

	for(i = 0; i < normals.size; i++)
	{
		for(yaw = 0; yaw < 360; yaw += 135)
		{
			angles = back2uo\objects\_back2uo_satchel::back2uo_satchel_flatangles(normals[i], yaw);
			back2uo\test\_assert::assert_true("flat on slope " + i + ", yaw " + yaw, distance(anglestoright(angles), normals[i]) < 0.01);
		}
	}
}

/*
=============
test_quake

The screen shake comes at the end of the fuse, not for a charge that is removed before.
The shake itself can only be seen on a game client. A script_origin stands in for the projectile.
=============
*/
test_quake()
{
	charge = spawn("script_origin", (0, 0, 0));
	start = gettime();
	shaken = back2uo\objects\_back2uo_satchel::back2uo_satchel_quake(charge, start + 500);
	back2uo\test\_assert::assert_eq("shake when the fuse is over", shaken, true);
	back2uo\test\_assert::assert_eq("shake not before the end of the fuse", (gettime() - start >= 500), true);

	charge thread test_quake_remove();
	shaken = back2uo\objects\_back2uo_satchel::back2uo_satchel_quake(charge, gettime() + 1000);
	back2uo\test\_assert::assert_eq("no shake for a removed charge", shaken, false);
}

test_quake_remove()
{
	wait 0.2;
	self delete();
}

/*
=============
test_rankup

A higher rank gives its charges at once, but only the ones the player has not got in this life.
Called on: self = test bot
=============
*/
test_rankup()
{
	saved = level.back2uo_rank_satchels;
	level.back2uo_rank_satchels[4] = 1;
	level.back2uo_rank_satchels[5] = 3;

	self back2uo\objects\_back2uo_satchel::back2uo_satchel_give(0);
	self.back2uo_satchel_got = 0;

	self back2uo\objects\_back2uo_satchel::back2uo_satchel_rankup(4);
	wait 0.2;
	back2uo\test\_assert::assert_eq("rank up gives a satchel at once", self.back2uo_satchels, 1);
	back2uo\test\_assert::assert_eq("rank up shows it on the hud", self.back2uo_ui_satchel, 1);

	self back2uo\objects\_back2uo_satchel::back2uo_satchel_rankup(7);
	wait 0.2;
	back2uo\test\_assert::assert_eq("next rank adds the difference", self.back2uo_satchels, 3);

	self back2uo\objects\_back2uo_satchel::back2uo_satchel_rankup(5);
	wait 0.2;
	back2uo\test\_assert::assert_eq("same rank again gives nothing", self.back2uo_satchels, 3);

	level.back2uo_rank_satchels = saved;
}

/*
=============
test_drop

A dropped charge: a burning one does not count, a player with room picks it up, a full one does not.
Called on: self = test bot
=============
*/
test_drop()
{
	saved = level.back2uo_rank_satchels;
	for(i = 1; i <= 5; i++) level.back2uo_rank_satchels[i] = 1;

	self back2uo\objects\_back2uo_satchel::back2uo_satchel_give(2);
	back2uo\test\_assert::assert_eq("drop count", self back2uo\objects\_back2uo_satchel::back2uo_satchel_dropcount(), 2);
	self.back2uo_satchel_fuse = gettime() + 3000;
	back2uo\test\_assert::assert_eq("burning charge is not dropped", self back2uo\objects\_back2uo_satchel::back2uo_satchel_dropcount(), 1);
	self.back2uo_satchel_fuse = undefined;

	self back2uo\objects\_back2uo_satchel::back2uo_satchel_give(0);
	pack = self back2uo\objects\_back2uo_satchel::back2uo_satchel_drop();
	back2uo\test\_assert::assert_true("nothing dropped without a charge", !isdefined(pack));

	// A bot with a charge drops it, then is left without one and picks it up
	self back2uo\objects\_back2uo_satchel::back2uo_satchel_give(1);
	pack = self back2uo\objects\_back2uo_satchel::back2uo_satchel_drop();
	back2uo\test\_assert::assert_true("charge dropped", isdefined(pack));
	self back2uo\objects\_back2uo_satchel::back2uo_satchel_give(0);
	wait 0.25;

	// Another bot may have been faster, or this one has moved away
	if(self.back2uo_satchels == 1) back2uo\test\_assert::assert_true("picked up charge is gone", !isdefined(pack));
	else back2uo\test\_assert::skip("satchel pickup", "bot moved away or another one was faster");

	if(isdefined(pack)) pack delete();

	self back2uo\objects\_back2uo_satchel::back2uo_satchel_give(1);
	back2uo\test\_assert::assert_eq("no room with the charges of the rank", self back2uo\objects\_back2uo_satchel::back2uo_satchel_hasroom(), false);
	self back2uo\objects\_back2uo_satchel::back2uo_satchel_give(0);
	wait 0.1;
	back2uo\test\_assert::assert_eq("room without a charge", self back2uo\objects\_back2uo_satchel::back2uo_satchel_hasroom(), true);

	level.back2uo_rank_satchels = saved;
}

/*
=============
test_slot

The second weapon stays in the slot until the player presses the key; the HUD count is on from the
start, and the charge is never dropped. The key again goes back to the main weapon.
Called on: self = test bot
=============
*/
test_slot()
{
	weapon = level.back2uo_satchel_weapon;

	self setWeaponSlotWeapon("primaryb", "webley_mp");
	self setWeaponSlotAmmo("primaryb", 13);
	self setWeaponSlotClipAmmo("primaryb", 4);
	self back2uo\objects\_back2uo_satchel::back2uo_satchel_give(2);
	wait 0.1;

	back2uo\test\_assert::assert_eq("second weapon stays in the slot", self getWeaponSlotWeapon("primaryb"), "webley_mp");
	back2uo\test\_assert::assert_eq("second weapon is remembered", self.back2uo_satchel_second, "webley_mp");
	back2uo\test\_assert::assert_eq("hud count before the change", self.back2uo_ui_satchel, 2);
	back2uo\test\_assert::assert_eq("no key bind for a bot", isdefined(self.back2uo_satchel_keyset), false);

	self test_take(weapon);

	back2uo\test\_assert::assert_eq("satchel in hand", self getCurrentWeapon(), weapon);
	back2uo\test\_assert::assert_eq("hud count", self.back2uo_ui_satchel, 2);
	back2uo\test\_assert::assert_eq("sprint with the satchel", self back2uo\objects\_back2uo_satchel::back2uo_satchel_cansprint(weapon), true);
	back2uo\test\_assert::assert_eq("sprint variant is a satchel", back2uo\objects\_back2uo_satchel::back2uo_satchel_is(weapon + "_sprint"), true);
	back2uo\test\_assert::assert_eq("no weapon change going on", self back2uo\objects\_back2uo_satchel::back2uo_satchel_selecting(), false);
	back2uo\test\_assert::assert_eq("second weapon still remembered", self.back2uo_satchel_second, "webley_mp");

	self maps\mp\gametypes\_weapons::dropWeapon();
	back2uo\test\_assert::assert_eq("satchel is not dropped", self getWeaponSlotWeapon("primaryb"), weapon);

	// The key again: main weapon in the hand, the second weapon is back in the slot
	primary = self getWeaponSlotWeapon("primary");
	self notify("menuresponse", "ingame", "satchel");
	for(t = 0; t < 60 && self getWeaponSlotWeapon("primaryb") != "webley_mp"; t++) wait 0.05;

	back2uo\test\_assert::assert_eq("main weapon in hand", self getCurrentWeapon(), primary);
	back2uo\test\_assert::assert_eq("second weapon is back after the change", self getWeaponSlotWeapon("primaryb"), "webley_mp");
	back2uo\test\_assert::assert_eq("its ammo", self getWeaponSlotAmmo("primaryb"), 13);
	back2uo\test\_assert::assert_eq("its clip", self getWeaponSlotClipAmmo("primaryb"), 4);
	back2uo\test\_assert::assert_eq("hud count with the main weapon", self.back2uo_ui_satchel, 2);

	// The weapon key goes back too
	self test_take(weapon);
	self switchToWeapon(primary);
	for(t = 0; t < 60 && self getWeaponSlotWeapon("primaryb") != "webley_mp"; t++) wait 0.05;
	back2uo\test\_assert::assert_eq("second weapon is back after the weapon key", self getWeaponSlotWeapon("primaryb"), "webley_mp");

	// The key goes back to the weapon that was in the hand before: here the second weapon
	self switchToWeapon("webley_mp");
	for(t = 0; t < 60 && self getCurrentWeapon() != "webley_mp"; t++) wait 0.05;
	wait 0.6;
	self test_take(weapon);
	self notify("menuresponse", "ingame", "satchel");
	for(t = 0; t < 60 && self getCurrentWeapon() != "webley_mp"; t++) wait 0.05;
	wait 0.6;
	back2uo\test\_assert::assert_eq("back to the second weapon", self getCurrentWeapon(), "webley_mp");
	back2uo\test\_assert::assert_eq("second weapon in its slot", self getWeaponSlotWeapon("primaryb"), "webley_mp");
	back2uo\test\_assert::assert_eq("second weapon ammo kept", self getWeaponSlotAmmo("primaryb"), 13);

	// And from the main weapon back to the main weapon
	self switchToWeapon(primary);
	for(t = 0; t < 60 && self getCurrentWeapon() != primary; t++) wait 0.05;
	wait 0.6;
	self test_take(weapon);
	self notify("menuresponse", "ingame", "satchel");
	for(t = 0; t < 60 && self getCurrentWeapon() != primary; t++) wait 0.05;
	back2uo\test\_assert::assert_eq("back to the main weapon", self getCurrentWeapon(), primary);
	wait 0.6;

	self test_take(weapon);
}

/*
=============
test_take

Presses the key of the charge: it goes into the second weapon slot and into the hand.
Called on: self = test bot
=============
*/
test_take(weapon)
{
	self notify("menuresponse", "ingame", "satchel");

	for(t = 0; t < 60 && self getCurrentWeapon() != weapon; t++) wait 0.05;
	wait 0.6;
}

/*
=============
test_throw

Throws both charges with the fire key. After the first one the next charge is in the hand, after the
last one the second weapon is back with its old ammo.
Called on: self = test bot with 2 satchel charges, one in the hand
=============
*/
test_throw()
{
	weapon = level.back2uo_satchel_weapon;

	for(left = 1; left >= 0; left--)
	{
		self fireWeapon(1);
		wait 0.3;
		self fireWeapon(0);

		for(t = 0; t < 60 && self.back2uo_satchels > left; t++) wait 0.05;
		wait 0.15;

		back2uo\test\_assert::assert_eq("satchel thrown, left " + left, self.back2uo_satchels, left);
		back2uo\test\_assert::assert_eq("hud count, left " + left, self.back2uo_ui_satchel, left);
		back2uo\test\_assert::assert_eq("satchel in flight, left " + left, test_flying() > 0, true);

		if(left == 0) break;

		for(t = 0; t < 60 && self getCurrentWeapon() != weapon; t++) wait 0.05;
		wait 0.6;

		back2uo\test\_assert::assert_eq("next satchel in hand", self getCurrentWeapon(), weapon);
	}

	for(t = 0; t < 60 && self getWeaponSlotWeapon("primaryb") != "webley_mp"; t++) wait 0.05;

	back2uo\test\_assert::assert_eq("second weapon is back", self getWeaponSlotWeapon("primaryb"), "webley_mp");
	back2uo\test\_assert::assert_eq("second weapon ammo", self getWeaponSlotAmmo("primaryb"), 13);
	back2uo\test\_assert::assert_eq("second weapon clip", self getWeaponSlotClipAmmo("primaryb"), 4);

	wait 5.5;

	back2uo\test\_assert::assert_eq("satchel models gone after the explosion", test_flying(), 0);
}

/*
=============
test_flying

Returns: the number of satchel models that are in flight or lie on the ground
=============
*/
test_flying()
{
	count = 0;
	models = getentarray("script_model", "classname");

	for(i = 0; i < models.size; i++)
	{
		if(isdefined(models[i].model) && models[i].model == "xmodel/b2u_satchel_projectile" && (!isdefined(models[i].targetname) || models[i].targetname != "satchel_pickup")) count++;
	}

	return count;
}
