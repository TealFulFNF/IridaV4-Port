import flixel.util.FlxTimer;

function onEvent(event:EventGameEvent):Void {
	if (event == null || event.event == null || event.event.name != "Play Cutscene")
		return;
	if (event.event.params == null || event.event.params.length == 0)
		return;

	var cutsceneId = Std.string(event.event.params[0]);
	new FlxTimer().start(0.05, function(_):Void playCutscene(cutsceneId));
}