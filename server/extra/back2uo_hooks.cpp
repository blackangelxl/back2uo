/*
	Back2Uo - engine hooks of the zk_libcod "extra" modules

	Defines the weak hooks of gsc_extra.hpp and passes them on to the Back2Uo modules:
	    Scr_GetExtraFunction, Scr_GetExtraMethod   script functions/methods of code/extra/
	    extra_GScr_LoadGameTypeScript_After        per-level init
	    extra_Scr_PlayerConnect_After,
	    extra_SV_DropClient_Before                 reset of the per-player locks
	    extra_SV_ClientThink_Before                key locks
	Weak hooks may only be defined once (see back2uo.hpp), so every module gets its hook calls
	and its registration from here.
*/

#include "back2uo.hpp"
#include "nl.hpp" // nl_level.cpp of cod2-server, copied in by server/Dockerfile

/* --- Script functions and methods --- */

// zk_libcod looks these up after its own, so a name here cannot replace a stock one.
static scr_function_t b2u_functions[] =
{
	// cod2-server (rutkowski-tomasz) extra/nl_level.cpp
	{"getPlayersInRange", gsc_level_getplayersinrange, 0},
	{"getPlayersInRangeSorted", gsc_level_getplayersinrangesorted, 0},
	{"getPlayersByViewOriginInRange", gsc_level_getplayersbyvieworigininrange, 0},
	{"getClosestPlayerInRange", gsc_level_getclosestplayerinrange, 0},
	{"getClosestPlayerByViewOriginInRange", gsc_level_getclosestplayerbyvieworigininrange, 0},
	{NULL, NULL, 0}
};

static scr_method_t b2u_methods[] =
{
#if COMPILE_PLAYER == 1
	// back2uo_binoculars.cpp
	{"setBinocularsBlocked", gsc_back2uo_setbinocularsblocked, 0},
	{"isBinocularsBlocked", gsc_back2uo_isbinocularsblocked, 0},

	// back2uo_turret.cpp
	{"setTurretFireBlocked", gsc_back2uo_setturretfireblocked, 0},
	{"isTurretFireBlocked", gsc_back2uo_isturretfireblocked, 0},
#endif
	{NULL, NULL, 0}
};

xfunction_t Scr_GetExtraFunction(const char **fname, int *fdev)
{
	for ( int i = 0; b2u_functions[i].name; i++ )
	{
		if ( strcasecmp(*fname, b2u_functions[i].name) )
			continue;

		*fname = b2u_functions[i].name;
		*fdev = b2u_functions[i].developer;
		return b2u_functions[i].call;
	}

	return NULL;
}

xmethod_t Scr_GetExtraMethod(const char **fname, qboolean *fdev)
{
	for ( int i = 0; b2u_methods[i].name; i++ )
	{
		if ( strcasecmp(*fname, b2u_methods[i].name) )
			continue;

		*fname = b2u_methods[i].name;
		*fdev = b2u_methods[i].developer;
		return b2u_methods[i].call;
	}

	return NULL;
}

/* --- Engine hooks --- */

#if COMPILE_PLAYER == 1

static void b2u_reset(int id)
{
	if ( id < 0 || id >= MAX_CLIENTS )
		return;

	b2u_binoculars_reset(id);
	b2u_turret_reset(id);
}

void extra_GScr_LoadGameTypeScript_After()
{
	b2u_binoculars_levelinit();
}

// Locks are reset on every connect (also after a map change) and on disconnect.
void extra_Scr_PlayerConnect_After(gentity_t *ent)
{
	b2u_reset(ent->s.number);
}

void extra_SV_DropClient_Before(client_t *drop, const char *reason)
{
	b2u_reset(drop - svs.clients);
}

void extra_SV_ClientThink_Before(client_t *client, usercmd_t *ucmd)
{
	int id = client - svs.clients;

	if ( id < 0 || id >= MAX_CLIENTS )
		return;

	// Turret first: it only clears the fire bit, the binocular module may return early.
	b2u_turret_clientthink(id, ucmd);
	b2u_binoculars_clientthink(id, ucmd);
}

#endif
