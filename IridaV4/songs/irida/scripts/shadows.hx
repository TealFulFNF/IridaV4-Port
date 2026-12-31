// OG by Boboxslayer
import Shadow;
import flixel.math.FlxMath;
import flixel.math.FlxMatrix;
import openfl.display.BlendMode;

var PHASE_SHADOWS:Array<Dynamic> = [
	{id: "P1", start: 124,  end: 204,  color: 0xFF18060A, alpha: 0.62, flat: 0.34, shear: [-0.42, 0.42], blurSize: 20.0, lift: 8.0,  piano: false, mask: false},
	{id: "P2", start: 267,  end: 856,  color: 0xFF1A060E, alpha: 0.72, flat: 0.32, shear: [-0.46, 0.44], blurSize: 22.0, lift: 10.0, piano: false, mask: false},
	{id: "P5", start: 1206, end: 1723, color: 0xFF0A0214, alpha: 0.88, flat: 0.30, shear: [-0.54, 0.54], blurSize: 16.0, lift: 18.0, piano: true,  mask: true}
];

var POSE_FEET:Dynamic = {
	Jeffy_Puppet:  {idle: [152, 431, -0.26], singLEFT: [292, 427, -0.19], singDOWN: [126, 394, -0.08], singUP: [150, 579, -0.11], singRIGHT: [151, 388, -0.04]},
	Marvin_Puppet: {idle: [91,  354,  0.22], singLEFT: [158, 318,  0.28], singDOWN: [109, 305,  0.18], singUP: [84,  394,  0.20], singRIGHT: [108, 316,  0.26]},
	Jeffy_Irida:   {idle: [377, 758, -0.25], singLEFT: [748, 637, -0.06], singDOWN: [233, 674,  0.36], singUP: [204, 802, -0.02], singRIGHT: [317, 635, -0.11]},
	Marvin_Irida:  {idle: [185, 562,  0.08], singLEFT: [342, 547,  0.07], singDOWN: [208, 517, -0.28], singUP: [190, 690,  0.13], singRIGHT: [213, 561,  0.02]},
	Jeffy_Piano:   {idle: [340, 686, -0.32], singLEFT: [407, 640, -0.06], singDOWN: [262, 676,  0.36], singUP: [217, 856, -0.02], singRIGHT: [344, 677, -0.12]}
};

var shadowEntries:Array<Dynamic> = [];
var shadowPiano:FlxSprite = null;
var pianoMaskGraphic:Dynamic = null;
var pianoMaskBmp:Dynamic = null;
var activeCfg:Dynamic = null;
var fallbackFoot:Array<Float> = [0.0, 0.0, 0.0];
var maskMat:FlxMatrix = new FlxMatrix();
var frameMat:FlxMatrix = new FlxMatrix();

function ensurePianoMask():Dynamic {
	if (pianoMaskBmp != null && pianoMaskGraphic != null && !pianoMaskGraphic.isDestroyed) return pianoMaskBmp;
	var g = FlxG.bitmap.add(Paths.image("stages/p5/P5_PianoMask"));
	if (g != null) {
		g.persist = true;
		g.destroyOnNoUse = false;
		pianoMaskGraphic = g;
		pianoMaskBmp = g.bitmap;
	}
	return pianoMaskBmp;
}

function makeShadowShader(masked:Bool):CustomShader {
	if (!Options.gameplayShaders) return null;
	var sh = new CustomShader(masked ? "#p5ShadowMask" : "blur");
	sh.directions = 12.0;
	sh.quality = 6.0;
	sh.size = 24.0;
	sh.uFrameBounds = [0.0, 0.0, 0.0, 0.0];
	if (masked) {
		sh.uUseMask = 0.0;
		sh.uMaskRowX = [0.0, 0.0, 0.5];
		sh.uMaskRowY = [0.0, 0.0, 0.5];
	}
	return sh;
}

function makePreDraw(slotIdx:Int):Dynamic {
	return function(src):Void {
		var e = shadowEntries[slotIdx];
		var shObj:Shadow = e.shadow;
		var cfg = activeCfg;
		if (cfg == null || !camGame.visible || src == null || !src.visible || !src.active || src.alpha <= 0 || src.frame == null) {
			shObj.enabled = false;
			return;
		}

		var foot:Array<Float> = null;
		if (e.poses != null && src.animation != null && src.animation.curAnim != null) {
			var animName = src.animation.curAnim.name;
			if (animName != e.lastAnim) {
				e.lastAnim = animName;
				e.lastFoot = Reflect.field(e.poses, animName);
			}
			foot = e.lastFoot;
		}
		if (foot == null) {
			var f = src.frame;
			var cx = f.offset.x + f.frame.width * 0.5;
			var cy = f.offset.y + f.frame.height;
			fallbackFoot[0] = src.flipX ? (f.sourceSize.x - cx) : cx;
			fallbackFoot[1] = e.lockGround ? (e.groundY + src.frameOffset.y) : (e.hasIdle ? cy : Math.max(e.groundY + src.frameOffset.y, cy));
			fallbackFoot[2] = 0.0;
			foot = fallbackFoot;
		}

		var sx = Math.abs(src.scale.x);
		var sy = Math.abs(src.scale.y);
		var rad = src.angle * Math.PI / 180.0;
		var cos = Math.cos(rad);
		var sin = Math.sin(rad);

		var lxMid = (foot[0] - src.origin.x - src.frameOffset.x) * sx;
		var lyMid = (foot[1] - cfg.lift - src.origin.y - src.frameOffset.y) * sy;
		var frameBot = src.frame.offset.y + src.frame.frame.height;
		var airLift = e.hasIdle ? 0.0 : Math.max(0.0, foot[1] - frameBot) * sy;
		var airFade = FlxMath.bound(1.0 - airLift / 180.0, 0.25, 1.0);
		if (e.fallFadeY > 0 && frameBot > e.fallFadeY)
			airFade *= FlxMath.bound(1.0 - (frameBot - e.fallFadeY) / 140.0, 0.0, 1.0);

		var worldX = src.x - src.offset.x + src.origin.x + lxMid * cos - lyMid * sin;
		var shear:Float = cfg.shear[slotIdx];
		if (cfg.piano && shadowPiano != null)
			shear = FlxMath.bound((worldX - shadowPiano.x - shadowPiano.width * 0.5) / Math.max(1, shadowPiano.width * 0.28), -1, 1) * Math.abs(shear);
		var flat:Float = cfg.flat;
		var slope = foot[2] * (sy / Math.max(0.001, sx));
		if (Math.abs(slope) > 0.001 && shear * slope > flat * 0.16) shear = (flat * 0.16) / slope;
		var tA = 1.0 + shear * slope;
		var tB = slope * (1.0 + flat);

		var mA = cos * tA - sin * tB;
		var mB = sin * tA + cos * tB;
		var mC = -cos * shear + sin * flat;
		var mD = -sin * shear - cos * flat;

		shObj.useBasePos = true;
		shObj.color = cfg.color;
		shObj.alpha = cfg.alpha * (0.65 + 0.35 * airFade);
		shObj.blend = BlendMode.MULTIPLY;
		shObj.angle = src.angle;
		shObj.transformMatrix.setTo(mA, mB, mC, mD, 0, 0);
		shObj.offset.set(
			(cos - mA) * lxMid + (-sin - mC) * lyMid,
			(sin - mB) * lxMid + (cos - mD) * lyMid
		);

		var sh:CustomShader = cfg.mask ? e.shMask : e.shBlur;
		shObj.shader = sh;
		if (sh != null && src.frame != null && src.graphic != null) {
			sh.size = cfg.blurSize;
			var fr = src.frame.frame;
			var tw = Math.max(1.0, src.graphic.width);
			var th = Math.max(1.0, src.graphic.height);
			sh.uFrameBounds = [fr.x / tw, fr.y / th, (fr.x + fr.width) / tw, (fr.y + fr.height) / th];
			if (cfg.mask) {
				var maskBmp = ensurePianoMask();
				var hasMask = maskBmp != null && shadowPiano != null && shadowPiano.exists;
				if (hasMask && sh.uMask != maskBmp) sh.uMask = maskBmp;
				sh.uUseMask = hasMask ? 1.0 : 0.0;
				if (hasMask) {
					maskMat.identity();
					maskMat.scale(tw, th);
					maskMat.translate(-fr.x, -fr.y);
					src.frame.prepareMatrix(frameMat, 0, src.flipX != src.frame.flipX, src.flipY != src.frame.flipY);
					maskMat.concat(frameMat);
					maskMat.translate(-src.origin.x - src.frameOffset.x, -src.origin.y - src.frameOffset.y);
					maskMat.scale(src.scale.x, src.scale.y);
					maskMat.concat(shObj.transformMatrix);
					var sx0 = (src.x + shObj.offset.x) - src.offset.x + src.origin.x - camGame.scroll.x * src.scrollFactor.x;
					var sy0 = (src.y + shObj.offset.y) - src.offset.y + src.origin.y - camGame.scroll.y * src.scrollFactor.y;
					maskMat.translate(sx0, sy0);
					var px = shadowPiano.x - camGame.scroll.x * shadowPiano.scrollFactor.x;
					var py = shadowPiano.y - camGame.scroll.y * shadowPiano.scrollFactor.y;
					maskMat.translate(-px, -py);
					maskMat.scale(1.0 / Math.max(1.0, shadowPiano.width), 1.0 / Math.max(1.0, shadowPiano.height));
					sh.uMaskRowX = [maskMat.a, maskMat.c, maskMat.tx];
					sh.uMaskRowY = [maskMat.b, maskMat.d, maskMat.ty];
				}
			}
		}
	};
}

public function setCharacterShadows(first:FunkinSprite, second:FunkinSprite, piano:FlxSprite = null):Void {
	shadowPiano = piano;
	var sources = [first, second];
	while (shadowEntries.length < 2) {
		var idx = shadowEntries.length;
		var shObj = new Shadow(null);
		shObj.useBasePos = true;
		shObj.onPreDraw = makePreDraw(idx);
		shadowEntries.push({
			source: null, shadow: shObj,
			shBlur: makeShadowShader(false),
			shMask: makeShadowShader(true),
			groundY: 0.0, lockGround: false, fallFadeY: 0.0, hasIdle: false,
			poses: null, lastAnim: "", lastFoot: null
		});
	}

	for (i in 0...2) {
		var src = sources[i];
		var e = shadowEntries[i];
		e.source = src;
		e.shadow.changeSprite(src);
		e.hasIdle = src != null && src.animation != null && src.animation.getByName("idle") != null;
		var key:String = src != null ? Reflect.field(src, "curCharacter") : null;
		e.lockGround = key == "Jeffy_Piano.Kick" || key == "Marvin_Piano.Kicked";
		e.fallFadeY = key == "Marvin_Piano.Kicked" ? 740.0 : 0.0;
		if (key == "Jeffy_Piano.Kick") e.groundY = 852.0 - src.frameOffset.y;
		else if (key == "Marvin_Piano.Kicked") e.groundY = 647.0 - src.frameOffset.y;
		else e.groundY = (src != null && src.frame != null) ? (src.frame.offset.y + src.frame.frame.height - src.frameOffset.y) : 0.0;
		if (key == "Marvin_Piano") key = "Marvin_Irida";
		e.poses = key != null ? Reflect.field(POSE_FEET, key) : null;
		e.lastAnim = "";
		e.lastFoot = null;
	}
}

public function clearShadowSource(target:FunkinSprite):Void {
	for (e in shadowEntries) {
		if (e.source == target) {
			e.shadow.detach();
			e.source = null;
			e.poses = null;
			e.lastFoot = null;
		}
	}
}

function postUpdate(elapsed:Float):Void {
	var beat = Conductor.curBeatFloat;
	activeCfg = null;
	for (p in PHASE_SHADOWS) if (beat >= p.start && beat < p.end) { activeCfg = p; break; }
	if (shadowPiano != null && !shadowPiano.exists) shadowPiano = null;

	for (e in shadowEntries) {
		if (e.source != null && !e.source.exists) { e.shadow.detach(); e.source = null; e.poses = null; }
		e.shadow.enabled = activeCfg != null && e.source != null;
	}
}

function destroy():Void {
	for (e in shadowEntries) e.shadow.detach();
	shadowEntries.resize(0);
	if (pianoMaskGraphic != null) {
		pianoMaskGraphic.persist = false;
		pianoMaskGraphic.destroyOnNoUse = true;
		pianoMaskGraphic = null;
	}
	pianoMaskBmp = null;
}
