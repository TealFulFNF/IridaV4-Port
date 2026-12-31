import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.util.FlxTimer;

var phaseActive:Bool = false;
var opponentCharacter:Character = null;
var playerCharacter:Character = null;

var p1_Portal:FlxSprite = null;
var p1_Background:FlxSprite = null;
var p1_Thorns:FlxSprite = null;
var p1_Platform:FlxSprite = null;
var titlecardSprite:FlxSprite = null;

var shader_StarGlowStreaks:CustomShader = null;
var shader_BokehBlur:CustomShader = null;
var shader_GaussianGlow:CustomShader = null;
var shader_ColorCorrection:CustomShader = null;
var shader_YouleanBloom:CustomShader = null;
var shader_Cathode:CustomShader = null;
var shader_LinearBlur:CustomShader = null;
var activeShaderMask:Int = -1;
var lastWakeLevel:Float = -1.0;

var blastStartStep:Float = 0.0;
var blastDurationSteps:Float = 1.0;
var blastChargeStartStep:Float = 0.0;
var blastChargeDurationSteps:Float = 1.0;
var blastCharging:Bool = false;
var wakeLevel:Float = 0.0;

var motionAmount:Float = 0.45;
var motionTime:Float = 0.0;
var oppBase = {x: 0.0, y: 0.0};
var plrBase = {x: 0.0, y: 0.0};
var platformPivot = {x: 0.0, y: 0.0};

function bindP1Stage():Void {
	if (stage == null) return;
	p1_Portal = stage.getSprite("p1_Portal");
	p1_Background = stage.getSprite("p1_Background");
	p1_Thorns = stage.getSprite("p1_Thorns");
	p1_Platform = stage.getSprite("p1_Platform");
	for (s in [p1_Portal, p1_Background, p1_Thorns, p1_Platform])
		if (s != null) s.origin.set(s.frameWidth * 0.5, s.frameHeight * 0.5);
	if (p1_Portal != null) p1_Portal.scale.set(1.22, 1.22);
}

function postCreate():Void {
	bindP1Stage();
	shader_LinearBlur = makeShader("ZGE_Dubswitcher Linear Blur", {effectMix: 0.10, additive: 0.0, bias: 0.5, blurScale: 0.025, blurAngle: 0.68, refraction: 0.1, sampleCount: 17.0});
	shader_StarGlowStreaks = makeShader("ZGE_Star Glow Streaks (Bloom)", {rangeControl: 0.78, thresholdControl: 0.68, brightnessControl: 0.56, effectAlpha: 1.0});
	shader_BokehBlur = makeShader("ZGE_Bokeh Blur", {factorControl: 0.4, radiusControl: 0.54, effectMix: 0.0});
	shader_GaussianGlow = makeShader("ZGE_Gaussian Glow", {thresholdControl: 0.5, intensityControl: 0.22, blurSizeControl: 1.0, effectMix: 0.0});
	shader_ColorCorrection = makeShader("ZGE_Youlean Color Correction", {hue: 0.0, colorValue: 1.0, effectMix: 1.0});
	shader_YouleanBloom = makeShader("ZGE_Youlean Bloom", {zgeMode: 0.0, amount: 0.55, threshold: 0.08, radius: 1.3, gamma: 0.4, opacity: 1.0, radiusMultiplier: 10.0, effectMix: 1.0});
	shader_Cathode = makeShader("cathode8", {distortion: 0.0});

	if (Conductor.curStepFloat >= 496 && Conductor.curStepFloat < 816) initialize();
}

function ensureTitlecard():Void {
	if (titlecardSprite != null) return;
	titlecardSprite = new FlxSprite().loadGraphic(Paths.image("titlecard"));
	var sc = Math.min(FlxG.width / titlecardSprite.width, FlxG.height / titlecardSprite.height) * 0.66;
	titlecardSprite.setGraphicSize(Std.int(titlecardSprite.width * sc), Std.int(titlecardSprite.height * sc));
	titlecardSprite.updateHitbox();
	titlecardSprite.screenCenter();
	titlecardSprite.scrollFactor.set();
	titlecardSprite.camera = camHUD;
	titlecardSprite.antialiasing = true;
	titlecardSprite.alpha = 0;
	titlecardSprite.visible = false;
	insert(0, titlecardSprite);
	warmSprite(titlecardSprite, camHUD);
}

function beatHit(curBeat:Int):Void {
	switch (curBeat) {
		case 116:
			warmShaders([shader_StarGlowStreaks, shader_BokehBlur, shader_GaussianGlow, shader_ColorCorrection, shader_YouleanBloom, shader_Cathode, shader_LinearBlur], camGame);
		case 118: ensureTitlecard();
		case 119: warmStyleAssets("default" + (Options.downscroll ? "-downscroll" : ""), "default", "NOTE_splashesIRIDA");
	}
}

function update(elapsed:Float):Void {
	if (!phaseActive && Conductor.curStepFloat >= 496 && Conductor.curStepFloat < 816) initialize();
	if (!phaseActive) return;
	if (Conductor.curStepFloat < 496 || Conductor.curStepFloat >= 816) { cleanup(); return; }

	motionTime += elapsed;
	updateEnvironment();

	var tiltProgress = FlxMath.bound((Conductor.curStepFloat - 496) / 256, 0.0, 1.0);
	var cameraTiltStrength = FlxMath.lerp(5.2, 0.8, FlxEase.sineIn(tiltProgress));
	var cameraRiseProgress = FlxMath.bound((Conductor.curStepFloat - 736) / 28, 0.0, 1.0);
	camGame.angle = (Math.sin(motionTime * 0.34) * cameraTiltStrength) - 2.4 * FlxEase.quadIn(cameraRiseProgress);

	if (p1_Portal != null) p1_Portal.angle += elapsed * FlxMath.lerp(4.5, 9.5, motionAmount);
	if (p1_Background != null) p1_Background.angle = Math.sin((motionTime * 0.62) + 0.45) * 2.2 * motionAmount;
	var platformTilt = Math.sin((motionTime * 0.34) + 3.10) * 2.5 * motionAmount;
	if (p1_Thorns != null) p1_Thorns.angle = platformTilt * 2.25;
	if (p1_Platform != null) p1_Platform.angle = platformTilt;
	var tiltCos = Math.cos(platformTilt * Math.PI / 180.0);
	var tiltSin = Math.sin(platformTilt * Math.PI / 180.0);
	for (i in 0...2) {
		var ch = i == 0 ? opponentCharacter : playerCharacter;
		var b = i == 0 ? oppBase : plrBase;
		var ox = b.x + ch.width * 0.5 - platformPivot.x;
		var oy = b.y + ch.height * 0.5 - platformPivot.y;
		ch.setPosition(
			platformPivot.x + ox * tiltCos - oy * tiltSin - ch.width * 0.5,
			platformPivot.y + ox * tiltSin + oy * tiltCos - ch.height * 0.5
		);
		ch.angle = platformTilt;
	}
}

function stepHit(curStep:Int):Void {
	if (!phaseActive) return;
	switch (curStep) {
		case 622, 654, 686:
			blastCharging = true;
			blastChargeStartStep = Conductor.curStepFloat;
			blastChargeDurationSteps = 2.0;
			updateEnvironment();
		case 624: triggerBlast(1 / 3, 32);
		case 656: triggerBlast(2 / 3, 32);
		case 688: triggerBlast(1, 32);
		case 752: tweenOverlay(0, 1, 12, false, FlxEase.sineInOut);
		case 772: tweenHud(-1, false, 12, true, "Fade");
		case 816: cleanup();
	}
}

function onNoteCreation(event):Void {
	if (event == null || event.note == null) return;
	var s = Conductor.getStepForTime(event.note.strumTime);
	if (s < 496 || s >= 816) return;
	event.noteSprite = "game/notes/default";
	event.note.splash = "NOTE_splashesIRIDA";
}

function initialize():Void {
	if (phaseActive || strumLines == null) return;
	stage.stageScript.call("setPhase", ["P1"]);
	bindP1Stage();
	opponentCharacter = getCharacter(0, "Jeffy_Puppet");
	playerCharacter = getCharacter(1, "Marvin_Puppet");
	if (opponentCharacter == null || playerCharacter == null) return;

	oppBase.x = opponentCharacter.x; oppBase.y = opponentCharacter.y;
	plrBase.x = playerCharacter.x; plrBase.y = playerCharacter.y;
	if (p1_Platform != null) {
		platformPivot.x = p1_Platform.x + p1_Platform.width * 0.5;
		platformPivot.y = p1_Platform.y + p1_Platform.height * 0.5;
	}

	opponentCharacter.angle = playerCharacter.angle = 0.0;
	phaseActive = true;
	setCharacterShadows(opponentCharacter, playerCharacter);
	wakeLevel = Conductor.curStepFloat >= 692 ? 1.0 : (Conductor.curStepFloat >= 656 ? 2 / 3 : (Conductor.curStepFloat >= 624 ? 1 / 3 : 0.0));
	lastWakeLevel = -1.0;
	blastDurationSteps = 1.0;
	blastStartStep = Conductor.curStepFloat - blastDurationSteps;
	blastCharging = false;
	motionTime = 0.0;
	activeShaderMask = -1;

	if (iconP2 != null) iconP2.setIcon(opponentCharacter.getIcon());
	if (iconP1 != null) iconP1.setIcon(playerCharacter.getIcon());

	camGame.angle = 0.0;
	camGame.alpha = 1.0;
	camGame.fade(FlxColor.BLACK, 0.0, true);
	applyStyle("P1");
	setOverlay(0, 0, true);

	if (Conductor.curStepFloat <= 500) {
		ensureTitlecard();
		titlecardSprite.visible = true;
		FlxTween.cancelTweensOf(titlecardSprite);
		var travel = getStepSeconds(8.0);
		var hold = getStepSeconds(16.0);
		titlecardSprite.x = -titlecardSprite.width - 40.0;
		titlecardSprite.alpha = 1.0;
		FlxTween.tween(titlecardSprite, {x: (FlxG.width - titlecardSprite.width) * 0.5}, travel, {
			ease: FlxEase.quartOut,
			onComplete: function(_):Void new FlxTimer().start(hold, function(_):Void {
				if (titlecardSprite == null) return;
				FlxTween.tween(titlecardSprite, {x: FlxG.width + 40.0}, travel, {
					ease: FlxEase.quartIn,
					onComplete: function(_):Void if (titlecardSprite != null) { retireSprites([titlecardSprite]); titlecardSprite = null; }
				});
			})
		});
		if (Options.flashingMenu)
			for (camFlash in [camGame, camHUD, camNotes])
				if (camFlash != null) camFlash.flash(FlxColor.WHITE, getBeatSeconds(2.0));
	}
	updateEnvironment();
}

function cleanup():Void {
	if (!phaseActive) return;
	phaseActive = false;
	activeShaderMask = -1;
	camGame.alpha = 1.0;
	camGame.angle = 0.0;
	for (shader in [shader_StarGlowStreaks, shader_BokehBlur, shader_GaussianGlow, shader_ColorCorrection, shader_YouleanBloom, shader_Cathode, shader_LinearBlur])
		if (shader != null) camGame.removeShader(shader);
	stage.stageScript.call("setPhase", ["", "P1"]);
	hideChars([opponentCharacter, playerCharacter]);
	setOverlay(0, 0, true);
	if (titlecardSprite != null) { retireSprites([titlecardSprite]); titlecardSprite = null; }

	for (s in [p1_Portal, p1_Background, p1_Thorns, p1_Platform])
		if (s != null && s.exists) { s.angle = 0.0; s.alpha = 1.0; }
	if (opponentCharacter != null && opponentCharacter.exists) { opponentCharacter.angle = 0.0; opponentCharacter.setPosition(oppBase.x, oppBase.y); }
	if (playerCharacter != null && playerCharacter.exists) { playerCharacter.angle = 0.0; playerCharacter.setPosition(plrBase.x, plrBase.y); }
}

function updateEnvironment():Void {
	var progress = FlxMath.bound((Conductor.curStepFloat - blastStartStep) / Math.max(0.001, blastDurationSteps), 0.0, 1.0);
	var blastMix = 1.0 - FlxEase.sineIn(progress);
	if (blastCharging) {
		var chargeProgress = FlxMath.bound((Conductor.curStepFloat - blastChargeStartStep) / Math.max(0.001, blastChargeDurationSteps), 0.0, 1.0);
		blastMix = Math.max(blastMix, FlxEase.cubeIn(chargeProgress));
	}
	blastMix *= 0.95;
	var glowMix = wakeLevel > 0.0 ? Math.max(blastMix, 0.14) : blastMix;

	var mask = (wakeLevel < 0.999 ? 1 : 0) | (blastMix > 0.001 ? 2 : 0) | (glowMix > 0.001 ? 4 : 0);
	if (mask != activeShaderMask) {
		activeShaderMask = mask;
		camGame.filters = [];
		if ((mask & 1) != 0) addCamShader(camGame, shader_StarGlowStreaks);
		if ((mask & 2) != 0) addCamShader(camGame, shader_BokehBlur);
		if ((mask & 4) != 0) addCamShader(camGame, shader_GaussianGlow);
		addCamShader(camGame, shader_ColorCorrection);
		addCamShader(camGame, shader_YouleanBloom);
		addCamShader(camGame, shader_Cathode);
		addCamShader(camGame, shader_LinearBlur);
	}

	if ((mask & 2) != 0) {
		shader_BokehBlur.effectMix = blastMix;
		shader_BokehBlur.factorControl = FlxMath.lerp(0.06, 0.40, blastMix);
		shader_BokehBlur.radiusControl = FlxMath.lerp(0.08, 0.54, blastMix);
	}
	if ((mask & 4) != 0) shader_GaussianGlow.effectMix = glowMix;

	if (wakeLevel != lastWakeLevel) {
		lastWakeLevel = wakeLevel;
		motionAmount = FlxMath.lerp(0.45, 1.0, wakeLevel);
		shader_StarGlowStreaks.effectAlpha = wakeLevel;
		shader_ColorCorrection.brightness = FlxMath.lerp(-0.10, 0.0, wakeLevel);
		shader_ColorCorrection.contrast = FlxMath.lerp(0.06, 0.0, wakeLevel);
		shader_ColorCorrection.gamma = FlxMath.lerp(0.68, 1.0, wakeLevel);
		shader_ColorCorrection.saturation = FlxMath.lerp(0.70, 1.0, wakeLevel);
		if (p1_Portal != null) p1_Portal.alpha = 1.0;
		if (p1_Background != null) p1_Background.alpha = FlxMath.lerp(0.72, 1.0, wakeLevel);
		if (p1_Thorns != null) p1_Thorns.alpha = FlxMath.lerp(0.82, 1.0, wakeLevel);
		if (p1_Platform != null) p1_Platform.alpha = FlxMath.lerp(0.88, 1.0, wakeLevel);
	}
}

function triggerBlast(amount:Float, decaySteps:Float):Void {
	if (!phaseActive) return;
	blastCharging = false;
	wakeLevel = Math.max(wakeLevel, FlxMath.bound(amount, 0.0, 1.0));
	blastStartStep = Conductor.curStepFloat;
	blastDurationSteps = Math.max(0.001, decaySteps);
	updateEnvironment();
}
