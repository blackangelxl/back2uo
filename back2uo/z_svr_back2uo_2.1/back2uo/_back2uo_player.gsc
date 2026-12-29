/*
	Back2Uo v2.1 - Gametype hook dispatcher.

	The modified gametype scripts (maps\mp\gametypes\dm/tdm/sd/ctf/hq.gsc) call one function of
	this file at each game event (gametype start, connect, disconnect, damage, killed, spawn,
	spectator, map end). Each function starts the mod's systems for that event: HUD, weather,
	war FX, sprint, anti-camper/AFK, gore, sounds, weapon system.
	All hooks are no-ops when game["back2uo_enable"] is off.
	Notifies: level "back2uo_killthreads" (map end) and player "back2uo_killplayerthreads"
	(disconnect) end the mod's long-running threads. Player "back2uo_life_end" (death, spawn,
	spectator, disconnect; see _back2uo_events.gsc) ends the per-life loops.
*/

/*
=============
back2uo_start_gametype

Starts all level-wide mod systems once the gametype has started: map and player area
dimensions (used by weather and war FX), turret checks, map rotation, war FX and weather
loops, weapon limits, spectator switch, clan messages and test bots.
Called on: level (from the gametype's Callback_StartGameType)
=============
*/
back2uo_start_gametype()
{
	if(!game["back2uo_enable"]) return;

	// Weapon and melee damage scales; read first (no waits), the damage callbacks need them
	// right away and back2uo_mapdimension() below takes several seconds.
	back2uo\_back2uo_weaponsystem::back2uo_weapon_optimizer();

	// Trace cache of the map (map bounds, airplane paths); no waits.
	back2uo\tools\_back2uo_tracecache::back2uo_tc_load();

	// Bounding boxes of the map and of the player spawn area; must run before the FX below.
	back2uo\tools\_back2uo_dimension::back2uo_playerdimension();
	back2uo\tools\_back2uo_dimension::back2uo_mapdimension();

	thread back2uo\_back2uo_weaponsystem::back2uo_turret_inradius();

	// MG overheat (needs zk_libcod), one heat loop per MG position.
	back2uo\_back2uo_weaponsystem::back2uo_turret_overheat_init();

	back2uo\tools\_back2uo_maprotation::back2uo_getmaprotation_control();

	// War FX listeners first: they wait for the level events "back2uo_warfx_*" and a notify
	// is lost if nobody waits for it yet (the random triggers roll right away).
	thread back2uo\warfx\_back2uo_mortar::back2uo_mortarfx_control();

	thread back2uo\warfx\_back2uo_ambtracer::back2uo_ambtracerfx_control();

	thread back2uo\warfx\_back2uo_airplane::back2uo_airplanefx_control();

	// Random triggers for mortars, tracers and airplanes (send the events above).
	back2uo\warfx\_back2uo_warfx::back2uo_warfx_random();

	// Set up the weather cycle (first round of the map), then run it for this round.
	back2uo\weatherfx\_back2uo_weather::back2uo_weather_randomallow();

	back2uo\weatherfx\_back2uo_weather::back2uo_weathercontrol();

	// Weapon limits per team.
	thread back2uo\_back2uo_weaponsystem::back2uo_weapon_limitiert();

	thread back2uo\weatherfx\_back2uo_thunder::back2uo_thunder_draw();

	thread back2uo\antiplay\_back2uo_afk::back2uo_switchspec();

	thread back2uo\messages\_back2uo_clan::back2uo_clan_messages_draw();

	// Limit the number of snipers and shotguns per team.
	thread back2uo\_back2uo_weaponsystem::back2uo_snipershotgun_limiter();

	// Test bots (back2uo_testbots_active), see _teams.gsc. Their waypoints load in the background.
	if(game["back2uo_testbots_enable"]) thread back2uo\bots\_back2uo_waypoints::back2uo_waypoints_load();

	thread maps\mp\gametypes\_teams::addTestClients();
}

/*
=============
back2uo_player_connect

Per-player setup on connect: client cvar settings, favorite server menu, AFK and camper
checks, binocular distance display and the auto-download check.
Called on: self = player
=============
*/
back2uo_player_connect()
{
	if(!game["back2uo_enable"]) return;

	// CoD2 client cvar settings pushed to the player.
	back2uo\_back2uo_cod2set::back2uo_clientset_init();

	thread back2uo\_back2uo_cvars::back2uo_favorite_menu();

	thread back2uo\antiplay\_back2uo_afk::back2uo_antiplay_afk();

	thread back2uo\antiplay\_back2uo_camper::back2uo_antiplay_camper();

	thread back2uo\hud\_back2uo_binocular::back2uo_binocular_control();

	thread back2uo\antiplay\_back2uo_autodownload::back2uo_client_autodownload_init();

	// Rage mode: clear reload times a former client in this slot may have left.
	back2uo\_back2uo_rage::back2uo_rage_connect();
}

/*
=============
back2uo_player_disconnect

Ends all of the player's mod threads (they use endon "back2uo_killplayerthreads").
Called on: self = player
=============
*/
back2uo_player_disconnect()
{
	if(!game["back2uo_enable"]) return;

	// The compass marker of a camper would stay on the compass after the disconnect
	back2uo\antiplay\_back2uo_camper::back2uo_antiplay_camper_remove2();

	back2uo\_back2uo_events::back2uo_event_life_end();

	self notify("back2uo_killplayerthreads");
}

/*
=============
back2uo_player_damage

Damage effects for the hit player: pain sound, blood on screen, blood effects at the
hit location, health bar glow and helmet popping on head shots.
Called on: self = player who was damaged
Params: same as the gametype Callback_PlayerDamage (eInflictor, eAttacker, iDamage, iDFlags,
		sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc, psOffsetTime)
=============
*/
back2uo_player_damage(eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc, psOffsetTime)
{
	if(!game["back2uo_enable"]) return;

	// Health bar redraw (the health drops after this hook, in finishPlayerDamage).
	back2uo\_back2uo_events::back2uo_event_health_changed();

	thread back2uo\_back2uo_sounds::back2uo_painsound_play(sHitLoc, eAttacker);

	// Blood sprites on the player's screen.
	thread back2uo\hud\_back2uo_bloodfx::back2uo_view_bloodfx(iDamage);

	thread back2uo\gore\_back2uo_playerdamage::back2uo_playerdamage_blood(sHitLoc, iDamage, eAttacker);

	// Damage debug panel of the development mode.
	self thread back2uo\tools\_back2uo_damagedebug::back2uo_damagedebug_hit(eAttacker, iDamage, sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc);

	thread back2uo\hud\_back2uo_healthbar::back2uo_healthbar_glow();

	thread back2uo\objects\_back2uo_helmpopping::back2uo_helmpopping(vDir, iDamage, sHitLoc, eAttacker, sMeansOfDeath);
}

/*
=============
back2uo_player_killed

Death handling for the killed player: removes camper marker and HUD elements, plays the
death sound, drops health packs, updates the health bar, pops the helmet and plays the
attacker's hit taunt.
Called on: self = player who was killed
Params: same as the gametype Callback_PlayerKilled (eInflictor, attacker, iDamage, sMeansOfDeath,
		sWeapon, vDir, sHitLoc, psOffsetTime, deathAnimDuration)
=============
*/
back2uo_player_killed(eInflictor, attacker, iDamage, sMeansOfDeath, sWeapon, vDir, sHitLoc, psOffsetTime, deathAnimDuration)
{
	if(!game["back2uo_enable"]) return;

	// Satchel charge dropped by the dead player. Before the life ends: a burning charge is not dropped.
	self back2uo\objects\_back2uo_satchel::back2uo_satchel_drop();

	// End the loops of this life (HUD updates, sprint, ...) before the death handling.
	back2uo\_back2uo_events::back2uo_event_life_end();

	back2uo\antiplay\_back2uo_camper::back2uo_antiplay_camper_remove2();

	back2uo\hud\_back2uo_binocular::back2uo_binocular_distance_clear2();

	back2uo\hud\_back2uo_playerposition::back2uo_playerposition_clear();

	thread back2uo\_back2uo_sounds::back2uo_deathsound_play(sHitLoc);

	// Medic packs dropped by the dead player.
	thread back2uo\objects\_back2uo_healthpacks::back2uo_dropHealthPacks(iDamage);

	thread back2uo\hud\_back2uo_healthbar::back2uo_healthbar_update();

	thread back2uo\objects\_back2uo_helmpopping::back2uo_helmpopping(vDir, iDamage, sHitLoc, attacker, sMeansOfDeath);

	thread back2uo\_back2uo_sounds::back2uo_hit_taunts(attacker, sHitLoc);

	// Rage mode: count the death.
	back2uo\_back2uo_rage::back2uo_rage_killed(attacker, sMeansOfDeath);

	// Test bots let go of all buttons and respawn without the use button.
	if(game["back2uo_testbots_enable"] && self back2uo\_back2uo_libcod::back2uo_libcod_isbot()) self thread back2uo\bots\_back2uo_botai::back2uo_bot_killed();
}

/*
=============
back2uo_player_spawn

Per-spawn setup: picks a grenade-shout voice, clears leftovers from the last life, then starts
all HUD elements (health bar, position, ranking, scores, weapon pickup), unlimited pistol
ammo, grenade/smoke checks, the sprint system, welcome message, spawn
protection, cold breath, grenade throw sounds and the development test hook.
Called on: self = player
=============
*/
back2uo_player_spawn()
{
	if(!game["back2uo_enable"]) return;

	// A new life: end leftover loops of the previous one, so every loop runs only once.
	back2uo\_back2uo_events::back2uo_event_life_end();

	// Voice set (0-3) for this player's grenade shouts (<land>_<n>_inform_attacker_grenade).
	self.pers["taunt_person"] = randomint(4);

	// Clean up from the previous life.
	back2uo\_back2uo_cvars::back2uo_clear_triggerhud_elements();

	back2uo\objects\_back2uo_helmpopping::back2uo_helmpopping_off();

	// Damage debug panel: lines of this map again, or empty.
	self back2uo\tools\_back2uo_damagedebug::back2uo_damagedebug_send();

	back2uo\hud\_back2uo_bloodfx::back2uo_clear_bloodfx();

	// HUD element creation.
	thread back2uo\hud\_back2uo_healthbar::back2uo_healthbar_draw();

	thread back2uo\hud\_back2uo_playerposition::back2uo_playerposition_draw();

	thread back2uo\hud\_back2uo_ranking::back2uo_ranking_draw();

	thread back2uo\hud\_back2uo_hudfx::back2uo_hudfx_draw();

	thread back2uo\hud\_back2uo_playerscore::back2uo_playerscore_draw();

	// Shared team score panel (created once per map)
	back2uo\hud\_back2uo_teamscore::back2uo_teamscore_start();

	thread back2uo\hud\_back2uo_binocular::back2uo_binocular_distance_clear2();

	thread back2uo\_back2uo_weaponsystem::back2uo_pistel_unlimtedammo();

	// Hint which key is used for sprinting.
	//thread back2uo\hud\_back2uo_sprinttast::back2uo_sprinttast_msg();

	thread back2uo\_back2uo_cvars::back2uo_grana_smoke_checker();

	thread back2uo\_back2uo_sprint::back2uo_sprintsystem_main();

	// Bullet gravity on or off (back2uo_bulletdrop), set on every spawn.
	self back2uo\_back2uo_libcod::back2uo_libcod_setbulletdrop(level.back2uo_bulletdrop);

	thread back2uo\messages\_back2uo_welcome::back2uo_wellc_messages_draw();

	thread back2uo\antiplay\_back2uo_spawnprotection::back2uo_antiplay_spawn_start();

	thread back2uo\weatherfx\_back2uo_coldbreath::back2uo_coldbreath_draw();

	thread back2uo\_back2uo_sounds::back2uo_grenade_isthrowing();

	// HUD update loops.
	thread back2uo\hud\_back2uo_hudfx::back2uo_hudfx_update();

	thread back2uo\hud\_back2uo_healthbar::back2uo_healthbar_update();

	thread back2uo\hud\_back2uo_playerposition::back2uo_playerposition_update();

	thread back2uo\hud\_back2uo_ranking::back2uo_ranking_update();

	thread back2uo\hud\_back2uo_playerscore::back2uo_playerscore_update();

	back2uo\_back2uo_cvars::back2uo_clear_triggerhud_elements();

	back2uo\_back2uo_cvars::back2uo_hud_elements_draw();

	// Rage mode after many deaths in a short time (starts when the spawn protection ends).
	back2uo\_back2uo_rage::back2uo_rage_spawn();

	// Test bots move and fight on their own, see back2uo\bots\_back2uo_botai.gsc.
	if(game["back2uo_testbots_enable"] && self back2uo\_back2uo_libcod::back2uo_libcod_isbot()) self thread back2uo\bots\_back2uo_botai::back2uo_bot_spawned();
}

/*
=============
back2uo_player_spectator

Switches the HUD to spectator mode: keeps the team score display and removes all
player-only HUD elements.
Called on: self = player
=============
*/
back2uo_player_spectator()
{
	if(!game["back2uo_enable"]) return;

	// End the loops of the last life.
	back2uo\_back2uo_events::back2uo_event_life_end();

	// Admin bot debug view (b2u_botdebug): the loop ends with the round.
	self back2uo\bots\_back2uo_botdebug::back2uo_botdebug_restart();

	// Shared team score panel (created once per map, visible for spectators too)
	back2uo\hud\_back2uo_teamscore::back2uo_teamscore_start();

	// Remove player-only HUD elements.
	back2uo\hud\_back2uo_bloodfx::back2uo_clear_bloodfx();

	back2uo\hud\_back2uo_healthbar::back2uo_healthbar_clear();

	back2uo\hud\_back2uo_playerposition::back2uo_playerposition_clear();

	back2uo\hud\_back2uo_hudfx::back2uo_hudfx_clear();

	back2uo\hud\_back2uo_ranking::back2uo_ranking_clear();

	back2uo\hud\_back2uo_playerscore::back2uo_playerscore_clear();

	back2uo\hud\_back2uo_binocular::back2uo_binocular_distance_clear2();

	back2uo\warfx\_back2uo_artillery::back2uo_artilleryfx_strike_used_up();

	back2uo\_back2uo_cvars::back2uo_clear_triggerhud_elements();
}

/*
=============
back2uo_map_end

Ends all level-wide mod threads (they use endon "back2uo_killthreads").
Called on: level (from the gametype's endMap)
=============
*/
back2uo_map_end()
{
	if(!game["back2uo_enable"]) return;

	level notify("back2uo_killthreads");
}

/*
=============
back2uo_clear_elements

Removes the player's HUD elements while waiting to respawn (blood, health bar, ranking,
HUD FX, trigger hints). Called by the gametypes right after a death with wert = 1.
Called on: self = player
Params: wert - 1 keeps the player position display, any other value clears it too
=============
*/
back2uo_clear_elements(wert)
{
	if(!game["back2uo_enable"]) return;

	if(wert != 1)
	{
		back2uo\hud\_back2uo_playerposition::back2uo_playerposition_clear();
	}

	back2uo\hud\_back2uo_bloodfx::back2uo_clear_bloodfx();

	back2uo\hud\_back2uo_healthbar::back2uo_healthbar_clear();

	back2uo\hud\_back2uo_ranking::back2uo_ranking_clear();

	back2uo\hud\_back2uo_hudfx::back2uo_hudfx_clear();

	back2uo\_back2uo_cvars::back2uo_clear_triggerhud_elements();
}
