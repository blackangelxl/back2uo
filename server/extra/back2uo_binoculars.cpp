/*
	Back2Uo - binocular key lock per player (zk_libcod "extra" module, see back2uo.hpp)

	Script methods (self = player):
	    self setBinocularsBlocked(<bool>)   locks (1) or allows (0) the binoculars
	    self isBinocularsBlocked()           returns 1 while locked

	Notify:
	    self waittill("binoculars_blocked");  once per key press while locked

	How it works: before every user command (SV_ClientThink) the binocular bit
	(KEY_MASK_BINOCULARS, 0x4000) is removed from usercmd_t.buttons of locked players. The
	engine never sees the key pressed and does not raise the binoculars; binoculars already
	raised are lowered as if the key was released. takeWeapon("binoculars_mp") does not affect
	the key in CoD2, so this is the only way.

	Binoculars while reloading: the engine ignores the key during a reload. For players who are
	not locked a new key press cancels the reload (like a weapon switch), so the binoculars
	come up right away.
*/

#include "back2uo.hpp"

#if COMPILE_PLAYER == 1

static qboolean b2u_binoBlocked[MAX_CLIENTS];
static qboolean b2u_binoPressed[MAX_CLIENTS];
static unsigned short b2u_str_binoculars_blocked = 0;

/* --- Script methods --- */

void gsc_back2uo_setbinocularsblocked(scr_entref_t ref)
{
	int id = ref.entnum;
	int blocked;

	if ( !stackGetParams("i", &blocked) )
	{
		stackError("setBinocularsBlocked() argument is undefined or has a wrong type");
		stackPushUndefined();
		return;
	}

	if ( id >= MAX_CLIENTS )
	{
		stackError("setBinocularsBlocked() entity %i is not a player", id);
		stackPushUndefined();
		return;
	}

	b2u_binoBlocked[id] = blocked ? qtrue : qfalse;
	if ( !blocked )
		b2u_binoPressed[id] = qfalse;

	stackPushBool(qtrue);
}

void gsc_back2uo_isbinocularsblocked(scr_entref_t ref)
{
	int id = ref.entnum;

	if ( id >= MAX_CLIENTS )
	{
		stackError("isBinocularsBlocked() entity %i is not a player", id);
		stackPushUndefined();
		return;
	}

	stackPushBool(b2u_binoBlocked[id]);
}

/* --- Hook handlers (called from back2uo_hooks.cpp) --- */

void b2u_binoculars_levelinit()
{
	// Allocate the notify string per level (the string table is cleared on level change).
	b2u_str_binoculars_blocked = GScr_AllocString("binoculars_blocked");
}

void b2u_binoculars_reset(int id)
{
	b2u_binoBlocked[id] = qfalse;
	b2u_binoPressed[id] = qfalse;
}

void b2u_binoculars_clientthink(int id, usercmd_t *ucmd)
{
	qboolean pressed = ( ucmd->buttons & KEY_MASK_BINOCULARS ) ? qtrue : qfalse;
	qboolean newPress = ( pressed && !b2u_binoPressed[id] ) ? qtrue : qfalse;

	b2u_binoPressed[id] = pressed;

	if ( b2u_binoBlocked[id] )
	{
		if ( pressed )
		{
			ucmd->buttons &= ~KEY_MASK_BINOCULARS;

			// Notify once per key press, so GSC can show a hint.
			if ( newPress && b2u_str_binoculars_blocked )
			{
				gentity_t *ent = &g_entities[id];

				if ( ent->client )
					Scr_Notify(ent, b2u_str_binoculars_blocked, 0);
			}
		}

		return;
	}

	// The engine (PM_Weapon) ignores the binocular key while reloading, whereas weapon switch
	// and melee cancel the reload. So the reload is cancelled here the same way on a key press
	// (same range as isReloading()), and PM_Weapon raises the binoculars in the same frame.
	// Only on the press edge, so a held key does not cancel every new reload right away.
	// Shotgun shells already loaded are kept; like a weapon switch the clip is not refilled.
	if ( !newPress )
		return;

	playerState_t *ps = SV_GameClientNum(id);

	if ( ps->weaponstate >= WEAPON_RELOADING && ps->weaponstate <= WEAPON_RELOAD_END )
	{
		ps->weaponstate = WEAPON_READY;
		ps->weaponTime = 0;
		ps->weaponDelay = 0;
	}
}

#endif
