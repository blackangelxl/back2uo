/*
	Back2Uo v2.1 - Blood splatter on screen after damage, faded out after a few seconds.

	Part of the per-player HUD (split from the former _back2uo_hudfx.gsc). Called from
	_back2uo_player.gsc on spawn, damage and death.
	Update threads end on level "back2uo_killthreads" and player "back2uo_killplayerthreads",
	"disconnect" or "killed_player".
*/

/*
=============
back2uo_view_bloodfx

Shows two blood splatter images at random screen positions when the player is hit.
Which shader goes to which element is random per hit; the alpha depends on the damage:
light hits get 0.5 - 0.8, heavy hits (>= 40 damage) full alpha. The splatters stay for
5 seconds and then fade out via back2uo_update_bloodfx().
Called on: self = player
Params: iDamage - damage of the hit
=============
*/
back2uo_view_bloodfx(iDamage)
{
	if(!game["back2uo_bloodsplater_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Hud Blood Fx", "Run");

	// Only the newest hit fades the splatters out; an older thread would remove them too early.
	self notify("back2uo_view_bloodfx");
	self endon("back2uo_view_bloodfx");
	self endon("disconnect");

	if(!isDefined(iDamage))
		iDamage = 30;

	shaderA = "gfx/gore/back2uo_hud_blood_hit1.tga";
	shaderB = "gfx/gore/back2uo_hud_blood_hit2.tga";
	if(RandomInt(2))
	{
		shaderA = "gfx/gore/back2uo_hud_blood_hit2.tga";
		shaderB = "gfx/gore/back2uo_hud_blood_hit1.tga";
	}

	if(!isDefined(self.back2uo_bloodyscreen))
		self.back2uo_bloodyscreen = back2uo_create_bloodelem();
	if(!isDefined(self.back2uo_bloodyscreen1))
		self.back2uo_bloodyscreen1 = back2uo_create_bloodelem();

	self.back2uo_bloodyscreen back2uo_set_bloodelem(shaderA, iDamage);
	self.back2uo_bloodyscreen1 back2uo_set_bloodelem(shaderB, iDamage);

	wait 5;

	// Start the fade out.
	self back2uo_update_bloodfx();
}

/*
=============
back2uo_create_bloodelem

Creates one client HUD element for a blood splatter.
Called on: self = player
Returns: the HUD element
=============
*/
back2uo_create_bloodelem()
{
	elem = newClientHudElem(self);
	elem.horzAlign = "center";
	elem.vertAlign = "top";
	elem.alignX = "center";
	elem.alignY = "top";
	elem.color = (1,1,1);
	elem.alpha = 0;
	elem.archived = false;
	return elem;
}

/*
=============
back2uo_set_bloodelem

Gives a blood element a random position (x -300..300 from the screen center, y 1-335) and
size (101-199 px) plus shader and alpha for this hit. Setting alpha cancels a running fade.
Called on: self = HUD element
=============
*/
back2uo_set_bloodelem(shader, iDamage)
{
	size = 100 + RandomIntRange(1, 100);

	if(iDamage >= 40)
		alpha = 1;
	else
		alpha = 0.5 + RandomInt(4) * 0.1;

	self.x = RandomIntRange(-300, 301);
	self.y = RandomIntRange(1, 336);
	self.alpha = alpha;
	self SetShader(shader, size, size);
}

/*
=============
back2uo_update_bloodfx

Fades the screen blood splatters out over 1.5 seconds and destroys them afterwards.
Called on: self = player
=============
*/
back2uo_update_bloodfx()
{
	if(!game["back2uo_bloodsplater_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Hud Blood Fx", "Update");

	if(isDefined(self.back2uo_bloodyscreen))
	{
		self.back2uo_bloodyscreen fadeOverTime(1.5);
		self.back2uo_bloodyscreen.alpha = 0;
	}

	if(isDefined(self.back2uo_bloodyscreen1))
	{
		self.back2uo_bloodyscreen1 fadeOverTime(1.5);
		self.back2uo_bloodyscreen1.alpha = 0;
	}

	// Wait until the fades are done.
	wait 1.6;

	// Remove the elements.
	self back2uo_clear_bloodfx();
}

/*
=============
back2uo_clear_bloodfx

Destroys the screen blood splatter elements.
Called on: self = player
=============
*/
back2uo_clear_bloodfx()
{
	if(!game["back2uo_bloodsplater_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Hud Blood Fx", "Clear");

	if(isDefined(self.back2uo_bloodyscreen))
		self.back2uo_bloodyscreen destroy();

	if(isDefined(self.back2uo_bloodyscreen1))
		self.back2uo_bloodyscreen1 destroy();
}
