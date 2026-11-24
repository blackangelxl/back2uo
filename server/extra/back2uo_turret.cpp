/*
	Back2Uo - fire key lock on a mounted MG (zk_libcod "extra" module, see back2uo.hpp)

	Used by the MG overheat (back2uo_turret_overheat in _back2uo_weaponsystem.gsc).

	Script methods (self = player):
	    self setTurretFireBlocked(<bool>)    locks (1) or allows (0) the fire key on an MG
	    self isTurretFireBlocked()            returns 1 while locked

	How it works: while locked and the player uses a turret (EF_TURRET_ACTIVE), the fire bit
	(KEY_MASK_FIRE) is removed from usercmd_t.buttons and the MG does not shoot. Off the MG the
	lock has no effect, so a lock that GSC has not taken back yet never blocks the hand weapon.
*/

#include "back2uo.hpp"

#if COMPILE_PLAYER == 1

static qboolean b2u_turretFireBlocked[MAX_CLIENTS];

/* --- Script methods --- */

void gsc_back2uo_setturretfireblocked(scr_entref_t ref)
{
	int id = ref.entnum;
	int blocked;

	if ( !stackGetParams("i", &blocked) )
	{
		stackError("setTurretFireBlocked() argument is undefined or has a wrong type");
		stackPushUndefined();
		return;
	}

	if ( id >= MAX_CLIENTS )
	{
		stackError("setTurretFireBlocked() entity %i is not a player", id);
		stackPushUndefined();
		return;
	}

	b2u_turretFireBlocked[id] = blocked ? qtrue : qfalse;

	stackPushBool(qtrue);
}

void gsc_back2uo_isturretfireblocked(scr_entref_t ref)
{
	int id = ref.entnum;

	if ( id >= MAX_CLIENTS )
	{
		stackError("isTurretFireBlocked() entity %i is not a player", id);
		stackPushUndefined();
		return;
	}

	stackPushBool(b2u_turretFireBlocked[id]);
}

/* --- Hook handlers (called from back2uo_hooks.cpp) --- */

void b2u_turret_reset(int id)
{
	b2u_turretFireBlocked[id] = qfalse;
}

void b2u_turret_clientthink(int id, usercmd_t *ucmd)
{
	if ( !b2u_turretFireBlocked[id] || !( ucmd->buttons & KEY_MASK_FIRE ) )
		return;

	gentity_t *ent = &g_entities[id];

	// Only on the MG; the hand weapon stays free.
	if ( ent->client && ( ent->client->ps.eFlags & EF_TURRET_ACTIVE ) )
		ucmd->buttons &= ~KEY_MASK_FIRE;
}

#endif
