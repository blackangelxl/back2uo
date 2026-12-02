/*
	Back2Uo v2.1 - cod2-server extra module wrappers, cod2-server version
	(z_svr_back2uo_2.1_libcod_ext.iwd).

	Called only by back2uo\_back2uo_libcod.gsc, and only while zk_libcod is active. Replaces the
	plain zk_libcod version of this file in z_svr_back2uo_2.1_libcod.iwd (CoD2 searches .iwd
	files in reverse order of their upper-cased names, so this .iwd comes first).

	CoD2 resolves builtin functions when the script is compiled, so this file only loads on a
	server whose zk_libcod has the extra module of github.com/rutkowski-tomasz/cod2-server
	(server/extra: graph*, getPlayersByViewOriginInRange): the ghcr.io/rutkowski-tomasz/
	cod2-server-1.3 image or the server/Dockerfile build. Without it (for example
	bgauduch/cod2server:*-ibuddieat), leave this .iwd out. The Back2Uo extra modules are in
	z_svr_back2uo_2.1_libcod_ext_b2u.iwd.
*/

// --- Players in range ---

/*
=============
back2uo_libcod_ext_getplayersbyvieworigininrange

Living players in play whose view origin is within sqrt(maxdistsq) of origin (filters in C++).
=============
*/
back2uo_libcod_ext_getplayersbyvieworigininrange(origin, maxdistsq, team)
{
	return getPlayersByViewOriginInRange(origin, maxdistsq, team);
}

// --- Path finding graph ---
//
// graphCreate(false, ...) graphs are deleted on the next map load, but survive a round restart
// (map_restart), so graphcreate removes all graphs first. Back2Uo is the only user of the graph
// functions. On bad arguments zk_libcod raises a script error.

/*
=============
back2uo_libcod_ext_graphcreate

Removes all graphs of the server and creates an empty one; returns its id.
=============
*/
back2uo_libcod_ext_graphcreate(nodecount)
{
	graphRemoveAll();

	return graphCreate(false, nodecount);
}

back2uo_libcod_ext_graphaddnode(graph, id, origin, type)
{
	return graphAddNode(graph, origin, type, id);
}

back2uo_libcod_ext_graphaddedge(graph, from, to, type)
{
	return graphAddEdge(graph, from, to, type);
}

back2uo_libcod_ext_graphfindpath(graph, start, goal)
{
	return graphFindPath(graph, start, goal);
}

back2uo_libcod_ext_graphclosestnode(graph, origin)
{
	return graphFindClosestNode(graph, origin);
}

back2uo_libcod_ext_graphnodesinrange(graph, origin, maxdistsq)
{
	return graphGetAllNodes(graph, origin, maxdistsq);
}
