import funkin.game.PlayState;
import funkin.backend.system.Main;
import funkin.editors.charter.Charter;
import flixel.text.FlxTextBorderStyle;

static var curBotplay:Bool = false;
public var botplayTxt:FlxText;
public var botplaySine:Float = 0;
var lastCpuState:Bool = false;

function postCreate():Void {
	if (!Options.devMode) { disableScript(); return; }
	if (Main.botplayMode) curBotplay = true;
	botplayTxt = new FlxText(400, strumLines.members[0].members[0].y + 35, FlxG.width - 800, "BOTPLAY", 32);
	botplayTxt.setFormat(scoreTxt.font, 38, FlxColor.WHITE, "center", FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
	botplayTxt.visible = curBotplay && !Main.botplayMode;
	botplayTxt.borderSize = 1.5;
	botplayTxt.camera = camHUD;
	add(botplayTxt);
	applyBotplay(curBotplay);
}

function applyBotplay(on:Bool):Void {
	lastCpuState = on;
	for (strumLine in strumLines)
		if (!strumLine.opponentSide) strumLine.cpu = on;
}

function update(elapsed:Float):Void {
	if (FlxG.keys.justPressed.FOUR || FlxG.keys.justPressed.F9) curBotplay = !curBotplay;
	var fast = FlxG.keys.pressed.TWO;
	var wantCpu = fast || curBotplay;
	if (wantCpu != lastCpuState) applyBotplay(wantCpu);

	botplayTxt.visible = curBotplay && !Main.botplayMode;
	if (curBotplay && !Main.botplayMode) {
		botplaySine += 180 * elapsed;
		botplayTxt.alpha = 1 - Math.sin((Math.PI * botplaySine) / 180);
	}

	if (startingSong || !canPause || paused || health <= 0) return;

	if (generatedMusic && FlxG.keys.justPressed.ONE) {
		FlxG.timeScale = Conductor.pitch = 1.0;
		endSong();
	}
	if (fast) FlxG.timeScale = Conductor.pitch = 10.0;
	if (FlxG.keys.justReleased.TWO) FlxG.timeScale = Conductor.pitch = 1.0;

	if (FlxG.keys.justPressed.THREE)
		FlxG.timeScale = Conductor.pitch = (FlxG.timeScale != 0.4 ? 0.4 : 1.0);

	if (FlxG.keys.justPressed.SEVEN) {
		FlxG.timeScale = Conductor.pitch = 1.0;
		FlxG.switchState(new Charter(PlayState.SONG.meta.name, PlayState.difficulty, PlayState.variation, true));
	}
}

function onGamePause(e):Void { FlxG.timeScale = Conductor.pitch = 1.0; }
function onSongEnd():Void { FlxG.timeScale = Conductor.pitch = 1.0; }
function destroy():Void { FlxG.timeScale = Conductor.pitch = 1.0; }
