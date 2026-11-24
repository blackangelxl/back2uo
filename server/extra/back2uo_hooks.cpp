/*
	Back2Uo - engine hooks of the zk_libcod "extra" modules

	Defines the weak hooks extra_SV_ClientThink_Before, extra_Scr_PlayerConnect_After,
	extra_SV_DropClient_Before and extra_GScr_LoadGameTypeScript_After of gsc_extra.hpp
	(Scr_GetExtraMethod belongs to nl_functions.cpp) and passes them on to the Back2Uo
	modules. Weak hooks may only be defined once (see back2uo.hpp), so every module gets
	its hook calls from here.
*/

#include "back2uo.hpp"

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
