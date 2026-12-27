/*
	Back2Uo v2.1 - mod entry point: reads all mod cvars and precaches mod assets

	back2uo_main() is threaded from the main() of every gametype (dm, tdm, sd, hq, ctf). It reads
	the mod cvars from back2uomod.cfg via _back2uo_cvars (back2uo_setconfig -> game[] on/off
	switches, back2uo_getcvardef -> level. settings), loads the effects and publishes some
	settings as serverinfo cvars for the client menus.
	back2uo_precached() is threaded right after it (only if game["back2uo_enable"]) and
	precaches strings, shaders, models and items once per map (guarded by game[]).
	Master switch: cvar back2uo_status_active -> game["back2uo_enable"].
*/

/*
=============
back2uo_main

Reads every mod cvar into game[] (feature on/off) and level. (feature settings) variables,
loads the effects (loadfx) and sets the UI serverinfo cvars. Runs without waits, so all
settings are available in the same frame for the gametype init code.
Called on: level (threaded from the gametype main())
=============
*/
back2uo_main()
{
	// Mod master switch, development mode and debug log output
	game["back2uo_enable"] = back2uo\_back2uo_cvars::back2uo_getstatus();
	game["back2uo_development_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_development", 0, 0, 1);
	game["back2uo_logprint_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_logprint", 0, 0, 2);

	// --- Binocular HUD (distance to the aimed point) ---

	game["back2uo_binocularhud_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_binocular_distance", 1, 0, 1);

	level.back2uo_binocularm1 = &"BACK2UOMOD_BINOCULAR_DISTANCE";
	level.back2uo_binocularm2 = &"BACK2UOMOD_BINOCULAR_METERS";
	level.back2uo_binocularm3 = &"BACK2UOMOD_BINOCULAR_UNKNOWN";
	level.back2uo_binocularm4 = &"BACK2UOMOD_BINOCULAR_NONE";

	// Artillery hint text (set again in the artillery section below)
	level.back2uo_artilm = &"BACK2UOMOD_ARTILLERY_USE";

	// --- Weapon pickup ---

	level.back2uo_weaponpickup = &"BACK2UOMOD_SWAPWEAPONS";

	// --- Blood splatter ---

	// Screen blood: back2uo_blood_active (cg_blood, see _back2uo_cod2set.gsc) off disables it too.
	game["back2uo_bloodsplater_enable"] = 0;
	if(back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_blood_active", 1, 0, 1))
		game["back2uo_bloodsplater_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_bloodscreen_active", 1, 0, 1);

	level.back2uo_blood_pools = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_blood_pools", 1, 0, 1, "float");
	level.back2uo_blood_spatter = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_bloodsplatter", 1, 0, 1, "float");

	level.back2uo_effect["body_bloodpool"] = loadfx("fx/effects/gore/back2uo_bloodpool_system.efx");

	level.back2uo_effect["body_bloodsplatter"] = loadfx("fx/effects/gore/back2uo_bloodsplatter.efx");

	// --- Health bar ---

	game["back2uo_healthbar_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_healthbar", 1, 0, 1);

	// --- HUD effect icons (weather / air / impact status) ---

	game["back2uo_hudfx_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_hudfx_active", 1, 0, 1);

	// --- Player stance icon ---

	game["back2uo_playerposition_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_playerposition", 1, 0, 1);

	// --- Player score HUD ---

	game["back2uo_playerscore_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_playerscore", 1, 0, 1);

	level.back2uo_hudscore_alpha = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_hudscore_alpha", 0.7, 0, 1, "float");

	// --- Player ranking ---

	game["back2uo_ranking_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_playerranking_active", 1, 0, 1);

	// Rank display options: HUD icon, team head icons, scoreboard status icon, sound, message
	level.back2uo_hudrankingdraw = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_hudrankingdraw_active", 1, 0, 1, "int");
	level.back2uo_teamrankheadicons = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_teamrankheadicons_active", 1, 0, 1, "int");
	level.back2uo_rankingscorelist = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rankingscorelist", 1, 0, 1, "int");
	level.back2uo_rankingsound = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rankingsound", 1, 0, 1, "int");
	level.back2uo_rankingmsg = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rankingmsg", 1, 0, 1, "int");

	// Points needed per rank. Note the offset: cvar ..._level1 holds the threshold for internal level 2, etc.
	level.back2uo_ranking_level2 = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_ranking_level1", 10, 1, 100, "int");
	level.back2uo_ranking_level3 = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_ranking_level2", 20, 1, 100, "int");
	level.back2uo_ranking_level4 = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_ranking_level3", 30, 1, 100, "int");
	level.back2uo_ranking_level5 = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_ranking_level4", 40, 1, 100, "int");

	// Extra bounty after the highest rank, every back2uo_rang_lv_points points
	level.back2uo_rankextra_active = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rang_overlv_active", 1, 0, 1, "int");
	level.back2uo_ranking_lvextra = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rang_lv_points", 10, 1, 100, "int");

	// Rank from which artillery is granted (0 = no artillery). Same rank numbers as the rank
	// icons, back2uo_rank<n>_* loadouts and back2uo_binocular_onrang (1 Private -> 5 Platoon Sergeant).
	level.back2uo_artillery_onrank = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_artillery_onrang", 5, 0, 5, "int");

	// Rank from which the binoculars can be raised (0 = always). Same rank numbers as the rank
	// icons and the back2uo_rank<n>_* loadouts. Below it the key is blocked by zk_libcod
	// (setBinocularsBlocked, server/extra/back2uo_binoculars.cpp); without zk_libcod no lock.
	level.back2uo_binocular_onrank = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_binocular_onrang", 4, 0, 5, "int");

	// No rank icons in the CTF scoreboard
	if(getcvar("g_gametype") == "ctf") level.back2uo_rankingscorelist = 0;

	// Rank loadout on spawn (United Offensive style), index = rank 1 -> 5; ranks above 5 use rank 5.
	def_primags = [];
	def_pistolmags = [];
	def_frags = [];
	def_smokes = [];
	def_satchels = [];
	// 1 Private,
	def_primags[1] = 3;
	def_pistolmags[1] = 1;
	def_frags[1] = 1;
	def_smokes[1] = 1;
	def_satchels[1] = 0;
	// 2 Rifleman
	def_primags[2] = 3;
	def_pistolmags[2] = 2;
	def_frags[2] = 2;
	def_smokes[2] = 1;
	def_satchels[2] = 0;
	// 3 Squad Leader
	def_primags[3] = 4;
	def_pistolmags[3] = 3;
	def_frags[3] = 2;
	def_smokes[3] = 2;
	def_satchels[3] = 0;
	// 4 Section Sergeant
	def_primags[4] = 5;
	def_pistolmags[4] = 3;
	def_frags[4] = 2;
	def_smokes[4] = 2;
	def_satchels[4] = 1;
	// 5 Platoon Sergeant
	def_primags[5] = 5;
	def_pistolmags[5] = 3;
	def_frags[5] = 3;
	def_smokes[5] = 2;
	def_satchels[5] = 1;

	level.back2uo_rank_primags = [];
	level.back2uo_rank_pistolmags = [];
	level.back2uo_rank_frags = [];
	level.back2uo_rank_smokes = [];
	level.back2uo_rank_satchels = [];

	for(i = 1; i <= 5; i++)
	{
		level.back2uo_rank_primags[i] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rank" + i + "_primags", def_primags[i], 1, 10, "int");
		level.back2uo_rank_pistolmags[i] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rank" + i + "_pistolmags", def_pistolmags[i], 0, 10, "int");
		level.back2uo_rank_frags[i] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rank" + i + "_frags", def_frags[i], 0, 5, "int");
		level.back2uo_rank_smokes[i] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rank" + i + "_smokes", def_smokes[i], 0, 5, "int");
		level.back2uo_rank_satchels[i] = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rank" + i + "_satchels", def_satchels[i], 0, 5, "int");
	}

	// --- Player points (rank points) ---

	game["back2uo_playerpoints_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_points_system_active", 1, 0, 1);

	// Point penalties for suicide and team kill
	level.back2uo_selfkill_mpoints = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_mpoints_suicide", 1, 0, 10, "int");
	level.back2uo_teamkill_mpoints = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_mpoints_teamkill", 3, 0, 10, "int");

	// S&D: points for plant, defuse and surviving the round
	level.back2uo_sd_plant_points = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_points_plant", 5, 0, 10, "int");
	level.back2uo_sd_defuse_points = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_points_defuse", 5, 0, 10, "int");
	level.back2uo_playeralive = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_points_alive", 3, 0, 10, "int");

	// CTF: points for capturing and defending the flag
	level.back2uo_captureflag = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_points_captureflag", 2, 0, 10, "int");
	level.back2uo_defendsflag = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_points_defendsflag", 2, 0, 10, "int");

	// --- Team score HUD ---

	game["back2uo_teamscore_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_teamscore", 1, 0, 1);

	// Same cvar as in the player score section
	level.back2uo_hudscore_alpha = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_hudscore_alpha", 0.7, 0, 1, "float");

	// Separator between the team scores
	level.cuticon = &"|";

	// --- Talking head icons ---

	game["back2uo_talkingicon"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_talkingicon", 0, 0, 1, 1);

	// --- Call vote menu options (published as ui_allowvote* below) ---

	game["back2uo_playerkickvote_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_vote_playerkick", 0, 0, 1);

	// Vote gametype + map
	game["back2uo_vote_gametype_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_vote_gametype", 0, 0, 1);

	game["back2uo_vote_map_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_vote_map", 1, 0, 1);

	// Vote next map in rotation
	game["back2uo_vote_nextmap_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_vote_nextmap", 1, 0, 1);

	game["back2uo_vote_map_restart_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_vote_maprestart", 0 ,0, 1);

	// --- "Add server to favorites" menu (see _back2uo_cvars::back2uo_favorite_menu) ---

	game["back2uo_add_favorite_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_add_favorite", 1 ,0, 1);

	if(game["back2uo_add_favorite_enable"])
	{
		level.favorite_menu = 1;
	}
	else
	{
		level.favorite_menu = 0;
	}

	// --- Client autodownload notice ---

	game["back2uo_autodownload_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_autodownload", 1, 0, 1);

	// --- Allow only auto-assign on team change ---

	game["back2uo_autoteam_changeallow_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_autoteam_change", 0, 0, 1);

	// --- Server information on join ---

	game["back2uo_serverinfo_join"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_serverinfo_active", 1, 0, 1);

	// --- Special equipment (special frag / smoke grenade variants) ---

	// Max 2: more than one special grenade mode
	game["back2uo_specialgrenade_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_spezial_grenade_active", 1, 0, 2);

	game["back2uo_specialsmoke_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_spezial_smoke_active", 1, 0, 1);

	// --- Fall damage ---

	game["back2uo_falldamage_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_falldamage_active", 1, 0, 1);

	// Fall heights in units for minimum and lethal fall damage
	level.back2uo_falldamage_min = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_falldamage_min", 156, 1, 1000, "int");
	level.back2uo_falldamage_max = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_falldamage_max", 380, 1, 1000, "int");

	// Overrides the engine fall damage cvars
	if(game["back2uo_falldamage_enable"])
	{
		setcvar("bg_fallDamageMinHeight", level.back2uo_falldamage_min);
		setcvar("bg_fallDamageMaxHeight", level.back2uo_falldamage_max);
	}

	// --- Next map message ---

	game["back2uo_mapmsg_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_mapmsg_active", 1, 0, 1);

	level.back2uo_mapmsg_maptype	= back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_mapmsg_maptype", 2, 1, 2, "int");
	level.back2uo_mapmsg_delay	= back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_mapmsg_delay", 60, 1, 1440, "int");
	level.back2uo_mapmsg_loop	= back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_mapmsg_loop", 1, 0, 1, "int");

	// --- Player status messages ---

	game["back2uo_playerstatus_msg_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_playerstatus_msg", 0, 0, 1);

	// --- Server text ---

	game["back2uo_servertext_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_servertext_active", 0, 0, 1);

	// --- Clan messages (cvar list back2uo_clanm_0, _1, ...) ---

	game["back2uo_clanm_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_clanm_active", 1, 0, 1);

	level.back2uo_clanmrepeatwait = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_clanm_repeatwait", 30, 1, 120, "float");
	game["back2uo_clanmsg"] = back2uo\_back2uo_cvars::back2uo_getarray("back2uo_clanm");

	// --- Welcome messages (cvar list back2uo_welm_0, _1, ...) ---

	game["back2uo_welm_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_welm_active", 1, 0, 1);

	game["back2uo_welmsg"] = back2uo\_back2uo_cvars::back2uo_getarray("back2uo_welm");

	// --- Health behaviour ---

	game["back2uo_health_is_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_health_is", 1, 0, 1);

	// --- Pain / death / taunt / grenade sounds (see _back2uo_sounds.gsc) ---

	// Chance values 0..100, 0 = off
	level.back2uo_painsound_random = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_painsound_active", 30 ,0, 100, "int");
	level.back2uo_deathsound_random = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_deathsound_active", 60 ,0, 100, "int");
	level.back2uo_tauntsounds_random = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_tauntsounds_active", 40, 0, 100, "int");
	level.back2uo_nadesounds_random = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_nadesounds_active", 25, 0, 100, "int");

	// Number of recorded voices per nationality (pain/death sound variants).
	// Always set: pain/death sounds use it even when taunts are off.
	level.back2uo_voices["german"] = 3;
	level.back2uo_voices["american"] = 7;
	level.back2uo_voices["russian"] = 6;
	level.back2uo_voices["british"] = 6;

	// --- Hit location and distance messages ---

	game["back2uo_hit_distance_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_hit_distance_active", 1, 0, 1);

	// --- Health packs (see objects\_back2uo_healthpacks.gsc) ---

	game["back2uo_medipacks_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_drophealth", 1, 0, 1);

	// Health per pack size, lifetime in seconds (0 = forever), pickup mode (0 auto, 1 use key)
	level.back2uo_medipacks_health1 = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_medipacks_health1", 25, 1, 100, "int");
	level.back2uo_medipacks_health2 = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_medipacks_health2", 50, 1, 100, "int");
	level.back2uo_medipacks_health3 = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_medipacks_health3", 75, 1, 100, "int");
	level.back2uo_medipacks_hide = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_medipacks_hide", 35, 0, 120, "int");
	level.back2uo_medipacks_pickup = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_medipacks_pickup", 0, 0, 1, "int");
	level.back2uo_medipacks_chance = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_medipacks_chance", 50, 0, 100, "int");

	// --- Helmet popping ---

	game["back2uo_helmpoppping_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_helmpopping", 1, 0, 1);

	// Helmet luck: the first head hit can absorb a lethal hit with the given chance in percent
	// (back2uo_helmpopping_save, called from the gametype damage callbacks)
	level.back2uo_helmpopping_luck = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_helmluck", 1, 0, 1, "int");
	level.back2uo_helmpopping_chance = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_helmluck_chance", 85, 0, 100, "int");

	// Object queue for helmet models (not referenced elsewhere in the mod)
	level.back2uo_objectQ["helm"] = [];
	level.back2uo_objectQcurrent["helm"] = 0;
	level.back2uo_objectQsize["helm"] = 8;

	// --- Anti AFK (see antiplay\_back2uo_afk.gsc) ---

	game["back2uo_antiplay_afk_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_antiplay_afk_active", 1, 0, 1);

	// Seconds without activity before the warning
	level.back2uo_antiplay_afk_limit = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_antiplay_afk_lmd", 100, 0, 230, "int");

	// --- Anti camper ---

	game["back2uo_antiplay_cmp_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_antiplay_cmp_active", 0, 0, 1);

	// Allowed camping time (s), compass marking time (s), radius (units) that counts as camping
	level.back2uo_antiplay_cmp_timer = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_antiplay_cmp_lmd", 60, 0, 120, "int");
	level.back2uo_antiplay_cmp_objtime = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_antiplay_cmp_go", 40, 0, 120, "int");
	level.back2uo_antiplay_cmp_radius = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_antiplay_cmp_rad", 160, 0, 999, "int");

	// --- Spawn protection ---

	game["back2uo_antiplay_sp_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_antiplay_sp_active", 1, 0, 1);

	// Protection time (s), message to the attacker, end protection on movement/action
	level.back2uo_antiplay_sp_time = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_antiplay_sp_lmd", 5, 1, 60, "int");
	level.back2uo_antiplay_sp_msg = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_antiplay_sp_msg", 1, 0, 1, "int");
	level.back2uo_antiplay_sp_move = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_antiplay_sp_move", 1, 0, 1, "int");

	// Stock friend head icon setting
	level.back2uo_drawfriend = back2uo\_back2uo_cvars::back2uo_getcvardef("scr_drawfriend", 1, 0, 1, "int");

	// Head icon of spawn-protected players
	game["headicon_sp_icon"] = "gfx/hud/hud@health_cross.tga";

	// --- War effects (see the warfx\ scripts) ---

	game["back2uo_warfx_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_warfx_active", 1, 0, 1);

	level.back2uo_warfx_random = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_warfx_random", 40 ,1, 100, "int");

	// --- Airplanes ---

	game["back2uo_airplanesfx_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_airplanes_active", 1, 0, 1);

	level.back2uo_airplanes_count = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_airplanes_max_count", 0, 0, 6, "int");
	level.back2uo_airplanes_crash = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_airplanes_crash", 0, 0, 1, "int");

	level.back2uo_effect["plane_smoke"] = loadfx("fx/fire/fire_airplane_trail.efx");
	level.back2uo_effect["plane_explosion"] = loadfx("fx/explosions/matmata_plane_explosion.efx");

	// Airplane FX allowed; set to 0 by tools\_back2uo_dimension::back2uo_mapdimension() on maps too small
	level.back2uo_airplanedimo_allow = 1;

	// --- Flak effects ---

	game["back2uo_flakfx_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_flaksfx_active", 1, 0, 1);

	level.back2uo_effect["flak_smoke"] = loadfx("fx/explosions/flak_puff.efx");
	level.back2uo_effect["flak_flash"] = loadfx("fx/explosions/default_explosion.efx");
	level.back2uo_effect["flak_dust"]	= loadfx("fx/dust/flak_dust_blowback.efx");

	// --- Ambient anti-air tracers ---

	game["back2uo_ambtracerfx_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_ambtracer_active", 1, 0, 1);

	level.back2uo_ambtracer_count = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_ambtracer_max_count", 0, 0, 8, "int");

	level.back2uo_effect["ambiente_tracer"] = loadfx("fx/misc/antiair_tracers.efx");

	// --- Mortar effects ---

	game["back2uo_mortarfx_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_mortar_active", 1, 0, 1);

	level.back2uo_mortar_count = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_mortar_max_count", 0, 0, 16, "int");
	level.back2uo_mortar_alert = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_mortar_alert", 0, 0, 1, "int");
	level.back2uo_mortar_quake = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_mortar_quake", 1, 0, 1, "int");
	level.back2uo_mortar_damage = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_mortar_damage", 1, 0, 1, "int");
	level.back2uo_mortar_radius = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_mortar_radius", 150, 1, 999, "int");
	level.back2uo_mortar_strength = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_mortar_stre", 50, 1, 999, "int");

	// Impact effect per surface type
	level.back2uo_effect["mortar_beach"] = loadfx("fx/explosions/mortarExp_beach.efx");
	level.back2uo_effect["mortar_concrete"] = loadfx("fx/explosions/mortarExp_concrete.efx");
	level.back2uo_effect["mortar_dirt"] = loadfx("fx/explosions/mortarExp_mud.efx");
	level.back2uo_effect["mortar_snow"] = loadfx("fx/explosions/grenadeExp_snow.efx");
	level.back2uo_effect["mortar_wood"] = loadfx("fx/explosions/mortarExp_mud.efx");
	level.back2uo_effect["mortar_water"] = loadfx("fx/explosions/mortarExp_water.efx");

	// --- Artillery effects ---

	game["back2uo_artilleryfx_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_artillery_active", 1, 0, 1);

	// danger = danger-close warning when the target is nearer than this (units), 0 = off
	level.back2uo_artillery_count = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_artillery_max_count", 0, 0, 10, "int");
	level.back2uo_artillery_alert = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_artillery_alert", 0, 0, 1, "int");
	level.back2uo_artillery_order = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_artillery_order", 1, 0, 1, "int");
	level.back2uo_artillery_danger = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_artillery_danger", 400, 0, 999, "int");
	// Smoke marker on the target: 0 = off, 1 = on
	level.back2uo_artillery_marker = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_artillery_marker", 1, 0, 1, "int");

	// Impact effect per surface type
	level.back2uo_effect["artillery_beach"] = loadfx("fx/explosions/artilleryExp_desert_yellow.efx");
	level.back2uo_effect["artillery_concrete"] = loadfx("fx/explosions/artilleryExp_desert_building.efx");
	level.back2uo_effect["artillery_dirt"] = loadfx("fx/explosions/artilleryExp_grass.efx");
	level.back2uo_effect["artillery_snow"] = loadfx("fx/explosions/grenadeExp_snow.efx");
	level.back2uo_effect["artillery_wood"] = loadfx("fx/explosions/artilleryExp_grass.efx");
	level.back2uo_effect["artillery_water"] = loadfx("fx/explosions/mortarExp_water.efx");

	// Marker on the marked target: trail of the falling grenade, smoke and a glowing ember on the ground
	level.back2uo_effect["artillery_marker_trail"] = loadfx("fx/back2uo/artillery_marker_trail.efx");
	level.back2uo_effect["artillery_marker"] = loadfx("fx/back2uo/artillery_marker.efx");
	level.back2uo_effect["artillery_marker_glow"] = loadfx("fx/back2uo/artillery_marker_glow.efx");

	// Artillery hint text (duplicate of the assignment in the binocular section)
	level.back2uo_artilm = &"BACK2UOMOD_ARTILLERY_USE";

	// --- Weather effects (see the weatherfx\ scripts) ---

	game["back2uo_weatherfx_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_weatherfx_active", 1, 0, 1);

	level.back2uo_weatherfx_random = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weatherfx_random", 20 ,1, 100, "int");
	level.back2uo_weatherfx_strength = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weatherfx_str", 30 ,1, 100, "int");

	// Upper limit per player: rain drops per second (snow flakes: a fifth of it).
	level.back2uo_weatherfx_max = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weatherfx_max", 1800, 100, 1800, "int");

	// Rain and wind sounds.
	game["back2uo_weathersound_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_weathersound_active", 1, 0, 1);

	// Weather cycle: average phase lengths in seconds (each phase is 50 - 150 % of it).
	level.back2uo_weather_clear = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weather_clear", 300, 30, 3600, "int");
	level.back2uo_weather_duration = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weather_duration", 300, 30, 3600, "int");
	level.back2uo_weather_change = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weather_change", 90, 20, 600, "int");

	// --- Cold breath ---

	game["back2uo_coldbreath_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_coldbreath_active", 1, 0, 1);

	level.back2uo_breathfx = loadfx("fx/misc/cold_breath.efx");

	// --- Rain ---

	game["back2uo_rainfx_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_rainfx_active", 1, 0, 1);

	level.back2uo_effect["rain_light"] = loadfx("fx/back2uo/rain_light.efx");
	level.back2uo_effect["rain"]	= loadfx ("fx/back2uo/rain.efx");
	level.back2uo_effect["rain_heavy"] = loadfx("fx/back2uo/rain_heavy.efx");

	game["back2uo_rainfog_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_rainfog_active", 1, 0, 1);

	// --- Snow ---

	game["back2uo_snowfx_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_snowfx_active", 1, 0, 1);

	level.back2uo_effect["snow"]	= loadfx ("fx/back2uo/snow.efx");

	// --- Thunder ---

	game["back2uo_thunderfx_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_thunderfx_active", 1, 0, 1);

	level.back2uo_effect["lightning"] = loadfx ("fx/misc/lightning.efx");
	level.back2uo_effect["thunder_flash"] = loadfx("fx/back2uo/thunder_flash.efx");

	// --- Random map rotation ---

	game["back2uo_mapsystem_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_randommaprotation", 0, 0, 1);

	// --- Test bots ---

	game["back2uo_testbots_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_testbots_active", 0, 0, 1);

	// Bot skill 1-3: reaction time, aim error and turn speed, see back2uo\bots\_back2uo_botai.gsc
	level.back2uo_testbots_skill = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_testbots_skill", 2, 1, 3, "int");

	// Bots attack enemies (0 = bots only walk the map), see back2uo\bots\_back2uo_botai.gsc
	level.back2uo_testbots_attack = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_testbots_attack", 1, 0, 1, "int");

	// --- Sniper and shotgun limits (players per team) ---

	game["back2uo_weaponlimit_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_weapons_lmd_active", 1, 0, 1);

	// Sniper rifles
	level.back2uo_kar98sniper_limit = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_kar98sniper_lmd", 1, 1, 10, "int");
	level.back2uo_nagantsniper_limit = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_nagantsniper_lmd", 1, 1, 10, "int");
	level.back2uo_springfield_limit = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_springfield_lmd", 1, 1, 10, "int");
	level.back2uo_enfieldsniper_limit = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_enfieldsniper_lmd", 1, 1, 10, "int");

	// Shotguns
	level.back2uo_shotgun_axis_limit = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_shotgun_axis_lmd", 1, 1, 10, "int");
	level.back2uo_shotgun_allies_limit = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_shotgun_allies_lmd", 1, 1, 10, "int");

	// --- Sprint ---

	game["back2uo_sprint_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_sprint_active", 1, 0, 1);

	// Sprint length and recovery time in seconds; read as "int", so a cvar value like 2.5 is truncated
	level.back2uo_sprint_onhud = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_sprint_onhud_active", 1, 0, 1, "int");
	level.back2uo_sprint_length = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_sprint_length", 2.5, 1, 15, "int");
	level.back2uo_sprint_rehatime = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_sprint_rehatime", 4, 1, 15, "int");
	level.back2uo_sprint_infomsg = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_sprint_infomsg", 1, 0, 1, "int");

	// Sprint mode: 1 = per-player speed (zk_libcod setSpeed, weapon held down), falls back to the
	// weapon swap if the engine does not apply the speed; 0 = always swap to the "_sprint" weapon.
	level.back2uo_sprint_mode = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_sprint_mode", 1, 0, 1, "int");
	// Factor on g_speed in speed mode; 1.6 matches moveSpeedScale of the "_sprint" weapons
	level.back2uo_sprint_speedscale = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_sprint_speedscale", 1.6, 1, 3, "float");
	// Sprint key: 1 = "Hold Breath" key (+holdbreath, needs zk_libcod, otherwise Use);
	// 0 = Use key.
	level.back2uo_sprint_key = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_sprint_key", 1, 0, 1, "int");

	level.back2uo_nosprint_msg = &"BACK2UOMOD_NOSPRINT_TAST";

	// --- Rage mode (back2uo\_back2uo_rage.gsc) ---

	game["back2uo_rage_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_rage_active", 1, 0, 1);

	// Trigger: deaths within the window (seconds, 0 deaths = every spawn); pause between two
	// rages. Duration 0 = until the death.
	level.back2uo_rage_deaths = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_deaths", 3, 0, 10, "int");
	level.back2uo_rage_window = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_window", 120, 30, 600, "int");
	level.back2uo_rage_cooldown = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_cooldown", 180, 0, 1800, "int");
	level.back2uo_rage_bots = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_bots", 0, 0, 1, "int");
	// Effects: duration (s) with extension per kill and longest duration (s, 0 = no limit), damage taken (%), stamina and recovery factor, melee damage (%)
	// and throw (units/s), red screen edge with pulse (s), scream with repeat (s, 0 = once)
	level.back2uo_rage_time = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_time", 20, 0, 60, "int");
	level.back2uo_rage_killtime = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_killtime", 5, 0, 30, "int");
	level.back2uo_rage_maxtime = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_maxtime", 40, 0, 180, "int");
	level.back2uo_rage_damage = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_damage", 70, 10, 100, "int");
	level.back2uo_rage_sprint = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_sprint", 2, 1, 5, "float");
	level.back2uo_rage_recovery = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_recovery", 2, 1, 5, "float");
	level.back2uo_rage_melee = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_melee", 200, 100, 500, "int");
	level.back2uo_rage_meleepush = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_meleepush", 450, 0, 1000, "int");
	level.back2uo_rage_screen = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_screen", 1, 0, 1, "int");
	level.back2uo_rage_pulse = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_pulse", 1, 1, 10, "float");
	level.back2uo_rage_scream = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_scream", 1, 0, 1, "int");
	level.back2uo_rage_screaminterval = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rage_screaminterval", 6, 0, 30, "int");

	// --- Bullet drop ---

	// Bullet gravity for every player's shots (zk_libcod enableBulletDrop, needs g_bulletDrop 1)
	level.back2uo_bulletdrop = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_bulletdrop", 1, 0, 1, "int");

	// --- Weapon system ---

	game["back2uo_weaponsystem_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_weaponsetup_active", 1, 0, 1);

	// Allowed weapon class (0 = all), pistol/turret/binocular/shotgun availability
	level.back2uo_weapon_limit = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_weapons_allow", 0, 0, 4, "int");
	level.back2uo_pistel_unammo = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_pistolonly_unammo", 1, 0, 1, "int");
	level.back2uo_pistel_allow	= back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_pistel_allow", 1, 0, 1, "int");
	level.back2uo_turret_allow = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_turret_allow", 1, 0, 1, "float");

	// MG overheat: seconds of continuous fire until the MG stops, seconds to cool down from
	// fully overheated (needs zk_libcod, see back2uo_turret_overheat_init)
	level.back2uo_turret_overheat = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_turret_overheat", 1, 0, 1, "int");
	level.back2uo_turret_firetime = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_turret_firetime", 12, 1, 120, "float");
	level.back2uo_turret_cooldown = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_turret_cooldown", 25, 1, 300, "float");
	// Stutter before the stop: from this heat in percent the MG skips shots (0 = off)
	level.back2uo_turret_stutter = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_turret_stutter", 80, 0, 99, "int");

	if(level.back2uo_turret_allow && level.back2uo_turret_overheat) level.back2uo_effect["turret_overheat"] = loadfx("fx/back2uo/mg_overheat_smoke.efx");
	level.back2uo_binocular_allow = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_binocular_allow", 1, 0, 1, "float");
	level.back2uo_shotgunteam_allow = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_shotgun_allow", 1, 0, 1, "float");

	// Extra weapons: rocket launcher, G43 sniper
	level.back2uo_rocketl_allow = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_rocketlancher_on", 0, 0, 1, "float");
	level.back2uo_g43sniper_allow = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_g43sniper_on", 0, 0, 1, "float");

	// Grenade setup: limits checked by _back2uo_cvars::back2uo_grana_smoke_checker, counts given on spawn
	level.back2uo_smoke_grana_active = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_smoke_grana_active", 1, 0, 1, "int");
	level.back2uo_granaten_allow = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_frag_allow", 3 ,1, 5, "int");
	level.back2uo_granaten_use = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_frag_use", 1, 0, 5, "int");
	level.back2uo_smoke_allow = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_smoke_allow", 2, 1, 5, "int");
	level.back2uo_smoke_use = back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_smoke_use", 0, 0, 5, "int");

	// The spawn count can never be above the allowed count (otherwise the checker cuts it right after the spawn).
	if(level.back2uo_granaten_use > level.back2uo_granaten_allow) level.back2uo_granaten_use = level.back2uo_granaten_allow;
	if(level.back2uo_smoke_use > level.back2uo_smoke_allow) level.back2uo_smoke_use = level.back2uo_smoke_allow;

	// --- CoD2 game settings ---
	// The 5th setconfig parameter is the stock value used while the mod is disabled.

	game["back2uo_deathicon_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_deathicon", 0, 0, 1, 1);

	// Death icons use 2 team HUD elements per death. On big servers they would fill the engine's
	// global pool of 1024 HUD elements, so they are switched off above back2uo_deathicon_maxclients.
	if(game["back2uo_enable"] && game["back2uo_deathicon_enable"] && getcvarint("sv_maxclients") > back2uo\_back2uo_cvars::back2uo_getcvardef("back2uo_deathicon_maxclients", 24, 1, 64, "int"))
		game["back2uo_deathicon_enable"] = 0;

	game["back2uo_friendicon_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_friendicon", 1, 0, 1, level.back2uo_drawfriend);

	// Grenade indicator
	game["back2uo_granatenindecator_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_granatenindecator", 0, 0, 1, 1);

	// Mini crosshair
	game["back2uo_minicrosshair_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_minicrosshair", 0, 0, 1, 1);

	// Objective indicator
	game["back2uo_objindekator_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_objindekator", 0, 0, 1, 1);

	game["back2uo_objindekator_ctf_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_objindekator_ctf", 0, 0, 1);

	game["back2uo_playerhitsound_enable"] = back2uo\_back2uo_cvars::back2uo_setconfig("back2uo_playerhitsound", 0, 0, 1, 1);

	// Stock cvar: while the mod is disabled only read it (stock default 1), never overwrite it
	killcam_stock = 1;
	if(getcvar("scr_killcam") != "") killcam_stock = getcvarint("scr_killcam");
	game["back2uo_killcam"] = back2uo\_back2uo_cvars::back2uo_setconfig("scr_killcam", 0, 0, 1, killcam_stock);

	// --- Serverinfo cvars for the client server info / call vote menus ---

	// CoD2 / extra settings
	// game["back2uo_drawmantlehint"] is only set in _back2uo_cod2set on player connect; if it is
	// still undefined here, back2uo_setui_var() returns without setting ui_hudbombpoints.
	back2uo\_back2uo_cvars::back2uo_setui_var("ui_killcam", game["back2uo_killcam"]);
	back2uo\_back2uo_cvars::back2uo_setui_var("ui_hudbombpoints", game["back2uo_drawmantlehint"]);
	back2uo\_back2uo_cvars::back2uo_setui_var("ui_skullicons", game["back2uo_deathicon_enable"]);
	back2uo\_back2uo_cvars::back2uo_setui_var("ui_friendicons", game["back2uo_friendicon_enable"]);
	back2uo\_back2uo_cvars::back2uo_setui_var("ui_grenadesinde", game["back2uo_granatenindecator_enable"]);
	back2uo\_back2uo_cvars::back2uo_setui_var("ui_allow_onlyautoteam", game["back2uo_autoteam_changeallow_enable"]);

	// Call vote options: menu (ui_allowvote*) and engine (g_allowvote*)
	back2uo\_back2uo_cvars::back2uo_setvote("kick", game["back2uo_playerkickvote_enable"]);
	back2uo\_back2uo_cvars::back2uo_setvote("typemap", game["back2uo_vote_gametype_enable"]);
	back2uo\_back2uo_cvars::back2uo_setvote("map", game["back2uo_vote_map_enable"]);
	back2uo\_back2uo_cvars::back2uo_setvote("maprotate", game["back2uo_vote_nextmap_enable"]);
	back2uo\_back2uo_cvars::back2uo_setvote("maprestart", game["back2uo_vote_map_restart_enable"]);

	// The other kick/ban and gametype votes follow the matching mod switch when it is off
	if(game["back2uo_enable"])
	{
		if(!game["back2uo_playerkickvote_enable"])
		{
			setCvar("g_allowvoteclientkick", 0);
			setCvar("g_allowvotetempbanuser", 0);
			setCvar("g_allowvotetempbanclient", 0);
		}

		if(!game["back2uo_vote_gametype_enable"]) setCvar("g_allowvotegametype", 0);
	}

	// Test hook: empty in the release, replaced by the test build (tests/gsc/)
	thread back2uo\_back2uo_test::run();
}

/*
=============
back2uo_precached

Precaches all strings, shaders, status/head icons, models and items the mod uses.
CoD2 only allows precaching during the first frame of a level, so this must run during
gametype init. game["back2uo_precached_complett"] prevents a second run across rounds
of the same map (game[] survives map_restart).
Called on: level (threaded from the gametype main() after back2uo_main)
=============
*/
back2uo_precached()
{
	// Already precached
	if(isdefined(game["back2uo_precached_complett"])) return;

	// --- Binocular HUD ---

	precacheString(level.back2uo_binocularm1);
	precacheString(level.back2uo_binocularm2);
	precacheString(level.back2uo_binocularm3);
	precacheString(level.back2uo_binocularm4);

	// Artillery hint
	precacheString(level.back2uo_artilm);

	precacheShader("artillery");

	// --- Player points messages ---

	precacheString(&"BACK2UOMOD_RANKINGPOINTS_ADD");
	precacheString(&"BACK2UOMOD_RANKINGPOINTS_SUB");
	precacheString(&"BACK2UOMOD_RANKINGPOINTS_FOR_PLANT");
	precacheString(&"BACK2UOMOD_RANKINGPOINTS_FOR_DEFUSE");
	precacheString(&"BACK2UOMOD_RANKINGPOINTS_FOR_CAPTURE");
	precacheString(&"BACK2UOMOD_RANKINGPOINTS_FOR_DEFENDING");
	precacheString(&"BACK2UOMOD_RANKINGPOINTS_FOR_SURVIVE");
	precacheString(&"BACK2UOMOD_RANKINGPOINTS_FOR_SUICIDE");

	// --- Sprint key message ---

	precacheString(level.back2uo_nosprint_msg);

	// --- Blood splatter screen overlays ---

	precacheShader("gfx/gore/back2uo_hud_blood_hit1.tga");
	precacheShader("gfx/gore/back2uo_hud_blood_hit2.tga");

	// --- Health bar ---

	precacheShader("gfx/hud/hud@health_back.tga");
	precacheShader("gfx/hud/hud@health_bar.tga");
	precacheShader("gfx/hud/hud@health_cross.tga");

	// --- HUD effect icons ---

	// Weather
	precacheShader("gfx/custom/back2uo_hud_snowfx.tga");
	precacheShader("gfx/custom/back2uo_hud_rainfx.tga");
	precacheShader("gfx/custom/back2uo_hud_thunderfx.tga");
	precacheShader("gfx/custom/back2uo_hud_noweatherfx.tga");

	// Air
	precacheShader("gfx/custom/back2uo_hud_airplanefx.tga");
	precacheShader("gfx/custom/back2uo_hud_flakfx.tga");
	precacheShader("gfx/custom/back2uo_hud_noplanefx.tga");

	// Impact
	precacheShader("gfx/custom/back2uo_hud_mortarfx.tga");
	precacheShader("gfx/custom/back2uo_hud_artilleryfx.tga");
	precacheShader("gfx/custom/back2uo_hud_nomortarfx.tga");

	// --- Player stance icons ---

	precacheShader("gfx/custom/back2uo_hud_stance_prone.tga");
	precacheShader("gfx/custom/back2uo_hud_stance_crouch.tga");
	precacheShader("gfx/custom/back2uo_hud_stance_stand.tga");
	precacheShader("gfx/custom/back2uo_hud_stance_sprint.tga");
	precacheShader("white");

	// --- Player score: nation flags ---

	precacheShader("gfx/custom/back2uo_flag_ammis.tga");
	precacheShader("gfx/custom/back2uo_flag_british.tga");
	precacheShader("gfx/custom/back2uo_flag_russian.tga");
	precacheShader("gfx/custom/back2uo_flag_german.tga");

	// --- Player ranking icons ---

	// HUD rank icon
	if(level.back2uo_hudrankingdraw == 1)
	{
		precacheShader("gfx/custom/back2uo_ranking_lv1.tga");
		precacheShader("gfx/custom/back2uo_ranking_lv2.tga");
		precacheShader("gfx/custom/back2uo_ranking_lv3.tga");
		precacheShader("gfx/custom/back2uo_ranking_lv4.tga");
		precacheShader("gfx/custom/back2uo_ranking_lv5.tga");
	}

	// Scoreboard status icons
	if(level.back2uo_rankingscorelist == 1)
	{
		precacheStatusIcon("gfx/custom/back2uo_ranking_lv1.tga");
		precacheStatusIcon("gfx/custom/back2uo_ranking_lv2.tga");
		precacheStatusIcon("gfx/custom/back2uo_ranking_lv3.tga");
		precacheStatusIcon("gfx/custom/back2uo_ranking_lv4.tga");
		precacheStatusIcon("gfx/custom/back2uo_ranking_lv5.tga");
	}

	// Rank head icons above teammates (team gametypes only)
	if(level.back2uo_teamrankheadicons == 1 && getCvar("g_gametype") != "dm")
	{
		precacheHeadIcon("gfx/hud/hud@back2uo_ranking_head_lv1.tga");
		precacheHeadIcon("gfx/hud/hud@back2uo_ranking_head_lv2.tga");
		precacheHeadIcon("gfx/hud/hud@back2uo_ranking_head_lv3.tga");
		precacheHeadIcon("gfx/hud/hud@back2uo_ranking_head_lv4.tga");
		precacheHeadIcon("gfx/hud/hud@back2uo_ranking_head_lv5.tga");
	}

	// --- Team score ---

	precacheString(level.cuticon);

	// Nation flags (already precached above; repeated precache is harmless)
	precacheShader("gfx/custom/back2uo_flag_ammis.tga");
	precacheShader("gfx/custom/back2uo_flag_british.tga");
	precacheShader("gfx/custom/back2uo_flag_russian.tga");
	precacheShader("gfx/custom/back2uo_flag_german.tga");

	// Alive / dead player count icons
	precacheShader("gfx/custom/back2uo_liveicon.tga");
	precacheShader("gfx/custom/back2uo_deadicon.tga");

	// --- Health packs ---

	precacheModel("xmodel/health_small");
	precacheModel("xmodel/health_medium");
	precacheModel("xmodel/health_large");

	precacheShader("gfx/hud/hud@back2uo_medicicon.tga");

	// --- Anti camper compass icons ---

	precacheShader("gfx/custom/back2uo_camper_german.tga");
	precacheShader("gfx/custom/back2uo_camper_russian.tga");
	precacheShader("gfx/custom/back2uo_camper_british.tga");
	precacheShader("gfx/custom/back2uo_camper_american.tga");
	precacheShader("objpoint_radio");

	// --- Spawn protection head icon ---

	PrecacheHeadIcon("gfx/custom/back2uo_liveicon.tga");

	// --- Airplanes ---

	PrecacheModel("xmodel/vehicle_condor");
	PrecacheModel("xmodel/vehicle_spitfire_flying");
	PrecacheModel("xmodel/vehicle_stuka_flying");

	// Model spawned by tools\_back2uo_dimension::back2uo_mapdimension() (map dimension check)
	PrecacheModel("xmodel/sundirection_arrow");

	// --- Mortar shell model ---

	PrecacheModel("xmodel/prop_mortar_ammunition");

	// --- Artillery ---

	// Shell model
	PrecacheModel("xmodel/vehicle_halftrack_rockets_shell_d");

	// Weapon name used as damage source for artillery hits (warfx\_back2uo_artillery)
	precacheItem("artillery_mp");

	// Smoke grenade dropped on the marked target
	PrecacheModel("xmodel/projectile_us_smoke_grenade");

	// --- Weapon pickup hint ---

	precacheString(level.back2uo_weaponpickup);

	// --- Rage mode ---

	back2uo\_back2uo_rage::back2uo_rage_precache();

	game["back2uo_precached_complett"] = true;
}
