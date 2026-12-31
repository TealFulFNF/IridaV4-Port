import flixel.util.FlxTimer;

var phaseActive:Bool = true;
var playerCharacter:Character = null;

function postCreate():Void {
	new FlxTimer().start(0, function(_):Void initialize());
}

function initialize():Void {
	phaseActive = true;
	stage.stageScript.call("setPhase", [""]);
	applyStyle("P0");

	if (strumLines == null) return;
	playerCharacter = getCharacter(1, "Marvin_Puppet.Void");
	for (strumLine in strumLines.members) {
		if (strumLine == null) continue;
		for (character in strumLine.characters) {
			if (character == null || !character.exists) continue;
			character.visible = false;
			character.active = false;
			character.alpha = 1.0;
		}
	}
	if (Conductor.curStepFloat >= 176 && Conductor.curStepFloat < 496 && playerCharacter != null) {
		playerCharacter.visible = true;
		playerCharacter.active = true;
	}
}

function update(elapsed:Float):Void {
	if (!phaseActive && Conductor.curStepFloat < 496) initialize();
	else if (phaseActive && Conductor.curStepFloat >= 496) cleanup();
}

function stepHit(curStep:Int):Void {
	if (!phaseActive) return;
	switch (curStep) {
		case 174: stopCutscene();
		case 176:
			if (playerCharacter != null) {
				playerCharacter.visible = true;
				playerCharacter.active = true;
			}
			hideCutscene(8);
		case 496: cleanup();
	}
}

function onNoteCreation(event):Void {
	if (event == null || event.note == null) return;
	if (Conductor.getStepForTime(event.note.strumTime) >= 496) return;

	event.noteSprite = "game/notes/NOTE_assetsIRIDAPUPPETSTART";
	event.note.splash = "NOTE_splashesIRIDAPUPPETSTART";
}

function cleanup():Void {
	phaseActive = false;
	if (playerCharacter == null || !playerCharacter.exists) return;
	playerCharacter.visible = false;
	playerCharacter.active = false;
	playerCharacter.alpha = 1.0;
}
