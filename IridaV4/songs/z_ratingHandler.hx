if (FlxG.save.data.iridaCombos == false) disableScript();

import flixel.util.FlxSort;

var isIrida:Bool = false;
var lastLyricsActive:Bool = false;

function postCreate():Void {
	isIrida = PlayState.SONG.meta.displayName == "Irida";
	comboGroup.y -= 190;
	comboGroup.x = FlxG.width * 0.5;
	comboGroup.camera = camHUD;
}

function postUpdate():Void {
	var inLyrics = isIrida && lyricsActive;
	if (inLyrics != lastLyricsActive) {
		lastLyricsActive = inLyrics;
		comboGroup.x = FlxG.width * (inLyrics ? 0.25 : 0.5);
	}
}

function onNoteHit(event):Void {
	event.ratingScale *= 0.5;
	event.numScale *= 0.4;
}

function onPostNoteHit(event):Void {
	if (event.cancelled || event.note.isSustainNote
		|| !(event.showRating == true || (event.showRating == null && event.player))) return;

	var cursor = comboGroup.members.length;
	var start = cursor;
	if (event.displayRating && cursor > 0) {
		var rating = comboGroup.members[--cursor];
		rating.x = comboGroup.x - rating.width * 0.5;
		rating.camera = camHUD;
	}

	if (minDigitDisplay >= 0 && (combo == 0 || combo >= minDigitDisplay)) {
		var digitCount = Std.int(Math.max(3, Std.string(combo).length));
		var firstDigit = Std.int(Math.max(0, cursor - digitCount));
		for (index in firstDigit...cursor) {
			var digit = comboGroup.members[index];
			digit.x = (index - firstDigit) * 25.8;
			digit.camera = camHUD;
		}
		if (firstDigit < cursor) {
			var lastDigit = comboGroup.members[cursor - 1];
			var shiftX = comboGroup.x - (lastDigit.x + lastDigit.width) * 0.5;
			for (index in firstDigit...cursor) comboGroup.members[index].x += shiftX;
		}
		if (event.displayCombo && firstDigit > 0) {
			var label = comboGroup.members[firstDigit - 1];
			label.x = comboGroup.x - label.width * 0.5;
			label.camera = camHUD;
		}
	}

	if (start > 0) comboGroup.sort(FlxSort.byY, FlxSort.DESCENDING);
}
