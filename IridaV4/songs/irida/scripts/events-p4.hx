import flixel.FlxSprite;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import hxvlc.flixel.FlxVideoSprite;
import funkin.backend.FunkinSprite;
import funkin.backend.assets.AsyncImageCache;

var phaseActive:Bool = false;
var offsetsApplied:Bool = false;
var p4P2Active:Bool = false;
var laughActive:Bool = false;
var openingActive:Bool = false;
var motionTime:Float = 0.0;
var chaseJeffyY:Float = 0;
var openingCamera = {x: 0.0, y: 0.0, zoom: 0.68};
var cloudAmount = {value: 1.5};

var shader_DreamClouds:CustomShader = null;
var p4_Jeffy:Character = null;
var p4_Marvin:Character = null;
var p4_Sky:FlxSprite = null;
var p4_Background:FlxSprite = null;
var p4_TV:FlxSprite = null;

var chaseVignette:FunkinSprite = null;
var p4_RunVideo:FlxVideoSprite = null;
var p4_RunPoster:FunkinSprite = null;
var runVideoPrimed:Bool = false;
var runVideoReady:Bool = false;
var p4_RunJeffy:FunkinSprite = null;
var p4_RunMarvin:FunkinSprite = null;

function ensureChaseVignette():Void {
	if (chaseVignette != null) return;
	chaseVignette = new FunkinSprite(0, 0, Paths.image("stages/p4/P4P2_Vignette"));
	chaseVignette.setGraphicSize(FlxG.width, FlxG.height); chaseVignette.updateHitbox(); chaseVignette.screenCenter();
	chaseVignette.scrollFactor.set(); chaseVignette.zoomFactor = 0; chaseVignette.camera = camPresentation;
	chaseVignette.alpha = 0; chaseVignette.visible = false;
	add(chaseVignette);
	warmSprite(chaseVignette, camPresentation);
}

function ensureRunVideo():Void {
	if (p4_RunVideo != null) return;
	p4_RunVideo = new FlxVideoSprite();
	p4_RunVideo.antialiasing = Options.antialiasing; p4_RunVideo.camera = camGame; p4_RunVideo.scrollFactor.set(); p4_RunVideo.visible = false;
	if (p4_RunVideo.bitmap != null) {
		p4_RunVideo.bitmap.onFormatSetup.add(function():Void {
			if (p4_RunVideo == null || p4_RunVideo.bitmap == null || p4_RunVideo.bitmap.bitmapData == null) return;
			var sc = Math.max(FlxG.width / p4_RunVideo.bitmap.bitmapData.width, FlxG.height / p4_RunVideo.bitmap.bitmapData.height) * 2.2;
			p4_RunVideo.scale.set(sc, sc); p4_RunVideo.updateHitbox(); p4_RunVideo.screenCenter(); p4_RunVideo.bitmap.volume = 0;
		});
	}
	p4_RunVideo.load(Assets.getPath(Paths.video("irida/p4-run")), [":no-audio", ":input-repeat=65535"]);
	var idx = p4_Sky != null ? members.indexOf(p4_Sky) : -1;
	if (idx >= 0) insert(idx, p4_RunVideo); else add(p4_RunVideo);
}

function ensureRunPoster():Void {
	if (p4_RunPoster != null) return;
	p4_RunPoster = new FunkinSprite(0, 0, Paths.image("stages/p4/P4P2_RunPoster"));
	var ps = Math.max(FlxG.width / p4_RunPoster.width, FlxG.height / p4_RunPoster.height) * 2.2;
	p4_RunPoster.scale.set(ps, ps); p4_RunPoster.updateHitbox(); p4_RunPoster.screenCenter();
	p4_RunPoster.camera = camGame; p4_RunPoster.scrollFactor.set(); p4_RunPoster.visible = false;
	var idx = p4_RunVideo != null ? members.indexOf(p4_RunVideo) + 1 : (p4_Sky != null ? members.indexOf(p4_Sky) : -1);
	if (idx >= 0) insert(idx, p4_RunPoster); else add(p4_RunPoster);
	warmSprite(p4_RunPoster, camGame);
}

function ensureRunChars():Void {
	if (p4_Jeffy == null || p4_Marvin == null) return;
	if (p4_RunJeffy == null) {
		p4_RunJeffy = new FunkinSprite(); p4_RunMarvin = new FunkinSprite();
		for (s in [p4_RunMarvin, p4_RunJeffy]) { s.camera = camGame; s.scrollFactor.set(1, 1); s.visible = s.active = false; add(s); }
	}
	if (p4_RunJeffy.frames != p4_Jeffy.frames) { p4_RunJeffy.frames = p4_Jeffy.frames; p4_RunJeffy.animation.addByPrefix("scare", "Symbol 44 instance", 24, true); }
	if (p4_RunMarvin.frames != p4_Marvin.frames) { p4_RunMarvin.frames = p4_Marvin.frames; p4_RunMarvin.animation.addByPrefix("Run", "Symbol 80", 24, true); }
}

function postCreate():Void {
	shader_DreamClouds = makeShader("DreamClouds", {resolution: [FlxG.width, FlxG.height], iTime: 0.0, amount: 1.5});
	if (Conductor.curBeatFloat >= 1060 && Conductor.curBeatFloat < 1196) initialize();
}

function update(elapsed:Float):Void {
	if (!phaseActive && Conductor.curBeatFloat >= 1060 && Conductor.curBeatFloat < 1196) initialize();
	if (!phaseActive) return;
	if (Conductor.curBeatFloat < 1060 || Conductor.curBeatFloat >= 1196) { cleanup(); return; }

	if (!runVideoPrimed && p4_RunVideo != null && Conductor.curBeatFloat >= 1162 && Conductor.curBeatFloat < 1196) {
		runVideoPrimed = true;
		p4_RunVideo.play();
	}
	if (laughActive && Conductor.curBeatFloat >= 1100) {
		p4_Jeffy.cameraOffset.x -= 10; p4_Jeffy.cameraOffset.y += 75;
		laughActive = false;
		p4_Jeffy.danceOnBeat = true;
		p4_Jeffy.playAnim("danceLeft", true, "DANCE");
	}
	if (p4P2Active) {
		if (p4_RunJeffy != null) p4_RunJeffy.y = chaseJeffyY + Math.sin((Conductor.curBeatFloat - 1164) * Math.PI * 0.5) * 14;
		return;
	}

	motionTime += elapsed;
	shader_DreamClouds.iTime = motionTime;
	shader_DreamClouds.amount = openingActive ? 0.0 : cloudAmount.value;
	var swayMix = openingActive ? 0.0 : FlxMath.bound(cloudAmount.value / 1.5, 0.0, 1.0);
	camGame.angle = (Math.sin(motionTime * 0.8) * 0.45 + Math.sin(motionTime * 1.35) * 0.2) * swayMix;
	if (p4_Sky != null && p4_Sky.exists) p4_Sky.angle = Math.sin(motionTime * 0.7) * 0.72 * swayMix;
	if (p4_Background != null && p4_Background.exists) p4_Background.angle = Math.sin((motionTime * 0.9) + 1.2) * -0.48 * swayMix;
	if (p4_TV != null && p4_TV.exists) p4_TV.angle = Math.sin((motionTime * 1.4) + 2.1) * 0.82 * swayMix;
}

function beatHit(curBeat:Int):Void {
	if (curBeat == 1056) warmStyleAssets("BAR_assetsCartoonEvil", "NOTE_assetsCartoonEvil", "NOTE_splashesCartoonEvil");
	if (curBeat == 1208) {
		if (p4_RunJeffy != null) p4_RunJeffy.frames = null;
		if (p4_RunMarvin != null) p4_RunMarvin.frames = null;
		retireSprites([p4_RunVideo, p4_RunPoster, p4_RunJeffy, p4_RunMarvin, chaseVignette]);
		p4_RunVideo = null;
		p4_RunPoster = p4_RunJeffy = p4_RunMarvin = chaseVignette = null;
	}
	if (!phaseActive) return;

	switch (curBeat) {
		case 1120:
			AsyncImageCache.preloadImage("stages/p4/P4P2_Vignette");
			AsyncImageCache.preloadImage("stages/p4/P4P2_RunPoster");
		case 1152: ensureChaseVignette();
		case 1154:
			ensureRunVideo();
			if (p4_RunVideo != null && !runVideoPrimed) { runVideoPrimed = true; p4_RunVideo.play(); }
		case 1156: ensureRunPoster(); ensureRunChars();
		case 1064:
			tweenOverlay(1, 0, 8, true, FlxEase.sineOut);
			cancelCamTweens(["cameraMovement", "camGame.zoom"]);
			camGame.followEnabled = false; curCameraTarget = -1;
			openingActive = true;
			FlxTween.cancelTweensOf(cloudAmount);
			cloudAmount.value = 0.0;
			shader_DreamClouds.amount = 0.0;
			openingCamera.zoom = 16;
			openingCamera.x = 350 - camGame.width * 0.5;
			openingCamera.y = -470 - camGame.height * 0.5;
			camGame.zoom = defaultCamZoom = openingCamera.zoom;
			camGame.scroll.set(openingCamera.x, openingCamera.y);
			var jp = p4_Jeffy.getCameraPosition();
			var mp = p4_Marvin.getCameraPosition();
			camFollow.setPosition((jp.x + mp.x) * 0.5, (jp.y + mp.y) * 0.5);
			jp.put(); mp.put();
			FlxTween.cancelTweensOf(openingCamera);
			FlxTween.tween(openingCamera, {x: camFollow.x - camGame.width * 0.5, y: camFollow.y - camGame.height * 0.5, zoom: 0.68}, getBeatSeconds(3), {
				ease: FlxEase.sineInOut, onComplete: function(_) {
					camGame.scroll.set(openingCamera.x, openingCamera.y);
					camGame.zoom = defaultCamZoom = openingCamera.zoom;
					openingActive = false; camGame.followEnabled = true;
					FlxTween.tween(cloudAmount, {value: 1.5}, getBeatSeconds(2), {ease: FlxEase.sineOut});
				}
			});
			setOverlay(0, 0, true);
		case 1096:
			laughActive = true;
			p4_Jeffy.cameraOffset.x += 10; p4_Jeffy.cameraOffset.y -= 75;
			moveCamera(); p4_Jeffy.danceOnBeat = false; p4_Jeffy.playAnim("Laugh", true, "LOCK");
		case 1100:
			if (laughActive) { p4_Jeffy.cameraOffset.x -= 10; p4_Jeffy.cameraOffset.y += 75; }
			laughActive = false; p4_Jeffy.danceOnBeat = true; p4_Jeffy.playAnim("danceLeft", true, "DANCE");
		case 1162:
			ensureRunVideo();
			p4_Jeffy.danceOnBeat = false; p4_Jeffy.playAnim("Snap", true, "LOCK");
		case 1164:
			ensureChaseVignette(); ensureRunVideo(); ensureRunPoster(); ensureRunChars();
			p4P2Active = true; camGame.removeShader(shader_DreamClouds);
			if (chaseVignette != null) { chaseVignette.alpha = 0; chaseVignette.visible = true; FlxTween.tween(chaseVignette, {alpha: 0.55}, getBeatSeconds(32), {ease: FlxEase.sineIn}); }
			camGame.angle = 0;
			cancelCamTweens(["cameraMovement", "camGame.zoom"]);
			camGame.zoom = defaultCamZoom = 0.58;
			FlxTween.tween(camGame, {zoom: 0.67, angle: 2.0}, getBeatSeconds(32), {ease: FlxEase.sineInOut, onUpdate: function(_) defaultCamZoom = camGame.zoom});
			for (s in [p4_Sky, p4_Background, p4_TV]) if (s != null) s.visible = false;
			if (p4_RunPoster != null) p4_RunPoster.visible = !runVideoReady;
			if (p4_RunVideo != null) {
				p4_RunVideo.visible = runVideoReady;
				if (runVideoReady) p4_RunVideo.resume();
				else if (!runVideoPrimed) { runVideoPrimed = true; p4_RunVideo.play(); }
			}
			hideChars([p4_Marvin, p4_Jeffy]);
			p4_RunJeffy.scale.set(p4_Jeffy.scale.x * 0.89, p4_Jeffy.scale.y * 0.89);
			p4_RunMarvin.scale.set(p4_Marvin.scale.x * 0.85, p4_Marvin.scale.y * 0.85);
			p4_RunMarvin.flipX = p4_Marvin.flipX; p4_RunJeffy.flipX = p4_Jeffy.flipX;
			p4_RunJeffy.playAnim("scare", true); p4_RunMarvin.playAnim("Run", true);
			for (s in [p4_RunJeffy, p4_RunMarvin]) { s.updateHitbox(); s.visible = s.active = true; }

			p4_RunMarvin.setPosition(700, -455);
			var mp = p4_RunMarvin.getMidpoint();
			p4_RunJeffy.setPosition(mp.x - FlxG.width / (2 * camGame.zoom) - p4_RunJeffy.width * 0.2 - 45, p4_RunMarvin.y + p4_RunMarvin.height - p4_RunJeffy.height - 100);
			chaseJeffyY = p4_RunJeffy.y;
			camGame.followEnabled = false; curCameraTarget = -1;
			var jp = p4_RunJeffy.getMidpoint();
			camFollow.setPosition((mp.x + jp.x) * 0.5, (mp.y + jp.y) * 0.5);
			camGame.scroll.set(camFollow.x - camGame.width * 0.5, camFollow.y - camGame.height * 0.5);
			jp.put();
			FlxTween.cancelTweensOf(p4_RunJeffy);
			FlxTween.tween(p4_RunJeffy, {x: mp.x - p4_RunJeffy.width * 0.5 - 290}, getBeatSeconds(32), {ease: FlxEase.linear});
			mp.put();
		case 1196: setOverlay(0, 0, true); setOverlay(1, 1, true); cleanup();
	}
}

function postUpdate(elapsed:Float):Void {
	if (!phaseActive) return;
	if (runVideoPrimed && !runVideoReady && p4_RunVideo != null && p4_RunVideo.bitmap != null && p4_RunVideo.bitmap.bitmapData != null && p4_RunVideo.bitmap.time > 0) {
		runVideoReady = true;
		if (!p4P2Active) p4_RunVideo.pause();
		else { if (p4_RunPoster != null) p4_RunPoster.visible = false; p4_RunVideo.visible = true; }
	}
	if (openingActive) {
		camGame.followEnabled = false;
		camGame.scroll.set(openingCamera.x, openingCamera.y);
		camGame.zoom = defaultCamZoom = openingCamera.zoom;
	}
	if (!p4P2Active) {
		if (Conductor.curBeatFloat >= 1096 && Conductor.curBeatFloat < 1100 && p4_Jeffy.getAnimName() != "Laugh")
			p4_Jeffy.playAnim("Laugh", true, "LOCK");
		return;
	}
	if (p4_RunJeffy == null || p4_RunMarvin == null) return;
	camGame.followEnabled = false; curCameraTarget = -1;
	var jp = p4_RunJeffy.getMidpoint();
	var mp = p4_RunMarvin.getMidpoint();
	camFollow.setPosition((jp.x + mp.x) * 0.5, (jp.y + mp.y) * 0.5);
	jp.put(); mp.put();
	camGame.scroll.set(camFollow.x - camGame.width * 0.5, camFollow.y - camGame.height * 0.5);
}

function onNoteHit(event):Void {
	if (!phaseActive || event == null || event.note == null) return;
	if (p4P2Active) { event.cancelAnim(); return; }
	if (Conductor.curBeatFloat >= 1096 && Conductor.curBeatFloat < 1100 && event.note.strumLine == strumLines.members[0]) {
		event.cancelAnim();
		if (!event.note.isSustainNote) camGame.zoom = defaultCamZoom = Math.min(1.12, defaultCamZoom + 0.025);
		return;
	}
	if (!event.note.isSustainNote && event.note.strumLine == strumLines.members[1] && event.direction == 1
		&& ((Conductor.curBeatFloat >= 1118 && Conductor.curBeatFloat < 1120) || (Conductor.curBeatFloat >= 1126 && Conductor.curBeatFloat < 1128)))
		camGame.zoom += 0.045;
	if (event.note.strumLine == strumLines.members[0] && Conductor.curBeatFloat >= 1162 && Conductor.curBeatFloat < 1164)
		event.cancelAnim();
}

function onNoteCreation(event):Void {
	if (event == null || event.note == null) return;
	var b = Conductor.getTimeInBeats(event.note.strumTime);
	if (b < 1060 || b >= 1206) return;
	event.noteSprite = "game/notes/NOTE_assetsCartoonEvil";
	event.note.splash = "NOTE_splashesCartoonEvil";
}

function initialize():Void {
	if (phaseActive || strumLines == null) return;
	stage.stageScript.call("setPhase", ["P4"]);
	p4_Sky = stage.getSprite("p4_Sky");
	p4_Background = stage.getSprite("p4_Background");
	p4_TV = stage.getSprite("p4_TV");
	p4_Jeffy = getCharacter(0, "Jeffy_Cartoon.Evil");
	p4_Marvin = getCharacter(1, "Marvin_Cartoon.Evil");
	if (p4_Jeffy == null || p4_Marvin == null) return;

	phaseActive = true; p4P2Active = laughActive = false; motionTime = 0;
	if (iconP2 != null) iconP2.setIcon(p4_Jeffy.getIcon());
	if (iconP1 != null) iconP1.setIcon(p4_Marvin.getIcon());
	cleanupPresentation(true, true);
	setOverlay(1, Conductor.curBeatFloat < 1064 ? 1 : 0, true);
	applyStyle("P4");
	camGame.filters = []; addCamShader(camGame, shader_DreamClouds); camGame.followEnabled = true;
	p4_Jeffy.setPosition(-630, -520); p4_Marvin.setPosition(700, -455);
	if (!offsetsApplied) {
		p4_Jeffy.cameraOffset.x += 90; p4_Jeffy.cameraOffset.y += 100;
		p4_Marvin.cameraOffset.x += 130; p4_Marvin.cameraOffset.y += 45;
		offsetsApplied = true;
	}
	p4_Jeffy.animation.addByPrefix("Laugh", "Symbol 39 instance 1", 24, true);
	p4_Jeffy.animation.addByPrefix("Snap", "Symbol 35 instance 1", 24, false);
	p4_Jeffy.danceOnBeat = p4_Marvin.danceOnBeat = true;
}

function cleanup():Void {
	if (!phaseActive) return;
	if (laughActive && p4_Jeffy != null && p4_Jeffy.exists) { p4_Jeffy.cameraOffset.x -= 10; p4_Jeffy.cameraOffset.y += 75; laughActive = false; }
	phaseActive = openingActive = p4P2Active = runVideoPrimed = runVideoReady = false;
	camGame.filtersEnabled = true; camGame.angle = 0; camGame.removeShader(shader_DreamClouds);
	if (offsetsApplied) {
		if (p4_Jeffy != null && p4_Jeffy.exists) { p4_Jeffy.cameraOffset.x -= 90; p4_Jeffy.cameraOffset.y -= 100; FlxTween.cancelTweensOf(p4_Jeffy); }
		if (p4_Marvin != null && p4_Marvin.exists) { p4_Marvin.cameraOffset.x -= 130; p4_Marvin.cameraOffset.y -= 45; }
		offsetsApplied = false;
	}
	FlxTween.cancelTweensOf(camGame, ["zoom"]); FlxTween.cancelTweensOf(openingCamera); FlxTween.cancelTweensOf(cloudAmount);
	cloudAmount.value = 1.5;
	if (chaseVignette != null) { FlxTween.cancelTweensOf(chaseVignette); chaseVignette.visible = false; chaseVignette.alpha = 0; }
	if (p4_RunJeffy != null) FlxTween.cancelTweensOf(p4_RunJeffy);
	for (s in [p4_RunJeffy, p4_RunMarvin]) if (s != null) { s.visible = s.active = false; s.frames = null; }
	if (p4_RunVideo != null) { p4_RunVideo.pause(); p4_RunVideo.visible = false; }
	if (p4_RunPoster != null) p4_RunPoster.visible = false;
	for (s in [p4_Sky, p4_Background, p4_TV]) if (s != null && s.exists) s.angle = 0;
	hideChars([p4_Jeffy, p4_Marvin]);
	for (c in [p4_Jeffy, p4_Marvin]) if (c != null && c.exists) c.scrollFactor.set(0.85, 0.85);
	if (Conductor.curBeatFloat >= 1196) {
		retireSprites([p4_RunVideo, p4_RunPoster, p4_RunJeffy, p4_RunMarvin, chaseVignette]);
		p4_RunVideo = null;
		p4_RunPoster = p4_RunJeffy = p4_RunMarvin = chaseVignette = null;
	}
	stage.stageScript.call("setPhase", ["", "P4"]);
}
