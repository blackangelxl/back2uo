/*
	Back2Uo v2.1 - Binocular control and target distance display.

	Part of the per-player HUD (split from the former _back2uo_hudfx.gsc). Called from
	_back2uo_player.gsc on spawn, damage and death.
	Update threads end on level "back2uo_killthreads" and player "back2uo_killplayerthreads",
	"disconnect" or "killed_player".
*/

/*
=============
back2uo_binocular_control

Waits for the player to raise the binoculars and starts the distance display and
its cleanup thread. If the player was sprinting, the display is cleared again after
1 second.
Called on: self = player
=============
*/
back2uo_binocular_control()
{
	back2uo\_back2uo_cvars::back2uo_logprint("Binocular Control", "Run");

	// The thread can start after the player has already left.
	if(!isdefined(self))
	{
		back2uo\_back2uo_cvars::back2uo_logprint("bino_control", "self not exist");
		back2uo\_back2uo_cvars::back2uo_logevent("binocular", "error", "reason=self_not_exist");
		return;
	}

	level endon("back2uo_killthreads");
	self endon("back2uo_killplayerthreads");
	self endon("disconnect");

	for (;;)
	{
		// Notified by the engine when the player raises the binoculars.
		self waittill("binocular_enter");

		// Started before the delay, so a "binocular_exit" within the delay is not lost.
		self.back2uo_bino_up = true;
		self thread back2uo_binocular_distance_clear();

		// No crosshair over the binocular view (also not after a grenade or satchel charge in the hand).
		self back2uo_binocular_crosshair(false);

		// Short delay before the display starts.
		wait (0.3);

		// Binoculars already lowered again: no display (it would block the player until death).
		if(!self.back2uo_bino_up)
		{
			back2uo\_back2uo_cvars::back2uo_logevent("binocular", "skip", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " reason=lowered_early");
			continue;
		}

		// Killed during the delay: no display for the dead player (only "killed_player" counts,
		// a hit alone must not remove the display).
		if(!isAlive(self) || self.sessionstate != "playing")
		{
			self.back2uo_bino_up = false;
			back2uo\_back2uo_cvars::back2uo_logevent("binocular", "skip", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " reason=dead");
			continue;
		}

		self thread back2uo_binocular_distance_draw();

		wait 0.2;

		// Sprinting with binoculars: clear the display again (the sprint itself stops via isUsingBinoculars).
		if(isdefined(self.pers["sprinting"]) && self.pers["sprinting"] == true)
		{
			back2uo\_back2uo_cvars::back2uo_logevent("binocular", "sprintcancel", back2uo\_back2uo_cvars::back2uo_logplayer(self));

			wait 1;

			self thread back2uo_binocular_distance_clear2();
		}
	}
}

/*
=============
back2uo_binocular_rankcheck

Locks the binocular key until it is unlocked (zk_libcod setBinocularsBlocked). Unlocked on a
spawn with rank back2uo_binocular_onrang reached, or right away when an artillery strike is
granted (the target is marked with the binoculars); once unlocked it stays unlocked
(self.pers, also after a rank down or a used strike). Calls zk_libcod only when the state
changes; the lock is reset by zk_libcod on every connect. Also updates the HUD icon.
Called on: self = player (from hud\_back2uo_ranking.gsc on spawn and every rank tick)
Params: ranking_lv - current rank
		spawn - true for the call on spawn (rank unlock only there)
=============
*/
back2uo_binocular_rankcheck(ranking_lv, spawn)
{
	blocked = self back2uo_binocular_rankblocked(ranking_lv, spawn);

	self back2uo_binocular_icon_update(blocked);

	if(isdefined(self.back2uo_bino_blocked) && self.back2uo_bino_blocked == blocked) return;

	// The first call per connect only needs zk_libcod when locking (connect already unlocked).
	first = !isdefined(self.back2uo_bino_blocked);
	self.back2uo_bino_blocked = blocked;

	if(first && !blocked) return;

	self back2uo\_back2uo_libcod::back2uo_libcod_setbinocularsblocked(blocked);

	if(back2uo\_back2uo_cvars::back2uo_logactive())
	{
		bino_event = "unlock";
		if(blocked) bino_event = "lock";

		back2uo\_back2uo_cvars::back2uo_logevent("binocular", bino_event, back2uo\_back2uo_cvars::back2uo_logplayer(self) + " rank=" + ranking_lv + " onrank=" + level.back2uo_binocular_onrank);
	}
}

/*
=============
back2uo_binocular_icon_update

Binocular icon above the frag / smoke icons with a count like the grenades, drawn by the
client menu ui_mp/hud/offhand.menu (same font and position as the grenade count) through the
client cvar back2uo_ui_binocular (values: see back2uo_binocular_icon_value).
Sends the cvar only when the value changes.
Called on: self = player
Params: blocked - lock state from back2uo_binocular_rankblocked
=============
*/
back2uo_binocular_icon_update(blocked)
{
	back2uo_binocular_icon_set(self back2uo_binocular_icon_value(blocked));
}

/*
=============
back2uo_binocular_icon_value

Icon state: "" = no icon (binoculars not allowed or still locked), otherwise the count of
artillery strikes: "1" = strike available, "0" = none. Without zk_libcod the key cannot be
locked, so the icon is never hidden by the rank.
Called on: self = player
Params: blocked - lock state from back2uo_binocular_rankblocked
=============
*/
back2uo_binocular_icon_value(blocked)
{
	if(!level.back2uo_binocular_allow) return "";
	if(blocked && back2uo\_back2uo_libcod::back2uo_libcod_active()) return "";
	if(game["back2uo_artilleryfx_enable"] && isdefined(self.pers["artillery_save"]) && self.pers["artillery_save"] == true) return "1";

	return "0";
}

/*
=============
back2uo_binocular_icon_clear

Hides the binocular icon and count (death, disconnect).
Called on: self = player
=============
*/
back2uo_binocular_icon_clear()
{
	back2uo_binocular_icon_set("");
}

back2uo_binocular_icon_set(value)
{
	if(isdefined(self.back2uo_ui_binocular) && self.back2uo_ui_binocular == value) return;

	self.back2uo_ui_binocular = value;
	self setClientCvar("back2uo_ui_binocular", value);

	// The satchel charge icon takes the place of a hidden binocular icon.
	self back2uo\objects\_back2uo_satchel::back2uo_satchel_hud_send();
}

/*
=============
back2uo_binocular_rankblocked

Returns true when the binoculars must be locked: binoculars allowed, back2uo_binocular_onrang
set and not yet unlocked. Unlocks (self.pers["back2uo_bino_unlocked"], stays until map end)
on a spawn with the rank reached, or when the player owns an artillery strike.
Called on: self = player
Params: ranking_lv - current rank
		spawn - true on spawn: only then does reaching the rank unlock
=============
*/
back2uo_binocular_rankblocked(ranking_lv, spawn)
{
	if(!level.back2uo_binocular_allow) return false;
	if(level.back2uo_binocular_onrank <= 0) return false;
	if(isdefined(self.pers["back2uo_bino_unlocked"])) return false;

	unlock = (spawn && ranking_lv >= level.back2uo_binocular_onrank);

	// The artillery target is marked with the binoculars.
	if(game["back2uo_artilleryfx_enable"] && isdefined(self.pers["artillery_save"]) && self.pers["artillery_save"] == true) unlock = true;

	if(!unlock) return true;

	self.pers["back2uo_bino_unlocked"] = true;
	return false;
}

/*
=============
back2uo_binocular_distance_draw

While looking through the binoculars, shows the distance in meters to the aimed point
(via mod UI cvars) and the "use artillery" hint when an artillery strike is ready.
Ends on "binocular_exit", "killed_player" or "back2uo_binodraw_end" (clear2).
Called on: self = player
=============
*/
back2uo_binocular_distance_draw()
{
	back2uo\_back2uo_cvars::back2uo_logprint("Binocular Distance", "Run");

	level endon("back2uo_killthreads");
	self endon("back2uo_killplayerthreads");

	self endon("disconnect");
	self endon("killed_player");

	self endon("binocular_exit");
	self endon("back2uo_binodraw_end");

	// Blocks other player actions (sprint message, pickups) while the binoculars are up.
	self.back2uo_playerdo = "binocularuse";

	if(game["back2uo_binocularhud_enable"])
	{
		if(!isdefined(self.back2uo_artlength))
		{
			self.back2uo_artlength = newClientHudElem( self );
			// Anchored to the screen center like the distance label in ui_mp/hud/infomsg.menu,
			// so value and label stay together on 4:3 and widescreen (16:9 e.g. WQHD, 16:10).
			// x = 20 equals x = 340 on the 640x480 virtual screen.
			self.back2uo_artlength.horzAlign = "center";
			self.back2uo_artlength.vertAlign = "top";
			self.back2uo_artlength.alignX = "right";
			self.back2uo_artlength.alignY = "top";
			self.back2uo_artlength.fontScale = 1;
			self.back2uo_artlength.x = 20;
			self.back2uo_artlength.y = 380;
			self.back2uo_artlength.sort = 5;
			self.back2uo_artlength.alpha = 0.7;
		}
	}

	// Only for the log: first measured target of this binocular use
	log_measured = false;

	for(;;)
	{
		if(game["back2uo_binocularhud_enable"])
		{
			binopositarget = back2uo\_back2uo_cvars::back2uo_getpositarget();

			// Show the name/meters/unknown labels of the mod's binocular UI.
			self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_name", 1);

			if(isdefined(binopositarget))
			{
				// Units to meters: 1 unit = 2.5 cm.
				dangerzonegitter = distance( self.origin, binopositarget );
				dangerzonemeter = int(int(dangerzonegitter * 2.5) / 100);

				if(isdefined(self.back2uo_artlength))
				{
					self.back2uo_artlength.alpha = 0.7;
					self.back2uo_artlength setValue(dangerzonemeter);
				}

				if(!log_measured)
				{
					log_measured = true;

					artready = 0;
					if(isdefined(self.back2uo_artillery_go) && self.back2uo_artillery_go == true) artready = 1;

					back2uo\_back2uo_cvars::back2uo_logevent("binocular", "measure", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " meters=" + dangerzonemeter + " pos=" + back2uo\_back2uo_cvars::back2uo_logvec(self.origin) + " target=" + back2uo\_back2uo_cvars::back2uo_logvec(binopositarget) + " artready=" + artready);
				}

				self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_meters", 1);
				self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_unknown", 0);
			}
			else
			{
				if(isdefined(self.back2uo_artlength))
				{
					self.back2uo_artlength.alpha = 0;
				}

				self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_meters", 0);
				self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_unknown", 1);
			}
		}

		// Artillery strike ready: show the 'use artillery' hint and icon. Created here, as firing
		// removes the hint and a new strike can be granted while the binoculars are still up.
		if(isdefined(self.back2uo_artillery_go) && self.back2uo_artillery_go == true)
		{
			self back2uo_binocular_arthint_create();

			self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_icon", 1);
		}

		wait (0.1);
	}
}

/*
=============
back2uo_binocular_arthint_create

Creates the 'use artillery' hint unless it is there already.
Called on: self = player
=============
*/
back2uo_binocular_arthint_create()
{
	if(isdefined(self.back2uo_artuseing)) return;

	self.back2uo_artuseing = newClientHudElem( self );
	// Screen center on all aspect ratios (x = 0 equals x = 320 on the 640x480 virtual screen).
	self.back2uo_artuseing.horzAlign = "center";
	self.back2uo_artuseing.vertAlign = "top";
	self.back2uo_artuseing.alignX = "center";
	self.back2uo_artuseing.alignY = "top";
	self.back2uo_artuseing.fontScale = 0.8;
	self.back2uo_artuseing.x = 0;
	self.back2uo_artuseing.y = 305;
	self.back2uo_artuseing.sort = 5;
	self.back2uo_artuseing.alpha = 1;
	self.back2uo_artuseing.label = (&"BACK2UOMOD_ARTILLERY_USE");
}

/*
=============
back2uo_binocular_crosshair

Hides the crosshair while the binoculars are up and gives it back as set by the server
(back2uo_crosshair, game["back2uo_drawcrosshair"]) afterwards. Sends the client cvar only when
the state changes.
Called on: self = player
Params: show - true = crosshair as the server setting, false = hidden
=============
*/
back2uo_binocular_crosshair(show)
{
	if(!isdefined(game["back2uo_drawcrosshair"]) || !game["back2uo_drawcrosshair"]) return;

	if(isdefined(self.back2uo_bino_crosshide) && self.back2uo_bino_crosshide == !show) return;

	self.back2uo_bino_crosshide = !show;

	if(show) self setClientCvar("cg_drawcrosshair", game["back2uo_drawcrosshair"]);
	else self setClientCvar("cg_drawcrosshair", 0);
}

/*
=============
back2uo_binocular_distance_clear

Waits for "binocular_exit", then resets the binocular state and removes the distance
and artillery hint display.
Called on: self = player
=============
*/
back2uo_binocular_distance_clear()
{
	back2uo\_back2uo_cvars::back2uo_logprint("Binocular Distance", "Clear");

	// Only one waiting clear thread per player.
	self notify("back2uo_binoclear_start");
	self endon("back2uo_binoclear_start");
	self endon("disconnect");

	// Notified by the engine when the player lowers the binoculars.
	self waittill("binocular_exit");

	self.back2uo_bino_up = false;
	self.back2uo_playerdo = "none";

	self back2uo_binocular_crosshair(true);

	if(isdefined(self.back2uo_artuseing)) self.back2uo_artuseing destroy();

	self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_icon", 0);

	if(!game["back2uo_binocularhud_enable"]) return;

	self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_name", 0);
	self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_meters", 0);
	self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_unknown", 0);

	if(isdefined(self.back2uo_artlength)) self.back2uo_artlength destroy();
}

/*
=============
back2uo_binocular_distance_clear2

Immediately resets the binocular state, ends a running distance display and removes the
distance and artillery hint display (same as back2uo_binocular_distance_clear without waiting).
Called on: self = player
=============
*/
back2uo_binocular_distance_clear2()
{
	back2uo\_back2uo_cvars::back2uo_logprint("Binocular Distance", "Clear 2");

	// Stop the draw loop, otherwise it sets the UI cvars again on its next tick.
	self notify("back2uo_binodraw_end");

	// Cancels a display that is still in its start delay.
	self.back2uo_bino_up = false;
	self.back2uo_playerdo = "none";

	self back2uo_binocular_crosshair(true);

	if(isdefined(self.back2uo_artuseing)) self.back2uo_artuseing destroy();

	self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_icon", 0);

	if(!game["back2uo_binocularhud_enable"]) return;

	self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_name", 0);
	self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_meters", 0);
	self back2uo\_back2uo_cvars::back2uo_setclientcvar_cached("back2uo_ui_artillery_unknown", 0);

	if(isdefined(self.back2uo_artlength)) self.back2uo_artlength destroy();
}
