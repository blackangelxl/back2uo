/*
	Back2Uo v2.1 - tests for the helmet save in back2uo\objects\_back2uo_helmpopping.gsc (test build only)
*/

/*
=============
run

Runs all helmet tests. A struct stands in for the hit player.
=============
*/
run()
{
	back2uo\test\_assert::suite("helmet");

	chance = level.back2uo_helmpopping_chance;
	level.back2uo_helmpopping_chance = 100;

	victim = spawnstruct();
	victim.pers = [];
	victim.hatModel = "helmet";
	victim.health = 100;

	back2uo\test\_assert::assert_eq("melee is not softened", victim back2uo\objects\_back2uo_helmpopping::back2uo_helmpopping_save(150, "head", "MOD_MELEE"), 150);
	back2uo\test\_assert::assert_eq("melee keeps the helmet", isdefined(victim.pers["back2uo_helmsave"]), false);
	back2uo\test\_assert::assert_eq("bullet is softened", victim back2uo\objects\_back2uo_helmpopping::back2uo_helmpopping_save(150, "head", "MOD_RIFLE_BULLET"), 99);

	level.back2uo_helmpopping_chance = chance;
}
