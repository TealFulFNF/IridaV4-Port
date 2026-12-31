import animate.internal.Layer;
import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import funkin.backend.FunkinSprite;
import funkin.backend.assets.AsyncImageCache;
import haxe.Json;
import openfl.display.BlendMode;
import openfl.utils.Assets;
import StringTools;

var phaseActive:Bool = false;
var offsetsApplied:Bool = false;
var endingActive:Bool = false;
var glitchHeadsReady:Bool = false;

var impactAmount:Float = 0;
var animationTime:Float = 0;
var animationFrame:Int = -1;
var hillFlashTime:Float = 0;
var headFlashTime:Float = 0;
var headFlashDelay:Float = -1;
var headGlitchVisible:Bool = false;
var headGlitchLayers:Array<Dynamic> = [];

var effectState = {strength: 0.0, motion: 0.35};
var poseCamera = {x: 0.0, y: 0.0, angle: 0.0};

var p7_Jeffy:Character;
var p7_Marvin:Character;
var p7_Hills:FlxSprite = null;
var p7_HillsGlitch:FlxSprite = null;
var p7_Fog:FlxSprite = null;
var p7_JeffyWords:FunkinSprite = null;
var p7StrumBases:Array<Dynamic> = [];

var shader_YouleanBloom:CustomShader;
var shader_JitterGlitch:CustomShader;

function ensureJeffyWords():Void {
	if (p7_JeffyWords != null) return;
	p7_JeffyWords = new FunkinSprite();
	p7_JeffyWords.frames = Paths.getSparrowAtlas("stages/p7/P7_JeffyWords");
	p7_JeffyWords.animation.addByPrefix("firstWord", "FirstWord", 15, false);
	p7_JeffyWords.animation.addByPrefix("bothWords", "BothWords", 15, false);
	p7_JeffyWords.setGraphicSize(Std.int(FlxG.width * 0.66)); p7_JeffyWords.updateHitbox(); p7_JeffyWords.screenCenter();
	p7_JeffyWords.scrollFactor.set(); p7_JeffyWords.camera = camPresentation; p7_JeffyWords.blend = BlendMode.ADD;
	p7_JeffyWords.alpha = 0.82; p7_JeffyWords.antialiasing = true; p7_JeffyWords.visible = false;
	add(p7_JeffyWords);
	warmSprite(p7_JeffyWords, camPresentation);
}

function postCreate():Void {
	shader_YouleanBloom = makeShader("ZGE_Youlean Bloom", {
		amount: 0.45, threshold: 0.15, radius: 0.75, gamma: 0.05, opacity: 0.0,
		zgeMode: 1.0, referenceMatch: 1.0, blend: 0.0, uniformRadius: 1.0, radiusMultiplier: 1.0, effectMix: 1.0
	});
	shader_JitterGlitch = makeShader("ZGE_Dubswitcher Jitter Glitch", {
		iTime: 0.0, effectMix: 1.0, iterate: 0.0, strength: 0.010, sliceAngle: 0.25, sliceScale: 0.0, frameBlend: 0.0, sliceLength: 0.0001
	});
	if (Conductor.curBeatFloat >= 2069) initialize(true);
}

function setupGlitchHeads():Void {
	if (glitchHeadsReady) return;
	for (ch in strumLines.members[0].characters) {
		if (ch == null || !ch.exists || ch.curCharacter != "Jeffy_Breakdown" || ch.library == null) continue;
		glitchHeadsReady = true;
		var library = ch.library;
		if (library.getByName("up0000") == null) library.addAtlas(Paths.getSparrowAtlas("characters/Jeffy_Breakdown.Glitch/Heads"));
		var registrations:Array<Dynamic> = Json.parse(Assets.getText(Paths.file("images/characters/Jeffy_Breakdown.Glitch/Registration.json")));
		for (reg in registrations) {
			var symbol = library.getSymbol(reg.pose);
			if (symbol == null) continue;
			var replacement = symbol.timeline.getLayer("GlitchHead");
			if (replacement == null) {
				var frameName = reg.pose.toLowerCase() + "0000";
				var frames:Array<Dynamic> = [];
				for (entry in reg.frames) frames.push({I: entry.index, DU: entry.duration, E: [{ASI: {N: frameName, MX: entry.matrix}}]});
				replacement = new Layer(symbol.timeline);
				replacement._loadJson({LN: "GlitchHead", FR: frames}, library);
				symbol.timeline.layers.insert(0, replacement);
				symbol.timeline._layerMap.set("GlitchHead", replacement);
			}
			replacement.visible = false;
			var normal = [];
			for (name in reg.hiddenLayers) {
				var layer = symbol.timeline.getLayer(name);
				if (layer != null) { layer.visible = true; normal.push(layer); }
			}
			headGlitchLayers.push({replacement: replacement, normal: normal});
		}
	}
}

function setHeadGlitch(visible:Bool):Void {
	if (headGlitchVisible == visible) return;
	headGlitchVisible = visible;
	for (entry in headGlitchLayers) {
		entry.replacement.visible = visible;
		for (layer in entry.normal) layer.visible = !visible;
	}
}

function resetHeadGlitch():Void { headFlashTime = 0; headFlashDelay = -1; setHeadGlitch(false); }

function update(elapsed:Float):Void {
	if (!phaseActive && Conductor.curBeatFloat >= 2069) initialize(true);
	if (phaseActive && Conductor.curBeatFloat < 2069) { cleanup(); return; }
	if (phaseActive && !endingActive && Conductor.curBeatFloat >= 2364) startEnding();
	if (!phaseActive || endingActive) return;

	var focused = curCameraTarget == 0 ? p7_Jeffy : (curCameraTarget == 1 ? p7_Marvin : null);
	var ps = curCameraTarget == 0 ? 1.0 : 0.3;
	var px:Float = 0; var py:Float = 0; var pa:Float = 0;
	if (focused != null) switch (focused.getAnimName()) {
		case "singLEFT": px = -240; pa = -1.8;
		case "singRIGHT": px = 240; py = 100; pa = 1.8;
		case "singDOWN": py = 220;
		case "singUP": py = -280;
	}
	var pb = 1 - Math.exp(-elapsed * 28);
	poseCamera.x += (px * ps - poseCamera.x) * pb;
	poseCamera.y += (py * ps - poseCamera.y) * pb;
	poseCamera.angle += (pa * ps - poseCamera.angle) * pb;

	impactAmount = Math.max(0, impactAmount - elapsed * 1.65);
	animationTime += elapsed;
	hillFlashTime = Math.max(0, hillFlashTime - elapsed);
	if (p7_Hills != null) p7_Hills.visible = hillFlashTime <= 0;
	if (p7_HillsGlitch != null) p7_HillsGlitch.visible = hillFlashTime > 0;
	headFlashTime = Math.max(0, headFlashTime - elapsed);
	if (headFlashDelay >= 0) {
		headFlashDelay -= elapsed;
		if (headFlashDelay < 0 && StringTools.startsWith(p7_Jeffy.getAnimName(), "sing")) headFlashTime = 0.4;
	}
	setHeadGlitch(headFlashTime > 0);

	var cf = Std.int(Math.floor(animationTime * 15));
	if (cf != animationFrame) {
		animationFrame = cf;
		if (p7_Fog != null) p7_Fog.alpha = 0.70 + effectState.strength * 0.12;
		shader_JitterGlitch.iTime = animationTime * 2.5;
		shader_JitterGlitch.strength = 0.010 + effectState.strength * 0.026;
	}

	camHUD.angle = Math.sin(animationTime * 4.2) * (0.25 + impactAmount * 0.35);
	camNotes.angle = Math.sin(animationTime * 4.8 + 0.7) * (0.3 + impactAmount * 0.4);
	camGame.angle = Math.sin(animationTime * 0.85) * effectState.motion + poseCamera.angle;
	for (e in p7StrumBases) {
		var str = e.lane == 0 ? 5.5 + impactAmount * 7 : 1.8 + impactAmount * 2.6;
		var x = e.x + Math.sin(animationTime * 8.2 + e.index * 1.7) * str;
		var y = e.y + Math.cos(animationTime * 7.4 + e.index * 1.3) * str * 0.65;
		if (e.lane == 0 && impactAmount > 0.05) {
			x += FlxG.random.float(-8, 8) * impactAmount;
			y += FlxG.random.float(-6, 6) * impactAmount;
		}
		e.sprite.setPosition(x, y);
		e.sprite.angle = e.angle + Math.sin(animationTime * 6.6 + e.index) * str * 0.32;
	}
}

function beatHit(curBeat:Int):Void {
	switch (curBeat) {
		case 1728:
			AsyncImageCache.preloadImage("characters/Jeffy_Breakdown.Glitch/Heads");
			AsyncImageCache.preloadImage("game/bars/BAR_assetsBeast");
			AsyncImageCache.preloadImage("game/notes/NOTE_assetsBeast");
			AsyncImageCache.preloadImage("game/splashes/NOTE_splashesPhase7");
			AsyncImageCache.preloadImage("stages/p7/P7_JeffyWords");
		case 1743: setupGlitchHeads();
		case 1745:
			warmStyleAssets("BAR_assetsBeast", null, null);
			warmShaders([shader_JitterGlitch, shader_YouleanBloom], camGame);
		case 1746:
			warmStyleAssets(null, "NOTE_assetsBeast", "NOTE_splashesPhase7");
		case 1747: ensureJeffyWords();
	}

	if (curBeat == 2069) initialize(true);
	if (phaseActive && curBeat == 2396) {
		for (cam in [camHUD, camNotes]) { FlxTween.cancelTweensOf(cam, ["alpha"]); FlxTween.tween(cam, {alpha: 0}, getBeatSeconds(4), {ease: FlxEase.sineInOut}); }
		return;
	}
	if (!phaseActive || endingActive) return;

	if (FlxG.random.bool(25)) hillFlashTime = 0.2;
	if (headFlashDelay < 0 && FlxG.random.bool(35)) headFlashDelay = FlxG.random.float(0, getBeatSeconds(0.75));
	impactAmount = Math.min(1.6, impactAmount + 0.5);
	var bop = curBeat % 4 == 0 ? 0.025 : 0.012;
	if (Options.camZoomOnBeat) { camGame.zoom += bop; camHUD.zoom += bop * 0.9; }

	switch (curBeat) {
		case 2142, 2334: ensureJeffyWords(); if (p7_JeffyWords != null) { p7_JeffyWords.visible = true; p7_JeffyWords.playAnim("firstWord", true); }
		case 2143, 2335: if (p7_JeffyWords != null) p7_JeffyWords.playAnim("bothWords", true);
		case 2144, 2336: if (p7_JeffyWords != null) p7_JeffyWords.visible = false;
		case 2196: FlxTween.cancelTweensOf(effectState); FlxTween.tween(effectState, {strength: 0.85, motion: 1.25}, getBeatSeconds(6), {ease: FlxEase.sineIn});
		case 2214, 2246: FlxTween.cancelTweensOf(effectState); FlxTween.tween(effectState, {strength: 1.0}, getBeatSeconds(6), {ease: FlxEase.quadIn});
		case 2202, 2220, 2252: FlxTween.cancelTweensOf(effectState); effectState.strength = 0; effectState.motion = 0.35;
		case 2119, 2123, 2223, 2227, 2230, 2234, 2255, 2259, 2262, 2266:
			FlxTween.cancelTweensOf(effectState, ["strength"]);
			effectState.strength = 0.85;
			FlxTween.tween(effectState, {strength: 0}, getBeatSeconds(1), {ease: FlxEase.sineOut});
		case 2280, 2312, 2344:
			FlxTween.cancelTweensOf(effectState, ["strength"]);
			FlxTween.tween(effectState, {strength: 0.55}, getBeatSeconds(2), {ease: FlxEase.sineInOut, onComplete: function(_) {
				FlxTween.tween(effectState, {strength: 0}, getBeatSeconds(2), {ease: FlxEase.sineInOut});
			}});
		case 2364: startEnding();
	}
}

function startEnding():Void {
	if (endingActive) return;
	endingActive = true;
	resetHeadGlitch();
	FlxTween.cancelTweensOf(effectState);
	camHUD.angle = camNotes.angle = 0;
	for (e in p7StrumBases) { e.sprite.setPosition(e.x, e.y); e.sprite.angle = e.angle; }
	if (p7_JeffyWords != null) { retireSprites([p7_JeffyWords]); p7_JeffyWords = null; }
	playCutscene("Ending");
}

function onNoteHit(event):Void {
	if (!phaseActive || endingActive || event == null || event.note == null || event.note.isSustainNote) return;
	impactAmount = Math.min(1.6, impactAmount + (event.player ? 0.16 : 0.3));
	if (event.note.strumLine == strumLines.members[0]) {
		camGame.zoom += 0.0015;
		var s = Math.round(Conductor.getTimeInBeats(event.note.strumTime) * 4);
		if ((s == 8568 && event.direction == 0) || s == 8572) {
			FlxTween.cancelTweensOf(effectState, ["strength"]);
			effectState.strength = s == 8568 ? 0.8 : 0.6;
			FlxTween.tween(effectState, {strength: 0}, getBeatSeconds(0.75), {ease: FlxEase.quadOut});
		}
	}
}

function onNoteCreation(event):Void {
	if (event == null || event.note == null || Conductor.getTimeInBeats(event.note.strumTime) < 2069) return;
	event.noteSprite = "game/notes/NOTE_assetsBeast";
	event.note.splash = "NOTE_splashesPhase7";
}

function onCameraMove(event):Void {
	if (!phaseActive || endingActive || (curCameraTarget != 0 && curCameraTarget != 1)) return;
	event.position.x += poseCamera.x; event.position.y += poseCamera.y;
	var z = Math.max(0.16, Math.min(camGame.zoom, defaultCamZoom));
	var halfW = (FlxG.width * 0.5) / z + 90;
	var minX = Math.min(4024, halfW);
	var maxX = Math.max(4024, 8048 - halfW);
	event.position.x = FlxMath.bound(event.position.x, minX, maxX);
}

function postUpdate(elapsed:Float):Void {
	if (!phaseActive || endingActive || (curCameraTarget != 0 && curCameraTarget != 1)) return;
	var tw = eventsTween.get("cameraMovement");
	if (tw != null && tw.active) return;
	camGame.followEnabled = true;
	moveCamera();
}

function initialize(resetCamera:Bool = false):Void {
	if (lyricsActive) return;
	if (!phaseActive) {
		stage.stageScript.call("ensurePhaseLoaded", ["P7"]);
		p7_Hills = stage.getSprite("p7_Hills");
		p7_HillsGlitch = stage.getSprite("p7_HillsGlitch");
		p7_Fog = stage.getSprite("p7_Fog");

		p7_Jeffy = getCharacter(0, "Jeffy_Breakdown");
		p7_Marvin = getCharacter(1, "Marvin_Breakdown");
		setupGlitchHeads();
		ensureJeffyWords();
		phaseActive = true; endingActive = false;
		FlxTween.cancelTweensOf(effectState);
		effectState.strength = 0; effectState.motion = 0.35;
		camGame.visible = true;
		if (!offsetsApplied) {
			p7_Jeffy.x -= 80;
			p7_Jeffy.cameraOffset.x += 280;
			p7_Jeffy.cameraOffset.y -= 80;
			p7_Marvin.cameraOffset.x += 85; p7_Marvin.cameraOffset.y -= 200;
			offsetsApplied = true;
		}
		animationTime = impactAmount = hillFlashTime = 0; animationFrame = -1;
		resetHeadGlitch();
		iconP2.setIcon(p7_Jeffy.getIcon()); iconP1.setIcon(p7_Marvin.getIcon());

		cleanupPresentation(true, false, false, lyricsHudEntering);
		camGame.filters = []; addCamShader(camGame, shader_JitterGlitch); addCamShader(camGame, shader_YouleanBloom);
		shader_JitterGlitch.effectMix = 1;
		stage.stageScript.call("setPhase", ["P7"]);
		applyStyle("P7");
		if (!lyricsHudEntering) setHud(true);
		lyricsHudEntering = false;
		setOverlay(1, 1, false); tweenOverlay(1, 0, 8, false, FlxEase.quadOut);

		p7StrumBases = [];
		for (li in 0...2)
			for (si in 0...strumLines.members[li].members.length) {
				var s = strumLines.members[li].members[si];
				p7StrumBases.push({sprite: s, lane: li, index: si, x: s.x, y: s.y, angle: s.angle});
			}
	}

	camGame.followEnabled = true;
	if (resetCamera) {
		cancelCamTweens(["cameraMovement"]);
		curCameraTarget = 0; moveCamera(); camGame.snapToTarget();
		camGame.zoom = defaultCamZoom = 0.18;
	}
}

function cleanup():Void {
	if (!phaseActive) return;
	phaseActive = false; resetHeadGlitch();
	FlxTween.cancelTweensOf(effectState); FlxTween.cancelTweensOf(poseCamera);
	poseCamera.x = poseCamera.y = poseCamera.angle = 0;
	camHUD.angle = camNotes.angle = camGame.angle = 0; camGame.visible = true;
	for (e in p7StrumBases) { e.sprite.setPosition(e.x, e.y); e.sprite.angle = e.angle; }
	p7StrumBases = [];
	if (offsetsApplied) {
		if (p7_Jeffy != null && p7_Jeffy.exists) { p7_Jeffy.cameraOffset.x -= 280; p7_Jeffy.cameraOffset.y += 80; p7_Jeffy.x += 80; }
		if (p7_Marvin != null && p7_Marvin.exists) { p7_Marvin.cameraOffset.x -= 85; p7_Marvin.cameraOffset.y += 200; }
		offsetsApplied = false;
	}
	camGame.removeShader(shader_YouleanBloom); camGame.removeShader(shader_JitterGlitch);
	hideChars([p7_Jeffy, p7_Marvin]);
	stage.stageScript.call("setPhase", ["", "P7"]);
}
