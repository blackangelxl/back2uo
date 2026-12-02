/*
	Back2Uo v2.1 - zk_libcod extra module wrappers, plain zk_libcod version
	(z_svr_back2uo_2.1_libcod.iwd).

	Called only by back2uo\_back2uo_libcod.gsc, and only while zk_libcod is active. This version
	is for a server without the cod2-server extra module (for example
	bgauduch/cod2server:*-ibuddieat): it runs the fallbacks of
	back2uo\_back2uo_libcod_fallback.gsc. On the cod2-server image or the server/Dockerfile
	build, z_svr_back2uo_2.1_libcod_ext.iwd replaces this file with the version that calls the
	graph* functions and getPlayersByViewOriginInRange (CoD2 searches .iwd files in reverse
	order of their upper-cased names, so z_svr_back2uo_2.1_libcod_ext.iwd comes first).
*/

// --- Players in range (cod2-server extra module) ---

back2uo_libcod_ext_getplayersbyvieworigininrange(origin, maxdistsq, team)
{
	return back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_getplayersbyvieworigininrange(origin, maxdistsq, team);
}

// --- Path finding graph (cod2-server extra module) ---

back2uo_libcod_ext_graphcreate(nodecount)
{
	return back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_graphcreate();
}

back2uo_libcod_ext_graphaddnode(graph, id, origin, type)
{
	return back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_graph();
}

back2uo_libcod_ext_graphaddedge(graph, from, to, type)
{
	return back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_graph();
}

back2uo_libcod_ext_graphfindpath(graph, start, goal)
{
	return back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_graph();
}

back2uo_libcod_ext_graphclosestnode(graph, origin)
{
	return back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_graph();
}

back2uo_libcod_ext_graphnodesinrange(graph, origin, maxdistsq)
{
	return back2uo\_back2uo_libcod_fallback::back2uo_libcod_fallback_graph();
}
