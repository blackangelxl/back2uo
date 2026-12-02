/*
	Back2Uo v2.1 - Back2Uo extra module wrappers, server/Dockerfile version
	(z_svr_back2uo_2.1_libcod_ext_b2u.iwd).

	Called only by back2uo\_back2uo_libcod.gsc, and only while zk_libcod is active. Replaces the
	plain zk_libcod version of this file in z_svr_back2uo_2.1_libcod.iwd (CoD2 searches .iwd
	files in reverse order of their upper-cased names, so this .iwd comes first).

	CoD2 resolves builtin functions when the script is compiled, so this file only loads on a
	server whose zk_libcod has the Back2Uo extra modules (server/extra/back2uo_*.cpp), compiled
	in by server/Dockerfile. Without them (bgauduch/cod2server:*-ibuddieat, the plain
	ghcr.io/rutkowski-tomasz/cod2-server-1.3 image), leave this .iwd out.
*/

// --- Binoculars ---

/*
=============
back2uo_libcod_b2u_setbinocularsblocked

Blocks (true) or allows (false) the binocular key of the player; while blocked the engine
never sees the key and the player gets the notify "binoculars_blocked" once per key press.
Called on: self = player
=============
*/
back2uo_libcod_b2u_setbinocularsblocked(on)
{
	self setBinocularsBlocked(on);
}

// --- Turrets ---

/*
=============
back2uo_libcod_b2u_setturretfireblocked

Blocks (true) or allows (false) the fire key of the player while on a turret (overheated MG).
Called on: self = player
=============
*/
back2uo_libcod_b2u_setturretfireblocked(on)
{
	self setTurretFireBlocked(on);
}
