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

	if(isAlive(bot))
	{
		bot back2uo\objects\_back2uo_satchel::back2uo_satchel_give(0);
		bot.health = health;
	}

	level.back2uo_testbots_attack = attack;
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
		if(isdefined(models[i].model) && models[i].model == "xmodel/b2u_satchel_projectile") count++;
	}

	return count;
}
