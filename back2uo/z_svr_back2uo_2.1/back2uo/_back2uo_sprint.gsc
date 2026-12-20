/*
	Back2Uo v2.1 - Sprint system.

	Players sprint by holding the sprint key while running: with zk_libcod and back2uo_sprint_key 1
	the "Hold Breath" key (+holdbreath), otherwise the Use key (see back2uo_sprintsystem_keypressed). Two sprint modes (back2uo_sprint_mode):
	- "speed" (primary): raises the player's speed with zk_libcod setSpeed and holds the weapon
	  down (setHoldingWeaponDown), so it cannot fire while sprinting.
	- "weapon" (fallback): swaps the current primary weapon for its "<weapon>_sprint" variant
	  (a sprint-pose weapon) and restores the original weapon with its ammo when the sprint ends.
	  Used when back2uo_sprint_mode is 0, or for the rest of the map once the engine did not
	  apply the speed (level.back2uo_sprint_speedfail). The *_sprint variants are only precached
	  without zk_libcod or with back2uo_sprint_mode 0 (level.back2uo_sprint_weapons, _weapons.gsc);
	  otherwise a speed fail ends the sprint instead of swapping the weapon.
	Stamina is tracked as self.hud_sprint_height
	(fatigue bar drawn and recovered in hud\_back2uo_playerposition.gsc); sprinting is blocked above 34/35
	and, after an exhaustion (self.sprint_exhausted), until the bar is back at about 80%.
	Entry point: back2uo_sprintsystem_main(), threaded per player from
	_back2uo_player::back2uo_player_spawn. Switch: game["back2uo_sprint_enable"].
	Player state: self.pers["sprinting"], ["sprint_mode"], ["is_moving"], ["sprint_slot"], ["pri_*"] / ["pri_b_*"] saved
	weapon and ammo, ["weapon_pickupsprintwait"] (set by weapon pickup in _back2uo_weaponsystem.gsc).
*/

/*
=============
back2uo_sprintsystem_main

Per-player sprint loop. Every frame checks whether the player may start a sprint
(Use held, moving, standing, not exhausted, no binoculars, no weapon zoom, no other action like
planting/turret use, no recent weapon pickup) and starts back2uo_sprintsystem_run.
Bots (self.pers["bots_nosprint"]) never sprint.
Called on: self = player
=============
*/
back2uo_sprintsystem_main()
{
	if(!game["back2uo_sprint_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Sprint System", "Run");

	if(isdefined(self.pers["bots_nosprint"])) return;

	level endon("back2uo_killthreads");
	self endon("disconnect");
	self endon("back2uo_life_end");

	self.pers["sprinting"] = false;
	self.pers["sprint_mode"] = "";
	self.sprint_none = false;

	// zk_libcod keeps the per-player speed over death and reconnects; clear a speed left
	// over from a sprint thread that ended without back2uo_sprintsystem_stop.
	self back2uo\_back2uo_libcod::back2uo_libcod_setspeed(0);

	if(!isdefined(self.pers["weapon_pickupsprintwait"])) self.pers["weapon_pickupsprintwait"] = false;

	// zk_libcod: the move state comes from getVelocity() in this loop (no extra thread, no
	// 0.1 s sampling delay); without it a thread measures the position change.
	self.pers["is_moving"] = false;
	use_velocity = isdefined(self back2uo\_back2uo_libcod::back2uo_libcod_getvelocity());

	if(!use_velocity) self thread back2uo_sprintsystem_ismoving();

	for(;;)
	{
		// After a weapon pickup (Use key) block sprinting for 1 second, so the
		// same key press does not also start a sprint.
		if(self.pers["weapon_pickupsprintwait"] == true)
		{
			// No move state update during the wait: no sprint can start or run.
			if(use_velocity) self.pers["is_moving"] = false;

			wait 1;

			self.pers["weapon_pickupsprintwait"] = false;
		}

		if(use_velocity) self back2uo_sprintsystem_movestate();

		// Disabled condition: && !self.pers["breathing"]
		// After an exhaustion (self.sprint_exhausted) sprinting waits until the bar is back at about 80%.
		// The key comes first: the rest is only checked while the sprint key is held, the
		// stance last (without zk_libcod it costs two traces).
		if(self back2uo_sprintsystem_keypressed() && self.pers["is_moving"] && self.hud_sprint_height < 34 && !(isdefined(self.sprint_exhausted) && self.sprint_exhausted) && !self back2uo\_back2uo_libcod::back2uo_libcod_isusingbinoculars() && !self back2uo\_back2uo_libcod::back2uo_libcod_aimbuttonpressed() && self.pers["weapon_pickupsprintwait"] == false && self.back2uo_playerdo == "none")
		{
			positype = back2uo\_back2uo_cvars::back2uo_player_stance();

			// Returns at once if a sprint is already running.
			// The satchel charge is just being taken in hand (its key, objects\_back2uo_satchel.gsc): no sprint
			if((positype == "stand" || positype == "sprint") && !self back2uo\objects\_back2uo_satchel::back2uo_satchel_selecting()) self thread back2uo_sprintsystem_run();
		}

		wait 0.05;
	}
}

/*
=============
back2uo_sprintsystem_run

Runs one sprint while Use is held. On the first pass it starts the sprint in speed mode
(setSpeed, weapon held down) or, as fallback, saves the current weapon's ammo and switches
the weapon slot to the "_sprint" variant. On the second pass speed mode checks that the
engine applied the speed; if not, it switches to the weapon swap. The loop ends when the player
crouches/prones, is exhausted, uses binoculars or the weapon zoom, plants/defuses, stops moving, picks up a
weapon or has no weapon (ladder, turret, climbing). Afterwards the speed is reset or, after
a weapon swap, the saved ammo is updated and the original weapon restored.
Called on: self = player
=============
*/
back2uo_sprintsystem_run()
{
	// No trace call here: this is threaded every frame while Use is held

	level endon("back2uo_killthreads");
	self endon("disconnect");
	self endon("back2uo_life_end");

	if(self.pers["sprinting"] == true) return;

	// Speed set in speed mode, and whether the engine applied it was checked.
	sprint_speed = 0;
	speed_checked = false;
	// Consecutive passes with weapon "none".
	sprint_none = 0;
	// Log values: why the sprint ended, start time
	stop_reason = "release";
	sprint_start = undefined;

	while(isalive(self) && self back2uo_sprintsystem_keypressed() && !self back2uo\_back2uo_libcod::back2uo_libcod_isusingbinoculars())
	{
		positype = back2uo\_back2uo_cvars::back2uo_player_stance();

		if(positype == "crouch" || positype == "prone")
		{
			stop_reason = positype;
			break;
		}

		// Exhausted. Disabled extra condition: || self.pers["breathing"]
		if(self.hud_sprint_height > 35)
		{
			stop_reason = "exhausted";
			break;
		}

		if(self back2uo\_back2uo_libcod::back2uo_libcod_isusingbinoculars())
		{
			stop_reason = "bino";
			break;
		}

		// Weapon zoom (ADS). zk_libcod aimButtonPressed reads the key itself, because in
		// speed mode the held-down weapon cannot go into ADS.
		if(self back2uo\_back2uo_libcod::back2uo_libcod_aimbuttonpressed())
		{
			stop_reason = "ads";
			break;
		}

		// Bomb plant / defuse in SD.
		if(isdefined(self.planting) && self.planting)
		{
			stop_reason = "planting";
			break;
		}

		if(isdefined(self.defuse) && self.defuse)
		{
			stop_reason = "defuse";
			break;
		}

		if(!self.pers["is_moving"])
		{
			stop_reason = "notmoving";
			break;
		}

		if(self.pers["weapon_pickupsprintwait"] == true)
		{
			stop_reason = "weaponpickup";
			break;
		}

		// Tells the weapon pickup code that Use is held for sprinting, not for a pickup.
		// Not needed when sprinting with Hold Breath, Use stays free for pickups then.
		if(self useButtonPressed()) self.pers["usebutton_holdpress"] = true;

		normal_weapon = self getcurrentweapon();

		// Weapon "none" for more than 3 passes (0.3 seconds) means the player is on a
		// ladder, a turret or climbing; a brief "none" during the weapon swap is ignored.
		if(normal_weapon == "none")
		{
			sprint_none++;

			if(sprint_none > 3) self.sprint_none = true;
		}
		else
		{
			self.sprint_none = false;
		}

		if(self.sprint_none)
		{
			stop_reason = "noweapon";
			break;
		}

		// No sprint with the rocket launcher, also when switched to it during a sprint
		// (possible in weapon mode, the weapon is not held down there).
		if(normal_weapon == "panzerschreck_mp" && self.pers["sprint_mode"] != "")
		{
			stop_reason = "panzerschreck";
			break;
		}

		// Key of the satchel charge: the weapon can only change when it is not held down.
		if(self back2uo\objects\_back2uo_satchel::back2uo_satchel_selecting())
		{
			stop_reason = "weaponchange";
			break;
		}

		if(self.pers["sprint_mode"] == "weapon")
		{
			// The key of the satchel charge has put the other weapon into the slot:
			// the next pass of the main loop starts a new sprint with it.
			if(!self back2uo_sprintsystem_swapped(self.pers["sprint_slot"]))
			{
				stop_reason = "weaponchange";
				break;
			}

			// The sprint variant of the satchel charge cannot throw: back to the real one.
			if(back2uo\objects\_back2uo_satchel::back2uo_satchel_is(normal_weapon) && self attackButtonPressed())
			{
				stop_reason = "fire";
				break;
			}
		}

		// Second pass in speed mode: getSpeed returns the engine's speed, which only differs
		// from g_speed if the per-player speed works. If not, use the weapon swap for this map.
		if(self.pers["sprint_mode"] == "speed" && !speed_checked)
		{
			speed_checked = true;

			if(self back2uo\_back2uo_libcod::back2uo_libcod_getspeed() != sprint_speed)
			{
				level.back2uo_sprint_speedfail = true;
				back2uo\_back2uo_cvars::back2uo_logevent("sprint", "fallback", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " speed=" + self back2uo\_back2uo_libcod::back2uo_libcod_getspeed() + " expected=" + sprint_speed);

				self back2uo_sprintsystem_speedstop();
				self.pers["sprint_mode"] = "";
			}
		}

		// First pass: start the sprint (also after a fallback from speed mode).
		if(self.pers["sprint_mode"] == "" && normal_weapon != "none")
		{
			// Only weapons in a primary slot have a "_sprint" variant (not binoculars, grenades
			// or turrets); the Panzerschreck has none either.
			if(normal_weapon != self getWeaponSlotWeapon("primary") && normal_weapon != self getWeaponSlotWeapon("primaryb"))
			{
				self back2uo_sprintsystem_logskip("nosprintweapon", normal_weapon);
				return;
			}
			if(normal_weapon == "panzerschreck_mp")
			{
				self back2uo_sprintsystem_logskip("panzerschreck", normal_weapon);
				return;
			}

			// Speed mode needs zk_libcod setSpeed, otherwise the weapon swap is used.
			speedmode = (level.back2uo_sprint_mode == 1 && !isdefined(level.back2uo_sprint_speedfail) && back2uo\_back2uo_libcod::back2uo_libcod_active());

			// No sprint while a satchel charge is lit or being thrown: the weapon swap would take it
			// away, and holding the weapon down stops a throw done by the engine (satchel_charge_mp).
			if(back2uo\objects\_back2uo_satchel::back2uo_satchel_is(normal_weapon) && (!speedmode || normal_weapon == "satchel_charge_mp") && !self back2uo\objects\_back2uo_satchel::back2uo_satchel_cansprint(normal_weapon))
			{
				self back2uo_sprintsystem_logskip("satchelbusy", normal_weapon);
				stop_reason = "satchelbusy";
				break;
			}

			if(speedmode)
			{
				// Speed mode: faster player, weapon held down (no firing, no weapon switch).
				sprint_speed = int(getcvarint("g_speed") * level.back2uo_sprint_speedscale);

				self back2uo\_back2uo_libcod::back2uo_libcod_setspeed(sprint_speed);
				self back2uo\_back2uo_libcod::back2uo_libcod_setholdingweapondown(true);

				self.pers["sprint_mode"] = "speed";
			}
			else
			{
				// The *_sprint variants are not precached with zk_libcod (_weapons.gsc init), so
				// no weapon-swap fallback after a speed fail; swapping in an unprecached weapon fails.
				// break (not return), so the cleanup after the loop resets pers["sprinting"].
				if(!level.back2uo_sprint_weapons)
				{
					self back2uo_sprintsystem_logskip("nosprintvariant", normal_weapon);
					stop_reason = "nosprintvariant";
					break;
				}

				// Weapon mode: save weapon and ammo of the slot holding the current weapon.
				self back2uo_sprintsystem_inslot(normal_weapon);

				sprint_weapon = normal_weapon + "_sprint";

				if(self getWeaponSlotWeapon("primary") == normal_weapon)
					self.pers["sprint_slot"] = "primary";
				else
					self.pers["sprint_slot"] = "primaryb";

				// Put the sprint variant in the same slot and carry the ammo over.
				self setweaponslotweapon(self.pers["sprint_slot"], sprint_weapon);

				if(self.pers["sprint_slot"] == "primary")
				{
					self setweaponslotammo("primary", self.pers["pri_ammo"]);
					self setweaponslotclipammo("primary", self.pers["pri_clipammo"]);
				}
				else
				{
					self setweaponslotammo("primaryb", self.pers["pri_b_ammo"]);
					self setweaponslotclipammo("primaryb", self.pers["pri_b_clipammo"]);
				}

				self switchToWeapon(sprint_weapon);

				self.pers["sprint_mode"] = "weapon";
			}

			// Logged once per sprint; a fallback to weapon mode is logged separately.
			if(!isdefined(sprint_start))
			{
				sprint_start = getTime();
				self.back2uo_sprint_lastskip = undefined;
				back2uo\_back2uo_cvars::back2uo_logevent("sprint", "start", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " mode=" + self.pers["sprint_mode"] + " weapon=" + normal_weapon + " stamina=" + self.hud_sprint_height + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin));
			}
		}

		self.pers["sprinting"] = true;

		wait 0.1;
	}

	// Sprint ended: reset the speed, or save the sprint weapon's ammo and restore the original weapon.
	if(isalive(self))
	{
		if(self.pers["sprint_mode"] == "weapon") self back2uo_sprintsystem_inslot2(self.pers["sprint_slot"]);

		self back2uo_sprintsystem_stop();

		if(isdefined(sprint_start))
		{
			// Loop condition ended the sprint: Use released or binoculars
			if(stop_reason == "release" && self back2uo\_back2uo_libcod::back2uo_libcod_isusingbinoculars()) stop_reason = "bino";

			back2uo\_back2uo_cvars::back2uo_logevent("sprint", "stop", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " reason=" + stop_reason + " duration=" + ((getTime() - sprint_start) / 1000) + " stamina=" + self.hud_sprint_height + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin));
		}
	}
}

/*
=============
back2uo_sprintsystem_logskip

Logs why a sprint was not started, only when the reason or weapon changed
(back2uo_sprintsystem_run is threaded every frame while Use is held).
Called on: self = player
Params: reason - skip reason
		weapon - current weapon
=============
*/
back2uo_sprintsystem_logskip(reason, weapon)
{
	if(!back2uo\_back2uo_cvars::back2uo_logactive()) return;

	key = reason + " " + weapon;
	if(isdefined(self.back2uo_sprint_lastskip) && self.back2uo_sprint_lastskip == key) return;
	self.back2uo_sprint_lastskip = key;

	back2uo\_back2uo_cvars::back2uo_logevent("sprint", "skip", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " reason=" + reason + " weapon=" + weapon);
}

/*
=============
back2uo_sprintsystem_movestate

zk_libcod version of back2uo_sprintsystem_ismoving, called every frame from the sprint loop
instead of a thread: sets self.pers["is_moving"] from getVelocity(), without the 0.1 second
sampling delay. Same rules: true while the sprint key is held and the player moves faster than
100 units per second (10 units per 0.1 seconds), false when the key is released, unchanged
while the key is held at a lower speed. back2uo_moving_forward is not needed with zk_libcod
(forwardButtonPressed reads the key).
Called on: self = player
=============
*/
back2uo_sprintsystem_movestate()
{
	if(!self back2uo_sprintsystem_keypressed())
	{
		self.pers["is_moving"] = false;
		return;
	}

	velocity = self back2uo\_back2uo_libcod::back2uo_libcod_getvelocity();

	if(isdefined(velocity) && length(velocity) > 100) self.pers["is_moving"] = true;
}

/*
=============
back2uo_sprintsystem_ismoving

Without zk_libcod (see back2uo_sprintsystem_movestate): sets self.pers["is_moving"] every 0.1 seconds. It becomes true when Use is held and the
player moved more than 10 units in the last 0.1 seconds, and false when Use is released.
While Use stays held, the last value is kept. Also sets self.back2uo_moving_forward for the
forward-key fallback (back2uo_libcod_fallback_forwardbuttonpressed).
Called on: self = player
=============
*/
back2uo_sprintsystem_ismoving()
{
	back2uo\_back2uo_cvars::back2uo_logprint("Sprint is Moving", "Run");

	level endon("back2uo_killthreads");
	self endon("disconnect");
	self endon("back2uo_life_end");

	self.pers["is_moving"] = false;

	for(;;)
	{
		if(isPlayer(self))
		{
			firstpos = self.origin;

			wait 0.1;

			// Sprint key not held: not moving for the sprint system, skip the vector math
			// (back2uo_moving_forward is only read while the key is held).
			if(isPlayer(self) && !self back2uo_sprintsystem_keypressed())
			{
				self.pers["is_moving"] = false;
				self.back2uo_moving_forward = false;
			}
			else if(isPlayer(self))
			{
				// Units moved in 0.1 seconds.
				playerspeed = distance(firstpos, self.origin);

				// Forward-key fallback without zk_libcod: horizontal movement within about 45 degrees
				// of the view direction counts as moving forward.
				self.back2uo_moving_forward = false;

				if(playerspeed > 10)
				{
					move = (self.origin[0] - firstpos[0], self.origin[1] - firstpos[1], 0);
					viewangles = self getPlayerAngles();

					if(vectordot(vectornormalize(move), anglestoforward((0, viewangles[1], 0))) > 0.7) self.back2uo_moving_forward = true;
				}

				sprintkey = self back2uo_sprintsystem_keypressed();

				if(sprintkey && playerspeed > 10)
				{
					self.pers["is_moving"] = true;
				}
				else if(!sprintkey)
				{
					self.pers["is_moving"] = false;
				}
			}
		}
		else
		{
			wait 0.1;
		}
	}
}

/*
=============
back2uo_sprintsystem_inslot

Saves weapon name, reserve ammo and clip ammo of the slot holding usedweapon into
self.pers["pri_*"] (slot "primary") or self.pers["pri_b_*"] (slot "primaryb").
Called on: self = player
Params: usedweapon - the weapon the player currently holds
=============
*/
back2uo_sprintsystem_inslot(usedweapon)
{
	back2uo\_back2uo_cvars::back2uo_logprint("Sprint in Slot", "Run");

	if(self getWeaponSlotWeapon("primary") == usedweapon)
	{
		if(self getweaponslotweapon("primary") != "none")
		{
			self.pers["pri_weapon"] = self getweaponslotweapon("primary");
			self.pers["pri_ammo"] = self getweaponslotammo("primary");
			self.pers["pri_clipammo"] = self getweaponslotclipammo("primary");
		}
	}
	else
	{
		if(self getweaponslotweapon("primaryb") != "none")
		{
			self.pers["pri_b_weapon"] = self getweaponslotweapon("primaryb");
			self.pers["pri_b_ammo"] = self getweaponslotammo("primaryb");
			self.pers["pri_b_clipammo"] = self getweaponslotclipammo("primaryb");
		}
	}
}

/*
=============
back2uo_sprintsystem_inslot2

At sprint end, copies the current ammo of the sprint weapon's slot back into the saved
values, so the restored weapon keeps the ammo state of the sprint weapon.
Called on: self = player
Params: sprintslot - "primary" or "primaryb" (self.pers["sprint_slot"])
=============
*/
back2uo_sprintsystem_inslot2(sprintslot)
{
	back2uo\_back2uo_cvars::back2uo_logprint("Sprint in Slot 2", "Run");

	if(sprintslot == "primary")
	{
		// Note: && binds tighter than ||, so the isdefined() guard only covers the first comparison.
		if(isdefined(self.pers["pri_ammo"]) && self.pers["pri_ammo"] != self getweaponslotammo("primary") || self.pers["pri_clipammo"] != self getweaponslotclipammo("primary"))
		{
			self.pers["pri_ammo"] = self getweaponslotammo("primary");
			self.pers["pri_clipammo"] = self getweaponslotclipammo("primary");
		}
	}
	else
	{
		if(isdefined(self.pers["pri_b_ammo"]) && self.pers["pri_b_ammo"] != self getweaponslotammo("primaryb") || self.pers["pri_b_clipammo"] != self getweaponslotclipammo("primaryb"))
		{
			self.pers["pri_b_ammo"] = self getweaponslotammo("primaryb");
			self.pers["pri_b_clipammo"] = self getweaponslotclipammo("primaryb");
		}
	}
}

/*
=============
back2uo_sprintsystem_swapped

Called on: self = player
Params: slot - "primary" or "primaryb"
Returns: true while the slot holds the "_sprint" variant of its weapon (weapon mode)
=============
*/
back2uo_sprintsystem_swapped(slot)
{
	if(!isdefined(self.pers["sprint_mode"]) || self.pers["sprint_mode"] != "weapon" || self.pers["sprint_slot"] != slot) return false;

	return isSubStr(self getWeaponSlotWeapon(slot), "_sprint");
}

/*
=============
back2uo_sprintsystem_stop

Ends the sprint state. Speed mode: resets speed and weapon. Weapon mode: puts the saved
original weapon with its ammo back into the sprint slot, then switches to it. If the slot got
another weapon during the sprint, that one stays.
Does nothing if the player is not sprinting.
Called on: self = player
=============
*/
back2uo_sprintsystem_stop()
{
	if(self.pers["sprinting"] == false) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Sprint Stop", "Run");

	self.pers["sprinting"] = false;

	sprint_mode = self.pers["sprint_mode"];
	swapped = (sprint_mode == "weapon" && self back2uo_sprintsystem_swapped(self.pers["sprint_slot"]));
	self.pers["sprint_mode"] = "";

	if(sprint_mode == "speed")
	{
		self back2uo_sprintsystem_speedstop();
	}
	else if(swapped)
	{
		// Switch back only while the sprint weapon is in hand, not after a switch to the
		// other slot (e.g. the Panzerschreck).
		current = self getcurrentweapon();
		switch_back = (current == "none" || current == self getWeaponSlotWeapon(self.pers["sprint_slot"]));

		// The player is changing to or from the satchel charge right now.
		if(self back2uo\objects\_back2uo_satchel::back2uo_satchel_selecting()) switch_back = false;

		if(self.pers["sprint_slot"] == "primary")
		{
			self setWeaponSlotWeapon("primary", self.pers["pri_weapon"]);
			self setweaponslotammo("primary", self.pers["pri_ammo"]);
			self setweaponslotclipammo("primary", self.pers["pri_clipammo"]);
			if(switch_back) self switchToWeapon(self.pers["pri_weapon"]);
		}
		else
		{
			self setWeaponSlotWeapon("primaryb", self.pers["pri_b_weapon"]);
			self setweaponslotammo("primaryb", self.pers["pri_b_ammo"]);
			self setweaponslotclipammo("primaryb", self.pers["pri_b_clipammo"]);
			if(switch_back) self switchToWeapon(self.pers["pri_b_weapon"]);
		}
	}
}

/*
=============
back2uo_sprintsystem_speedstop

Ends a speed-mode sprint: setSpeed(0) returns to g_speed and the weapon is raised again.
Called on: self = player
=============
*/
back2uo_sprintsystem_speedstop()
{
	self back2uo\_back2uo_libcod::back2uo_libcod_setspeed(0);
	self back2uo\_back2uo_libcod::back2uo_libcod_setholdingweapondown(false);
}

/*
=============
back2uo_sprintsystem_keypressed

Returns true while the player holds the sprint key: with back2uo_sprint_key 1 the "Hold Breath"
key (bind <key> "+holdbreath"; zk_libcod holdBreathButtonPressed), only outside the weapon zoom,
where it steadies the aim. With back2uo_sprint_key 0, or without zk_libcod (no Hold Breath
query), the Use key.
Called on: self = player
=============
*/
back2uo_sprintsystem_keypressed()
{
	if(level.back2uo_sprint_key == 1 && back2uo\_back2uo_libcod::back2uo_libcod_active())
		return (self back2uo\_back2uo_libcod::back2uo_libcod_holdbreathbuttonpressed() && !self back2uo\_back2uo_libcod::back2uo_libcod_aimbuttonpressed());

	return self useButtonPressed();
}
