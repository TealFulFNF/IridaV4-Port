import funkin.backend.utils.MemoryUtil;

var allChartEvents:Array<Dynamic> = null;
var pendingJumpGC:Int = 0;

function postCreate():Void {
	if (!Options.devMode) return;
	allChartEvents = events != null ? events.copy() : [];
}

function update(elapsed:Float):Void {
	if (pendingJumpGC > 0 && --pendingJumpGC == 0) MemoryUtil.clearMajor();
	if (!Options.devMode || SONG.bookmarks == null) return;

	if (FlxG.keys.justPressed.F8) {
		var nextStep:Null<Float> = null;
		for (bookmark in SONG.bookmarks) {
			if (bookmark == null || bookmark.time <= Conductor.curStepFloat) continue;
			if (nextStep == null || bookmark.time < nextStep) nextStep = bookmark.time;
		}
		if (nextStep != null) jumpToStep(nextStep);
	} else if (FlxG.keys.justPressed.F7) {
		var prevStep:Null<Float> = null;
		for (bookmark in SONG.bookmarks) {
			if (bookmark == null || bookmark.time >= Conductor.curStepFloat - 4) continue;
			if (prevStep == null || bookmark.time > prevStep) prevStep = bookmark.time;
		}
		if (prevStep != null) jumpToStep(prevStep);
	}
}

public function jumpToStep(targetStep:Float):Void {
	var targetTime = Conductor.getTimeForStep(targetStep);
	var backward = targetTime < Conductor.songPosition;

	for (strumLine in strumLines.members) {
		if (strumLine == null || strumLine.notes == null) continue;
		if (!backward) {
			var skipped:Array<Dynamic> = [];
			for (note in strumLine.notes.members)
				if (note != null && note.strumTime < targetTime) skipped.push(note);
			for (note in skipped) strumLine.deleteNote(note);
		}
		if (strumLine.vocals != null) strumLine.vocals.time = targetTime;
	}

	if (backward && allChartEvents != null) {
		events.resize(0);
		for (ev in allChartEvents) if (ev != null && ev.time >= targetTime) events.push(ev);
	} else {
		while (events.length > 0 && events[events.length - 1].time < targetTime) events.pop();
	}

	cleanupPresentation(true);
	Conductor.songPosition = targetTime;
	Conductor.curStepFloat = targetStep;
	Conductor.curStep = Std.int(Math.floor(targetStep));
	Conductor.curBeatFloat = targetStep / Conductor.stepsPerBeat;
	Conductor.curBeat = Std.int(Math.floor(Conductor.curBeatFloat));
	Conductor.curMeasureFloat = Conductor.curBeatFloat / Conductor.beatsPerMeasure;
	Conductor.curMeasure = Std.int(Math.floor(Conductor.curMeasureFloat));
	if (inst != null) inst.time = targetTime;
	if (vocals != null) vocals.time = targetTime;
	if (FlxG.sound.music != null) FlxG.sound.music.time = targetTime;
	pendingJumpGC = 2;
}
