/*
	Back2Uo - zk_libcod "extra" modules, shared declarations

	Build: server/Dockerfile rebuilds libcod from cod2-server (rutkowski-tomasz), copies
	server/extra/ to code/extra/ and registers the script methods with
	server/back2uo_methods.patch in the methods[] table of nl_functions.cpp (prototypes in
	nl.hpp). doit.sh compiles every .cpp in code/extra/.

	Files (one per use case):
	    back2uo_hooks.cpp       engine hooks, calls the per-module handlers below
	    back2uo_binoculars.cpp  binocular key lock per player
	    back2uo_turret.cpp      fire key lock on a mounted MG (overheat)

	The engine hooks of gsc_extra.hpp are declared weak: if two files define the same hook
	the linker silently keeps one of them. So only back2uo_hooks.cpp defines hooks; a new
	module adds handlers here and calls them from there.
*/

#ifndef _BACK2UO_HPP_
#define _BACK2UO_HPP_

#include "../gsc.hpp"

#if COMPILE_PLAYER == 1

// back2uo_binoculars.cpp
void b2u_binoculars_levelinit();
void b2u_binoculars_reset(int id);
void b2u_binoculars_clientthink(int id, usercmd_t *ucmd);

// back2uo_turret.cpp
void b2u_turret_reset(int id);
void b2u_turret_clientthink(int id, usercmd_t *ucmd);

#endif

#endif
