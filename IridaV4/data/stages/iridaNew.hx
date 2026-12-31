import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.tweens.FlxTween;
import funkin.backend.FunkinSprite;
import funkin.backend.assets.AsyncImageCache;
import hxvlc.flixel.FlxVideoSprite;
import openfl.display.BlendMode;
import openfl.utils.Assets;

var phaseGroups:Array<Dynamic> = [];
var activePhaseId:String = "";
var vortexVideo:FlxVideoSprite = null;
var vortexPrimed:Bool = false;
var vortexReady:Bool = false;
var vortexPlaying:Bool = false;
var vortexRetired:Bool = false;
var vortexSpeed:Float = 0.42;

var p2_Spiral:FlxSprite = null;
var p5_Sky:FlxSprite = null;
var p5_Background:FlxSprite = null;
var p7_HillsGlitch:FlxSprite = null;
var shader_StarrySky:CustomShader = null;
var animationTime:Float = 0.0;
var pianoEnergy:Float = 1.0;
var p7_Atlases:Array<Dynamic> = [];

var PHASE_DEFS:Dynamic = {
	P1: [
		{name: "p1_Portal", img: "stages/p1/P1_Portal", x: -760, y: -1380, sx: 0.35, sy: 0.35, scale: 1.0, anchor: "Jeffy_Puppet", after: false},
		{name: "p1_Background", img: "stages/p1/P1_Background", x: -980, y: -1180, sx: 0.75, sy: 0.75, scale: 1.0, anchor: "Jeffy_Puppet", after: false},
		{name: "p1_Thorns", img: "stages/p1/P1_Thorns", x: -880, y: -1180, sx: 0.78, sy: 0.78, scale: 1.0, anchor: "Jeffy_Puppet", after: false},
		{name: "p1_Platform", img: "stages/p1/P1_Platform", plush: "stages/p1/P1_Platform_Plushie", plushSize: [4000, 3313], x: -890, y: -1180, sx: 1.0, sy: 1.0, scale: 1.0, anchor: "Jeffy_Puppet", after: false}
	],
	P2: [
		{name: "p2_Spiral", box: [1, 1], x: -1925, y: -1808, sx: 0.24, sy: 0.10, scale: 1.0, alpha: 0.64, add: true, anchor: "Jeffy_Irida", after: false},
		{name: "p2_Background", img: "stages/p2/P2_Background", x: -1085, y: -760, sx: 0.28, sy: 0.12, scale: 1.0, anchor: "Jeffy_Irida", after: false},
		{name: "p2_SpiralGlowLine", img: "stages/p2/P2_SpiralGlowLine", x: -1030, y: -860, sx: 0.91, sy: 0.9, scale: 1.0, alpha: 0.42, add: true, anchor: "Jeffy_Irida", after: false},
		{name: "p2_Crystal", img: "stages/p2/P2_Crystal", plush: "stages/p2/P2_Crystal_Plushie", plushSize: [3500, 2085], x: -1030, y: -860, sx: 0.91, sy: 0.9, scale: 1.0, anchor: "Jeffy_Irida", after: false},
		{name: "p2_Thorns", img: "stages/p2/P2_Thorns", x: -1030, y: -960, sx: 0.88, sy: 0.88, scale: 1.0, anchor: "Jeffy_Irida", after: false},
		{name: "p2_Platform", img: "stages/p2/P2_Platform", x: -1030, y: -960, sx: 1.05, sy: 1.03, scale: 1.0, anchor: "Jeffy_Irida", after: false},
		{name: "p2_SpiralGlowCore", img: "stages/p2/P2_SpiralGlowCore", x: -1030, y: -900, sx: 0.91, sy: 0.9, scale: 1.0, alpha: 0.34, add: true, anchor: "Marvin_Irida", after: true}
	],
	P3: [
		{name: "p3_Background", img: "stages/p3/P3_Background", x: -1505, y: -830, sx: 0.78, sy: 1.0, scale: 0.9, anchor: "Rose_Cartoon", after: false},
		{name: "p3_TV", img: "stages/p3/P3_TV", x: -1505, y: -830, sx: 0.9, sy: 1.0, scale: 0.9, anchor: "Jeffy_Cartoon", after: true}
	],
	P4: [
		{name: "p4_Sky", img: "stages/p4/P4_Sky", x: -1505, y: -900, sx: 0.62, sy: 1.0, scale: 0.94, anchor: "Jeffy_Cartoon.Evil", after: false},
		{name: "p4_Background", img: "stages/p4/P4_Background", x: -1505, y: -900, sx: 0.78, sy: 1.0, scale: 0.94, anchor: "Jeffy_Cartoon.Evil", after: false},
		{name: "p4_TV", img: "stages/p4/P4_TV", x: -1590, y: -860, sx: 0.92, sy: 1.0, scale: 0.94, anchor: "Marvin_Cartoon.Evil", after: true}
	],
	P5: [
		{name: "p5_Sky", box: [85, 60], x: -2800, y: -2400, sx: 0.42, sy: 0.42, scale: 100.0, anchor: "Jeffy_Piano", after: false},
		{name: "p5_Background", img: "stages/p5/P5_Background", x: -675, y: -220, sx: 0.45, sy: 0.72, scale: 0.9, anchor: "Jeffy_Piano", after: false},
		{name: "p5_Vines", img: "stages/p5/P5_Vines", x: -160, y: -220, sx: 0.82, sy: 0.82, scale: 1.0, anchor: "Jeffy_Piano", after: false},
		{name: "p5_CandleLedge", img: "stages/p5/P5_CandleLedge", plush: "stages/p5/P5_CandleLedge_Plushie", plushSize: [5000, 2733], x: -160, y: -220, sx: 0.82, sy: 0.82, scale: 1.0, anchor: "Jeffy_Piano", after: false},
		{name: "p5_Piano", img: "stages/p5/P5_Piano", x: -160, y: -220, sx: 0.9, sy: 0.9, scale: 1.0, anchor: "Jeffy_Piano", after: false}
	],
	P7: [
		{name: "p7_Background", img: "stages/p7/P7_Background", x: 0, y: 0, sx: 1.0, sy: 1.0, scale: 4.0, anchor: "Jeffy_Breakdown", after: false},
		{name: "p7_Hills", atlas: "stages/p7/P7_Hills", prefix: "Hills", x: 0, y: 0, sx: 1.0, sy: 1.0, scale: 4.0, anchor: "Jeffy_Breakdown", after: false},
		{name: "p7_HillsGlitch", img: "stages/p7/P7_HillsGlitch", x: 0, y: 0, sx: 1.0, sy: 1.0, scale: 4.0, anchor: "Jeffy_Breakdown", after: false, separate: true},
		{name: "p7_Ground", atlas: "stages/p7/P7_Ground", prefix: "Ground", x: 0, y: 0, sx: 1.0, sy: 1.0, scale: 4.0, anchor: "Jeffy_Breakdown", after: false},
		{name: "p7_Fog", img: "stages/p7/P7_Fog", x: 0, y: 0, sx: 1.0, sy: 1.0, scale: 4.0, alpha: 0.70, add: true, anchor: "Jeffy_Breakdown", after: false},
		{name: "p7_Ledge", atlas: "stages/p7/P7_Ledge", prefix: "Ledge", x: 0, y: 0, sx: 1.0, sy: 1.0, scale: 4.0, anchor: "Marvin_Breakdown", after: false}
	]
};

var loadedCounts:Dynamic = {P1: 4, P2: 0, P3: 0, P4: 0, P5: 0, P7: 0};

function freeStageGraphic(g:FlxGraphic):Void {
	if (g == null) return;
	var key = g.key;
	if (key == null || !StringTools.startsWith(key, "assets/")) return;
	var cacheKeys:Array<String> = [];
	for (k => fc in Paths.tempFramesCache)
		if (fc != null && (fc.parent == g || k == key)) cacheKeys.push(k);
	for (k in cacheKeys) Paths.tempFramesCache.remove(k);
	Assets.cache.removeBitmapData(key);
	g.persist = false;
	g.destroyOnNoUse = true;
	FlxG.bitmap.remove(g);
	FlxG.bitmap.removeByKey(key);
	if (g.bitmap != null) {
		g.bitmap.dispose();
		g.bitmap.disposeImage();
	}
	g.destroy();
}

function setSprActive(s:FlxSprite, on:Bool):Void {
	if (s == null) return;
	if (on) { s.revive(); s.visible = s.active = true; }
	else { s.visible = s.active = false; s.kill(); }
}

function findChar(id:String):FlxSprite {
	if (strumLines == null) return null;
	for (sl in strumLines.members)
		if (sl != null && sl.characters != null)
			for (c in sl.characters) if (c != null && c.exists && c.curCharacter == id) return c;
	return null;
}

function loadLazySprite(phaseId:String, def:Dynamic):Void {
	if (stage.stageSprites.exists(def.name)) return;
	var s = new FunkinSprite(def.x, def.y);
	s.antialiasing = def.name == "p2_Spiral" ? true : Options.antialiasing;
	if (def.box != null) {
		s.makeGraphic(def.box[0], def.box[1], 0xFFFFFFFF);
	} else if (def.atlas != null) {
		s.frames = Paths.getSparrowAtlas(def.atlas);
		s.animation.addByPrefix("cycle", def.prefix, 15, true);
		s.animation.play("cycle", true);
		p7_Atlases.push(s);
	} else {
		var usePlush = def.plush != null && FlxG.save.data.iridaPlushie == true;
		s.loadGraphic(Paths.image(usePlush ? def.plush : def.img));
		if (usePlush && def.plushSize != null) s.setGraphicSize(def.plushSize[0], def.plushSize[1]);
	}
	s.scrollFactor.set(def.sx, def.sy);
	if (def.scale != 1.0) s.scale.set(def.scale, def.scale);
	s.updateHitbox();
	if (def.plush != null && FlxG.save.data.iridaPlushie == true && def.plushOffset != null)
		s.setPosition(def.x + def.plushOffset[0], def.y + def.plushOffset[1]);
	if (def.add == true) s.blend = BlendMode.ADD;
	if (def.alpha != null) s.alpha = def.alpha;

	if (def.name == "p2_Spiral") {
		p2_Spiral = s;
		s.shader = null;
		s.shaderEnabled = false;
	} else if (def.name == "p5_Sky") {
		p5_Sky = s;
		if (Options.gameplayShaders) {
			shader_StarrySky = new CustomShader("StarrySky");
			shader_StarrySky.iTime = 0.0;
			s.shader = shader_StarrySky;
			s.shaderEnabled = true;
		} else {
			s.color = 0xFF0A0816;
		}
	} else if (def.name == "p5_Background") p5_Background = s;
	else if (def.name == "p7_HillsGlitch") p7_HillsGlitch = s;

	var anchorObj:Dynamic = def.after ? stage.characterPoses.get(def.anchor) : findChar(def.anchor);
	if (anchorObj == null) anchorObj = stage.characterPoses.get(def.anchor);
	var idx = anchorObj != null ? FlxG.state.members.indexOf(anchorObj) : -1;
	if (idx >= 0) FlxG.state.insert(def.after ? idx + 1 : idx, s);
	else FlxG.state.add(s);

	stage.stageSprites.set(def.name, s);
	if (def.separate != true) {
		for (g in phaseGroups) if (g.id == phaseId) { g.sprites.push(s); break; }
	}
	if (def.box == null) {
		var cx = s.x; var cy = s.y; var ca = s.alpha;
		s.visible = true; s.alpha = 0.001; s.setPosition(camGame.scroll.x, camGame.scroll.y); s.draw();
		s.setPosition(cx, cy); s.alpha = ca;
	}
	if (def.separate == true) {
		s.revive();
		s.visible = s.active = false;
	} else {
		setSprActive(s, activePhaseId == phaseId);
	}
}

function loadNext(phaseId:String):Void {
	var defs:Array<Dynamic> = Reflect.field(PHASE_DEFS, phaseId);
	if (defs == null) return;
	var n:Int = Reflect.field(loadedCounts, phaseId);
	if (n < defs.length) {
		loadLazySprite(phaseId, defs[n]);
		Reflect.setField(loadedCounts, phaseId, n + 1);
	}
}

function ensurePhaseLoaded(phaseId:String):Void {
	var defs:Array<Dynamic> = Reflect.field(PHASE_DEFS, phaseId);
	if (defs == null) return;
	if (phaseId == "P2" && vortexRetired) vortexRetired = false;
	var n:Int = Reflect.field(loadedCounts, phaseId);
	while (n < defs.length) loadLazySprite(phaseId, defs[n++]);
	Reflect.setField(loadedCounts, phaseId, n);
}

function create():Void {
	if (FlxG.save.data.iridaPlushie == true && p1_Platform != null) {
		var oldG = p1_Platform.graphic;
		p1_Platform.loadGraphic(Paths.image("stages/p1/P1_Platform_Plushie"));
		p1_Platform.setGraphicSize(4000, 3313);
		p1_Platform.updateHitbox();
		freeStageGraphic(oldG);
	}
	phaseGroups = [
		{id: "P1", sprites: [p1_Portal, p1_Background, p1_Thorns, p1_Platform]},
		{id: "P2", sprites: []},
		{id: "P3", sprites: []},
		{id: "P4", sprites: []},
		{id: "P5", sprites: []},
		{id: "P7", sprites: []}
	];
}

function postCreate():Void {
	setPhase("");
}

function preloadPhaseImages(phaseId:String):Void {
	var defs:Array<Dynamic> = Reflect.field(PHASE_DEFS, phaseId);
	if (defs == null) return;
	for (def in defs) {
		if (def.box != null) continue;
		if (def.atlas != null) AsyncImageCache.preloadImage(def.atlas);
		else {
			var usePlush = def.plush != null && FlxG.save.data.iridaPlushie == true;
			AsyncImageCache.preloadImage(usePlush ? def.plush : def.img);
		}
	}
}

function beatHit(curBeat:Int):Void {
	switch (curBeat) {
		case 185: preloadPhaseImages("P2");
		case 212: retirePhaseId("P1");
		case 810: preloadPhaseImages("P3");
		case 1020: preloadPhaseImages("P4");
		case 1164: preloadPhaseImages("P5");
		case 1728: preloadPhaseImages("P7");
	}
	if (curBeat >= 208 && curBeat <= 214) loadNext("P2");
	else if (curBeat >= 842 && curBeat <= 843) loadNext("P3");
	else if (curBeat >= 1053 && curBeat <= 1055) loadNext("P4");
	else if (curBeat >= 1184 && curBeat <= 1188) loadNext("P5");
	else if (curBeat >= 1734 && curBeat <= 1739) loadNext("P7");
}

function startVortex():Void {
	if (vortexPrimed || vortexRetired || p2_Spiral == null) return;
	if (vortexVideo == null) {
		var path:String = Paths.video("irida/p2-vortex", "webm");
		if (!Assets.exists(path)) path = Paths.video("irida/p2-vortex", "mp4");
		if (!Assets.exists(path)) return;
		vortexVideo = new FlxVideoSprite();
		vortexVideo.antialiasing = true;
		vortexVideo.visible = false;
		if (vortexVideo.bitmap != null) {
			vortexVideo.bitmap.onFormatSetup.add(function():Void {
				if (vortexRetired || p2_Spiral == null || vortexVideo == null || vortexVideo.frames == null) return;
				p2_Spiral.frames = vortexVideo.frames;
				var sc = Math.max(5160 / p2_Spiral.frameWidth, 3956 / p2_Spiral.frameHeight);
				p2_Spiral.scale.set(sc, sc);
				p2_Spiral.updateHitbox();
				p2_Spiral.setPosition(-1925 - (p2_Spiral.width - 5160) * 0.5, -1808 - (p2_Spiral.height - 3956) * 0.5);
				vortexVideo.bitmap.volume = 0;
				vortexVideo.bitmap.rate = vortexSpeed / 0.42;
			});
		}
		vortexVideo.load(Assets.getPath(path), [":no-audio", ":input-repeat=65535", ":network-caching=250", ":avcodec-threads=2"]);
		add(vortexVideo);
	}
	vortexPrimed = true;
	vortexVideo.play();
}

function stopVortex():Void {
	vortexRetired = true;
	if (vortexVideo != null) {
		if (vortexVideo.bitmap != null) vortexVideo.bitmap.onFormatSetup.removeAll();
		if (vortexPlaying || vortexPrimed) vortexVideo.pause();
		vortexVideo.visible = vortexVideo.active = false;
		FlxG.state.remove(vortexVideo, true);
	}
	if (p2_Spiral != null) { p2_Spiral.frames = null; setSprActive(p2_Spiral, false); }
	vortexPrimed = vortexReady = vortexPlaying = false;
}

function retirePhase(group:Dynamic):Void {
	if (group == null) return;
	var sprites = group.sprites;
	if (group.id == "P7" && p7_HillsGlitch != null) {
		sprites.push(p7_HillsGlitch);
		p7_HillsGlitch = null;
	}
	if (sprites.length == 0) return;
	if (group.id == "P2") stopVortex();
	if (group.id == "P5") shader_StarrySky = null;
	if (group.id == "P7") p7_Atlases.resize(0);

	var names:Array<String> = [];
	for (name => sprite in stage.stageSprites)
		if (sprites.indexOf(sprite) >= 0) names.push(name);
	for (name in names) stage.stageSprites.remove(name);

	for (sprite in sprites) {
		if (sprite == null) continue;
		FlxTween.cancelTweensOf(sprite);
		FlxTween.cancelTweensOf(sprite.scale);
		sprite.visible = sprite.active = false;
		FlxG.state.remove(sprite, true);
		var g = sprite.graphic;
		sprite.destroy();
		freeStageGraphic(g);
	}
	FlxG.bitmap.clearUnused();
	if (group.id == "P2") p2_Spiral = null;
	if (group.id == "P5") { p5_Sky = null; p5_Background = null; }
	sprites.resize(0);
	Reflect.setField(loadedCounts, group.id, 0);
}

function retirePhaseId(phaseId:String):Void {
	for (group in phaseGroups) if (group.id == phaseId) { retirePhase(group); break; }
}

function update(elapsed:Float):Void {
	var beat = Conductor.curBeatFloat;
	if (!vortexRetired && beat >= 860) stopVortex();
	else if (!vortexRetired && !vortexPrimed && p2_Spiral != null && (activePhaseId == "P2" || (beat >= 216 && beat < 856))) startVortex();
	else if (vortexVideo != null && vortexPrimed && !vortexReady && vortexVideo.bitmap != null && vortexVideo.bitmap.bitmapData != null && vortexVideo.bitmap.time > 0) {
		vortexReady = true;
		vortexPlaying = activePhaseId == "P2" && beat >= 298;
		setSprActive(p2_Spiral, vortexPlaying);
		if (!vortexPlaying) vortexVideo.pause();
	} else if (activePhaseId == "P2" && vortexVideo != null && vortexReady && !vortexPlaying && beat >= 298) {
		vortexPlaying = true;
		setSprActive(p2_Spiral, true);
		vortexVideo.resume();
	}

	if (p5_Sky != null && p5_Sky.exists && p5_Sky.visible && shader_StarrySky != null) {
		animationTime += elapsed * pianoEnergy;
		shader_StarrySky.iTime = animationTime;
	}
}

function setPhase(phaseId:String, fromPhase:String = null):Void {
	if (phaseId == "" && fromPhase != null && fromPhase != "" && activePhaseId != fromPhase) return;
	activePhaseId = phaseId;
	if (phaseId != "") {
		ensurePhaseLoaded(phaseId);
		var phase = Std.parseInt(phaseId.substr(1));
		for (group in phaseGroups)
			if (Std.parseInt(group.id.substr(1)) < phase && group.sprites.length > 0) retirePhase(group);
	}
	for (group in phaseGroups) {
		var on = group.id == phaseId;
		for (s in group.sprites) setSprActive(s, on);
	}
	if (p7_HillsGlitch != null) {
		if (phaseId == "P7") { p7_HillsGlitch.revive(); p7_HillsGlitch.visible = p7_HillsGlitch.active = false; }
		else setSprActive(p7_HillsGlitch, false);
	}
	var shouldPlayVortex = phaseId == "P2" && Conductor.curBeatFloat >= 298;
	if (p2_Spiral != null) setSprActive(p2_Spiral, shouldPlayVortex && vortexReady);

	if (phaseId == "P2" && !vortexPrimed && !vortexRetired) startVortex();
	if (vortexVideo != null && vortexReady && vortexPlaying != shouldPlayVortex) {
		vortexPlaying = shouldPlayVortex;
		if (vortexPlaying) vortexVideo.resume();
		else vortexVideo.pause();
	}
	if (phaseId == "P7")
		for (s in p7_Atlases) if (s != null) s.animation.play("cycle", true);
}

function setPianoEnergy(value:Float):Void {
	pianoEnergy = value;
	if (p5_Sky == null || p5_Sky.graphic == null) return;
	p5_Sky.alpha = 1;
	if (p5_Background != null) p5_Background.color = 0xFFFFFFFF;
}

function setVortexSpeed(speed:Float):Void {
	if (Math.abs(vortexSpeed - speed) < 0.25) return;
	vortexSpeed = speed;
	if (vortexVideo != null && vortexVideo.bitmap != null && vortexVideo.bitmap.isPlaying)
		vortexVideo.bitmap.rate = speed / 0.42;
}

function onSubstateOpen(event):Void { if (paused && vortexPlaying && vortexVideo != null) vortexVideo.pause(); }
function onSubstateClose(event):Void { if (vortexPlaying && vortexVideo != null) vortexVideo.resume(); }

function destroy():Void {
	if (vortexVideo != null) {
		if (p2_Spiral != null) p2_Spiral.frames = null;
		vortexVideo.destroy();
		vortexVideo = null;
	}
}
