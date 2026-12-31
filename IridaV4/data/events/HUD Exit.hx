import flixel.util.FlxTimer;

function onEvent(event:EventGameEvent):Void {
	if (event == null || event.event == null || event.event.name != "HUD Exit") return;

	var params = event.event.params;
	if (params == null || params.length == 0) return;

	var lane = Std.parseInt(Std.string(params[0]));
	var durationSteps = params.length > 1 ? Std.parseFloat(Std.string(params[1])) : 8.0;
	var includeHealthBar = params.length > 2 ? params[2] != false : true;
	var style = params.length > 3 ? Std.string(params[3]) : "Animated";
	if (lane == null) lane = -1;
	if (Math.isNaN(durationSteps)) durationSteps = 8.0;
	if (Conductor.curStep <= 0)
		new FlxTimer().start(0.05, function(_):Void tweenHud(lane, false, durationSteps, includeHealthBar, style));
	else
		tweenHud(lane, false, durationSteps, includeHealthBar, style);
}