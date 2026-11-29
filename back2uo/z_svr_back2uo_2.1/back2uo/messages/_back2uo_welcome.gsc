/*
	Back2Uo v2.1 - Messages: Welcome messages on spawn.

	back2uo_wellc_messages_draw() is threaded from _back2uo_player.gsc on spawn.
	Uses game["back2uo_welmsg"].
	Split from the former _back2uo_messages.gsc.
*/

/*
=============
back2uo_wellc_messages_draw

Shows the configured welcome messages (game["back2uo_welmsg"]) to the player
as bold center-screen text, 3 seconds apart. Only runs once per player per map.
Called on: self = player
=============
*/
back2uo_wellc_messages_draw()
{
	if(!game["back2uo_welm_enable"]) return;

	back2uo\_back2uo_cvars::back2uo_logprint("Welcome Msg", "Run");

	level endon("back2uo_killthreads");
	self endon("back2uo_killplayerthreads");
	self endon("disconnect");

	if(isdefined(self.pers["welcome_msg"]))
	{
		back2uo\_back2uo_cvars::back2uo_logevent("msg_welcome", "skip", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " reason=already_shown");
		return;
	}
	self.pers["welcome_msg"] = true;

	msg_count_welc = 0;

	while(isdefined(game["back2uo_welmsg"]) && msg_count_welc < game["back2uo_welmsg"].size)
	{
		welmsg = game["back2uo_welmsg"][msg_count_welc];

		if(isdefined(welmsg))
		{
			// Index only: the message text may contain ";"
			back2uo\_back2uo_cvars::back2uo_logevent("msg_welcome", "show", back2uo\_back2uo_cvars::back2uo_logplayer(self) + " index=" + msg_count_welc + " count=" + game["back2uo_welmsg"].size);

			self iprintlnbold(welmsg);

			wait 3;
		}

		msg_count_welc++;

		if(msg_count_welc == game["back2uo_welmsg"].size) break;

		wait 0.05;
	}
}
