import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxStringUtil;

PauseSubState.script = "data/scripts/pause";
playCutscenes = FlxG.save.data.iridaCutscenes != false;

public var camNotes:HudCamera = new HudCamera();
var healthBarFrame:FunkinSprite = new FunkinSprite();

var currentHudStyle:String = "default";
var currentBarPath:String = "";
var healthBarHomeY:Float = 0.0;
var displayedHealth = {value: 1.0};
var healthColors = {opponent: 0, player: 0, style: ""};

var iconScaleMultiplier:Float = 0.78;
var iconAnchorY:Float = 0;
var iconMotionY = [{y: 0.0}, {y: 0.0}];

var songTimeText:FunkinText;
var songTimeBackdrop:FunkinText;
var lastTimerSec:Int = -1;
var lastHudTexts:Array<String> = ["", "", ""];
var hudAnimationTime:Float = 0.0;

var shader_HealthRainbow:CustomShader;
var shader_HealthRainbowText:CustomShader;
var hudTextItems:Array<FunkinText> = [];
var hudShadowShaders:Array<CustomShader> = [];
var hudShadowActive:Bool = false;
var hudTransitionEntries:Array<Dynamic> = [];

var receptorHomeOffsets:Array<Array<Float>> = [];
var laneSkins:Array<String> = ["", ""];
var noteFadeStates = [{alpha: 1.0}, {alpha: 1.0}];
var fadedNotes:Array<Note> = [];

var HUD_STYLES:Dynamic = {
	p0: {asset: "BAR_assetsIRIDAPUPPETSTART"},
	irida: {asset: "BAR_assetsIRIDA", text: 0xFFA21456},
	animated: {asset: "BAR_assetsCartoon", downscroll: false, width: 1020.0, barLift: 82.0, mx: 1.35, my: 2.35, mLift: 12.0, icon: 0.74, text: 0xFFFF8A54},
	cartoon_evil: {asset: "BAR_assetsCartoonEvil", downscroll: false, width: 1040.0, barLift: 82.0, mx: 1.32, my: 2.0, mLift: 12.0, icon: 0.70, text: 0xFFFFFFFF, title: 0xFFFFFFFF},
	piano: {asset: "BAR_assetsPiano", my: 1.45, text: 0xFF56189A, title: 0xFFFFFFFF},
	beast: {asset: "BAR_assetsBeast", downscroll: false, animated: true, width: 1120.0, barLift: 195.0, mx: 1.38, my: 1.45, mLift: 42.0, text: 0xFFFFFFFF, title: 0xFFFFFFFF}
};

function postCreate():Void {
	FlxG.cameras.insert(camNotes, 1, false).bgColor = FlxColor.TRANSPARENT;
	camNotes.downscroll = Options.downscroll;
	if (strumLines != null && strumLines.members.length >= 2)
		strumLines.members[0].camera = strumLines.members[1].camera = camNotes;

	iconP1.scrollFactor.set(1, 1);
	iconP2.scrollFactor.set(1, 1);
	updateIconPositions = () -> {
		var beastStyle = currentHudStyle == "beast";
		var inP4 = Conductor.curBeatFloat >= 1064 && Conductor.curBeatFloat < 1206;
		for (i in 0...2) {
			var icon = i == 0 ? iconP2 : iconP1;
			var cx = healthBarFrame.x + healthBarFrame.width * (i == 0 ? 0.09 : 0.91) - (beastStyle ? 3 : 0);
			if (currentHudStyle == "animated" && i == 0) cx -= 12;
			if (inP4) cx += i == 0 ? -12 : 12;
			var cy = iconAnchorY + (beastStyle ? (i == 0 ? 2 : 42) : 0) + iconMotionY[i].y;
			icon.setPosition(
				cx + icon.offset.x - icon.origin.x * (1 - icon.scale.x) - icon.frameWidth * icon.scale.x * 0.5,
				cy + icon.offset.y - icon.origin.y * (1 - icon.scale.y) - icon.frameHeight * icon.scale.y * 0.5
			);
		}
		iconP1.health = healthBar.percent / 100;
		iconP2.health = 1 - healthBar.percent / 100;
	};

	var getIconScale = function(isP1:Bool):Float {
		var base = (isP1 ? iconP1 : iconP2).defaultScale * iconScaleMultiplier;
		return isP1 && currentHudStyle == "animated" && iconP1.health < 0.2 ? base * 0.85 : base;
	};
	iconP1.bump = iconP2.bump = () -> {
		var ps = getIconScale(true) * 1.2;
		var os = getIconScale(false) * 1.2;
		iconP1.scale.set(ps, ps);
		iconP2.scale.set(os, os);
		iconP1.updateHitbox();
		iconP2.updateHitbox();
	};
	iconP1.updateBump = iconP2.updateBump = () -> {
		var ps = getIconScale(true);
		var os = getIconScale(false);
		iconP1.scale.set(CoolUtil.fpsLerp(iconP1.scale.x, ps, 0.11), CoolUtil.fpsLerp(iconP1.scale.y, ps, 0.11));
		iconP2.scale.set(CoolUtil.fpsLerp(iconP2.scale.x, os, 0.11), CoolUtil.fpsLerp(iconP2.scale.y, os, 0.11));
		iconP1.updateHitbox();
		iconP2.updateHitbox();
	};

	hudTextItems = [scoreTxt, accuracyTxt, missesTxt];
	if (FlxG.save.data.iridaTimer == true) {
		var initialTime = FlxStringUtil.formatTime(inst.length / 1000, false);
		songTimeText = new FunkinText(0, 0, FlxG.width, initialTime, 60, false);
		songTimeBackdrop = new FunkinText(0, 0, FlxG.width, initialTime, 40, false);
		hudTextItems.push(songTimeText);
		hudTextItems.push(songTimeBackdrop);
	}

	for (hudText in hudTextItems) {
		var isTimer = hudText == songTimeText || hudText == songTimeBackdrop;
		hudText.setFormat(
			Paths.font("SuperMario256.ttf"), isTimer ? 70 : 20, 0xFF8B0000,
			isTimer ? "center" : hudText.alignment, FlxTextBorderStyle.OUTLINE
		);
		hudText.antialiasing = Options.antialiasing;
		if (!isTimer) hudText.fieldWidth *= 1.2;
		hudText.y = isTimer ? 77 : 668;
		hudText.screenCenter(FlxAxes.X);
		hudText.scrollFactor.set(1, 1);
	}
	accuracyTxt.removeFormat(accFormat);

	if (songTimeText != null) {
		songTimeText.scrollFactor.set();
		songTimeBackdrop.scrollFactor.set();
		songTimeText.x = songTimeBackdrop.x = 0;
		insert(0, songTimeText).camera = camNotes;
		insert(0, songTimeBackdrop).camera = camNotes;
		songTimeBackdrop.scale.set(1.05, 1.05);
	}

	remove(healthBarBG);
	var barIdx = members.indexOf(healthBar);
	insert((barIdx < 0 ? members.length - 1 : barIdx) + 1, healthBarFrame).camera = camHUD;
	healthBar.setParent(displayedHealth, "value");
	healthBar.setRange(0, maxHealth);
	healthBar.continuous = true;
	healthBar.numDivisions = 1000;
	shader_HealthRainbow = new CustomShader("#HealthRainbow");
	shader_HealthRainbow.phase = 0;
	shader_HealthRainbow.boundary = 1;
	shader_HealthRainbow.preserveOutline = 0;
	shader_HealthRainbowText = new CustomShader("#HealthRainbow");
	shader_HealthRainbowText.phase = 0;
	shader_HealthRainbowText.boundary = 1;
	shader_HealthRainbowText.preserveOutline = 1;
	healthBar.scrollFactor.set(1, 1);
	healthBarHomeY = healthBar.y > FlxG.height * 0.35 ? healthBar.y : FlxG.height * 0.9 + 4;
	healthBarFrame.antialiasing = Options.antialiasing;

	if (Options.gameplayShaders) {
		for (camTarget in [camHUD, camNotes]) {
			var sh = new CustomShader("#vibe");
			sh.uRadius = 15.0;
			sh.uStrength = 0.85;
			sh.uOffset = [0.0, 0.0];
			sh.uColor = [0.0, 0.0, 0.0];
			hudShadowShaders.push(sh);
			camTarget.addShader(sh);
		}
		hudShadowActive = true;
	}

	setHudStyle("default");
	updateIconPositions();

	if (PlayState.SONG.meta.name.toLowerCase() == "irida") {
		var styleId = if (Conductor.curStepFloat < 496) "P0"
			else if (Conductor.curBeatFloat < 204) "P1"
			else if (Conductor.curBeatFloat < 860) "P2"
			else if (Conductor.curBeatFloat < 1060) "P3"
			else if (Conductor.curStepFloat < 4798) "P4"
			else if (Conductor.curBeatFloat < 2069) "P5"
			else "P7";
		applyStyle(styleId);
	}
}

function update():Void {
	if (fadedNotes.length > 0) {
		for (note in fadedNotes) {
			if (note == null || note.extra == null || !note.extra.exists("hudFadeAlpha")) continue;
			note.alpha = note.extra.get("hudFadeAlpha");
			note.extra.remove("hudFadeAlpha");
		}
		fadedNotes.resize(0);
	}
	camNotes.zoomMultiplier = camHUD.zoomMultiplier;
	camNotes.zoom = camHUD.zoom;
}

function postUpdate():Void {
	var opp = strumLines.members[0].characters[0];
	var plr = strumLines.members[1].characters[0];
	if (opp != null && plr != null) {
		var oc = Options.colorHealthBar && opp.iconColor != null ? opp.iconColor : 0xFFFF0000;
		var pc = Options.colorHealthBar && plr.iconColor != null ? plr.iconColor : 0xFF66FF33;
		if (healthColors.opponent != oc || healthColors.player != pc || healthColors.style != currentHudStyle) {
			healthColors.opponent = oc;
			healthColors.player = pc;
			healthColors.style = currentHudStyle;
			var white = currentHudStyle == "beast" && Options.gameplayShaders;
			healthBar.createFilledBar(white ? FlxColor.WHITE : oc, white ? FlxColor.WHITE : pc);
			healthBar.updateBar();
		}
	}

	for (laneIndex in 0...2)
		if (noteFadeStates[laneIndex].alpha < 1)
			strumLines.members[laneIndex].notes.forEach(applyNoteFade);

	displayedHealth.value = lerp(displayedHealth.value, health, 0.11);
	hudAnimationTime += FlxG.elapsed;

	if (Conductor.songPosition >= 0 && songTimeText != null) {
		var sec = Std.int(Math.max(0, (inst.length - Conductor.songPosition) / 1000));
		if (sec != lastTimerSec) {
			lastTimerSec = sec;
			songTimeText.text = songTimeBackdrop.text = FlxStringUtil.formatTime(sec, false);
		}
	}

	for (i in 0...3) {
		var hudText = i == 0 ? scoreTxt : (i == 1 ? accuracyTxt : missesTxt);
		var raw = hudText.text;
		if (raw == lastHudTexts[i]) continue;
		if (i == 1) {
			var gradeIdx = raw.lastIndexOf(" - ");
			if (gradeIdx > raw.indexOf(":")) raw = raw.substr(0, gradeIdx);
		} else if (i == 2) {
			raw = StringTools.replace(raw, "Combo Breaks:", "Misses:");
		}
		var colonIdx = raw.indexOf(":");
		if (colonIdx >= 0) raw = raw.substr(0, colonIdx + 1) + " " + StringTools.ltrim(raw.substr(colonIdx + 1));
		if (hudText.text != raw) hudText.text = raw;
		lastHudTexts[i] = raw;
	}

	updateIconPositions();
	if (currentHudStyle != "beast") {
		iconP2.angle = 0;
		return;
	}

	shader_HealthRainbow.phase = hudAnimationTime * 2.0;
	shader_HealthRainbow.boundary = 1;
	shader_HealthRainbowText.phase = shader_HealthRainbow.phase;
	shader_HealthRainbowText.boundary = 1;
	var shakeFrame = Math.floor(hudAnimationTime * 24);
	iconP2.x += Math.sin(shakeFrame * 2.17) * 2.4 + Math.cos(shakeFrame * 3.39) * 1.2;
	iconP2.y += Math.cos(shakeFrame * 2.61) * 2.1;
	iconP2.angle = Math.sin(shakeFrame * 1.89) * 2.8;
}

function onPostStrumCreation(event):Void {
	if (event != null && event.strum != null) event.strum.scrollFactor.set(1, 1);
}

function onNoteHit(event):Void {
	if (event != null && event.note != null && event.note.isSustainNote) event.healthGain = 0;
}

function applyNoteFade(note:Note):Void {
	note.extra.set("hudFadeAlpha", note.alpha);
	note.alpha *= noteFadeStates[note.strumLine.ID].alpha;
	fadedNotes.push(note);
}

public function setDropShadowStyle(phaseId:String):Void {
	if (!Options.gameplayShaders || hudShadowShaders.length == 0) return;
	var r = phaseId == "P3" ? 16.0 : 15.0;
	var s = phaseId == "P3" ? 0.88 : 0.85;
	for (i in 0...hudShadowShaders.length) {
		var sh = hudShadowShaders[i];
		var cam = i == 0 ? camHUD : camNotes;
		sh.uRadius = r;
		sh.uStrength = s;
		sh.uOffset = [0.0, 0.0];
		sh.uColor = [0.0, 0.0, 0.0];
		if (!hudShadowActive) cam.addShader(sh);
	}
	hudShadowActive = true;
}

public function setHudStyle(styleId:String):Void {
	var def:Dynamic = Reflect.field(HUD_STYLES, StringTools.replace(styleId, "-", "_"));
	var opt = (k:String, d:Dynamic) -> (def != null && Reflect.field(def, k) != null) ? Reflect.field(def, k) : d;
	var asset:String = opt("asset", "default");
	var supportsDown:Bool = opt("downscroll", true);
	var animated:Bool = opt("animated", false);
	var barW:Float = opt("width", 1010.0);
	var barLift:Float = opt("barLift", 75.0);
	var mx:Float = opt("mx", 1.25);
	var my:Float = opt("my", 1.25);
	var mLift:Float = opt("mLift", 0.0);
	var textColor:Int = opt("text", 0xFF8B0000);
	var titleColor:Int = opt("title", FlxColor.BLACK);
	iconScaleMultiplier = opt("icon", 0.78);

	currentHudStyle = styleId;
	var beastRainbow = styleId == "beast" && Options.gameplayShaders;
	healthBar.shader = beastRainbow ? shader_HealthRainbow : null;
	if (beastRainbow) healthBar.createFilledBar(FlxColor.WHITE, FlxColor.WHITE);
	for (t in [scoreTxt, accuracyTxt, missesTxt]) t.shader = beastRainbow ? shader_HealthRainbowText : null;

	var path = "game/bars/" + asset + (Options.downscroll && supportsDown ? "-downscroll" : "");
	healthBarFrame.flipY = Options.downscroll && !supportsDown;
	if (currentBarPath != path) {
		currentBarPath = path;
		if (animated) {
			healthBarFrame.frames = Paths.getSparrowAtlas(path);
			healthBarFrame.animation.addByPrefix("idle", styleId, 24, true);
			healthBarFrame.animation.play("idle");
		} else healthBarFrame.loadGraphic(Paths.image(path));
	}

	for (hudText in hudTextItems) {
		hudText.color = textColor;
		hudText.setBorderStyle(hudText.borderStyle, FlxColor.BLACK, 48 / hudText.size);
	}
	if (songTimeBackdrop != null) songTimeBackdrop.color = titleColor;

	for (icon in [iconP1, iconP2]) {
		var s = icon.defaultScale * iconScaleMultiplier;
		icon.scale.set(s, s);
		FlxTween.cancelTweensOf(icon.offset);
		icon.updateHitbox();
	}

	healthBarFrame.scale.set(1, 1);
	healthBarFrame.updateHitbox();
	if (healthBarFrame.width > 0 && healthBarFrame.width != barW) {
		var s = barW / healthBarFrame.width;
		healthBarFrame.scale.set(s, s);
		healthBarFrame.updateHitbox();
	}
	healthBarFrame.setPosition(FlxG.width * 0.5 - healthBarFrame.width * 0.5, healthBarHomeY - barLift);

	healthBar.scale.set(mx, my);
	healthBar.updateHitbox();
	healthBar.setPosition(FlxG.width * 0.5 - healthBar.width * 0.5, healthBarHomeY - mLift);
	iconAnchorY = styleId == "beast" ? healthBarFrame.y + healthBarFrame.height * 0.43 : healthBar.y + healthBar.height * 0.5 - 12;

	var statsY = styleId == "beast" ? healthBarFrame.y + healthBarFrame.height * 0.76 - 12 : 668;
	for (t in [scoreTxt, accuracyTxt, missesTxt]) t.y = statsY;

	for (entry in hudTransitionEntries) {
		if (entry.iconMotion) { FlxTween.cancelTweensOf(entry.motion); entry.motion.y = 0; }
		else if (entry.sprite == healthBarFrame) entry.homeY = healthBarFrame.y;
		else if (entry.sprite == healthBar) entry.homeY = healthBar.y;
		else if (entry.sprite == scoreTxt || entry.sprite == accuracyTxt || entry.sprite == missesTxt) entry.homeY = statsY;
	}
}

public function setHud(visible:Bool):Void { tweenHud(-1, visible, 0.0, true, "Fade"); }

public function tweenHud(
	laneId:Int, entering:Bool, durationSteps:Float = 8.0,
	includeHealthBar:Bool = true, style:String = "Animated"
):Void {
	if (strumLines == null) return;
	var laneCount = Std.int(Math.min(2, strumLines.members.length));
	var firstLane = laneId < 0 ? 0 : laneId;
	var lastLane = laneId < 0 ? laneCount : laneId + 1;
	if (firstLane < 0 || firstLane >= laneCount || lastLane > laneCount) return;

	var animated = style.toLowerCase() != "fade";
	var ease = animated ? FlxEase.backInOut : FlxEase.sineInOut;
	var totalDuration = getStepSeconds(durationSteps);

	for (laneIndex in firstLane...lastLane) {
		var strumLine = strumLines.members[laneIndex];
		if (strumLine == null || strumLine.members == null || strumLine.members.length == 0) continue;

		while (receptorHomeOffsets.length <= laneIndex) receptorHomeOffsets.push(null);
		if (receptorHomeOffsets[laneIndex] == null) {
			receptorHomeOffsets[laneIndex] = [];
			for (r in strumLine.members) receptorHomeOffsets[laneIndex].push(r != null ? r.offset.y : 0.0);
		}

		var noteFade = noteFadeStates[laneIndex];
		FlxTween.cancelTweensOf(noteFade);
		if (animated) noteFade.alpha = 1;
		else if (totalDuration <= 0) noteFade.alpha = entering ? 1 : 0;
		else FlxTween.tween(noteFade, {alpha: entering ? 1 : 0}, totalDuration, {ease: FlxEase.sineInOut});

		var recDur = animated ? totalDuration * 0.58 : totalDuration;
		var recDelay = animated && strumLine.members.length > 1 ? (totalDuration - recDur) / (strumLine.members.length - 1) : 0.0;
		for (ri in 0...strumLine.members.length) {
			var r = strumLine.members[ri];
			if (r == null) continue;
			var homeY = receptorHomeOffsets[laneIndex][ri];
			var hiddenY = homeY + 180.0;
			FlxTween.cancelTweensOf(r);
			FlxTween.cancelTweensOf(r.offset);
			if (recDur <= 0.0) {
				r.offset.y = entering ? homeY : (animated ? hiddenY : homeY);
				r.alpha = entering ? 1.0 : 0.0;
				r.visible = entering;
				continue;
			}
			var wasHidden = !r.visible || r.alpha <= 0.02;
			if (!entering && wasHidden) {
				r.offset.y = animated ? hiddenY : homeY;
				r.alpha = 0.0;
				r.visible = false;
				continue;
			}
			r.visible = true;
			if (entering && wasHidden) {
				r.offset.y = animated ? hiddenY : homeY;
				r.alpha = 0.0;
			}
			var delay = recDelay * ri;
			if (animated) FlxTween.tween(r.offset, {y: entering ? homeY : hiddenY}, recDur, {startDelay: delay, ease: FlxEase.backInOut});
			var opts:Dynamic = {startDelay: delay, ease: ease};
			if (!entering) opts.onComplete = hideSprOnComplete(r);
			FlxTween.tween(r, {alpha: entering ? 1.0 : 0.0}, recDur, opts);
		}
	}

	if (!includeHealthBar) return;
	if (hudTransitionEntries.length == 0) {
		for (item in [healthBarFrame, healthBar, iconP2, iconP1, scoreTxt, missesTxt, accuracyTxt, songTimeText, songTimeBackdrop]) {
			if (item == null) continue;
			var isIcon = item == iconP1 || item == iconP2;
			hudTransitionEntries.push({
				sprite: item, homeY: item.y,
				motion: isIcon ? iconMotionY[item == iconP2 ? 0 : 1] : null,
				iconMotion: isIcon
			});
		}
	}

	for (entry in hudTransitionEntries) {
		var item = entry.sprite;
		var homeY = entry.iconMotion ? 0.0 : entry.homeY;
		var hiddenY = homeY + 130.0;
		FlxTween.cancelTweensOf(item);
		FlxTween.cancelTweensOf(item.offset);
		if (entry.motion != null) FlxTween.cancelTweensOf(entry.motion);
		if (totalDuration <= 0.0) {
			var yVal = entering ? homeY : (animated ? hiddenY : homeY);
			if (entry.iconMotion) entry.motion.y = yVal; else item.y = yVal;
			item.alpha = entering ? 1.0 : 0.0;
			item.visible = entering;
			continue;
		}
		var wasHidden = !item.visible || item.alpha <= 0.02;
		if (!entering && wasHidden) {
			var yVal = animated ? hiddenY : homeY;
			if (entry.iconMotion) entry.motion.y = yVal; else item.y = yVal;
			item.alpha = 0.0;
			item.visible = false;
			continue;
		}
		item.visible = true;
		if (entering && wasHidden) {
			item.alpha = 0.0;
			var startY = animated ? hiddenY : homeY;
			if (entry.iconMotion) entry.motion.y = startY; else item.y = startY;
		}
		if (entry.iconMotion && animated)
			FlxTween.tween(entry.motion, {y: entering ? homeY : hiddenY}, totalDuration, {ease: FlxEase.backInOut});
		var props:Dynamic = animated && !entry.iconMotion ? {y: entering ? homeY : hiddenY, alpha: entering ? 1.0 : 0.0} : {alpha: entering ? 1.0 : 0.0};
		var opts:Dynamic = {ease: ease};
		if (!entering) opts.onComplete = hideSprOnComplete(item);
		FlxTween.tween(item, props, totalDuration, opts);
	}
}

function hideSprOnComplete(spr:FlxSprite):FlxTween->Void {
	return function(_):Void if (spr != null) spr.visible = false;
}

public static function setStrumSkin(skinName:String, laneIds:Array<Int>):Void {
	if (strumLines == null) return;
	var dirs = ["left", "down", "up", "right"];
	var atlas = Paths.getSparrowAtlas("game/notes/" + skinName);
	for (laneId in laneIds) {
		if (laneId < 0 || laneId >= strumLines.members.length) continue;
		while (laneSkins.length <= laneId) laneSkins.push("");
		if (laneSkins[laneId] == skinName) continue;
		laneSkins[laneId] = skinName;
		var strumLine = strumLines.members[laneId];
		if (strumLine == null) continue;
		var offsets:Array<Float> = [];
		for (r in strumLine.members) {
			if (r == null) { offsets.push(0.0); continue; }
			var cx = r.x + r.width * 0.5;
			var cy = r.y + r.height * 0.5;
			var d = dirs[r.ID];
			r.frames = atlas;
			r.animation.addByPrefix("static", "arrow" + d.toUpperCase());
			r.animation.addByPrefix("pressed", d + " press", 24, false);
			r.animation.addByPrefix("confirm", d + " confirm", 24, false);
			r.animation.play("static");
			r.updateHitbox();
			r.setPosition(cx - r.width * 0.5, cy - r.height * 0.5);
			offsets.push(r.offset.y);
		}
		while (receptorHomeOffsets.length <= laneId) receptorHomeOffsets.push(null);
		receptorHomeOffsets[laneId] = offsets;
	}
}
