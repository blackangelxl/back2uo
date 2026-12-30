/*
	Back2Uo v2.1 - satchel charge (as in United Offensive) in the second weapon slot.

	The rank decides how many satchel charges a player gets, on spawn and at once when he ranks up
	(back2uo_rank<n>_satchels, from hud\_back2uo_ranking.gsc). The weapon file satchel_charge_mp (z_back2uo_2.1_client.iwd) is a
	grenade that sits in a weapon slot, so it can be drawn, held, used for melee and thrown with the
	fire key.

	The charge shares the slot "primaryb" with the second weapon, normally the pistol. The server binds a
	key for it on the first spawn (level.back2uo_satchel_key, fixed 3): bind 3 "openscriptmenu ingame satchel"
	sends the menu response "satchel" (maps\mp\gametypes\_menus.gsc), which puts the charge into the
	slot and takes it in hand. The same key again, or the normal weapon keys, go back to the main weapon.
	The charge is only in the slot while it is in the hand; otherwise the second weapon is there. This
	uses stock script functions only, so it works the same with and without zk_libcod.

	A server cannot run a command on a client. The bind goes through the client cvar back2uo_clientcmd
	and the client menu b2u_clientcmd (ui_mp/scriptmenus/b2u_clientcmd.menu), which runs that cvar with
	vstr and closes again at once.

	The HUD shows icon and count from the spawn on, whatever is in the hand (client cvar
	back2uo_ui_satchel, ui_mp/hud/offhand.menu).

	Two ways to throw, chosen once per map:
	- Simple (satchel_charge_mp): the engine throws on its own 0.6 seconds after the key press.
	  The engine takes a weapon away as soon as its ammo is 0, which would cut off the throw
	  animation, so the player holds 2 ammo for one charge.
	- Cookable, when the frag grenades are cookable too (back2uo_spezial_grenade_active 1 or 2) and
	  zk_libcod runs (fuse time in the hand, spawnGrenade):
	  the engine cannot hold a grenade back in a weapon slot (cookOffHold only works for offhand
	  grenades). satchel_charge_cook_mp therefore has a hold time longer than the fuse, and this
	  script does the rest: when the key is released it swaps in satchel_charge_thrown_mp, whose
	  raise animation is the throw, and creates a live satchel_charge_mp with the fuse time left.

	Sprint with back2uo_sprint_mode 0 (weapon swap, _back2uo_sprint.gsc): satchel_charge_mp_sprint and
	satchel_charge_cook_mp_sprint. They cannot throw, the fire key ends the sprint.

	Every client plays the metallic bounce sounds of the frag grenade for any grenade projectile, the
	weapon file cannot change that. The projectile is therefore hidden while it flies (the server does
	not send hidden entities, so no bounce arrives either) and a model with its own sound goes along.
	That model is also what one sees of a charge on the ground: the engine picks the angles of a
	resting projectile itself, so satchel_charge_mp has the (practically) empty projectile model
	b2u_satchel_none, and the script lays its model flat on the ground (back2uo_satchel_lay).

	Dropped charges: a player who dies with charges left drops one pack (as with the grenades,
	_back2uo_player.gsc). Any player who walks over it gets one charge, up to the number of his rank,
	at least one.

	Player fields:
		back2uo_satchels          charges left in this life
		back2uo_satchel_got       charges the rank has given in this life, also the thrown ones
		back2uo_satchel_active    back2uo_satchel_run is running
		back2uo_satchel_selecting the key has been pressed and the charge is not in the hand yet
		back2uo_satchel_second    weapon that shares the slot with the charge, "none" if there is none
		back2uo_satchel_last      slot of the weapon in the hand before the charge: "primary" or "primaryb"
		back2uo_satchel_ammo      ammo of that weapon, back2uo_satchel_clipammo its loaded ammo
		back2uo_satchel_keyset    the key has been bound on this map
*/

/*
=============
back2uo_satchel_init

Chooses the weapon and precaches. level.back2uo_satchel_weapon is the charge in the weapon slot; it
stays undefined when no rank gets satchel charges.
Called on: level (from _weapons.gsc init, also when Back2Uo is off)
=============
*/
back2uo_satchel_init()
{
	if(!game["back2uo_enable"] || !game["back2uo_ranking_enable"]) return;

	most = 0;
	for(i = 1; i <= 5; i++)
	{
		if(level.back2uo_rank_satchels[i] > most) most = level.back2uo_rank_satchels[i];
	}

	if(most == 0) return;

	// Key the server binds for the charge (a fixed value, no cvar)
	level.back2uo_satchel_key = "3";
	precacheMenu("b2u_clientcmd");

	// Weapon of the projectile
	level.back2uo_satchel_live = "satchel_charge_mp";

	level.back2uo_satchel_weapon = "satchel_charge_mp";
	precacheItem("satchel_charge_mp");
	precacheModel("xmodel/b2u_satchel_projectile");

	if(game["back2uo_specialgrenade_enable"] && back2uo\_back2uo_libcod::back2uo_libcod_active())
	{
		level.back2uo_satchel_weapon = "satchel_charge_cook_mp";
		precacheItem("satchel_charge_cook_mp");
		precacheItem("satchel_charge_thrown_mp");
		precacheShader("gfx/reticle/center_cross.tga");
	}

	// Set in _weapons.gsc init before this call
	if(level.back2uo_sprint_weapons) precacheItem(level.back2uo_satchel_weapon + "_sprint");
}

/*
=============
back2uo_satchel_is

Params: weapon - weapon name
Returns: true for the satchel charge and its helper weapons
=============
*/
back2uo_satchel_is(weapon)
{
	return (weapon == "satchel_charge_mp" || weapon == "satchel_charge_cook_mp" || weapon == "satchel_charge_thrown_mp" || weapon == "satchel_charge_mp_sprint" || weapon == "satchel_charge_cook_mp_sprint");
}

/*
=============
back2uo_satchel_cansprint

Called on: self = player with a satchel charge in the hand
Params: weapon - weapon in the hand
Returns: true if it may be swapped for its *_sprint variant, i.e. it is neither lit nor being thrown
=============
*/
back2uo_satchel_cansprint(weapon)
{
	if(!isdefined(level.back2uo_satchel_weapon) || weapon != level.back2uo_satchel_weapon) return false;
	if(self attackButtonPressed() || self.back2uo_satchel_hold) return false;

	return (self back2uo\_back2uo_libcod::back2uo_libcod_getcooktime() == 0 && self getWeaponSlotClipAmmo("primaryb") == back2uo_satchel_clip());
}

/*
=============
back2uo_satchel_give

Sets the satchel charges for this life. The second weapon stays in the slot until the player changes.
Called on: self = player (on spawn, after the weapons have been handed out; on rank up)
Params: count - number of satchel charges
=============
*/
back2uo_satchel_give(count)
{
	self notify("back2uo_satchel_run");
	self notify("back2uo_satchel_reticle");
	if(isdefined(self.back2uo_satchel_cross)) self.back2uo_satchel_cross destroy();

	self.back2uo_satchels = 0;
	self.back2uo_satchel_active = false;
	self.back2uo_satchel_selecting = false;
	self.back2uo_satchel_second = "none";
	self.back2uo_satchel_last = "primary";
	self.back2uo_satchel_fuse = undefined;
	self.back2uo_satchel_hold = false;

	if(!isdefined(level.back2uo_satchel_weapon)) return;

	self back2uo_satchel_hud(count);
	self back2uo_satchel_bindkey();

	if(count <= 0) return;

	self.back2uo_satchels = count;

	if(level.back2uo_satchel_weapon == "satchel_charge_cook_mp") self thread back2uo_satchel_reticle();
	self thread back2uo_satchel_run();
	self thread back2uo_satchel_lifeend();
}

/*
=============
back2uo_satchel_bindkey

Binds the key for the charge, once per map (see the top of this file). The client menu runs the
client cvar with vstr; bind joins its remaining words, so no quotes are needed.
Called on: self = player (on spawn)
=============
*/
back2uo_satchel_bindkey()
{
	if(isdefined(self.back2uo_satchel_keyset)) return;
	if(self back2uo\_back2uo_libcod::back2uo_libcod_isbot()) return;

	self.back2uo_satchel_keyset = true;
	self setClientCvar("back2uo_clientcmd", "bind " + level.back2uo_satchel_key + " openscriptmenu ingame satchel");
	self openMenu("b2u_clientcmd");

	back2uo\_back2uo_cvars::back2uo_logevent("satchel", "bindkey", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " key=" + level.back2uo_satchel_key);
}

/*
=============
back2uo_satchel_select

Menu response "satchel" (the key of back2uo_satchel_bindkey): puts the charge into the second weapon
slot and takes it in hand. With the charge already in the hand it goes back to the main weapon, or to
the second weapon if there is no main weapon.
Called on: self = player (from maps\mp\gametypes\_menus.gsc)
=============
*/
back2uo_satchel_select()
{
	if(!isdefined(level.back2uo_satchel_weapon) || !isAlive(self) || self.sessionstate != "playing") return;
	if(!isdefined(self.back2uo_satchel_active) || !self.back2uo_satchel_active || self.back2uo_satchels <= 0) return;

	// Already on the way, lit or being thrown
	if(self.back2uo_satchel_selecting || self.back2uo_satchel_hold || isdefined(self.back2uo_satchel_fuse)) return;

	// The charge or its sprint variant is in the hand
	back = back2uo_satchel_is(self getCurrentWeapon());

	// Fire key held (the charge is being lit) or a throw by the engine has started (2 ammo for one charge)
	if(back && (self attackButtonPressed() || self getWeaponSlotClipAmmo("primaryb") < back2uo_satchel_clip())) return;

	self thread back2uo_satchel_take(back);
}

/*
=============
back2uo_satchel_take

Remembers the slot of the weapon in the hand, so the key goes back to that weapon.
Waits until the sprint has ended: it stops because back2uo_satchel_selecting is set, and gives back
the weapons it has swapped (back2uo_sprint_mode 0) or holds down (back2uo_sprint_mode 1). Then either
goes back from the charge, or puts the charge into the slot in place of the second weapon and takes
it in hand. More presses of the key are ignored until the change is done, at least 0.4 seconds
(getCurrentWeapon names the new weapon at once, before it is raised).
Called on: self = player (threaded by back2uo_satchel_select)
Params: back - the charge was in the hand when the key was pressed
=============
*/
back2uo_satchel_take(back)
{
	self endon("disconnect");
	self endon("back2uo_life_end");
	self endon("back2uo_satchel_run");

	self.back2uo_satchel_selecting = true;
	done = gettime() + 400;

	for(i = 0; i < 20 && isdefined(self.pers["sprinting"]) && self.pers["sprinting"]; i++) wait 0.05;

	weapon = level.back2uo_satchel_weapon;
	slot = self getWeaponSlotWeapon("primaryb");

	// The weapon in the hand before the charge: the second weapon (e.g. pistol) or else the main weapon
	if(!back && slot != weapon)
	{
		self.back2uo_satchel_last = "primary";
		if(slot != "none" && self getCurrentWeapon() == slot) self.back2uo_satchel_last = "primaryb";
	}

	if(!isAlive(self) || self.sessionstate != "playing" || self.back2uo_satchels <= 0)
	{
		self.back2uo_satchel_selecting = false;
		return;
	}

	if(back && slot == weapon)
	{
		// back2uo_satchel_run puts the second weapon back as soon as the main weapon is in the hand.
		target = self getWeaponSlotWeapon("primary");

		// Back to the second weapon if that was in the hand before the charge
		back_second = (self.back2uo_satchel_last == "primaryb" && self.back2uo_satchel_second != "none");

		if((target == "none" || back_second) && self.back2uo_satchel_second != "none")
		{
			target = self.back2uo_satchel_second;
			self back2uo_satchel_secondback(weapon, self.back2uo_satchel_ammo, self.back2uo_satchel_clipammo);
		}

		if(target != "none") self back2uo_satchel_inhand(target);

		while(gettime() < done) wait 0.05;
		self.back2uo_satchel_selecting = false;
		return;
	}

	if(slot != weapon)
	{
		self.back2uo_satchel_second = slot;
		self.back2uo_satchel_ammo = self getWeaponSlotAmmo("primaryb");
		self.back2uo_satchel_clipammo = self getWeaponSlotClipAmmo("primaryb");

		// No takeWeapon before: with the second weapon in the hand the engine would change to the main
		// weapon on its own, a moment after the charge is in the hand.
		self setWeaponSlotWeapon("primaryb", weapon);
		self setWeaponSlotAmmo("primaryb", 0);
		self setWeaponSlotClipAmmo("primaryb", back2uo_satchel_clip());
		self switchToWeapon(weapon);
	}

	self back2uo_satchel_inhand(weapon);

	while(gettime() < done) wait 0.05;
	self.back2uo_satchel_selecting = false;

	back2uo\_back2uo_cvars::back2uo_logevent("satchel", "select", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " inhand=" + (self getCurrentWeapon() == weapon) + " second=" + self.back2uo_satchel_second + " left=" + self.back2uo_satchels);
}

/*
=============
back2uo_satchel_inhand

Switches to a weapon and waits until it is in the hand, at most 2 seconds. The switch is repeated:
after a takeWeapon a single one is sometimes lost.
Called on: self = player
=============
*/
back2uo_satchel_inhand(weapon)
{
	for(i = 0; i < 40 && self getCurrentWeapon() != weapon; i++)
	{
		if(i % 5 == 0) self switchToWeapon(weapon);
		wait 0.05;
	}
}

/*
=============
back2uo_satchel_selecting

Called on: self = player
Returns: true while the key for the charge is being handled (see back2uo_satchel_take)
=============
*/
back2uo_satchel_selecting()
{
	return (isdefined(self.back2uo_satchel_selecting) && self.back2uo_satchel_selecting);
}

/*
=============
back2uo_satchel_rankup

Gives the charges of a higher rank at once. Only the ones the player has not got in this life yet, so
ranking down and up again gives nothing.
Called on: self = player (from hud\_back2uo_ranking.gsc)
Params: ranking_lv - new rank
=============
*/
back2uo_satchel_rankup(ranking_lv)
{
	if(ranking_lv > 5) ranking_lv = 5;
	if(!isdefined(self.back2uo_satchel_got)) self.back2uo_satchel_got = 0;

	extra = level.back2uo_rank_satchels[ranking_lv] - self.back2uo_satchel_got;
	if(extra <= 0) return;

	self.back2uo_satchel_got = level.back2uo_rank_satchels[ranking_lv];
	self thread back2uo_satchel_add(extra);
}

/*
=============
back2uo_satchel_add

Adds charges during a life, also while the last one is just being thrown.
Called on: self = player (threaded)
=============
*/
back2uo_satchel_add(extra)
{
	self endon("disconnect");
	self endon("back2uo_life_end");
	level endon("back2uo_killthreads");

	if(!isdefined(level.back2uo_satchel_weapon)) return;

	for(;;)
	{
		if(!isAlive(self) || self.sessionstate != "playing") return;

		if(self.back2uo_satchels > 0)
		{
			self.back2uo_satchels += extra;
			self back2uo_satchel_hud(self.back2uo_satchels);
			break;
		}

		// Not while the last charge is thrown
		if(!self.back2uo_satchel_active)
		{
			self back2uo_satchel_give(extra);
			break;
		}

		wait 0.05;
	}

	back2uo\_back2uo_cvars::back2uo_logevent("satchel", "rankup", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " extra=" + extra + " left=" + self.back2uo_satchels);
}

/*
=============
back2uo_satchel_hud

Icon and count of the charges (client menu ui_mp/hud/offhand.menu). Sends the client cvars only when
the value changes.
Called on: self = player
Params: count - number of charges, 0 = no icon
=============
*/
back2uo_satchel_hud(count)
{
	self.back2uo_ui_satchel = count;

	self back2uo_satchel_hud_send();
}

/*
=============
back2uo_satchel_hud_send

Sends the count to the icon above the binocular icon (client cvar back2uo_ui_satchel) or, while the
binocular icon is hidden, to the icon on its place (back2uo_ui_satchel_low); the other one gets 0.
Also called by the binocular HUD when its icon appears or disappears.
Called on: self = player
=============
*/
back2uo_satchel_hud_send()
{
	count = 0;
	if(isdefined(self.back2uo_ui_satchel)) count = self.back2uo_ui_satchel;

	high = count;
	low = 0;

	if(!isdefined(self.back2uo_ui_binocular) || self.back2uo_ui_binocular == "")
	{
		high = 0;
		low = count;
	}

	self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_satchel", high);
	self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_satchel_low", low);
}

/*
=============
back2uo_satchel_ammohud

The simple variant holds 2 ammo for one charge (see "Two ways to throw" above). While it is in the
hand, the ammo counter of the engine is replaced by a fixed 1 (ui_mp/hud/weaponinfo.menu).
Called on: self = player
Params: inhand - the charge is in the hand
=============
*/
back2uo_satchel_ammohud(inhand)
{
	fake = (inhand && level.back2uo_satchel_weapon == "satchel_charge_mp");
	self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_satchel_ammo", fake);
}

/*
=============
back2uo_satchel_lifeend

Switches the HUD icon off when the life is over.
Called on: self = player (threaded on spawn)
=============
*/
back2uo_satchel_lifeend()
{
	self endon("disconnect");
	self endon("back2uo_satchel_run");

	self waittill("back2uo_life_end");

	self.back2uo_satchel_selecting = false;
	self back2uo_satchel_ammohud(false);
	self back2uo_satchel_hud(0);
}

/*
=============
back2uo_satchel_clip

Returns: the loaded ammo for one charge (see "Two ways to throw" above)
=============
*/
back2uo_satchel_clip()
{
	if(level.back2uo_satchel_weapon == "satchel_charge_cook_mp") return 1;

	return 2;
}

/*
=============
back2uo_satchel_run

One loop per life: remembers the second weapon and its ammo, puts it back into the slot when the charge
is no longer in the hand and waits for the throw. Ends with the last
charge.
Called on: self = player (threaded on spawn)
=============
*/
back2uo_satchel_run()
{
	self endon("back2uo_satchel_run");
	self endon("back2uo_life_end");
	self endon("disconnect");
	level endon("back2uo_killthreads");

	self.back2uo_satchel_active = true;

	weapon = level.back2uo_satchel_weapon;
	clip = back2uo_satchel_clip();
	slotweapon = undefined;
	held = false;
	self.back2uo_satchel_ammo = 0;
	self.back2uo_satchel_clipammo = 0;

	while(isAlive(self) && self.sessionstate == "playing" && self.back2uo_satchels > 0)
	{
		current = self getWeaponSlotWeapon("primaryb");

		// back2uo_sprint_mode 0: the *_sprint variant stands for the weapon that comes back after the
		// sprint. Both share the ammo.
		sprinting = self back2uo\_back2uo_sprint::back2uo_sprintsystem_swapped("primaryb");
		if(sprinting) current = self.pers["pri_b_weapon"];

		// The player has gone to the main weapon
		if(current == weapon && held && !sprinting && self getCurrentWeapon() == self getWeaponSlotWeapon("primary") && !self.back2uo_satchel_selecting)
		{
			held = false;
			self back2uo_satchel_secondback(weapon, self.back2uo_satchel_ammo, self.back2uo_satchel_clipammo);
			current = self getWeaponSlotWeapon("primaryb");
		}

		if(!isdefined(slotweapon) || slotweapon != current)
		{
			// First pass, the player has changed, or a picked-up weapon is in the slot now
			slotweapon = current;

			back2uo\_back2uo_cvars::back2uo_logevent("satchel", "slot", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " weapon=" + current + " second=" + self.back2uo_satchel_second + " left=" + self.back2uo_satchels);
		}

		if(current != weapon)
		{
			self back2uo_satchel_ammohud(false);

			if(!self.back2uo_satchel_selecting)
			{
				self.back2uo_satchel_second = current;
				self.back2uo_satchel_ammo = self getWeaponSlotAmmo("primaryb");
				self.back2uo_satchel_clipammo = self getWeaponSlotClipAmmo("primaryb");
			}

			held = false;
			wait 0.05;
			continue;
		}

		inhand = (self getCurrentWeapon() == self getWeaponSlotWeapon("primaryb"));

		if(inhand) held = true;

		self back2uo_satchel_ammohud(inhand);

		if(sprinting || !self back2uo_satchel_throw(inhand))
		{
			wait 0.05;
			continue;
		}

		self.back2uo_satchels--;
		self back2uo_satchel_hud(self.back2uo_satchels);

		back2uo\_back2uo_cvars::back2uo_logevent("satchel", "throw", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " left=" + self.back2uo_satchels);

		// Let the throw animation finish (fireTime / raiseTime 1 in the weapon files).
		wait 0.8;

		slotweapon = undefined;

		// A picked-up weapon is in the slot already.
		thrown = self getWeaponSlotWeapon("primaryb");
		if(!back2uo_satchel_is(thrown)) continue;

		inhand = (self getCurrentWeapon() == thrown);

		if(self.back2uo_satchels > 0)
		{
			self takeWeapon(thrown);
			self setWeaponSlotWeapon("primaryb", weapon);
			self setWeaponSlotAmmo("primaryb", 0);
			self setWeaponSlotClipAmmo("primaryb", clip);

			if(inhand) self back2uo_satchel_switch(weapon);
			continue;
		}

		self back2uo_satchel_secondback(thrown, self.back2uo_satchel_ammo, self.back2uo_satchel_clipammo);

		if(!inhand) break;

		// Back to the main weapon, or to the second one if there is none.
		weapon = self getWeaponSlotWeapon("primary");
		if(weapon == "none") weapon = self.back2uo_satchel_second;
		if(weapon != "none") self back2uo_satchel_switch(weapon);
	}

	self back2uo_satchel_ammohud(false);
	self back2uo_satchel_hud(0);
	self.back2uo_satchel_active = false;
}

/*
=============
back2uo_satchel_secondback

Puts the second weapon back into the slot in place of the charge.
Called on: self = player with the charge in the second weapon slot
Params: charge - weapon name of the charge in the slot; ammo, clipammo - ammo of the second weapon
=============
*/
back2uo_satchel_secondback(charge, ammo, clipammo)
{
	self takeWeapon(charge);

	if(self.back2uo_satchel_second == "none") return;

	self setWeaponSlotWeapon("primaryb", self.back2uo_satchel_second);
	self setWeaponSlotAmmo("primaryb", ammo);
	self setWeaponSlotClipAmmo("primaryb", clipammo);
}

/*
=============
back2uo_satchel_throw

Called on: self = player with the charge in the second weapon slot, once per frame
Params: inhand - the charge is in the hand
Returns: true if a charge has just been thrown (with cooking: after the player has let go of the fire key)
=============
*/
back2uo_satchel_throw(inhand)
{
	if(level.back2uo_satchel_weapon == "satchel_charge_cook_mp")
	{
		// The engine sets the full fuse time of the weapon file (5 seconds) when the key is pressed;
		// a frag grenade on the grenade key has less.
		if(!inhand || self back2uo\_back2uo_libcod::back2uo_libcod_getcooktime() < 5000) return false;

		self back2uo_satchel_cook();
		return true;
	}

	if(self getWeaponSlotClipAmmo("primaryb") >= 2) return false;

	self back2uo_satchel_thrown(5000);

	return true;
}

/*
=============
back2uo_satchel_thrown

Finds the projectile the engine has just created for this player: the closest one that is not hidden
yet.
Called on: self = player
Params: fuse - time until the explosion in ms
=============
*/
back2uo_satchel_thrown(fuse)
{
	charge = undefined;
	grenades = getentarray("grenade", "classname");
	for(i = 0; i < grenades.size; i++)
	{
		if(isdefined(grenades[i].back2uo_satchel) || distance(grenades[i].origin, self.origin) > 150) continue;
		if(!isdefined(charge) || distance(grenades[i].origin, self.origin) < distance(charge.origin, self.origin)) charge = grenades[i];
	}
	if(isdefined(charge)) level thread back2uo_satchel_fly(charge, self, gettime() + fuse);
}

/*
=============
back2uo_satchel_switch

Takes a weapon in hand. A single switch is sometimes lost right after takeWeapon and leaves the
player with empty hands, so it is repeated for up to 3 seconds.
Called on: self = player without a weapon in hand
=============
*/
back2uo_satchel_switch(weapon)
{
	for(i = 0; i < 60 && self getCurrentWeapon() == "none"; i++)
	{
		if(i % 5 == 0) self switchToWeapon(weapon);
		wait 0.05;
	}
}

/*
=============
back2uo_satchel_cook

Waits until the player pulls the ripcord and lets go of the fire key, then throws the charge
with the fuse time left. Holding it for too long blows it up in the player's hands.
Called on: self = player who has just pressed the fire key with satchel_charge_cook_mp in the hand
=============
*/
back2uo_satchel_cook()
{
	// The left hand tears out the ripcord 0.5 seconds into the animation; the fuse burns from then.
	ignited = gettime() + 500;
	self.back2uo_satchel_fuse = ignited + 5000;
	self.back2uo_satchel_hold = true;
	self thread back2uo_satchel_deathdrop();

	while(gettime() < ignited + 100 || self attackButtonPressed())
	{
		if(gettime() >= self.back2uo_satchel_fuse)
		{
			// The engine gives the next grenade of this player its own fuse time (the full 5 seconds)
			// while the weapon is primed, and clears it. Use that up with a dummy.
			// Above the head (lower below a ceiling): inside the body it would shield everybody near it.
			origin = physicstrace(self.origin + (0, 0, 40), self.origin + (0, 0, 77)) - (0, 0, 2);
			dummy = self back2uo\_back2uo_libcod::back2uo_libcod_spawngrenade("satchel_charge_mp", origin, (0, 0, 0), (0, 0, 0), 5);
			if(isdefined(dummy)) dummy delete();
			self.back2uo_satchel_hold = false;

			self back2uo_satchel_release(origin, (0, 0, 0));
			return;
		}

		wait 0.05;
	}

	// The hold animation ends with both hands out of view, so the swap is not visible.
	self takeWeapon("satchel_charge_cook_mp");
	self.back2uo_satchel_hold = false;
	self setWeaponSlotWeapon("primaryb", "satchel_charge_thrown_mp");
	self setWeaponSlotAmmo("primaryb", 0);
	self setWeaponSlotClipAmmo("primaryb", 1);
	self back2uo_satchel_switch("satchel_charge_thrown_mp");

	// For the other players this was only a weapon change: show them the throw. The animation script
	// knows the new weapon one frame later.
	wait 0.05;
	self back2uo\_back2uo_libcod::back2uo_libcod_playfireanim();

	// The charge leaves the hand 0.1 seconds into the animation. Same speed as projectileSpeed and
	// projectileSpeedUp in the weapon file.
	wait 0.05;

	self back2uo_satchel_release(self back2uo\_back2uo_libcod::back2uo_libcod_getvieworigin(), maps\mp\_utility::vectorScale(anglestoforward(self getplayerangles()), 500) + (0, 0, 80));
}

/*
=============
back2uo_satchel_reticle

Crosshair of satchel_charge_cook_mp. While the fuse burns in the hand it pulses as the engine draws
it for a cooked frag grenade: every second it jumps from 32 to 42 units and shrinks back. The engine
does not do that for a grenade in a weapon slot, so this weapon file has no crosshair of its own
(reticleCenter empty) and the script draws it all the time.
Called on: self = player (threaded on spawn), ends with the last charge
=============
*/
back2uo_satchel_reticle()
{
	self endon("disconnect");
	self notify("back2uo_satchel_reticle");
	self endon("back2uo_satchel_reticle");

	if(isdefined(self.back2uo_satchel_cross)) self.back2uo_satchel_cross destroy();

	// back2uo_crosshair 0: the server has switched the crosshair off
	if(isdefined(game["back2uo_drawcrosshair"]) && !game["back2uo_drawcrosshair"]) return;

	cross = newClientHudElem(self);
	cross.x = 0;
	cross.y = 0;
	cross.alignX = "center";
	cross.alignY = "middle";
	cross.horzAlign = "center";
	cross.vertAlign = "middle";
	cross.archived = true;
	cross.alpha = 0;
	cross setShader("gfx/reticle/center_cross.tga", 32, 32);
	self.back2uo_satchel_cross = cross;

	pulse = 0;
	offhandend = 0;
	while(isAlive(self) && self.sessionstate == "playing" && self.back2uo_satchels > 0)
	{
		// A frag or smoke grenade of the offhand has its own crosshair: not while the key is held and
		// for the throw after it.
		if(self back2uo\_back2uo_libcod::back2uo_libcod_offhandbuttonpressed()) offhandend = gettime() + 800;

		visible = (self getCurrentWeapon() == "satchel_charge_cook_mp" && !self back2uo\_back2uo_libcod::back2uo_libcod_isonladder() && !self back2uo\_back2uo_libcod::back2uo_libcod_isusingbinoculars() && gettime() >= offhandend);
		if(visible != (cross.alpha > 0)) cross.alpha = visible;

		// 5 pulses from the start of the fuse (back2uo_satchel_fuse is its end), for every charge anew
		if(!self.back2uo_satchel_hold) pulse = 0;
		if(self.back2uo_satchel_hold && pulse < 5 && gettime() >= self.back2uo_satchel_fuse - 5000 + pulse * 1000)
		{
			pulse++;
			cross setShader("gfx/reticle/center_cross.tga", 42, 42);
			cross scaleOverTime(1, 32, 32);
		}

		wait 0.05;
	}

	if(isdefined(cross)) cross destroy();
}

/*
=============
back2uo_satchel_release

Creates the live charge with the fuse time left in self.back2uo_satchel_fuse (end time in ms).
Called on: self = player
=============
*/
back2uo_satchel_release(origin, direction)
{
	fuse = (self.back2uo_satchel_fuse - gettime()) / 1000.0;
	if(fuse < 0.05) fuse = 0.05;

	self.back2uo_satchel_fuse = undefined;

	velocity = self back2uo\_back2uo_libcod::back2uo_libcod_getvelocity();
	if(!isdefined(velocity)) velocity = (0, 0, 0);

	charge = self back2uo\_back2uo_libcod::back2uo_libcod_spawngrenade("satchel_charge_mp", origin, direction, velocity, fuse);
	if(isdefined(charge)) level thread back2uo_satchel_fly(charge, self, gettime() + int(fuse * 1000));
}

/*
=============
back2uo_satchel_fly

Hides the projectile while it flies and shows a model in its place, which plays the dull impact
sound of the satchel charge. Once the charge lies still, a new projectile takes over: it has no
bounces to report, so it can be visible (grenade warning, explosion). The model stays until the
explosion and lies flat while the charge lies still.
Called on: level (threaded, must go on after the death of the owner)
Params: charge - projectile; owner - player who threw it; end - time of the explosion in ms
=============
*/
back2uo_satchel_fly(charge, owner, end)
{
	charge.back2uo_satchel = true;
	charge hide();

	model = spawn("script_model", charge.origin);
	model.angles = charge.angles;
	model setModel("xmodel/b2u_satchel_projectile");
	model linkTo(charge);

	// It starts at the eyes of the player: not visible until it has some distance.
	model hide();
	start = charge.origin;
	visible = false;
	showtime = gettime() + 200;

	last = charge.origin;
	move = undefined;
	still = 0;
	spin = 1;
	pitch = 0;
	roll = 0;
	nextsound = 0;
	resting = false;

	while(gettime() < end - 50)
	{
		wait 0.05;

		if(!isdefined(charge)) break;

		if(!visible && (distance(charge.origin, start) > 45 || gettime() >= showtime))
		{
			model show();
			visible = true;
		}

		step = charge.origin - last;
		last = charge.origin;

		// Not started yet
		if(!isdefined(move) && distance(step, (0, 0, 0)) < 0.1) continue;

		// Change of speed in units per second without gravity (800). The engine reports a bounce
		// from 100 on.
		if(isdefined(move) && gettime() >= nextsound && distance(step + (0, 0, 2), move) * 20 > 100)
		{
			model playSound("b2uo_satchel_bounce");
			spin = 0.3;
			nextsound = gettime() + 200;
		}
		move = step;

		if(distance(step, (0, 0, 0)) > 0.1)
		{
			still = 0;

			// Tumble: the engine does this on the client only, the angles of the projectile on the
			// server stay the same until it lies.
			pitch = back2uo_satchel_angle(pitch + 36 * spin);
			roll = back2uo_satchel_angle(roll + 18 * spin);
			model unlink();
			model linkTo(charge, "", (0, 0, 0), (pitch, 0, roll));
			continue;
		}

		still++;
		if(still == 1)
		{
			model unlink();
			model back2uo_satchel_lay(charge.origin, charge.angles[1]);
		}

		if(resting || still < 3 || end - gettime() < 200 || !isdefined(owner)) continue;

		// spawnGrenade would use up the fuse of a frag grenade the owner is cooking right now.
		if(!back2uo\_back2uo_libcod::back2uo_libcod_active() || owner back2uo\_back2uo_libcod::back2uo_libcod_getcooktime() != 0) continue;

		rest = owner back2uo\_back2uo_libcod::back2uo_libcod_spawngrenade(level.back2uo_satchel_live, charge.origin, (0, 0, 0), (0, 0, 0), (end - gettime()) / 1000.0);
		if(!isdefined(rest)) continue;

		// From here on the new projectile is followed, in case something pushes it away
		rest.back2uo_satchel = true;
		charge delete();
		charge = rest;
		last = charge.origin;
		resting = true;
	}

	// The explosion comes from the projectile, so it must be visible now. If it is still the old one,
	// the client catches up on the bounces, but the explosion drowns them out.
	if(isdefined(charge)) charge show();
	model delete();

	level thread back2uo_satchel_quake(charge, end);
}

/*
=============
back2uo_satchel_lay

Lays a satchel model flat on the ground below a point, tilted like the ground. In the air (no ground
close below) it is only turned flat.
Called on: self = model b2u_satchel_projectile (not linked)
Params: origin - where the charge lies; yaw - direction it points to
=============
*/
back2uo_satchel_lay(origin, yaw)
{
	normal = (0, 0, 1);
	position = origin;

	trace = bulletTrace(origin + (0, 0, 8), origin + (0, 0, -16), false, self);
	if(trace["fraction"] < 1)
	{
		normal = trace["normal"];
		position = trace["position"];
	}

	// The model is 4.3 units thick, its origin is in the middle
	self.origin = position + maps\mp\_utility::vectorScale(normal, 2);
	self.angles = back2uo_satchel_flatangles(normal, yaw);
}

/*
=============
back2uo_satchel_flatangles

The satchel model stands upright at (0, 0, 0): it is thin along its left-right axis. The angles
returned lay it on its back, the side with the buckles up, i.e. anglesToRight() of them is the normal.
Params: normal - ground normal, length 1; yaw - direction the pack points to
Returns: the angles
=============
*/
back2uo_satchel_flatangles(normal, yaw)
{
	// The normal in the frame turned by yaw
	forward = vectorDot(normal, anglestoforward((0, yaw, 0)));
	left = -1 * vectorDot(normal, anglestoright((0, yaw, 0)));
	side = distance((forward, 0, normal[2]), (0, 0, 0));

	// vectorToAngles of (x, y, 0) gives atan2(y, x) as yaw
	pitch = vectortoangles((normal[2], forward, 0))[1];
	roll = vectortoangles((-1 * left, -1 * side, 0))[1];

	return (pitch, yaw, roll);
}

/*
=============
back2uo_satchel_quake

Light screen shake when the charge explodes, much weaker than an artillery shell. The engine does
the explosion itself, so this follows the projectile until the fuse is over.
Called on: level (threaded)
Params: charge - projectile; end - time of the explosion in ms
Returns: true if it has shaken, false if the charge was removed before it could explode
=============
*/
back2uo_satchel_quake(charge, end)
{
	if(!isdefined(charge)) return false;

	position = charge.origin;
	while(gettime() < end)
	{
		wait 0.05;

		if(isdefined(charge)) position = charge.origin;
		else if(gettime() < end - 100) return false;
	}

	// Felt up to 900 units (~23 m), fading towards the edge
	earthquake(0.35, 0.8, position, 900);
	return true;
}

/*
=============
back2uo_satchel_deathdrop

Death while the charge is in the hand: the burning charge falls to the ground. The engine drops a
grenade of the offhand weapon instead (a frag grenade, 40 units above the player), it is removed.
Called on: self = player (threaded when the fire key is pressed)
=============
*/
back2uo_satchel_deathdrop()
{
	self endon("disconnect");

	// Only one per player: there can be more than one charge per life.
	self notify("back2uo_satchel_deathdrop");
	self endon("back2uo_satchel_deathdrop");

	self waittill("back2uo_life_end");

	if(isAlive(self)) return;

	origin = self.origin + (0, 0, 40);

	// back2uo_satchel_hold: primed and still in the hand
	if(self.back2uo_satchel_hold)
	{
		grenades = getentarray("grenade", "classname");
		for(i = 0; i < grenades.size; i++)
		{
			if(distance(grenades[i].origin, origin) < 20) grenades[i] delete();
		}
	}

	// Not lit yet (ripcord still in): nothing falls
	if(isdefined(self.back2uo_satchel_fuse) && self.back2uo_satchel_fuse - gettime() < 5000) self back2uo_satchel_release(origin, (0, 0, 100));
}

/*
=============
back2uo_satchel_drop

Drops one satchel charge for other players when a player dies with charges left. A charge that is
already burning does not count: it falls as a live one (back2uo_satchel_deathdrop).
Called on: self = player who has been killed, before "back2uo_life_end"
Returns: the dropped model, undefined if nothing has been dropped
=============
*/
back2uo_satchel_drop()
{
	if(self back2uo_satchel_dropcount() <= 0) return undefined;

	// Find the ground: trace down from a random point up to 30 units beside the player, 50 units up.
	trace_posi = self.origin + (randomint(30), randomint(30), 50);
	trace = bulletTrace(trace_posi, trace_posi + (0, 0, -1000), false, undefined);

	model = back2uo\objects\_back2uo_drops::back2uo_drops_spawnmodel(trace["position"]);
	model setModel("xmodel/b2u_satchel_projectile");
	model.targetname = "satchel_pickup";
	model back2uo_satchel_lay(trace["position"], randomint(360));

	back2uo\_back2uo_cvars::back2uo_logevent("satchel", "drop", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " left=" + self.back2uo_satchels + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(model.origin));

	level thread back2uo_satchel_pickup(model, model.origin);
	model thread back2uo_satchel_pickup_clear();

	return model;
}

/*
=============
back2uo_satchel_dropcount

Called on: self = player
Returns: the number of charges the player still carries, without one that is burning
=============
*/
back2uo_satchel_dropcount()
{
	if(!isdefined(level.back2uo_satchel_weapon) || !isdefined(self.back2uo_satchels)) return 0;

	count = self.back2uo_satchels;

	// The ripcord is out (see back2uo_satchel_cook)
	if(isdefined(self.back2uo_satchel_fuse) && self.back2uo_satchel_fuse - gettime() < 5000) count--;

	return count;
}

/*
=============
back2uo_satchel_pickup

The first playing player within 60 units who has room for a charge gets it.
Called on: level (threaded), ends with the model
Params: object - the dropped model; origin - its position
=============
*/
back2uo_satchel_pickup(object, origin)
{
	while(isdefined(object))
	{
		wait 0.1;

		if(!isdefined(object)) break;

		players = getentarray("player", "classname");

		for(i = 0; i < players.size; i++)
		{
			other = players[i];

			if(other.sessionstate != "playing" || !isAlive(other)) continue;
			if(distanceSquared(other.origin, origin) >= 3600 || !other back2uo_satchel_hasroom()) continue;

			other thread back2uo_satchel_add(1);

			back2uo\_back2uo_cvars::back2uo_logevent("satchel", "pickup", back2uo\_back2uo_cvars::back2uo_logplayer(other) + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(origin));

			other back2uo\_back2uo_sounds::back2uo_playsound("weap_ammo_pickup");
			other iprintln(&"GAME_PICKUP_CLIPONLY_AMMO", &"BACK2UOMOD_SATCHEL");

			object delete();

			return;
		}
	}
}

/*
=============
back2uo_satchel_hasroom

A player can carry as many charges as his rank gives, and always at least one.
Called on: self = player
Returns: true if one more charge can be picked up
=============
*/
back2uo_satchel_hasroom()
{
	// No loadout yet
	if(!isdefined(self.back2uo_satchels)) return false;

	// The last charge is just being thrown: back2uo_satchel_add would wait, and the next pack would
	// be taken on top of it.
	if(self.back2uo_satchels <= 0 && self.back2uo_satchel_active) return false;

	rank = 1;
	if(isdefined(self.pers["back2uo_ranking"])) rank = self.pers["back2uo_ranking"];
	if(rank < 1) rank = 1;
	if(rank > 5) rank = 5;

	limit = level.back2uo_rank_satchels[rank];
	if(limit < 1) limit = 1;

	return (self.back2uo_satchels < limit);
}

/*
=============
back2uo_satchel_pickup_clear

Deletes a dropped charge after 40 seconds, like a dropped grenade.
Called on: self = dropped model
=============
*/
back2uo_satchel_pickup_clear()
{
	wait 40;

	if(isdefined(self)) self delete();
}

/*
=============
back2uo_satchel_angle

Returns: the angle in degrees, brought into the range -180 to 180
=============
*/
back2uo_satchel_angle(angle)
{
	while(angle > 180) angle -= 360;
	while(angle < -180) angle += 360;

	return angle;
}
