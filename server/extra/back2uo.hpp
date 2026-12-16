/*
	Back2Uo - zk_libcod "extra" modules, shared declarations

	Build: server/Dockerfile builds zk_libcod v16 and copies server/extra/ to code/extra/,
	together with nl_level.cpp and nl.hpp of cod2-server (rutkowski-tomasz). doit.sh compiles
	every .cpp in code/extra/.

	Files (one per use case):
	    back2uo_hooks.cpp       engine hooks and the table of script functions/methods,
	                            calls the per-module handlers below
	    back2uo_binoculars.cpp  binocular key lock per player
	    back2uo_turret.cpp      fire key lock on a mounted MG (overheat)
	    back2uo_nl.cpp          helpers nl_level.cpp needs from cod2-server's nl_utils.cpp

	The engine hooks of gsc_extra.hpp (also Scr_GetExtraFunction and Scr_GetExtraMethod) are
	declared weak: if two files define the same hook the linker silently keeps one of them. So
	only back2uo_hooks.cpp defines hooks; a new module adds handlers and script methods here
	and is called and registered from there.
*/

#ifndef _BACK2UO_HPP_
#define _BACK2UO_HPP_

#include "../gsc.hpp"

#if COMPILE_PLAYER == 1

// back2uo_binoculars.cpp
void gsc_back2uo_setbinocularsblocked(scr_entref_t ref);
void gsc_back2uo_isbinocularsblocked(scr_entref_t ref);
void b2u_binoculars_levelinit();
void b2u_binoculars_reset(int id);
void b2u_binoculars_clientthink(int id, usercmd_t *ucmd);

// back2uo_turret.cpp
void gsc_back2uo_setturretfireblocked(scr_entref_t ref);
void gsc_back2uo_isturretfireblocked(scr_entref_t ref);
void b2u_turret_reset(int id);
void b2u_turret_clientthink(int id, usercmd_t *ucmd);

#endif

#endif
