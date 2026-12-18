/*
	Back2Uo v2.1 - Stance/sprint indicator (bottom left), sprint stamina bar and sprint breathing sound.

	Part of the per-player HUD (split from the former _back2uo_hudfx.gsc). Called from
	_back2uo_player.gsc on spawn, damage and death.
	Update threads end on level "back2uo_killthreads" and player "disconnect" or
	"back2uo_life_end" (see _back2uo_events.gsc).
*/

/*
=============
back2uo_playerposition_draw

Creates the stance icon (one element, shader switched per stance) at the bottom left, hidden,
and the sprint stamina bar below them.
Called on: self = player
=============
*/
back2uo_playerposition_draw()
{
	if(!game["back2uo_playerposition_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Player Position", "Run");

	// One stance icon (stand, crouch, prone or sprint); the shader is switched in
	// back2uo_playerposition_update(). Hidden until the first update.
	if(!isDefined(self.playerposition_stance))
	{
		self.playerposition_stance = newClientHudElem(self);
		self.playerposition_stance.x = 107; // was 105
		self.playerposition_stance.y = 415; // was 422
		self.playerposition_stance.horzAlign = "left";
		self.playerposition_stance.vertAlign = "top";
		self.playerposition_stance.alpha = 0;
		self.playerposition_stance.sort = 2;
		self.playerposition_stance setShader("gfx/custom/back2uo_hud_stance_stand.tga", 45, 45); // was 40, 40
		self.playerposition_stanceshader = "stand";
	}

	// Sprint stamina bar: starts full and green, shrinks from right to left and fades
	// over yellow to red as stamina is used.
	if(!isDefined(self.playerposition_sprintcross))
	{
		self.playerposition_sprintcross = newClientHudElem(self);
		self.playerposition_sprintcross.x = 109;
		self.playerposition_sprintcross.y = 453;
		self.playerposition_sprintcross.horzAlign = "left";
		self.playerposition_sprintcross.vertAlign = "top";
		self.playerposition_sprintcross.color = (0.3, 0.8, 0.3);
		self.playerposition_sprintcross.alpha = 0.7;
		self.playerposition_sprintcross.sort = 3;
		self.playerposition_sprintcross.archived = true;
		self.playerposition_sprintcross setShader("white", 40, 3);
	}
}

/*
=============
back2uo_playerposition_update

Starts the sprint bar and breathing threads, then every 0.1 seconds shows the icon
of the current stance (from back2uo_player_stance()) by switching the shader of one element.
Icons only become visible when level.back2uo_sprint_onhud is set.
Called on: self = player
=============
*/
back2uo_playerposition_update()
{
	back2uo\_back2uo_cvars::back2uo_logprint("Player Position", "Update");

	level endon("back2uo_killthreads");
	self endon("disconnect");
	self endon("back2uo_life_end");

	self thread back2uo_playerposition_sprint();
	self thread back2uo_playerposition_sprintsound();

	for(;;)
	{
		posi_type = back2uo\_back2uo_cvars::back2uo_player_stance();

		if(isdefined(self.playerposition_stance))
		{
			// Anything other than crouch, prone or sprint counts as standing.
			switch(posi_type)
			{
			case "crouch":
			case "prone":
			case "sprint":
				break;
			default:
				posi_type = "stand";
				break;
			}

			// Only call setShader when the stance changed.
			if(self.playerposition_stanceshader != posi_type)
			{
				self.playerposition_stance setShader("gfx/custom/back2uo_hud_stance_" + posi_type + ".tga", 45, 45);
				self.playerposition_stanceshader = posi_type;
			}

			if(level.back2uo_sprint_onhud) self.playerposition_stance.alpha = 0.9;
			else self.playerposition_stance.alpha = 0;
		}

		wait 0.1;
	}
}

/*
=============
back2uo_playerposition_sprint

Drives the sprint stamina bar. While sprinting, self.hud_sprint_height (fatigue) grows from
1 to 36 and the bar shrinks (see back2uo_playerposition_sprintbar); when not sprinting
it shrinks back and the bar refills. Also controls
self.pers["breathing"], which triggers the heavy breathing sound.
back2uo_sprint_length and back2uo_sprint_rehatime are total seconds; divided by 35 they
become the time per bar step.
Called on: self = player
=============
*/
back2uo_playerposition_sprint()
{
	if(!game["back2uo_sprint_enable"]) return;

	// Bots never sprint.
	if(isdefined(self.pers["bots_nosprint"])) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Player Position Sprint", "Run");

	level endon("back2uo_killthreads");
	self endon("disconnect");
	self endon("back2uo_life_end");

	sprint_waiton = 0.2;
	sprint_waitoff = 1;
	sprint_length = level.back2uo_sprint_length / 35;
	sprint_rehatime =  level.back2uo_sprint_rehatime / 35;
	// Bar animation time = time of one bar step, so each step ends when the next one starts
	// and the bar moves at a constant speed (regeneration step: sprint_rehatime + loop wait 0.1).
	bar_timeon = sprint_length;
	bar_timeoff = sprint_rehatime + 0.1;
	self.hud_sprint_height = 1;
	self.pers["breathing"] = false;
	self.sprint_breathingout = 0;
	self.sprint_stop = undefined;
	// Set when the stamina ran out; blocks sprinting (_back2uo_sprint.gsc) until the bar is back at about 80%.
	self.sprint_exhausted = false;

	for(;;)
	{
		// Slow the loop down at the bar limits (empty while sprinting, full while resting).
		if(self.pers["sprinting"] && self.hud_sprint_height < 2)
		{
			wait sprint_waiton;
		}
		else if(!self.pers["sprinting"] && self.hud_sprint_height > 35)
		{
			wait sprint_waitoff;
		}

		// Bar above 15: start heavy breathing; below 15 keep breathing for another 20 loop passes.
		if(self.hud_sprint_height > 15)
		{
			self.pers["breathing"] = true;
			self.sprint_breathingout = 0;
		}
		else if(self.hud_sprint_height < 15)
		{
			if(self.sprint_breathingout == 20)
			{
				self.pers["breathing"] = false;
				self.sprint_breathingout = 0;
			}
			else
			{
				self.sprint_breathingout++;
			}
		}

		// Sprinting: grow the bar one step per sprint_length seconds up to 36. Stamina is only
		// used while the sprint key and the forward key are held (no drain while strafing or backing up).
		while(self.pers["sprinting"] && self back2uo\_back2uo_sprint::back2uo_sprintsystem_keypressed() && self back2uo\_back2uo_libcod::back2uo_libcod_forwardbuttonpressed())
		{
			self.sprint_stop = undefined;

			if(self.hud_sprint_height < 36)
			{
				// No "++": a rage recovery leaves a float, and "++" only works on ints.
				self.hud_sprint_height = self.hud_sprint_height + 1;

				// Stamina bar just ran full
				if(self.hud_sprint_height >= 36)
				{
					// A rage recovery can leave a fraction of a step
					self.hud_sprint_height = 36;
					self.sprint_exhausted = true;

					back2uo\_back2uo_cvars::back2uo_logevent("playerposition", "exhausted", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin));
				}
			}
			else self.pers["breathing"] = true;

			// Rage mode (_back2uo_rage.gsc): each stamina step lasts longer.
			rage_factor = self back2uo\_back2uo_rage::back2uo_rage_sprintfactor();

			self back2uo_playerposition_sprintbar(bar_timeon * rage_factor);

			wait sprint_length * rage_factor;
		}

		// Not sprinting: after a short delay shrink the bar one step per sprint_rehatime seconds.
		if(!self.pers["sprinting"] && self.hud_sprint_height >= 2)
		{
			if(!isdefined(self.sprint_stop))
			{
				wait 0.8;

				self.sprint_stop = true;
			}

			// Only regenerate while the sprint key is released or the player stands still.
			if(!self back2uo\_back2uo_sprint::back2uo_sprintsystem_keypressed() || self.pers["is_moving"] == false)
			{
				// Rage mode: several (or a fraction of) stamina steps per regeneration step
				if(self.hud_sprint_height >= 2) self.hud_sprint_height = self.hud_sprint_height - self back2uo\_back2uo_rage::back2uo_rage_recoveryfactor();
				if(self.hud_sprint_height < 1) self.hud_sprint_height = 1;

				// Regenerated to about 80% (height 7 = 82% stamina, bar light green):
				// sprinting is possible again after an exhaustion.
				if(self.hud_sprint_height <= 7) self.sprint_exhausted = false;

				self back2uo_playerposition_sprintbar(bar_timeoff);

				wait sprint_rehatime;
			}
		}

		wait 0.1;
	}
}

/*
=============
back2uo_playerposition_sprintbar

Scales and recolors the sprint stamina bar from self.hud_sprint_height. The bar shows the
remaining stamina: 44 px wide and green when rested (height 1), 1 px wide and red when
exhausted (height 36). It is anchored left, so it shrinks from right to left.
Colors blend green -> yellow (half stamina) -> red.
Called on: self = player
Params: time - scale time in seconds
=============
*/
back2uo_playerposition_sprintbar(time)
{
	if(!isdefined(self.playerposition_sprintcross)) return;

	// Remaining stamina from 1 (rested) to 0 (exhausted). Height 36 would give a negative
	// value and a 0 px bar, so clamp it.
	stamina = (35 - self.hud_sprint_height) / 34;
	if(stamina < 0) stamina = 0;

	self.playerposition_sprintcross scaleOverTime(time, int(1 + stamina * 40 + 0.5), 3);
	// Green (0.3, 0.8, 0.3) -> yellow (0.9, 0.8, 0.2) -> red (0.9, 0.15, 0.1).
	if(stamina > 0.5)
	{
		f = (stamina - 0.5) * 2;
		self.playerposition_sprintcross.color = (0.9 - 0.6 * f, 0.8, 0.2 + 0.1 * f);
	}
	else
	{
		f = stamina * 2;
		self.playerposition_sprintcross.color = (0.9, 0.15 + 0.65 * f, 0.1 + 0.1 * f);
	}
}

/*
=============
back2uo_playerposition_sprintsound

Plays the sprint breathing sound every 1.4 seconds while self.pers["breathing"] is set.
Called on: self = player
=============
*/
back2uo_playerposition_sprintsound()
{
	if(!game["back2uo_sprint_enable"]) return;

	// Bots never sprint.
	if(isdefined(self.pers["bots_nosprint"])) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Player Position Sprintsound", "Run");

	level endon("back2uo_killthreads");
	self endon("disconnect");
	self endon("back2uo_life_end");

	for(;;)
	{
		if(self.pers["breathing"])
		{
			self thread back2uo\_back2uo_sounds::back2uo_soundonplayerorigin("sprint_breathing", self);

			wait 1.4;
		}

		wait 0.1;
	}
}

/*
=============
back2uo_playerposition_clear

Destroys the stance icon and the sprint stamina bar.
Called on: self = player
=============
*/
back2uo_playerposition_clear()
{
	if(!game["back2uo_playerposition_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Player Position", "Clear");

	// Stance icon
	if(isDefined(self.playerposition_stance)) self.playerposition_stance destroy();

	// Sprint stamina bar
	if(isDefined(self.playerposition_sprintcross)) self.playerposition_sprintcross destroy();
}
