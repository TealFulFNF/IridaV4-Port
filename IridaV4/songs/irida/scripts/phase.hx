import flixel.graphics.FlxGraphic;
import funkin.backend.FunkinSprite;
import funkin.backend.MusicBeatState;
import funkin.backend.assets.AsyncImageCache;
import funkin.backend.utils.MemoryUtil;
import haxe.ds.StringMap;
import hxvlc.flixel.FlxVideoSprite;

function onSplashShown(event):Void {
	var splash = event.splash;
	if (splash == null) return;
	splash.shader = Conductor.curBeatFloat >= 1748 && Conductor.curBeatFloat < 2069
		&& event.strum.strumLine == strumLines.members[1] ? event.strum.shader : null;

	for (pooledSplash in event.group.members)
		if (pooledSplash != null && pooledSplash != splash && !pooledSplash.active) pooledSplash.kill();

	var index = splashHandler.members.length;
	while (index-- > 0) {
		var previous = splashHandler.members[index];
		if (previous != null && !previous.active) splashHandler.remove(previous, true);
	}

	var animationName = splash.getAnimName();
	splash.revive();
	splash.updateHitbox();
	if (animationName != null) splash.playAnim(animationName, true);
	if (splash.animation.curAnim != null) splash.animation.curAnim.looped = false;
	splash.setPosition(
		event.strum.x + (event.strum.width - splash.width) * 0.5,
		event.strum.y + (event.strum.height - splash.height) * 0.5
	);
	splash.animation.finishCallback = function(_) {
		splash.kill();
		splash.strum = null;
		splash.strumID = null;
	};
}

var CHAR_SLOTS:StringMap<Int> = new StringMap();
var PHASE_CHARS:Array<Dynamic> = [
	{p: 0, ids: ["Jeffy_Puppet.Void", "Marvin_Puppet.Void"]},
	{p: 1, ids: ["Jeffy_Puppet", "Marvin_Puppet"]},
	{p: 2, ids: ["Jeffy_Irida", "Marvin_Irida.Void", "Marvin_Irida"]},
	{p: 3, ids: ["Jeffy_Cartoon", "Marvin_Cartoon", "Rose_Cartoon"]},
	{p: 4, ids: ["Jeffy_Cartoon.Evil", "Marvin_Cartoon.Evil"]},
	{p: 5, ids: ["Jeffy_Piano", "Marvin_Piano", "Jeffy_Piano.Kick", "Marvin_Piano.Kicked"]},
	{p: 7, ids: ["Jeffy_Breakdown", "Marvin_Breakdown"]}
];

var cutscenes = [
	{id: "Intro", path: "irida/intro", hideOnEnd: false, showHudDuring: false, showHudOnEnd: false},
	{id: "P2 Intro", path: "irida/p2-intro", hideOnEnd: true, showHudDuring: false, showHudOnEnd: true},
	{id: "P5 Intro", path: "irida/p5-intro", hideOnEnd: true, showHudDuring: false, showHudOnEnd: true},
	{id: "Lyrics", path: "irida/lyrics", hideOnEnd: false, showHudDuring: false, showHudOnEnd: false},
	{id: "Ending", path: "irida/ending", hideOnEnd: false, showHudDuring: true, showHudOnEnd: false}
];

public var camPresentation:FlxCamera;
var camOverlay:FlxCamera;
var overlaySprites:Array<FunkinSprite> = [];

var cutsceneCover:FlxSprite;
var cutsceneVideos:StringMap<FlxVideoSprite> = new StringMap();
var cutsceneConfigs:StringMap<Dynamic> = new StringMap();
var activeCutscene:FlxVideoSprite;
var pausedVideos:Array<FlxVideoSprite> = [];
var retiredVideos:Array<FlxVideoSprite> = [];
var disabledShaders:Array<CustomShader> = [];

var endingPresentation:Bool = false;
var endingStartPending:Bool = false;
var songEndPending:Bool = false;

public var lyricsActive:Bool = false;
public var lyricsHudEntering:Bool = false;
var lyricsStrumPositions:Array<Float> = [];
var prerollState:StringMap<Int> = new StringMap();
var p2HudEntering:Bool = false;

public function disposeGraphic(graphic:FlxGraphic):Void {
	if (graphic == null) return;
	var key = graphic.key;
	if (key == null || !StringTools.startsWith(key, "assets/")) return;
	var cacheKeys:Array<String> = [];
	for (k => fc in Paths.tempFramesCache)
		if (fc != null && (fc.parent == graphic || k == key)) cacheKeys.push(k);
	for (k in cacheKeys) Paths.tempFramesCache.remove(k);
	Assets.cache.removeBitmapData(key);
	graphic.persist = false;
	graphic.destroyOnNoUse = true;
	FlxG.bitmap.remove(graphic);
	FlxG.bitmap.removeByKey(key);
	if (graphic.bitmap != null) {
		graphic.bitmap.dispose();
		graphic.bitmap.disposeImage();
	}
	graphic.destroy();
}

public function warmSprite(spr:FlxSprite, cam:FlxCamera = null):Void {
	if (spr == null || !spr.exists) return;
	var c = cam != null ? cam : camGame;
	var cx = spr.x; var cy = spr.y; var cv = spr.visible; var ca = spr.alpha;
	spr.visible = true;
	spr.alpha = 0.001;
	spr.setPosition(c.scroll.x, c.scroll.y);
	spr.draw();
	spr.setPosition(cx, cy);
	spr.alpha = ca;
	spr.visible = cv;
}

public function warmShaders(shaders:Array<CustomShader>, cam:FlxCamera = null):Void {
	if (!Options.gameplayShaders) return;
	var sw = new FlxSprite().makeSolid(2, 2, FlxColor.WHITE);
	sw.camera = cam != null ? cam : camGame;
	for (sh in shaders) {
		if (sh == null || disabledShaders.indexOf(sh) >= 0) continue;
		sw.shader = sh;
		sw.draw();
	}
	sw.destroy();
}

public function retireVideo(video:FlxVideoSprite):Void {
	if (video == null) return;
	FlxTween.cancelTweensOf(video);
	FlxTween.cancelTweensOf(video.scale);
	pausedVideos.remove(video);
	if (activeCutscene == video) activeCutscene = null;
	if (video.bitmap != null) {
		video.bitmap.onFormatSetup.removeAll();
		video.bitmap.onEndReached.removeAll();
		if (video.bitmap.isPlaying) video.pause();
	}
	video.visible = video.active = false;
	remove(video, true);
	if (retiredVideos.indexOf(video) < 0) retiredVideos.push(video);
}

public function retireSprites(sprites:Array<FlxSprite>):Void {
	for (sprite in sprites) {
		if (sprite == null) continue;
		if (sprite is FlxVideoSprite) { retireVideo(sprite); continue; }
		FlxTween.cancelTweensOf(sprite);
		FlxTween.cancelTweensOf(sprite.scale);
		remove(sprite, true);
		var g = sprite.graphic;
		sprite.visible = sprite.active = false;
		sprite.destroy();
		if (g != null) disposeGraphic(g);
	}
}

public function retireCharacters(ids:Array<String>):Void {
	if (strumLines == null) return;
	var freed = false;
	for (strumLine in strumLines.members) {
		if (strumLine == null || strumLine.characters == null) continue;
		var minKeep = strumLine.ID == 2 ? 0 : 1;
		var i = strumLine.characters.length;
		while (i-- > 0) {
			if (strumLine.characters.length <= minKeep) break;
			var ch = strumLine.characters[i];
			if (ch == null || ids.indexOf(ch.curCharacter) < 0) continue;
			if (i == 0 && ch.visible) continue;
			retireGhost(ch);
			clearShadowSource(ch);
			FlxTween.cancelTweensOf(ch);
			FlxTween.cancelTweensOf(ch.scale);
			strumLine.characters.splice(i, 1);
			remove(ch, true);
			var g = ch.animateAtlas == null ? ch.graphic : null;
			ch.visible = ch.active = false;
			ch.destroy();
			if (g != null) { disposeGraphic(g); freed = true; }
		}
	}
	if (freed) {
		FlxG.bitmap.clearUnused();
	}
}

public function retireCharsBefore(phaseNum:Int):Void {
	var ids:Array<String> = [];
	for (entry in PHASE_CHARS)
		if (entry.p < phaseNum)
			for (id in entry.ids) ids.push(id);
	if (ids.length > 0) retireCharacters(ids);
}

public function makeShader(name:String, props:Dynamic = null):CustomShader {
	var s = new CustomShader(name);
	if (props != null)
		for (k in Reflect.fields(props)) s.hset(k, Reflect.field(props, k));
	var isBloom = name == "ZGE_Youlean Bloom" || name == "ZGE_Star Glow Streaks (Bloom)" || name == "ZGE_Gaussian Glow";
	var isCC = name == "ZGE_Youlean Color Correction";
	if ((isBloom && FlxG.save.data.iridaBloom == false) || (isCC && FlxG.save.data.iridaColorCorrect == false))
		disabledShaders.push(s);
	return s;
}

public function addCamShader(cam:FlxCamera, shader:CustomShader):Void {
	if (!Options.gameplayShaders || cam == null || shader == null || disabledShaders.indexOf(shader) >= 0) return;
	cam.addShader(shader);
}

public function cancelCamTweens(names:Array<String> = null):Void {
	if (names != null)
		for (name in names) {
			var tw = eventsTween.get(name);
			if (tw != null) { tw.onComplete = null; tw.cancel(); eventsTween.remove(name); }
		}
	FlxTween.cancelTweensOf(camGame.scroll);
	FlxTween.cancelTweensOf(camGame);
}

public function hideChars(chars:Array<Character>):Void {
	for (c in chars) {
		if (c == null || !c.exists) continue;
		c.visible = c.active = false;
	}
}

public function setCamShader(cam:FlxCamera, shader:CustomShader, on:Bool):Void {
	if (cam == null || shader == null) return;
	if (on && (!Options.gameplayShaders || disabledShaders.indexOf(shader) >= 0)) return;
	var has = false;
	if (cam.filters != null)
		for (f in cam.filters) if (f != null && Reflect.field(f, "shader") == shader) { has = true; break; }
	if (on && !has) cam.addShader(shader);
	else if (!on && has) cam.removeShader(shader);
}

function retireCutscene(id:String):Void {
	var video = cutsceneVideos.get(id);
	if (video == null || video == activeCutscene) return;
	cutsceneVideos.remove(id);
	retireVideo(video);
}

function ensureCutscene(id:String):FlxVideoSprite {
	var existing = cutsceneVideos.get(id);
	if (existing != null) return existing;
	var config = cutsceneConfigs.get(id);
	if (config == null || FlxG.save.data.iridaCutscenes == false) return null;

	var video = new FlxVideoSprite();
	video.antialiasing = Options.antialiasing;
	video.camera = camPresentation;
	video.scrollFactor.set();
	video.visible = false;
	video.alpha = 0;
	add(video);

	if (video.bitmap != null) {
		video.bitmap.onFormatSetup.add(function():Void {
			if (video.bitmap == null || video.bitmap.bitmapData == null) return;
			var sw = video.bitmap.bitmapData.width;
			var sh = video.bitmap.bitmapData.height;
			if (sw <= 0 || sh <= 0) return;
			var scale = Math.min(FlxG.width / sw, FlxG.height / sh);
			video.scale.set(scale, scale);
			video.updateHitbox();
			video.screenCenter();
			video.bitmap.volume = 0;
			if (paused && activeCutscene == video) {
				if (pausedVideos.indexOf(video) < 0) pausedVideos.push(video);
				video.pause();
			}
		});
		video.bitmap.onEndReached.add(function():Void {
			if (activeCutscene != video) return;
			video.visible = false;
			video.alpha = 0;
			activeCutscene = null;
			pausedVideos.remove(video);
			if (config.id == "Lyrics") {
				lyricsActive = false;
				hideCutscene(0);
				return;
			}
			if (config.id == "Ending") {
				setHud(false);
				setOverlay(1, 0, true);
				setOverlay(0, 1, false);
				video.visible = false;
				new FlxTimer().start(0.4, function(_) {
					endingPresentation = false;
					if (songEndPending) endSong();
				});
				return;
			}
			if (config.hideOnEnd) hideCutscene(0);
			if (config.id == "P2 Intro") {
				if (!p2HudEntering) {
					p2HudEntering = true;
					tweenHud(-1, true, 8, true, "Fade");
				}
			} else setHud(config.showHudOnEnd);
		});
	}

	video.load(Assets.getPath(Paths.video(config.path)), [":no-audio", ":network-caching=250", ":avcodec-threads=2"]);
	if (video.bitmap != null) video.bitmap.volume = 0;
	cutsceneVideos.set(id, video);
	return video;
}

public function warmImagePath(imgPath:String):Void {
	var s = new FlxSprite().loadGraphic(Paths.image(imgPath));
	s.camera = camGame; s.alpha = 0.001; s.draw(); s.destroy();
}

public function warmStyleAssets(barAsset:String, noteSkin:String, splashName:String):Void {
	if (barAsset != null) {
		var p = "game/bars/" + barAsset;
		var s = new FlxSprite();
		if (barAsset == "BAR_assetsBeast") s.frames = Paths.getSparrowAtlas(p);
		else s.loadGraphic(Paths.image(p));
		s.camera = camHUD; s.alpha = 0.001; s.draw(); s.destroy();
	}
	if (noteSkin != null) {
		var n = new FlxSprite();
		n.frames = Paths.getSparrowAtlas("game/notes/" + noteSkin);
		n.camera = camHUD; n.alpha = 0.001; n.draw(); n.destroy();
	}
	if (splashName != null) splashHandler.getSplashGroup(splashName);
}

function prerollCutscene(id:String):Void {
	var v = ensureCutscene(id);
	if (v != null) { prerollState.set(id, 1); v.play(); }
}

function beatHit(curBeat:Int):Void {
	switch (curBeat) {
		case 90:
			AsyncImageCache.preloadImage("titlecard");
			AsyncImageCache.preloadImage("game/bars/BAR_assetsIRIDA");
			AsyncImageCache.preloadImage("game/bars/BAR_assetsIRIDA-downscroll");
			AsyncImageCache.preloadImage("game/notes/NOTE_assetsIRIDA");
			AsyncImageCache.preloadImage("game/splashes/NOTE_splashesIRIDA");
		case 160:
			AsyncImageCache.preloadCharacter("Marvin_Irida.Void");
			AsyncImageCache.preloadCharacter("Jeffy_Irida");
			AsyncImageCache.preloadCharacter("Marvin_Irida");
		case 194: ensureCharacter(1, "Marvin_Irida.Void", true);
		case 196: ensureCharacter(0, "Jeffy_Irida", true);
		case 204: retireCutscene("Intro");
		case 210: retireCharacters(["Jeffy_Puppet.Void", "Marvin_Puppet.Void", "Jeffy_Puppet", "Marvin_Puppet"]);
		case 211: MemoryUtil.clearMajor();
		case 230: ensureCharacter(1, "Marvin_Irida", true);
		case 248: prerollCutscene("P2 Intro");
		case 260:
			warmStyleAssets("BAR_assetsIRIDA" + (Options.downscroll ? "-downscroll" : ""), "NOTE_assetsIRIDA", "NOTE_splashesIRIDA");
		case 812:
			AsyncImageCache.preloadCharacter("Jeffy_Cartoon");
			AsyncImageCache.preloadCharacter("Marvin_Cartoon");
			AsyncImageCache.preloadCharacter("Rose_Cartoon");
			AsyncImageCache.preloadImage("game/bars/BAR_assetsCartoon");
			AsyncImageCache.preloadImage("game/notes/NOTE_assetsCartoon");
			AsyncImageCache.preloadImage("game/splashes/NOTE_splashesCartoon");
		case 846: ensureCharacter(0, "Jeffy_Cartoon", true);
		case 848: ensureCharacter(1, "Marvin_Cartoon", true);
		case 850: ensureCharacter(2, "Rose_Cartoon", true);
		case 860: retireCutscene("P2 Intro");
		case 864: retireCharacters(["Jeffy_Irida", "Marvin_Irida.Void", "Marvin_Irida"]);
		case 865: MemoryUtil.clearMajor();
		case 1022:
			AsyncImageCache.preloadCharacter("Jeffy_Cartoon.Evil");
			AsyncImageCache.preloadCharacter("Marvin_Cartoon.Evil");
			AsyncImageCache.preloadImage("game/bars/BAR_assetsCartoonEvil");
			AsyncImageCache.preloadImage("game/notes/NOTE_assetsCartoonEvil");
			AsyncImageCache.preloadImage("game/splashes/NOTE_splashesCartoonEvil");
		case 1057: ensureCharacter(0, "Jeffy_Cartoon.Evil", true);
		case 1058: ensureCharacter(1, "Marvin_Cartoon.Evil", true);
		case 1062: MemoryUtil.clearMajor();
		case 1068: retireCharacters(["Jeffy_Cartoon", "Marvin_Cartoon", "Rose_Cartoon"]);
		case 1180: prerollCutscene("P5 Intro");
		case 1189:
			AsyncImageCache.preloadCharacter("Jeffy_Piano");
			AsyncImageCache.preloadCharacter("Marvin_Piano");
		case 1196:
			AsyncImageCache.preloadImage("game/bars/BAR_assetsPiano");
			AsyncImageCache.preloadImage("game/bars/BAR_assetsPiano-downscroll");
			AsyncImageCache.preloadImage("game/notes/NOTE_assetsPiano");
			AsyncImageCache.preloadImage("game/splashes/NOTE_splashesPiano");
		case 1203: ensureCharacter(0, "Jeffy_Piano", true);
		case 1205: ensureCharacter(1, "Marvin_Piano", true);
		case 1210: retireCharacters(["Jeffy_Cartoon.Evil", "Marvin_Cartoon.Evil"]);
		case 1211: MemoryUtil.clearMajor();
		case 1212:
			AsyncImageCache.preloadCharacter("Jeffy_Piano.Kick");
			AsyncImageCache.preloadCharacter("Marvin_Piano.Kicked");
		case 1223: ensureCharacter(0, "Jeffy_Piano.Kick", true);
		case 1225: ensureCharacter(1, "Marvin_Piano.Kicked", true);
		case 1725:
			retireCharacters(["Jeffy_Piano", "Marvin_Piano", "Jeffy_Piano.Kick", "Marvin_Piano.Kicked"]);
			retireCutscene("P5 Intro");
		case 1728:
			MemoryUtil.clearMajor();
			AsyncImageCache.preloadCharacter("Jeffy_Breakdown");
			AsyncImageCache.preloadCharacter("Marvin_Breakdown");
		case 1731: prerollCutscene("Lyrics");
		case 1738: warmImagePath("characters/Jeffy_Breakdown/spritemap1");
		case 1740: warmImagePath("characters/Jeffy_Breakdown/spritemap2");
		case 1742: ensureCharacter(0, "Jeffy_Breakdown", false);
		case 1744:
			warmImagePath("characters/Marvin_Breakdown");
			ensureCharacter(1, "Marvin_Breakdown", false);
		case 2360: prerollCutscene("Ending");
	}
}

function create():Void {
	introLength = 0;
	MusicBeatState.skipTransIn = true;
	GameOverSubstate.script = "data/scripts/gameover-irida";
	for (entry in [
		["Jeffy_Puppet.Void", 0], ["Jeffy_Puppet", 1], ["Jeffy_Irida", 2], ["Jeffy_Cartoon", 3],
		["Jeffy_Cartoon.Evil", 4], ["Jeffy_Piano", 5], ["Jeffy_Piano.Kick", 6], ["Jeffy_Breakdown", 7],
		["Marvin_Puppet.Void", 0], ["Marvin_Puppet", 1], ["Marvin_Irida.Void", 2], ["Marvin_Irida", 3],
		["Marvin_Cartoon", 4], ["Marvin_Cartoon.Evil", 5], ["Marvin_Piano", 6], ["Marvin_Piano.Kicked", 7],
		["Marvin_Breakdown", 8], ["Rose_Cartoon", 0]
	]) CHAR_SLOTS.set(entry[0], entry[1]);

	camPresentation = new FlxCamera();
	camPresentation.bgColor = FlxColor.TRANSPARENT;
	FlxG.cameras.add(camPresentation, false);
	camOverlay = new FlxCamera();
	camOverlay.bgColor = FlxColor.TRANSPARENT;
	FlxG.cameras.add(camOverlay, false);
	setPresentationLayer(false, camOverlay);

	overlaySprites = [
		new FunkinSprite().makeSolid(FlxG.width, FlxG.height, FlxColor.BLACK),
		new FunkinSprite().makeSolid(FlxG.width, FlxG.height, FlxColor.WHITE)
	];
	for (overlay in overlaySprites) {
		overlay.scrollFactor.set();
		overlay.zoomFactor = 0;
		overlay.camera = camPresentation;
		overlay.alpha = 0;
		add(overlay);
	}

	cutsceneCover = new FlxSprite().makeSolid(FlxG.width, FlxG.height, FlxColor.BLACK);
	cutsceneCover.scrollFactor.set();
	cutsceneCover.camera = camPresentation;
	cutsceneCover.alpha = FlxG.save.data.iridaCutscenes == false ? 0 : 1;
	add(cutsceneCover);

	for (config in cutscenes) cutsceneConfigs.set(config.id, config);
	prerollCutscene("Intro");
}

public function getStepSeconds(stepLength:Float):Float {
	return Conductor.stepCrochet / 1000 * Math.max(0, stepLength);
}

public function getBeatSeconds(beatLength:Float):Float {
	return getStepSeconds(beatLength * 4);
}

public function ensureCharacter(lane:Int, characterId:String, warm:Bool = false):Character {
	if (strumLines == null || lane < 0 || lane >= strumLines.members.length) return null;
	var strumLine = strumLines.members[lane];
	if (strumLine == null) return null;
	for (c in strumLine.characters)
		if (c != null && c.exists && c.curCharacter == characterId) return c;

	var posName = lane == 0 ? "dad" : (lane == 1 ? "boyfriend" : "girlfriend");
	var flipped = stage.isCharFlipped(stage.characterPoses.exists(characterId) ? characterId : posName, lane == 1);
	var slot:Int = CHAR_SLOTS.exists(characterId) ? CHAR_SLOTS.get(characterId) : 0;
	var ch = new Character(0, 0, characterId, flipped);
	stage.applyCharStuff(ch, posName, slot);
	ch.visible = ch.active = false;
	strumLine.characters.push(ch);
	if (warm) warmSprite(ch, camGame);
	return ch;
}

public function getCharacter(lane:Int, characterId:String):Character {
	var selectedCharacter = ensureCharacter(lane, characterId, false);
	var strumLine = strumLines.members[lane];
	if (strumLine == null) return selectedCharacter;
	for (character in strumLine.characters) {
		if (character == null || !character.exists) continue;
		var selected = character == selectedCharacter;
		character.visible = selected;
		character.active = selected;
	}
	if (selectedCharacter != null) {
		strumLine.characters.remove(selectedCharacter);
		strumLine.characters.insert(0, selectedCharacter);
		for (entry in PHASE_CHARS)
			if (entry.ids.indexOf(characterId) >= 0) {
				if (entry.p > 0) retireCharsBefore(entry.p);
				break;
			}
	}
	return selectedCharacter;
}

public function applyStyle(phaseId:String):Void {
	var style = switch (phaseId) {
		case "P0", "P2P1": {
			bar: "p0",
			notes: "NOTE_assetsIRIDAPUPPETSTART", splash: "NOTE_splashesIRIDAPUPPETSTART", scroll: 1.6
		};
		case "P1": {bar: "default", notes: "default", splash: "NOTE_splashesIRIDA", scroll: 1.6};
		case "P2": {bar: "irida", notes: "NOTE_assetsIRIDA", splash: "NOTE_splashesIRIDA", scroll: 2.9};
		case "P3": {bar: "animated", notes: "NOTE_assetsCartoon", splash: "NOTE_splashesCartoon", scroll: 2.2};
		case "P4": {bar: "cartoon-evil", notes: "NOTE_assetsCartoonEvil", splash: "NOTE_splashesCartoonEvil", scroll: 2.7};
		case "P5": {bar: "piano", notes: "NOTE_assetsPiano", splash: "NOTE_splashesPiano", scroll: 2.65};
		case "P7": {bar: "beast", notes: "NOTE_assetsBeast", splash: "NOTE_splashesPhase7", scroll: 3.4};
		default: null;
	};
	if (style == null) return;

	setHudStyle(style.bar);
	setStrumSkin(style.notes, [0, 1]);
	setDropShadowStyle(phaseId);
	splashHandler.getSplashGroup(style.splash);

	var scrollTween = eventsTween.get("scrollSpeed");
	if (scrollTween != null) {
		scrollTween.cancel();
		eventsTween.remove("scrollSpeed");
	}
	scrollSpeed = style.scroll;
}

function prepareOverlay(overlayId:Int, aboveHud:Bool):FunkinSprite {
	setPresentationLayer(aboveHud, aboveHud ? camPresentation : camOverlay);
	var overlay = overlaySprites[overlayId];
	overlay.camera = aboveHud ? camPresentation : camOverlay;
	remove(overlay, true);
	add(overlay);
	if (members.indexOf(overlaySprites[1]) < members.indexOf(overlaySprites[0])) {
		remove(overlaySprites[1], true);
		insert(members.indexOf(overlaySprites[0]) + 1, overlaySprites[1]);
	}
	return overlay;
}

public function setOverlay(overlayId:Int, alpha:Float, aboveHud:Bool = true):Void {
	var overlay = prepareOverlay(overlayId, aboveHud);
	FlxTween.cancelTweensOf(overlay);
	overlay.alpha = Math.max(0, Math.min(1, alpha));
}

public function tweenOverlay(
	overlayId:Int, alpha:Float, durationSteps:Float,
	aboveHud:Bool = true, ease:Dynamic = null
):Void {
	var overlay = prepareOverlay(overlayId, aboveHud);
	var duration = getStepSeconds(durationSteps);
	var targetAlpha = Math.max(0, Math.min(1, alpha));
	FlxTween.cancelTweensOf(overlay);
	if (duration <= 0) { overlay.alpha = targetAlpha; return; }
	FlxTween.tween(overlay, {alpha: targetAlpha}, duration, {ease: ease == null ? FlxEase.sineInOut : ease});
}

public function cleanupPresentation(
	showHud:Bool = true, preserveOverlays:Bool = false,
	preserveCutscene:Bool = false, preserveHud:Bool = false
):Void {
	if (!preserveCutscene) {
		stopCutscene();
		hideCutscene(0);
	}
	if (!preserveOverlays)
		for (overlay in overlaySprites) {
			FlxTween.cancelTweensOf(overlay);
			overlay.alpha = 0;
		}
	FlxTween.cancelTweensOf(camGame);
	camGame.alpha = 1;
	camGame.angle = 0;
	camGame.stopFX();
	if (!preserveHud) setHud(showHud);
}

public function playCutscene(cutsceneId:String):Void {
	if (FlxG.save.data.iridaCutscenes == false) return;

	var video = ensureCutscene(cutsceneId);
	var config = cutsceneConfigs.get(cutsceneId);
	if (video == null || video.bitmap == null || config == null) return;
	if (activeCutscene == video && video.visible) return;
	stopCutscene();
	setPresentationLayer(false);
	if (cutsceneId != "P2 Intro") setHud(config.showHudDuring);
	lyricsActive = cutsceneId == "Lyrics";
	if (lyricsActive) {
		lyricsHudEntering = false;
		var lane = strumLines.members[1];
		lyricsStrumPositions = [];
		var leftEdge = lane.members[0].x;
		var rightEdge = lane.members[lane.members.length - 1].x + lane.members[lane.members.length - 1].width;
		var shiftX = FlxG.width * 0.5 - (leftEdge + rightEdge) * 0.5;
		for (strum in lane.members) {
			lyricsStrumPositions.push(strum.x);
			strum.x += shiftX;
		}
	}

	activeCutscene = video;
	if (cutsceneId == "Ending") endingPresentation = true;
	remove(cutsceneCover, true);
	remove(video, true);
	add(cutsceneCover);
	add(video);
	var prerolled = prerollState.get(cutsceneId) == 2;
	endingStartPending = cutsceneId == "Ending";
	cutsceneCover.alpha = 0;
	video.bitmap.volume = 0;
	video.visible = true;
	video.alpha = 0;
	if (cutsceneId == "P2 Intro") setOverlay(1, 1, false);
	if (prerolled) {
		video.resume();
	} else {
		if (cutsceneId != "Ending") video.bitmap.time = 0;
		video.play();
	}
}

function postUpdate(elapsed:Float):Void {
	for (c in cutscenes) {
		if (prerollState.get(c.id) != 1) continue;
		var v = cutsceneVideos.get(c.id);
		if (v != null && activeCutscene != v && v.bitmap != null && v.bitmap.bitmapData != null && v.bitmap.time > 0) {
			v.pause();
			v.bitmap.time = 0;
			prerollState.set(c.id, 2);
		}
	}

	if ((!lyricsActive || Conductor.curBeatFloat >= 1890) && lyricsStrumPositions.length > 0) {
		var lane = strumLines.members[1];
		for (index in 0...lane.members.length) lane.members[index].x = lyricsStrumPositions[index];
		lyricsStrumPositions = [];
	}

	if (activeCutscene != null && !endingStartPending && activeCutscene.bitmap != null
		&& activeCutscene.bitmap.bitmapData != null && activeCutscene.bitmap.time > 0) {
		if (activeCutscene.alpha == 0 && activeCutscene == cutsceneVideos.get("P2 Intro"))
			tweenOverlay(1, 0, 12, false, FlxEase.sineOut);
		if (activeCutscene.alpha == 0 && activeCutscene == cutsceneVideos.get("P5 Intro")) {
			setOverlay(0, 0, true);
			tweenOverlay(1, 0, 2, true, FlxEase.sineOut);
		}
		activeCutscene.alpha = 1;
		cutsceneCover.alpha = 1;
		camGame.visible = false;
	}

	if (activeCutscene != null && activeCutscene == cutsceneVideos.get("P2 Intro")) {
		if (Conductor.curBeatFloat >= 290 && Conductor.curBeatFloat < 300 && !p2HudEntering) {
			p2HudEntering = true;
			setPresentationLayer(false);
			tweenHud(-1, true, 8, true, "Fade");
		}
		if (Conductor.curBeatFloat >= 300) { stopCutscene(); hideCutscene(0); setOverlay(1, 0, false); }
	}

	if (activeCutscene != null && activeCutscene == cutsceneVideos.get("P5 Intro") && Conductor.curBeatFloat >= 1228) {
		stopCutscene();
		hideCutscene(0);
		setHud(true);
	}

	if (lyricsActive && !lyricsHudEntering && activeCutscene != null && activeCutscene.bitmap != null
		&& activeCutscene.bitmap.length > 0
		&& activeCutscene.bitmap.time >= activeCutscene.bitmap.length - getBeatSeconds(2) * 1000) {
		lyricsHudEntering = true;
		tweenHud(-1, true, 16, true, "Fade");
	}

	if (endingStartPending && activeCutscene != null && activeCutscene.bitmap != null
		&& activeCutscene.bitmap.bitmapData != null && activeCutscene.bitmap.time > 0) {
		endingStartPending = false;
		activeCutscene.alpha = 1;
		cutsceneCover.alpha = 1;
		camGame.filters = [];
		camGame.visible = false;
		stage.stageScript.call("setPhase", [""]);
	}
}

function setPresentationLayer(aboveHud:Bool, camTarget:FlxCamera = null):Void {
	if (camTarget == null) camTarget = camPresentation;
	FlxG.cameras.remove(camTarget, false);
	if (aboveHud) { FlxG.cameras.add(camTarget, false); return; }

	var hudIndex = FlxG.cameras.list.indexOf(camHUD);
	var notesIndex = FlxG.cameras.list.indexOf(camNotes);
	var presentationIndex = hudIndex >= 0 ? hudIndex : FlxG.cameras.list.length;
	if (notesIndex >= 0 && notesIndex < presentationIndex) presentationIndex = notesIndex;
	FlxG.cameras.insert(camTarget, presentationIndex, false);
}

public function stopCutscene():Void {
	if (!endingPresentation) camGame.visible = true;
	lyricsActive = false;
	endingStartPending = false;
	if (activeCutscene == null) return;

	activeCutscene.visible = false;
	activeCutscene.alpha = 0;
	activeCutscene.pause();
	pausedVideos.remove(activeCutscene);
	activeCutscene = null;
}

public function hideCutscene(durationSteps:Float = 0):Void {
	if (!endingPresentation) camGame.visible = true;
	FlxTween.cancelTweensOf(cutsceneCover);
	if (durationSteps <= 0) { cutsceneCover.alpha = 0; return; }
	FlxTween.tween(cutsceneCover, {alpha: 0}, getStepSeconds(durationSteps), {ease: FlxEase.quadOut});
}

function onSubstateOpen(event):Void {
	if (!paused || event.cancelled) return;
	for (member in members) {
		if (!(member is FlxVideoSprite) || member.bitmap == null) continue;
		if (!member.bitmap.isPlaying && member != activeCutscene) continue;
		if (pausedVideos.indexOf(member) < 0) pausedVideos.push(member);
		member.pause();
	}
}

function onSongEnd(event):Void {
	FlxG.save.data.iridaComplete = true;
	FlxG.save.flush();
	setIridaBlueSession(true);
	if (!endingPresentation) return;
	songEndPending = true;
	event.cancel();
}

function onSubstateClose(event):Void {
	if (event.cancelled) return;
	for (video in pausedVideos) if (video.bitmap != null) video.resume();
	pausedVideos = [];
}

function destroy():Void {
	for (video in cutsceneVideos) {
		video.visible = false;
		if (video.bitmap != null) video.stop();
	}
	for (video in retiredVideos) {
		if (video != null) {
			if (video.bitmap != null) video.stop();
			video.destroy();
		}
	}
	retiredVideos.resize(0);
	if (camPresentation != null && FlxG.cameras.list.contains(camPresentation))
		FlxG.cameras.remove(camPresentation);
	if (camOverlay != null && FlxG.cameras.list.contains(camOverlay))
		FlxG.cameras.remove(camOverlay);
}
