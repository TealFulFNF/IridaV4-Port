import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;
import funkin.backend.FunkinSprite;
import funkin.backend.assets.AsyncImageCache;
import openfl.display.BlendMode;

var phaseActive:Bool = false;
var oppOffsetApplied:Bool = false;
var p2P1StrumEntered:Bool = false;
var p2Part:String = "";
var introPlayed:Bool = false;
var bunnyStarted:Bool = false;
var focusImpact:Float = 0.0;
var motionTime:Float = 0.0;

var p2_Opponent:Character = null;
var p2_Player:Character = null;
var p2_JeffyDance:FunkinSprite = null;
var p2_Bunny:FunkinSprite = null;
var bunnyTurnTimer:FlxTimer = null;
var p2_Spotlight:FlxSprite = null;

var p2_Spiral:FlxSprite = null;
var p2_Background:FlxSprite = null;
var p2_GlowLine:FlxSprite = null;
var p2_GlowCore:FlxSprite = null;
var p2_Crystal:FlxSprite = null;
var p2_Thorns:FlxSprite = null;
var p2_Platform:FlxSprite = null;
var p2_Bases:Array<Dynamic> = [];

var p2_VortexShade:FlxSprite = null;
var p2_EndFade:FunkinSprite = null;
var p2_OrangeOverlay:FunkinSprite = null;
var p2_StageSprites:Array<FlxSprite> = [];

var shader_YouleanBloom:CustomShader = null;
var shader_GrainyBlur:CustomShader = null;
var shader_RapidCorrection:CustomShader = null;

function bindP2Stage():Void {
	if (stage == null) return;
	p2_Spiral = stage.getSprite("p2_Spiral");
	p2_Background = stage.getSprite("p2_Background");
	p2_GlowLine = stage.getSprite("p2_SpiralGlowLine");
	p2_GlowCore = stage.getSprite("p2_SpiralGlowCore");
	p2_Crystal = stage.getSprite("p2_Crystal");
	p2_Thorns = stage.getSprite("p2_Thorns");
	p2_Platform = stage.getSprite("p2_Platform");
	p2_StageSprites = [p2_Spiral, p2_Background, p2_GlowLine, p2_GlowCore, p2_Crystal, p2_Thorns, p2_Platform];
	p2_Bases = [];
	for (s in [p2_Crystal, p2_GlowLine, p2_GlowCore, p2_Platform])
		p2_Bases.push(s != null ? {s: s, x: s.x, y: s.y} : null);
}

function ensureJeffyDance():Void {
	if (p2_JeffyDance != null) return;
	p2_JeffyDance = new FunkinSprite();
	p2_JeffyDance.frames = Paths.getSparrowAtlas("characters/Jeffy_Irida_Dance");
	p2_JeffyDance.animation.addByPrefix("dance", "HopDance", 24, false);
	p2_JeffyDance.camera = camGame;
	p2_JeffyDance.visible = false;
	add(p2_JeffyDance);
	warmSprite(p2_JeffyDance, camGame);
}

function ensureBunny():Void {
	if (p2_Bunny != null) return;
	p2_Bunny = new FunkinSprite(-1700, -340);
	p2_Bunny.frames = Paths.getSparrowAtlas("stages/p2/P2_Bunny");
	p2_Bunny.animation.addByPrefix("walk", "Walk instance 1", 12, true); p2_Bunny.addOffset("walk", 40, 0);
	p2_Bunny.animation.addByPrefix("turn", "Turn instance 1", 24, false); p2_Bunny.addOffset("turn", 0, 0);
	p2_Bunny.animation.addByPrefix("bopLeft", "BoppinLeft instance", 24, false); p2_Bunny.addOffset("bopLeft", 0, 0);
	p2_Bunny.animation.addByPrefix("bopRight", "BoppinRight instance", 24, false); p2_Bunny.addOffset("bopRight", 3, 0);
	p2_Bunny.scrollFactor.set(0.44, 0.44); p2_Bunny.scale.set(1.85, 1.85);
	p2_Bunny.antialiasing = Options.antialiasing; p2_Bunny.visible = false;
	var idx = p2_Spiral != null ? members.indexOf(p2_Spiral) : -1;
	if (idx >= 0) insert(idx + 1, p2_Bunny); else add(p2_Bunny);
	warmSprite(p2_Bunny, camGame);
}

function ensureSpotlight():Void {
	if (p2_Spotlight != null) return;
	p2_Spotlight = new FlxSprite(305, -1020).loadGraphic(Paths.image("stages/p2/P2_Spotlight"));
	p2_Spotlight.scrollFactor.set(0.96, 0.96); p2_Spotlight.scale.set(1.42, 1.65); p2_Spotlight.updateHitbox();
	p2_Spotlight.blend = BlendMode.ADD; p2_Spotlight.alpha = 0; p2_Spotlight.visible = false;
	add(p2_Spotlight);
	warmSprite(p2_Spotlight, camGame);
}

function ensureOrangeOverlay():Void {
	if (p2_OrangeOverlay != null) return;
	p2_OrangeOverlay = new FunkinSprite(0, -480, Paths.image("stages/OrangeOverlay"));
	p2_OrangeOverlay.setGraphicSize(FlxG.width, FlxG.height); p2_OrangeOverlay.updateHitbox();
	p2_OrangeOverlay.blend = BlendMode.ADD; p2_OrangeOverlay.scrollFactor.set(0.8, 0.8); p2_OrangeOverlay.scale.set(1.8, 1.8);
	p2_OrangeOverlay.antialiasing = Options.antialiasing; p2_OrangeOverlay.alpha = 0.35; p2_OrangeOverlay.visible = false;
	add(p2_OrangeOverlay);
	warmSprite(p2_OrangeOverlay, camGame);
}

function postCreate():Void {
	shader_YouleanBloom = makeShader("ZGE_Youlean Bloom", {zgeMode: 0.0, amount: 0.5, threshold: 0.1, radius: 0.35, gamma: 0.2, opacity: 1.0, radiusMultiplier: 10.0, effectMix: 1.0});
	shader_GrainyBlur = makeShader("ZGE_Grainy Blur", {amount: 0.0, effectMix: 0.0, iTime: 0.0});
	shader_RapidCorrection = makeShader("ZGE_Youlean Color Correction", {brightness: 0.0, contrast: 0.0, gamma: 1.0, hue: 0.0, saturation: 1.0, colorValue: 1.0, effectMix: 0.0});

	if (Conductor.curBeatFloat >= 204 && Conductor.curBeatFloat < 856) {
		initialize("P2P1");
		if (Conductor.curBeatFloat >= 267) initialize("P2P2");
		if (Conductor.curBeatFloat >= 776) initialize("P2P3");
	}
}

function update(elapsed:Float):Void {
	if (!phaseActive && Conductor.curBeatFloat >= 204 && Conductor.curBeatFloat < 856) initialize("P2P1");
	if (!phaseActive) return;
	if (Conductor.curBeatFloat < 204 || Conductor.curBeatFloat >= 856) { cleanup(); return; }

	if (p2Part == "P2P1" && p2_Opponent != null) { p2_Opponent.visible = p2_Opponent.active = false; }
	if (Conductor.curBeatFloat >= 267 && p2Part == "P2P1") initialize("P2P2");
	if (Conductor.curBeatFloat >= 776 && p2Part != "P2P3") initialize("P2P3");

	motionTime += elapsed;
	if (Conductor.curBeatFloat >= 748 && Conductor.curBeatFloat < 780) {
		var p = p2Part == "P2P3" ? 1 - FlxMath.bound((Conductor.curBeatFloat - 776) / 2, 0, 1)
			: FlxMath.bound((Conductor.curBeatFloat - 748) / 28, 0, 1);
		shader_RapidCorrection.contrast = p * 0.16;
		shader_RapidCorrection.saturation = 1 + p * 0.25;
		shader_RapidCorrection.hue = p * -12;
		shader_RapidCorrection.effectMix = p * 0.65;
	}
	if (Conductor.curBeatFloat >= 840) {
		var g = FlxMath.bound((Conductor.curBeatFloat - 840) / 13, 0, 1);
		shader_GrainyBlur.iTime = motionTime;
		shader_GrainyBlur.amount = g * 1.6;
		shader_GrainyBlur.effectMix = g * 0.85;
	}

	if (p2Part != "P2P1" && p2Part != "") {
		var act = p2Part == "P2P2" ? 1.0 : 0.2;
		var dx = Math.cos(motionTime * 0.82) * act;
		var dy = Math.sin(motionTime * 1.15) * act;
		if (p2_Background != null && p2_Background.exists) p2_Background.angle = Math.sin(motionTime * 0.32) * 0.24 * act;
		if (p2_Bases.length >= 4) {
			if (p2_Bases[0] != null && p2_Crystal != null) p2_Crystal.setPosition(p2_Bases[0].x + dx * 9, p2_Bases[0].y + dy * 11);
			if (p2_Bases[1] != null && p2_GlowLine != null) p2_GlowLine.setPosition(p2_Bases[1].x + dx * 7, p2_Bases[1].y + dy * 9);
			if (p2_Bases[2] != null && p2_GlowCore != null) p2_GlowCore.setPosition(p2_Bases[2].x + dx * 8, p2_Bases[2].y + dy * 10);
			if (p2_Bases[3] != null && p2_Platform != null) {
				p2_Platform.setPosition(p2_Bases[3].x + Math.sin(motionTime * 0.46) * 5 * act, p2_Bases[3].y + Math.cos(motionTime * 0.42) * 4 * act);
				p2_Platform.angle = Math.sin((motionTime * 0.38) + 2.4) * 0.26 * act;
			}
		}
		if (p2_Thorns != null && p2_Thorns.exists) p2_Thorns.angle = Math.sin((motionTime * 0.44) + 1.2) * -0.32 * act;
		if (p2Part == "P2P2") {
			var pulse = (Math.sin(motionTime * 2.5) + 1.0) * 0.5;
			if (p2_GlowLine != null) p2_GlowLine.alpha = 0.38 + pulse * 0.12;
			if (p2_GlowCore != null) p2_GlowCore.alpha = 0.30 + pulse * 0.12;
		}
	}

	if (p2Part == "P2P2" && Conductor.curBeatFloat >= 300 && Conductor.curBeatFloat < 716)
		camGame.angle = Math.sin(motionTime * 0.65) * 0.45;
	if (p2Part == "P2P3") {
		focusImpact = Math.max(0, focusImpact - elapsed * 0.65);
		camGame.angle = Math.sin(motionTime * 1.28) * (0.75 + focusImpact * 0.7);
		if (p2_Spotlight != null) {
			var flicker = 1 + FlxG.random.float(-0.48, 0.18) * FlxMath.bound(1 - (Conductor.curBeatFloat - 780) / 12, 0, 1);
			p2_Spotlight.alpha = (0.52 + Math.sin(motionTime * 4.1) * 0.035 + focusImpact * 0.18) * flicker;
			p2_Spotlight.angle = Math.sin(motionTime * 0.68) * 0.8;
		}
	}
}

function stepHit(curStep:Int):Void {
	switch (curStep) {
		case 2176:
			if (p2Part != "P2P2" || bunnyStarted) return;
			ensureBunny();
			if (p2_Bunny == null) return;
			bunnyStarted = true;
			p2_Bunny.setPosition(-1700, -340);
			p2_Bunny.flipX = true;
			p2_Bunny.visible = true;
			p2_Bunny.playAnim("walk", true);
			FlxTween.tween(p2_Bunny, {x: 560}, getStepSeconds(160), {
				ease: FlxEase.linear,
				onComplete: function(_):Void {
					if (p2Part != "P2P2" || p2_Bunny == null) return;
					p2_Bunny.setPosition(393.5, -451);
					p2_Bunny.playAnim("turn", true);
					bunnyTurnTimer = new FlxTimer().start(getBeatSeconds(64), function(_):Void {
						if (p2Part != "P2P2" || p2_Bunny == null) return;
						p2_Bunny.playAnim("turn", true, "NONE", true);
						bunnyTurnTimer = new FlxTimer().start(getStepSeconds(16), function(_):Void {
							if (p2Part != "P2P2" || p2_Bunny == null) return;
							p2_Bunny.setPosition(560, -340);
							p2_Bunny.playAnim("walk", true);
							FlxTween.tween(p2_Bunny, {x: 2200}, getStepSeconds(144), {
								ease: FlxEase.linear,
								onComplete: function(_):Void if (p2_Bunny != null) p2_Bunny.visible = false
							});
						});
					});
				}
			});
		case 3424: if (phaseActive) cleanup();
	}
}

function beatHit(curBeat:Int):Void {
	switch (curBeat) {
		case 199:
			if (!p2P1StrumEntered) {
				p2P1StrumEntered = true;
				setStrumSkin("NOTE_assetsIRIDAPUPPETSTART", [1]);
				tweenHud(1, true, 8, false, "Animated");
			}
		case 228: warmShaders([shader_YouleanBloom, shader_GrainyBlur, shader_RapidCorrection], camGame);
		case 232: AsyncImageCache.preloadImage("stages/OrangeOverlay");
		case 244: ensureOrangeOverlay();
		case 420: AsyncImageCache.preloadImage("characters/Jeffy_Irida_Dance");
		case 450: if (phaseActive) ensureJeffyDance();
		case 496: if (p2_JeffyDance != null) { retireSprites([p2_JeffyDance]); p2_JeffyDance = null; }
		case 500: AsyncImageCache.preloadImage("stages/p2/P2_Bunny");
		case 532: if (phaseActive) ensureBunny();
		case 704: if (p2_Bunny != null && !p2_Bunny.visible) { retireSprites([p2_Bunny]); p2_Bunny = null; }
		case 735: AsyncImageCache.preloadImage("stages/p2/P2_Spotlight");
		case 766: if (phaseActive) ensureSpotlight();
		case 864:
			retireSprites([p2_Bunny, p2_JeffyDance, p2_Spotlight, p2_OrangeOverlay, p2_VortexShade, p2_EndFade]);
			p2_Bunny = p2_JeffyDance = p2_Spotlight = p2_OrangeOverlay = p2_VortexShade = p2_EndFade = null;
	}

	if (p2_Bunny != null && p2_Bunny.visible && curBeat >= 586 && curBeat < 648 && curBeat % 2 == 0)
		p2_Bunny.playAnim(curBeat % 4 == 0 ? "bopLeft" : "bopRight", true);
	if (p2_JeffyDance != null && p2_JeffyDance.visible && curBeat % 2 == 0) {
		var danceAnim = p2_JeffyDance.animation.getByName("dance");
		if (danceAnim != null) danceAnim.frameRate = danceAnim.numFrames / getBeatSeconds(2);
		p2_JeffyDance.playAnim("dance", true);
	}

	switch (curBeat) {
		case 204: initialize("P2P1");
		case 208: if (p2_Opponent != null) p2_Opponent.visible = p2_Opponent.active = false;
		case 216:
			if (p2_Player != null) {
				var pos = p2_Player.getCameraPosition();
				FlxTween.cancelTweensOf(camGame.scroll);
				FlxTween.tween(camGame.scroll, {x: pos.x - camGame.width * 0.5 + 110, y: pos.y - camGame.height * 0.5 + 30}, getBeatSeconds(32), {ease: FlxEase.sineInOut});
				pos.put();
			}
		case 265: tweenOverlay(1, 1, 8, false, FlxEase.sineIn);
		case 267: initialize("P2P2");
		case 271: if (FlxG.save.data.iridaCutscenes != false) tweenHud(1, false, 12, false, "Fade");
		case 460:
			ensureJeffyDance();
			if (p2_JeffyDance != null && p2_Opponent != null && p2_Opponent.exists) {
				p2_JeffyDance.playAnim("dance", true);
				var sc = p2_Opponent.scale.y * 1.06;
				p2_JeffyDance.scale.set(sc, sc);
				p2_JeffyDance.updateHitbox();
				p2_JeffyDance.setPosition(p2_Opponent.x + (p2_Opponent.width - p2_JeffyDance.width) * 0.5 + 100, p2_Opponent.y + p2_Opponent.height - p2_JeffyDance.height);
				p2_JeffyDance.scrollFactor.copyFrom(p2_Opponent.scrollFactor);
				p2_JeffyDance.flipX = p2_Opponent.flipX;
				p2_JeffyDance.visible = true;
				p2_Opponent.visible = false;
				setCharacterShadows(p2_JeffyDance, p2_Player);
			}
		case 492:
			if (p2_JeffyDance != null) p2_JeffyDance.visible = false;
			if (p2_Opponent != null && p2_Opponent.exists) {
				p2_Opponent.visible = true;
				setCharacterShadows(p2_Opponent, p2_Player);
			}
		case 536, 552:
			if (p2Part == "P2P2") {
				FlxTween.tween(camGame, {angle: 0}, getBeatSeconds(2), {ease: FlxEase.backOut});
				stage.stageScript.call("setVortexSpeed", [0.42]);
			}
		case 716:
			stage.stageScript.call("setVortexSpeed", [0.2]);
			FlxTween.tween(camGame, {angle: 0, zoom: Math.max(0.58, defaultCamZoom - 0.015)}, getBeatSeconds(8), {ease: FlxEase.sineInOut});
		case 744: tweenOverlay(0, 0.16, 16, false, FlxEase.sineIn);
		case 748:
			tweenOverlay(0, 0, 4, false, FlxEase.quadOut);
			addCamShader(camGame, shader_RapidCorrection);
			stage.stageScript.call("setVortexSpeed", [1.35]);
		case 776: initialize("P2P3");
		case 778: stage.stageScript.call("setVortexSpeed", [0.14]); camGame.removeShader(shader_RapidCorrection);
		case 780:
			ensureSpotlight();
			if (p2Part == "P2P3" && p2_Spotlight != null) {
				p2_Spotlight.visible = true; p2_Spotlight.y = -1020; p2_Spotlight.alpha = 0;
				FlxTween.tween(p2_Spotlight, {y: -650, alpha: 0.56}, getBeatSeconds(2), {ease: FlxEase.sineOut});
			}
		case 840:
			addCamShader(camGame, shader_GrainyBlur);
			if (p2_EndFade != null) {
				p2_EndFade.visible = true; remove(p2_EndFade, true); add(p2_EndFade);
				FlxTween.tween(p2_EndFade, {alpha: 1}, getBeatSeconds(13), {ease: FlxEase.sineIn});
			}
	}

	if (curBeat >= 748 && curBeat < 776 && p2Part == "P2P2") {
		if (curBeat % 4 == 0) {
			focusImpact = 0.4;
			FlxTween.cancelTweensOf(camGame, ["angle"]);
			camGame.angle = curBeat % 8 == 0 ? -0.7 : 0.7;
			FlxTween.tween(camGame, {angle: 0}, getBeatSeconds(2), {ease: FlxEase.sineOut});
			if (Options.camZoomOnBeat) camGame.zoom += 0.012;
		}
	}
	if (p2Part == "P2P2") focusImpact = Math.min(1, focusImpact + 0.12);
}

function onNoteHit(event):Void {
	if (event != null && event.note != null && p2_JeffyDance != null && p2_JeffyDance.visible && event.note.strumLine == strumLines.members[0])
		event.cancelAnim();
	if (p2Part == "P2P3" && event != null && event.note != null && !event.note.isSustainNote && event.player && Conductor.getTimeInBeats(event.note.strumTime) >= 776)
		focusImpact = 1.0;
}

function onNoteCreation(event):Void {
	if (event == null || event.note == null) return;
	var b = Conductor.getTimeInBeats(event.note.strumTime);
	if (b < 204 || b >= 856) return;
	event.noteSprite = "game/notes/" + (b < 267 ? "NOTE_assetsIRIDAPUPPETSTART" : "NOTE_assetsIRIDA");
	event.note.splash = b < 267 ? "NOTE_splashesIRIDAPUPPETSTART" : "NOTE_splashesIRIDA";
}

function onEvent(event):Void {
	if (phaseActive && Conductor.curBeatFloat >= 776 && Conductor.curBeatFloat < 856 && event.event.name == "Camera Movement")
		event.cancel();
}

function initialize(part:String = "P2P1"):Void {
	if (p2_EndFade == null) {
		p2_EndFade = new FunkinSprite().makeSolid(FlxG.width, FlxG.height, FlxColor.BLACK);
		p2_EndFade.camera = camGame; p2_EndFade.scrollFactor.set(); p2_EndFade.zoomFactor = 0; p2_EndFade.alpha = 0; p2_EndFade.visible = false;
		add(p2_EndFade);
	}

	if (!phaseActive) {
		p2_Opponent = getCharacter(0, "Jeffy_Irida");
		if (!oppOffsetApplied && p2_Opponent != null) { p2_Opponent.x -= 25; oppOffsetApplied = true; }
		p2_Player = getCharacter(1, "Marvin_Irida.Void");
		phaseActive = true; p2Part = "P2P1"; introPlayed = bunnyStarted = false; focusImpact = motionTime = 0;
		p2_Opponent.visible = p2_Opponent.active = false;
		p2_Opponent.alpha = 1;
		iconP2.setIcon(p2_Opponent.getIcon()); iconP1.setIcon(p2_Player.getIcon());
		cleanupPresentation(false, false, false, p2P1StrumEntered);
		if (p2P1StrumEntered) tweenHud(0, false, 0, true, "Fade");
		stage.stageScript.call("setPhase", [""]);
		applyStyle("P2P1");

		camGame.bgColor = FlxColor.BLACK; camGame.filters = [];
		if (!p2P1StrumEntered) {
			p2P1StrumEntered = true;
			tweenHud(1, true, 8, false, "Animated");
		}
		p2_Player.alpha = 0;
		FlxTween.tween(p2_Player, {alpha: 1}, getBeatSeconds(4), {ease: FlxEase.sineInOut});
		var pos = p2_Player.getCameraPosition();
		camGame.followEnabled = false; curCameraTarget = -1;
		camFollow.setPosition(pos.x, pos.y);
		camGame.scroll.set(pos.x - camGame.width * 0.5 - 160, pos.y - camGame.height * 0.5 - 230);
		camGame.zoom = defaultCamZoom = 0.84;
		FlxTween.tween(camGame, {zoom: 0.76}, getBeatSeconds(12), {ease: FlxEase.sineInOut, onUpdate: function(_) defaultCamZoom = camGame.zoom});
		FlxTween.tween(camGame.scroll, {x: pos.x - camGame.width * 0.5, y: pos.y - camGame.height * 0.5}, getBeatSeconds(12), {ease: FlxEase.sineInOut});
		pos.put();
	}
	if (!phaseActive) return;

	if (part != "P2P1" && p2Part == "P2P1") {
		setOverlay(1, 1, false);
		p2Part = "P2P2";
		p2_Opponent = getCharacter(0, "Jeffy_Irida");
		p2_Player = getCharacter(1, "Marvin_Irida");
		p2_Opponent.alpha = p2_Player.alpha = 1;
		if (iconP2 != null) iconP2.setIcon(p2_Opponent.getIcon());
		if (iconP1 != null) iconP1.setIcon(p2_Player.getIcon());
		stage.stageScript.call("setPhase", ["P2"]);
		bindP2Stage();
		resetStageAppearance();
		ensureOrangeOverlay();
		if (p2_VortexShade == null && p2_Spiral != null) {
			p2_VortexShade = new FlxSprite(-2345, -2130).makeSolid(6000, 4600, FlxColor.BLACK);
			p2_VortexShade.scrollFactor.copyFrom(p2_Spiral.scrollFactor);
			p2_VortexShade.blend = BlendMode.MULTIPLY; p2_VortexShade.alpha = 0; p2_VortexShade.visible = false;
			insert(members.indexOf(p2_Spiral) + 1, p2_VortexShade);
		}
		applyStyle("P2");
		camGame.followEnabled = true; curCameraTarget = 1;
		setCharacterShadows(p2_Opponent, p2_Player);
		FlxTween.cancelTweensOf(camGame.scroll);
		camGame.filters = []; addCamShader(camGame, shader_YouleanBloom);
		if (p2_OrangeOverlay != null) p2_OrangeOverlay.visible = true;
	}

	if (part != "P2P1" && !introPlayed) {
		introPlayed = true;
		if (Conductor.curBeatFloat < 299.5 && FlxG.save.data.iridaCutscenes != false) playCutscene("P2 Intro");
		else { setOverlay(1, 0, false); setHud(true); }
	}
	if (part != "P2P3" || p2Part == "P2P3") return;

	p2Part = "P2P3"; focusImpact = 0; stopBunny();
	p2_Opponent.visible = p2_Opponent.active = true; p2_Opponent.alpha = 1;
	cancelCamTweens(["cameraMovement"]);
	var mpos = p2_Player.getCameraPosition();
	camGame.followEnabled = false; curCameraTarget = -1;
	camFollow.setPosition(mpos.x, mpos.y);
	FlxTween.tween(camGame.scroll, {x: mpos.x - camGame.width * 0.5, y: mpos.y - camGame.height * 0.5}, getBeatSeconds(2), {ease: FlxEase.sineInOut});
	FlxTween.tween(camGame, {zoom: 0.64}, getBeatSeconds(64), {ease: FlxEase.sineIn, onUpdate: function(_):Void defaultCamZoom = camGame.zoom});
	mpos.put();

	var d4 = getBeatSeconds(4);
	for (s in p2_StageSprites) if (s != null && s != p2_Spiral && s.exists) FlxTween.color(s, d4, s.color, 0xFF352545, {ease: FlxEase.sineInOut});
	FlxTween.color(p2_Opponent, d4, p2_Opponent.color, 0xFF352545, {ease: FlxEase.sineInOut});
	if (p2_Spiral != null && p2_Spiral.exists) FlxTween.tween(p2_Spiral, {alpha: 0.45}, d4, {ease: FlxEase.sineInOut});
	if (p2_GlowLine != null && p2_GlowLine.exists) FlxTween.tween(p2_GlowLine, {alpha: 0.11}, d4, {ease: FlxEase.sineInOut});
	if (p2_GlowCore != null && p2_GlowCore.exists) FlxTween.tween(p2_GlowCore, {alpha: 0.08}, d4, {ease: FlxEase.sineInOut});
	if (p2_VortexShade != null) { p2_VortexShade.visible = true; FlxTween.tween(p2_VortexShade, {alpha: 0.35}, d4, {ease: FlxEase.sineInOut}); }
	if (Conductor.curBeatFloat >= 780) {
		ensureSpotlight();
		if (p2_Spotlight != null) { p2_Spotlight.visible = true; p2_Spotlight.y = -650; p2_Spotlight.alpha = 0.56; }
	}
}

function cleanup():Void {
	if (p2_JeffyDance != null) p2_JeffyDance.visible = false;
	if (!phaseActive) return;

	phaseActive = false; p2Part = ""; introPlayed = bunnyStarted = p2P1StrumEntered = false;
	if (p2_EndFade != null) { FlxTween.cancelTweensOf(p2_EndFade); p2_EndFade.visible = false; p2_EndFade.alpha = 0; }
	camGame.angle = 0;
	stage.stageScript.call("setVortexSpeed", [0.42]);
	for (sh in [shader_YouleanBloom, shader_RapidCorrection, shader_GrainyBlur]) if (sh != null) camGame.removeShader(sh);
	if (shader_GrainyBlur != null) { shader_GrainyBlur.amount = 0; shader_GrainyBlur.effectMix = 0; }
	if (p2_OrangeOverlay != null) p2_OrangeOverlay.visible = false;
	if (p2_VortexShade != null) { FlxTween.cancelTweensOf(p2_VortexShade); p2_VortexShade.visible = false; p2_VortexShade.alpha = 0; }
	stopBunny();
	resetStageAppearance();
	if (p2_Spotlight != null) { p2_Spotlight.visible = false; p2_Spotlight.alpha = 0; }
	if (oppOffsetApplied && p2_Opponent != null && p2_Opponent.exists) { p2_Opponent.x += 25; oppOffsetApplied = false; }
	else oppOffsetApplied = false;
	hideChars([p2_Opponent, p2_Player]);
	for (c in [p2_Opponent, p2_Player]) if (c != null && c.exists) c.alpha = 1;
	if (Conductor.curBeatFloat >= 856) {
		retireSprites([p2_Bunny, p2_JeffyDance, p2_Spotlight, p2_OrangeOverlay, p2_VortexShade, p2_EndFade]);
		p2_Bunny = p2_JeffyDance = p2_Spotlight = p2_OrangeOverlay = p2_VortexShade = p2_EndFade = null;
	}
	stage.stageScript.call("setPhase", ["", "P2"]);
}

function resetStageAppearance():Void {
	for (s in p2_StageSprites) {
		if (s == null || !s.exists) continue;
		FlxTween.cancelTweensOf(s);
		s.color = FlxColor.WHITE; s.angle = 0; s.alpha = 1;
	}
	for (b in p2_Bases) if (b != null && b.s.exists) b.s.setPosition(b.x, b.y);
	if (p2_Spiral != null && p2_Spiral.exists) p2_Spiral.alpha = 0.64;
	if (p2_GlowLine != null && p2_GlowLine.exists) p2_GlowLine.alpha = 0.42;
	if (p2_GlowCore != null && p2_GlowCore.exists) p2_GlowCore.alpha = 0.34;
}

function stopBunny():Void {
	if (p2_Bunny == null) return;
	if (bunnyTurnTimer != null) bunnyTurnTimer.cancel();
	bunnyTurnTimer = null;
	FlxTween.cancelTweensOf(p2_Bunny);
	p2_Bunny.visible = false;
}
