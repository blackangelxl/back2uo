/*
	Back2Uo v2.1 - Weapon pickup hint.

	Part of the per-player HUD (split from the former _back2uo_hudfx.gsc). Called from
	_back2uo_weaponsystem.gsc when a pickup is in reach.
	Update threads end on level "back2uo_killthreads" and player "back2uo_killplayerthreads",
	"disconnect" or "killed_player".
*/

/*
=============
back2uo_weaponpickup_hud_draw

Creates the hidden "swap weapons" hint text the first time the player stands on a pickup
weapon, not on every spawn: a client HUD element for every player would use up slots of the
engine's global pool of 1024 elements (64 players). Called by _back2uo_weaponsystem.gsc
right before the text is made visible; later calls do nothing.
Called on: self = player
=============
*/
back2uo_weaponpickup_hud_draw()
{
	if(!game["back2uo_sprint_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Weapon Pickup Hud Draw", "Run");

	if(!isdefined(self.back2uo_weaponpickup))
	{
		self.back2uo_weaponpickup = newClientHudElem(self);
		// Anchored to the screen center like the weapon icon in ui_mp/hud/weaponpickup.menu,
		// so text and icon stay together on 4:3 and widescreen (16:9 e.g. WQHD, 16:10).
		// x = 55 equals x = 375 on the 640x480 virtual screen.
		self.back2uo_weaponpickup.horzAlign = "center";
		self.back2uo_weaponpickup.vertAlign = "top";
		self.back2uo_weaponpickup.alignX = "right";
		self.back2uo_weaponpickup.alignY = "top";
		self.back2uo_weaponpickup.fontScale = 0.9;
		self.back2uo_weaponpickup.x = 55;
		self.back2uo_weaponpickup.y = 345;
		self.back2uo_weaponpickup.alpha = 0;
		self.back2uo_weaponpickup setText(level.back2uo_weaponpickup);
	}
}
