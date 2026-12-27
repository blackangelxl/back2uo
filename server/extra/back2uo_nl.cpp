/*
	Back2Uo - helpers for nl_level.cpp of cod2-server (rutkowski-tomasz, MIT license)

	server/Dockerfile takes nl_level.cpp (getPlayersByViewOriginInRange & co.) from cod2-server,
	but not nl_utils.cpp: its sha256, collapseColors and stripColors are in zk_libcod v16 as
	well and would clash at link time. nl_level.cpp only needs Get3DDistanceSquared from it,
	copied here unchanged.
*/

#include "nl.hpp"

float Get3DDistanceSquared(float *a, float *b)
{
	float dx = b[0] - a[0];
	float dy = b[1] - a[1];
	float dz = b[2] - a[2];
	return dx * dx + dy * dy + dz * dz;
}
