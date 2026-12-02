/*
	Back2Uo v2.1 - Back2Uo extra module wrappers, plain zk_libcod version
	(z_svr_back2uo_2.1_libcod.iwd).

	Called only by back2uo\_back2uo_libcod.gsc, and only while zk_libcod is active. This version
	is for a server without the Back2Uo extra modules (server/extra/back2uo_*.cpp), for example
	bgauduch/cod2server:*-ibuddieat or the plain ghcr.io/rutkowski-tomasz/cod2-server-1.3
	image: nothing happens. On the server/Dockerfile build, z_svr_back2uo_2.1_libcod_ext_b2u.iwd
	replaces this file with the version that calls the extra functions (CoD2 searches .iwd files
	in reverse order of their upper-cased names, so that .iwd comes first).
*/

back2uo_libcod_b2u_setbinocularsblocked(on)
{
}

back2uo_libcod_b2u_setturretfireblocked(on)
{
}
