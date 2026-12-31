import flixel.tweens.FlxTween;

function onEvent(event:EventGameEvent):Void {
	if (event == null || event.event == null || event.event.name != "Center Camera") return;

	var params = event.event.params;
	if (params == null || params.length < 2 || strumLines == null) return;

	var firstId = Std.string(params[0]);
	var secondId = Std.string(params[1]);
	var first:Character = null;
	var second:Character = null;
	for (strumLine in strumLines.members) {
		if (strumLine == null || strumLine.characters == null) continue;

		for (character in strumLine.characters) {
			if (character == null) continue;
			if (character.curCharacter == firstId) first = character;
			if (character.curCharacter == secondId) second = character;
		}
	}

	if (first == null || second == null) {
		// trace('[Center Camera] Cannot frame "' + firstId + '" and "' + secondId + '".');
		return;
	}

	var firstPosition = first.getCameraPosition();
	var secondPosition = second.getCameraPosition();
	var offsetX = params.length > 6 ? Std.parseFloat(Std.string(params[6])) : 0;
	var offsetY = params.length > 7 ? Std.parseFloat(Std.string(params[7])) : 0;
	if (Math.isNaN(offsetX)) offsetX = 0;
	if (Math.isNaN(offsetY)) offsetY = 0;

	var targetX = (firstPosition.x + secondPosition.x) * 0.5 + offsetX;
	var targetY = (firstPosition.y + secondPosition.y) * 0.5 + offsetY;
	firstPosition.put();
	secondPosition.put();

	var activeTween = eventsTween.get("cameraMovement");
	if (activeTween != null) {
		if (activeTween.onComplete != null) activeTween.onComplete(activeTween);
		activeTween.cancel();
		eventsTween.remove("cameraMovement");
	}

	curCameraTarget = -1;
	FlxTween.cancelTweensOf(camGame.scroll);
	camFollow.setPosition(targetX, targetY);
	var tweenMovement = params.length > 2 ? params[2] != false : true;
	var tweenSteps = params.length > 3 ? Std.parseFloat(Std.string(params[3])) : 4;
	var easeName = params.length > 4 ? Std.string(params[4]) : "CLASSIC";
	var easeType = params.length > 5 ? Std.string(params[5]) : "InOut";
	if (Math.isNaN(tweenSteps)) tweenSteps = 4;

	if (!tweenMovement) {
		camGame.followEnabled = true;
		camGame.snapToTarget();
		return;
	}

	if (easeName == "CLASSIC") {
		camGame.followEnabled = true;
		return;
	}

	camGame.followEnabled = false;
	eventsTween.set("cameraMovement", FlxTween.tween(camGame.scroll, {
		x: targetX - camGame.width * 0.5,
		y: targetY - camGame.height * 0.5
	}, getStepSeconds(tweenSteps), {
		ease: CoolUtil.flxeaseFromString(easeName, easeType),
		onComplete: function(_):Void camGame.followEnabled = true
	}));
}