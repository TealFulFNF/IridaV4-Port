import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import funkin.backend.FunkinSprite;
import funkin.backend.assets.AsyncImageCache;
import openfl.display.BlendMode;
import hxvlc.flixel.FlxVideoSprite;

var phaseActive:Bool = false;
var sceneVisible:Bool = false;
var kickPlayed:Bool = false;
var introPlayed:Bool = false;
var motionTime:Float = 0;
var strumImpact:Float = 0;
var jeffyBaseX:Float = 0;

var centerCamera = {x: 0.0, y: 0.0};
var currentCameraMode:Int = -1;
var blastBlur = {mix: 0.0};

var shader_BokehBlur:CustomShader;
var shader_LinearBlur:CustomShader;
var shader_P5NoteGlitch:CustomShader;
var shader_Cathode:CustomShader;
var shader_LyricsNotes:CustomShader;
var lyricsHueTween:FlxTween;

var p5_CandleVideo:FlxVideoSprite = null;
var p5_Jeffy:Character;
var p5_Marvin:Character;
var p5_JeffyKick:Character;
var p5_MarvinKicked:Character;
var reactiveStrums:Array<Dynamic> = [];
var p5_Bunny:FunkinSprite = null;
var orangeOverlay:FunkinSprite = null;

function ensureCandleVideo(piano:FlxSprite):Void {
	if (p5_CandleVideo != null || piano == null) return;
	p5_CandleVideo = new FlxVideoSprite(-160, -220);
	p5_CandleVideo.camera = camGame; p5_CandleVideo.antialiasing = true; p5_CandleVideo.scrollFactor.set(0.82, 0.82); p5_CandleVideo.blend = BlendMode.ADD; p5_CandleVideo.visible = false;
	if (p5_CandleVideo.bitmap != null) {
		p5_CandleVideo.bitmap.onFormatSetup.add(function() {
			if (p5_CandleVideo == null) return;
			p5_CandleVideo.setGraphicSize(5000); p5_CandleVideo.updateHitbox();
			var fullH = p5_CandleVideo.height;
			p5_CandleVideo.setGraphicSize(4900); p5_CandleVideo.updateHitbox();
			p5_CandleVideo.setPosition(-110, -220 + (fullH - p5_CandleVideo.height) * 0.5);
			p5_CandleVideo.bitmap.volume = 0;
		});
	}
	p5_CandleVideo.load(Assets.getPath(Paths.video("irida/p5-candles")), [":no-audio", ":input-repeat=65535"]);
	insert(members.indexOf(piano), p5_CandleVideo);
}

function ensureOrangeOverlay(piano:FlxSprite):Void {
	if (orangeOverlay != null || piano == null) return;
	orangeOverlay = new FunkinSprite(0, 0, Paths.image("stages/OrangeOverlay2"));
	orangeOverlay.setGraphicSize(FlxG.width + 160, FlxG.height + 160); orangeOverlay.updateHitbox(); orangeOverlay.screenCenter();
	orangeOverlay.scrollFactor.set(0, 0); orangeOverlay.zoomFactor = 0; orangeOverlay.camera = camGame; orangeOverlay.blend = BlendMode.ADD; orangeOverlay.alpha = 0.25; orangeOverlay.visible = false;
	add(orangeOverlay);
	warmSprite(orangeOverlay, camGame);
}

function ensureP5Bunny(piano:FlxSprite):Void {
	if (p5_Bunny != null || piano == null) return;
	p5_Bunny = new FunkinSprite();
	p5_Bunny.frames = Paths.getSparrowAtlas("stages/p5/P5_Bunny");
	p5_Bunny.animation.addByPrefix("idle", "Symbol 1", 24, false);
	p5_Bunny.scrollFactor.set(1.15, 1.05); p5_Bunny.scale.set(2.25, 2.25); p5_Bunny.updateHitbox();
	p5_Bunny.setPosition(piano.x + (piano.width - p5_Bunny.width) * 0.5 + 500, -10);
	p5_Bunny.antialiasing = Options.antialiasing; p5_Bunny.camera = camGame; p5_Bunny.playAnim("idle", true); p5_Bunny.visible = false;
	add(p5_Bunny);
	warmSprite(p5_Bunny, camGame);
}

function ensureNoteShaders():Void {
	if (shader_LyricsNotes == null)
		shader_LyricsNotes = makeShader("ZGE_Youlean Color Correction", {brightness: 0.0, contrast: 0.0, gamma: 1.0, hue: 148.0, saturation: 1.0, colorValue: 1.0, effectMix: 1.0});
	if (shader_P5NoteGlitch == null)
		shader_P5NoteGlitch = makeShader("#NoteGlitch", {time: 0.0, amount: 0.008});
}

function postCreate():Void {
	ensureNoteShaders();
	shader_LinearBlur = makeShader("ZGE_Dubswitcher Linear Blur", {effectMix: 0.80, additive: 1.0, bias: 0.50, blurScale: 0.18, blurAngle: 0.68, refraction: 0.60, sampleCount: 20.0});
	shader_BokehBlur = makeShader("ZGE_Bokeh Blur", {effectMix: 0.0, factorControl: 0.06, radiusControl: 0.08});
	shader_Cathode = makeShader("cathode8", {distortion: 0.0});
	if (Conductor.curBeatFloat >= 1206 && Conductor.curBeatFloat < 2069) initialize();
}

function update(elapsed:Float):Void {
	if (!phaseActive && Conductor.curBeatFloat >= 1206 && Conductor.curBeatFloat < 2069) initialize();
	if (!phaseActive) return;
	if (Conductor.curBeatFloat < 1206 || Conductor.curBeatFloat >= 2069) { cleanup(); return; }

	var energy = Conductor.curBeatFloat >= 1300 ? 1.0 : 0.45;
	motionTime += elapsed * energy;
	strumImpact = Math.max(0, strumImpact - elapsed * 3.0);
	if (sceneVisible) {
		shader_P5NoteGlitch.time = motionTime;
		shader_P5NoteGlitch.amount = 0.008 + strumImpact * 0.016;
		var mp = motionTime * (1.4 + strumImpact * 0.8);
		for (i in 0...reactiveStrums.length) {
			var e = reactiveStrums[i];
			e.impact = Math.max(0, e.impact - elapsed * 3.4);
			var p = mp + i * 1.37;
			var imp = strumImpact + e.impact;
			e.sprite.setPosition(
				e.x + Math.sin(p * 0.74) * 2.0 + Math.sin(p * 2.3) * imp * 2.2,
				e.y + Math.sin(p) * 3.0 + Math.cos(p * 2.65) * imp * 3.8
			);
			e.sprite.angle = e.angle + Math.sin(p * 0.82 + 0.6) * 0.8 + Math.sin(p * 3.1) * imp * 1.8;
		}
		camGame.angle = (Math.sin(motionTime * 0.58) * 0.38 + Math.sin(motionTime * 7.5) * strumImpact * 0.72) * energy;
	} else camGame.angle = 0;
}

function beatHit(curBeat:Int):Void {
	switch (curBeat) {
		case 1196:
			AsyncImageCache.preloadImage("stages/OrangeOverlay2");
			AsyncImageCache.preloadImage("stages/p5/P5_Bunny");
			AsyncImageCache.preloadImage("stages/p5/P5_PianoMask");
		case 1199: ensureCandleVideo(stage.getSprite("p5_Piano"));
		case 1201: ensureOrangeOverlay(stage.getSprite("p5_Piano"));
		case 1203: ensureP5Bunny(stage.getSprite("p5_Piano"));
		case 1204: warmStyleAssets("BAR_assetsPiano" + (Options.downscroll ? "-downscroll" : ""), "NOTE_assetsPiano", "NOTE_splashesPiano");
		case 1205: warmShaders([shader_LinearBlur, shader_BokehBlur, shader_Cathode, shader_P5NoteGlitch, shader_LyricsNotes], camGame);
		case 1726:
			retireSprites([p5_CandleVideo, p5_Bunny, orangeOverlay]);
			p5_CandleVideo = null; p5_Bunny = orangeOverlay = null;
			stage.stageScript.call("retirePhaseId", ["P5"]);
	}
	if (curBeat == 1202 && !introPlayed) { cleanupPresentation(false, true); introPlayed = true; playCutscene("P5 Intro"); }
	if (!phaseActive) return;

	if (sceneVisible && p5_Bunny != null && p5_Bunny.visible && curBeat % 2 == 0) {
		var anim = p5_Bunny.animation.getByName("idle");
		anim.frameRate = anim.numFrames / getBeatSeconds(2);
		p5_Bunny.playAnim("idle", true);
	}

	switch (curBeat) {
		case 1226:
			if (p5_CandleVideo != null && sceneVisible) {
				p5_CandleVideo.visible = true;
				p5_CandleVideo.play();
			}
		case 1228:
			setCameraMode(1, 0); camGame.zoom = defaultCamZoom = 0.76;
			FlxTween.tween(camGame, {zoom: 0.51}, getBeatSeconds(30), {ease: FlxEase.sineOut, onUpdate: function(_) defaultCamZoom = camGame.zoom});
		case 1236, 1428, 1524: setCameraMode(1, 16);
		case 1268: setCameraMode(0, 16);
		case 1272:
			FlxTween.cancelTweensOf(camGame, ["zoom"]);
			FlxTween.tween(camGame, {zoom: 0.76}, getBeatSeconds(26), {ease: FlxEase.sineIn, onUpdate: function(_) defaultCamZoom = camGame.zoom});
		case 1298: FlxTween.cancelTweensOf(camGame, ["zoom"]); camGame.zoom = defaultCamZoom = 0.51;
		case 1299: setCameraMode(2, 0); if (p5_Bunny != null) { p5_Bunny.visible = true; p5_Bunny.playAnim("idle", true); }
		case 1300, 1556:
			stage.stageScript.call("setPianoEnergy", [1]);
			if (orangeOverlay != null) orangeOverlay.alpha = 0.25;
			strumImpact = 1; camGame.zoom += 0.035;
			setOverlay(1, 0.5, false); tweenOverlay(1, 0, 32, false, FlxEase.sineIn);
			FlxTween.cancelTweensOf(blastBlur);
			blastBlur.mix = 0.35;
			shader_BokehBlur.effectMix = 0.35; shader_BokehBlur.factorControl = 0.13; shader_BokehBlur.radiusControl = 0.18;
			addCamShader(camGame, shader_BokehBlur);
			FlxTween.tween(blastBlur, {mix: 0}, getBeatSeconds(8), {
				ease: FlxEase.quadOut,
				onUpdate: function(_) {
					shader_BokehBlur.effectMix = blastBlur.mix;
					shader_BokehBlur.factorControl = 0.06 + blastBlur.mix * 0.20;
					shader_BokehBlur.radiusControl = 0.08 + blastBlur.mix * 0.28;
				},
				onComplete: function(_) camGame.removeShader(shader_BokehBlur)
			});
		case 1492: p5_Jeffy.x = jeffyBaseX + 425; setCameraMode(0, 16);
		case 1552: p5_Jeffy.x = jeffyBaseX + 640; setCameraMode(2, 16);
		case 1684, 1700: setCameraMode(1, 0);
		case 1692: p5_Jeffy.x = jeffyBaseX + 1475; setCameraMode(0, 0);
		case 1708: p5_Jeffy.x = jeffyBaseX + 1700; setCameraMode(0, 0);
		case 1711:
			tweenHud(-1, false, 8, true, "Fade");
			if (!kickPlayed) {
				kickPlayed = true; strumImpact = 1;
				for (e in reactiveStrums) e.impact = 1.35;
				var jx = p5_Jeffy.x; var jy = p5_Jeffy.y; var jcx = p5_Jeffy.cameraOffset.x; var jcy = p5_Jeffy.cameraOffset.y;
				var mx = p5_Marvin.x; var my = p5_Marvin.y; var mcx = p5_Marvin.cameraOffset.x; var mcy = p5_Marvin.cameraOffset.y;
				p5_JeffyKick = getCharacter(0, "Jeffy_Piano.Kick");
				p5_MarvinKicked = getCharacter(1, "Marvin_Piano.Kicked");
				p5_JeffyKick.scale.copyFrom(p5_Jeffy.scale); p5_JeffyKick.updateHitbox();
				p5_MarvinKicked.scale.copyFrom(p5_Marvin.scale); p5_MarvinKicked.updateHitbox();
				p5_JeffyKick.setPosition(jx + 170, jy); p5_JeffyKick.cameraOffset.set(jcx, jcy); p5_JeffyKick.danceOnBeat = false; p5_JeffyKick.playAnim("Kick", true);
				p5_MarvinKicked.setPosition(mx + 35, my - 215); p5_MarvinKicked.cameraOffset.set(mcx, mcy); p5_MarvinKicked.danceOnBeat = false; p5_MarvinKicked.playAnim("Kicked", true);
				remove(p5_JeffyKick, true); insert(members.indexOf(p5_MarvinKicked) + 1, p5_JeffyKick);
				FlxTween.cancelTweensOf(camGame.scroll);
				camFollow.x += 180;
				FlxTween.tween(camGame.scroll, {x: camFollow.x - camGame.width * 0.5}, getBeatSeconds(0.5), {ease: FlxEase.sineOut});
				iconP2.setIcon(p5_JeffyKick.getIcon()); iconP1.setIcon(p5_MarvinKicked.getIcon());
				setCharacterShadows(p5_JeffyKick, p5_MarvinKicked, stage.getSprite("p5_Piano"));
			}
		case 1717: tweenOverlay(0, 1, 20, true, FlxEase.sineInOut);
		case 1723:
			if (p5_CandleVideo != null) p5_CandleVideo.visible = false;
			camGame.removeShader(shader_LinearBlur); camGame.removeShader(shader_Cathode);
			sceneVisible = false; stage.stageScript.call("setPhase", ["", "P5"]);
			hideChars([p5_Jeffy, p5_Marvin, p5_JeffyKick, p5_MarvinKicked]);
			if (p5_Bunny != null) p5_Bunny.visible = false;
			if (orangeOverlay != null) orangeOverlay.visible = false;
			for (strum in strumLines.members[0].members) strum.shader = null;
			strumLines.members[0].notes.forEachAlive(function(n) if (n.shader == shader_P5NoteGlitch) n.shader = null);
			resetReactiveStrums();
		case 1748:
			ensureNoteShaders();
			playCutscene("Lyrics"); setStrumSkin("NOTE_assetsIRIDA", [1]);
			if (Options.gameplayShaders) {
				for (strum in strumLines.members[1].members) strum.shader = shader_LyricsNotes;
				strumLines.members[1].notes.forEachAlive(function(n) if (Conductor.getTimeInBeats(n.strumTime) >= 1748) n.shader = shader_LyricsNotes);
			}
		case 1772: tweenHud(1, true, 16, false, "Fade");
		case 1844:
			lyricsHueTween = FlxTween.num(0, 1, getBeatSeconds(4), {ease: FlxEase.sineInOut}, function(a):Void {
				shader_LyricsNotes.hue = 148.0 * (1 - a);
			});
		case 1886: tweenHud(1, false, (1892 - Conductor.curBeatFloat) * 4, false, "Fade");
		case 2069: cleanup();
	}
}

function onNoteHit(event):Void {
	if (!phaseActive || !sceneVisible || reactiveStrums.length == 0 || event == null || event.note == null || event.note.isSustainNote || event.player) return;
	strumImpact = Math.min(1, strumImpact + 0.18);
	var e = reactiveStrums[Std.int(event.note.noteData) % reactiveStrums.length];
	e.impact = Math.min(1.0, e.impact + 0.45);
}

function onNoteCreation(event):Void {
	if (event == null || event.note == null) return;
	var b = Conductor.getTimeInBeats(event.note.strumTime);
	if (b < 1206 || b >= 2069) return;
	ensureNoteShaders();
	var lyricsNote = b >= 1748 && event.strumLineID == 1;
	event.noteSprite = lyricsNote ? "game/notes/NOTE_assetsIRIDA" : "game/notes/NOTE_assetsPiano";
	event.note.splash = lyricsNote ? "NOTE_splashesIRIDA" : "NOTE_splashesPiano";
	if (Options.gameplayShaders) {
		if (lyricsNote) event.note.shader = shader_LyricsNotes;
		else if (event.strumLineID == 0) event.note.shader = shader_P5NoteGlitch;
	}
}

function initialize():Void {
	if (phaseActive) return;
	phaseActive = true;
	sceneVisible = Conductor.curBeatFloat < 1723;
	if (sceneVisible) stage.stageScript.call("ensurePhaseLoaded", ["P5"]);
	p5_Jeffy = getCharacter(0, "Jeffy_Piano");
	p5_Marvin = getCharacter(1, "Marvin_Piano");

	var piano = stage.getSprite("p5_Piano");
	if (sceneVisible && piano != null) {
		ensureCandleVideo(piano);
		ensureOrangeOverlay(piano);
		ensureP5Bunny(piano);
	}

	kickPlayed = false; motionTime = strumImpact = 0; jeffyBaseX = p5_Jeffy.x; currentCameraMode = -1;
	setCharacterShadows(p5_Jeffy, p5_Marvin, piano);
	var jp = p5_Jeffy.getCameraPosition(); var mp = p5_Marvin.getCameraPosition();
	centerCamera.x = (jp.x + mp.x) * 0.5; centerCamera.y = Math.min(jp.y, mp.y) + 385;
	jp.put(); mp.put();
	iconP2.setIcon(p5_Jeffy.getIcon()); iconP1.setIcon(p5_Marvin.getIcon());

	if (!introPlayed) cleanupPresentation(true);
	stage.stageScript.call("setPhase", [sceneVisible ? "P5" : ""]);
	var bg = stage.getSprite("p5_Background");
	if (bg != null) { bg.visible = bg.active = sceneVisible; bg.alpha = 1; bg.shader = null; }
	stage.stageScript.call("setPianoEnergy", [Conductor.curBeatFloat >= 1300 ? 1 : 0.45]);
	applyStyle("P5"); camGame.filters = [];
	if (p5_Bunny != null) p5_Bunny.visible = sceneVisible;
	if (p5_CandleVideo != null) {
		remove(p5_CandleVideo, true); insert(members.indexOf(piano), p5_CandleVideo);
		var playCandles = sceneVisible && Conductor.curBeatFloat >= 1226;
		p5_CandleVideo.visible = playCandles;
		if (playCandles) p5_CandleVideo.play();
	}
	if (orangeOverlay != null) { orangeOverlay.visible = sceneVisible; orangeOverlay.alpha = 0.25; }

	if (sceneVisible) {
		if (orangeOverlay != null) { remove(orangeOverlay, true); add(orangeOverlay); }
		if (p5_Bunny != null) { remove(p5_Bunny, true); add(p5_Bunny); }
		addCamShader(camGame, shader_Cathode); addCamShader(camGame, shader_LinearBlur);
		if (Options.gameplayShaders) for (strum in strumLines.members[0].members) strum.shader = shader_P5NoteGlitch;
		reactiveStrums = [];
		for (strum in strumLines.members[0].members) {
			strum.scrollSpeed = scrollSpeed * 1.18;
			reactiveStrums.push({sprite: strum, x: strum.x, y: strum.y, angle: strum.angle, impact: 0.0});
		}
		setCameraMode(1, 0); camGame.zoom = defaultCamZoom = 0.76;
	}
}

function onSubstateOpen(event):Void { if (paused && phaseActive && sceneVisible && p5_CandleVideo != null) p5_CandleVideo.pause(); }
function onSubstateClose(event):Void { if (phaseActive && sceneVisible && p5_CandleVideo != null) p5_CandleVideo.resume(); }
function destroy():Void { if (p5_CandleVideo != null && p5_CandleVideo.bitmap != null) { p5_CandleVideo.stop(); p5_CandleVideo.destroy(); p5_CandleVideo = null; } }

function cleanup():Void {
	if (!phaseActive) return;
	if (lyricsHueTween != null) { lyricsHueTween.cancel(); lyricsHueTween = null; }
	phaseActive = sceneVisible = false;
	if (p5_CandleVideo != null) { p5_CandleVideo.visible = false; p5_CandleVideo.pause(); }
	FlxTween.cancelTweensOf(blastBlur);
	for (sh in [shader_LinearBlur, shader_BokehBlur, shader_Cathode]) camGame.removeShader(sh);
	stage.stageScript.call("setPianoEnergy", [1]);
	camGame.angle = 0;
	if (p5_Bunny != null) p5_Bunny.visible = false;
	if (orangeOverlay != null) orangeOverlay.visible = false;
	for (strum in strumLines.members[0].members) strum.shader = null;
	for (strum in strumLines.members[1].members) strum.shader = null;
	strumLines.members[0].notes.forEachAlive(function(n) if (n.shader == shader_P5NoteGlitch) n.shader = null);
	strumLines.members[1].notes.forEachAlive(function(n) if (n.shader == shader_LyricsNotes) n.shader = null);
	resetReactiveStrums();
	if (p5_Jeffy != null && p5_Jeffy.exists) p5_Jeffy.x = jeffyBaseX;
	hideChars([p5_Jeffy, p5_Marvin, p5_JeffyKick, p5_MarvinKicked]);
	if (Conductor.curBeatFloat >= 1740) {
		retireSprites([p5_CandleVideo, p5_Bunny, orangeOverlay]);
		p5_CandleVideo = null; p5_Bunny = orangeOverlay = null;
		stage.stageScript.call("retirePhaseId", ["P5"]);
	}
	stage.stageScript.call("setPhase", ["", "P5"]);
}

function setCameraMode(mode:Int, durationSteps:Float):Void {
	if (currentCameraMode == mode && durationSteps > 0) return;
	currentCameraMode = mode;
	var tx:Float; var ty:Float; var tz:Float;
	if (mode == 2) { tx = centerCamera.x; ty = centerCamera.y; tz = 0.305; }
	else {
		var ch = mode == 0 ? p5_Jeffy : p5_Marvin;
		var pos = ch.getCameraPosition();
		tx = pos.x + (mode == 0 ? (p5_Jeffy.x - jeffyBaseX) * 0.28 : 0);
		ty = pos.y - 100; tz = 0.51;
		pos.put();
	}
	camGame.followEnabled = false; curCameraTarget = -1;
	camFollow.setPosition(tx, ty);
	cancelCamTweens();
	if (durationSteps <= 0) {
		camGame.scroll.set(tx - camGame.width * 0.5, ty - camGame.height * 0.5);
		camGame.zoom = defaultCamZoom = tz;
		return;
	}
	var dur = getStepSeconds(durationSteps);
	FlxTween.tween(camGame.scroll, {x: tx - camGame.width * 0.5, y: ty - camGame.height * 0.5}, dur, {ease: FlxEase.quartInOut});
	FlxTween.tween(camGame, {zoom: tz}, dur, {ease: FlxEase.quartInOut, onUpdate: function(_):Void defaultCamZoom = camGame.zoom});
}

function resetReactiveStrums():Void {
	for (e in reactiveStrums) { e.sprite.setPosition(e.x, e.y); e.sprite.angle = e.angle; e.sprite.scrollSpeed = null; }
	reactiveStrums = [];
}
