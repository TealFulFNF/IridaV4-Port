import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import funkin.backend.FunkinSprite;
import funkin.backend.assets.AsyncImageCache;

var phaseActive:Bool = false;
var offsetsApplied:Bool = false;
var glitchActive:Bool = false;
var roseLook:String = "";
var motionTime:Float = 0;
var roseBaseY:Float = 0;

var p3_Jeffy:Character;
var p3_Marvin:Character;
var p3_Rose:Character;
var p3_Background:FlxSprite;
var p3_TV:FlxSprite;
var p3_CartoonTransition:FunkinSprite = null;
var p3_JeffyTransform:FunkinSprite = null;

var shader_DreamClouds:CustomShader;
var shader_P3NoteGlitch:CustomShader;

function ensureTransform():Void {
	if (p3_JeffyTransform != null) return;
	p3_JeffyTransform = new FunkinSprite();
	p3_JeffyTransform.frames = Paths.getSparrowAtlas("characters/Jeffy_Cartoon_Transform");
	p3_JeffyTransform.animation.addByPrefix("transform", "Jeffy_Turns_Evil", 24, false);
	p3_JeffyTransform.camera = camGame; p3_JeffyTransform.visible = false;
	add(p3_JeffyTransform);
	warmSprite(p3_JeffyTransform, camGame);
}

function ensureTransition():Void {
	if (p3_CartoonTransition != null) return;
	p3_CartoonTransition = new FunkinSprite();
	p3_CartoonTransition.frames = Paths.getSparrowAtlas("stages/p3/P3_EndTransition");
	p3_CartoonTransition.animation.addByPrefix("play", "Ninny instance", 24, false);
	p3_CartoonTransition.setGraphicSize(FlxG.width, FlxG.height); p3_CartoonTransition.updateHitbox(); p3_CartoonTransition.screenCenter();
	p3_CartoonTransition.scrollFactor.set(); p3_CartoonTransition.camera = camHUD; p3_CartoonTransition.antialiasing = Options.antialiasing; p3_CartoonTransition.visible = false;
	add(p3_CartoonTransition);
	warmSprite(p3_CartoonTransition, camHUD);
}

function ensureP3Shaders():Void {
	if (shader_P3NoteGlitch == null) shader_P3NoteGlitch = makeShader("#NoteGlitch", {time: 0.0, amount: 0.0});
}

function postCreate():Void {
	shader_DreamClouds = makeShader("DreamClouds", {resolution: [FlxG.width, FlxG.height], iTime: 0.0, amount: 1.5});
	ensureP3Shaders();
	if (Conductor.curBeatFloat >= 856 && Conductor.curBeatFloat < 1060) initialize();
}

function update(elapsed:Float):Void {
	if (!phaseActive && Conductor.curBeatFloat >= 856 && Conductor.curBeatFloat < 1060) initialize();
	if (!phaseActive) return;
	if (Conductor.curBeatFloat < 856 || Conductor.curBeatFloat >= 1060) {
		if (Conductor.curBeatFloat >= 1060) setOverlay(1, 1, true);
		cleanup();
		return;
	}

	motionTime += elapsed;
	shader_DreamClouds.iTime = motionTime;

	var inGlitch = Conductor.curBeatFloat >= 1044 && Conductor.curBeatFloat < 1052;
	if (inGlitch) {
		glitchActive = true;
		var progress = (Conductor.curBeatFloat - 1044) / 8;
		var speed = scrollSpeed * FlxMath.lerp(1, 3.35, FlxEase.cubeIn(progress));
		shader_P3NoteGlitch.time = motionTime;
		shader_P3NoteGlitch.amount = FlxMath.lerp(0.006, 0.065, FlxEase.quadIn(progress));
		for (strum in strumLines.members[0].members) strum.scrollSpeed = speed;
	} else if (glitchActive) {
		glitchActive = false;
		shader_P3NoteGlitch.amount = 0;
		for (strum in strumLines.members[0].members) strum.scrollSpeed = null;
	}

	camGame.angle = 0;
	if (p3_Rose != null) p3_Rose.angle = 0;
	if (p3_Background != null && p3_Background.exists) p3_Background.angle = Math.sin(motionTime * 0.48) * 0.38;
	if (p3_TV != null && p3_TV.exists) p3_TV.angle = Math.sin(motionTime * 0.63 + 1.8) * -0.52;
}

function beatHit(curBeat:Int):Void {
	switch (curBeat) {
		case 840:
			AsyncImageCache.preloadImage("characters/Jeffy_Cartoon_Transform");
			AsyncImageCache.preloadImage("stages/p3/P3_EndTransition");
		case 852: warmShaders([shader_DreamClouds, shader_P3NoteGlitch], camGame);
		case 854: warmStyleAssets("BAR_assetsCartoon", "NOTE_assetsCartoon", "NOTE_splashesCartoon");
		case 872: if (phaseActive) ensureTransform();
		case 876: if (phaseActive) ensureTransition();
		case 1068:
			retireSprites([p3_JeffyTransform, p3_CartoonTransition]);
			p3_JeffyTransform = p3_CartoonTransition = null;
	}
	if (!phaseActive) return;

	if (p3_Rose != null) {
		var pose = p3_Rose.getAnimName();
		if (curBeat % 2 == 0 && ((pose != "lookLEFT" && pose != "lookRIGHT") || p3_Rose.isAnimFinished())) {
			p3_Rose.dance();
			p3_Rose.updateHitbox();
			var bop = p3_Rose.animation.curAnim;
			if (bop != null) bop.frameRate = bop.numFrames / getBeatSeconds(2);
		}
	}

	switch (curBeat) {
		case 860:
			iconP2.setIcon(p3_Jeffy.getIcon());
			iconP1.setIcon(p3_Marvin.getIcon());
			applyStyle("P3");
			setOverlay(0, 0, true);
			setOverlay(1, 1, true);
			tweenOverlay(1, 0, 32, true, FlxEase.sineInOut);
		case 891:
			FlxTween.cancelTweensOf(p3_Rose);
			FlxTween.tween(p3_Rose, {y: roseBaseY}, getBeatSeconds(4), {ease: FlxEase.backOut});
		case 1052:
			ensureTransform();
			if (p3_JeffyTransform != null) {
				p3_JeffyTransform.scale.copyFrom(p3_Jeffy.scale);
				p3_JeffyTransform.updateHitbox();
				p3_JeffyTransform.scrollFactor.copyFrom(p3_Jeffy.scrollFactor);
				p3_JeffyTransform.flipX = p3_Jeffy.flipX;
				p3_JeffyTransform.setPosition(p3_Jeffy.x - p3_Jeffy.offset.x - 85, p3_Jeffy.y - p3_Jeffy.offset.y - 259 * p3_Jeffy.scale.y - 90);
				p3_JeffyTransform.offset.set();
				p3_JeffyTransform.visible = true;
				p3_JeffyTransform.playAnim("transform", true);
				if (p3_JeffyTransform.flipX)
					p3_JeffyTransform.x -= (p3_JeffyTransform.frameWidth - p3_JeffyTransform.frame.frame.width) * p3_JeffyTransform.scale.x;
				p3_Jeffy.visible = false;
			}
		case 1056:
			ensureTransition();
			if (p3_CartoonTransition != null) { p3_CartoonTransition.visible = true; p3_CartoonTransition.animation.play("play", true); }
		case 1060: setOverlay(1, 1, true); cleanup();
	}
}

function onCameraMove(event):Void { if (phaseActive) setRoseLook(curCameraTarget); }

function onNoteCreation(event):Void {
	if (event == null || event.note == null) return;
	var b = Conductor.getTimeInBeats(event.note.strumTime);
	if (b < 856 || b >= 1060) return;
	ensureP3Shaders();
	event.noteSprite = "game/notes/NOTE_assetsCartoon";
	event.note.splash = "NOTE_splashesCartoon";
	if (event.strumLineID == 0 && Options.gameplayShaders) event.note.shader = shader_P3NoteGlitch;
}

function initialize():Void {
	if (phaseActive) return;
	stage.stageScript.call("setPhase", ["P3"]);
	p3_Background = stage.getSprite("p3_Background");
	p3_TV = stage.getSprite("p3_TV");

	p3_Jeffy = getCharacter(0, "Jeffy_Cartoon");
	p3_Marvin = getCharacter(1, "Marvin_Cartoon");
	p3_Rose = getCharacter(2, "Rose_Cartoon");
	if (!offsetsApplied) {
		p3_Rose.x -= 45; p3_Rose.updateHitbox();
		p3_Jeffy.cameraOffset.y -= 65;
		offsetsApplied = true;
	}

	phaseActive = true; glitchActive = false; roseLook = ""; motionTime = 0;
	p3_Rose.danceOnBeat = false; p3_Rose.danceInterval = 1;
	roseBaseY = p3_Rose.y; p3_Rose.y = Conductor.curBeatFloat >= 895 ? roseBaseY : roseBaseY + 300;

	cleanupPresentation(Conductor.curBeatFloat >= 891, true, false, Conductor.curBeatFloat >= 891);
	if (Conductor.curBeatFloat >= 860) { iconP2.setIcon(p3_Jeffy.getIcon()); iconP1.setIcon(p3_Marvin.getIcon()); applyStyle("P3"); }
	else { setOverlay(0, 1, false); setOverlay(1, 0, true); tweenOverlay(1, 1, 16, true, FlxEase.sineInOut); }

	camGame.filters = []; addCamShader(camGame, shader_DreamClouds);
	if (Options.gameplayShaders) for (strum in strumLines.members[0].members) strum.shader = shader_P3NoteGlitch;
	camGame.followEnabled = false; curCameraTarget = -1;
	setRoseLook(1);

	var rp = p3_Rose.getCameraPosition();
	var startY = rp.y - p3_Rose.cameraOffset.y - 600;
	camGame.scroll.set(rp.x - 620 - camGame.width * 0.5, startY - camGame.height * 0.5);
	camGame.zoom = defaultCamZoom = 1.64;
	camFollow.setPosition(rp.x + 15, startY);
	cancelCamTweens();
	FlxTween.tween(camGame.scroll, {x: rp.x + 15 - camGame.width * 0.5, y: startY - camGame.height * 0.5}, getStepSeconds(160), {ease: FlxEase.quartOut});
	FlxTween.tween(camGame, {zoom: 1.64}, getStepSeconds(160), {ease: FlxEase.quartOut, onUpdate: function(_):Void defaultCamZoom = camGame.zoom});
	rp.put();
}

function cleanup():Void {
	if (!phaseActive) return;
	phaseActive = glitchActive = false;
	if (p3_JeffyTransform != null) p3_JeffyTransform.visible = false;
	if (p3_CartoonTransition != null) p3_CartoonTransition.visible = false;
	for (strum in strumLines.members[0].members) { strum.scrollSpeed = null; strum.shader = null; }
	strumLines.members[0].notes.forEachAlive(function(n) if (n.shader == shader_P3NoteGlitch) n.shader = null);
	if (offsetsApplied) {
		if (p3_Jeffy != null && p3_Jeffy.exists) p3_Jeffy.cameraOffset.y += 65;
		if (p3_Rose != null && p3_Rose.exists) { p3_Rose.y = roseBaseY; p3_Rose.x += 45; }
		offsetsApplied = false;
	}
	camGame.angle = 0; camGame.removeShader(shader_DreamClouds);
	if (p3_Background != null && p3_Background.exists) p3_Background.angle = 0;
	if (p3_TV != null && p3_TV.exists) p3_TV.angle = 0;
	hideChars([p3_Jeffy, p3_Marvin, p3_Rose]);
	if (Conductor.curBeatFloat >= 1060) {
		retireSprites([p3_JeffyTransform, p3_CartoonTransition]);
		p3_JeffyTransform = p3_CartoonTransition = null;
	}
	stage.stageScript.call("setPhase", ["", "P3"]);
}

function setRoseLook(target:Int):Void {
	var look = target == 0 ? "-lookLEFT" : "-lookRIGHT";
	if (roseLook == look || p3_Rose == null) return;
	roseLook = look;
	p3_Rose.idleSuffix = look; p3_Rose.angle = 0;
	p3_Rose.playAnim(target == 0 ? "lookLEFT" : "lookRIGHT", true, "DANCE");
	p3_Rose.updateHitbox();
	var swap = p3_Rose.animation.curAnim;
	if (swap != null) swap.frameRate = swap.numFrames / getBeatSeconds(1);
}
