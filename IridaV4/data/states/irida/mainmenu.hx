import flixel.FlxCamera;
import flixel.addons.display.FlxBackdrop;
import flixel.effects.FlxFlicker;
import flixel.math.FlxMath;
import flixel.sound.FlxSound;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxAxes;
import flixel.util.FlxColor;
import funkin.backend.FunkinSprite;
import funkin.backend.FunkinText;
import funkin.backend.MusicBeatState;
import funkin.backend.scripting.ModState;
import funkin.backend.shaders.CustomShader;
import funkin.editors.EditorPicker;
import funkin.game.PlayState;
import funkin.options.Options;
import funkin.options.OptionsMenu;
import hxvlc.flixel.FlxVideoSprite;
import openfl.display.BlendMode;
import openfl.utils.Assets;

var MENU_OPTIONS:Array<Dynamic> = [
	{button: "start", preview: "play"},
	{button: "computer", preview: "codes"},
	{button: "gallery", preview: "gallery"},
	{button: "credits", preview: "credits"},
	{button: "options", preview: "options"}
];
var PREVIEW_STATIC_ALPHA:Float = 0.90;

var currentMenuIndex:Int = 0;
var animationTime:Float = 0;
var selectionTransitionActive:Bool = false;
var selectionDestinationOpened:Bool = false;
var pendingMenuIndex:Int = 0;
var previewZoomActive:Bool = false;
var previewZoomElapsed:Float = 0;
var menuWheelPosition:Float = 0;
var menuWheelTarget:Int = 0;

var frameBase = {x: 0.0, y: 0.0, scale: 1.0};
var previewRect = {x: 0.0, y: 0.0, baseW: 1.0, baseH: 1.0, w: 1.0, h: 1.0};
var discBaseScale:Float = 1;

var camPreview:FlxCamera;
var camMenu:FlxCamera;
var backgroundSprite:FunkinSprite;
var menuDiscSprite:FunkinSprite;
var menuFrameSprite:FunkinSprite;
var selectorArrowSprite:FunkinSprite;
var previewStaticSprite:FunkinSprite;
var previewBlend:CustomShader;
var previewFilterVideo:FlxVideoSprite = new FlxVideoSprite();
var topSpikesBackdrop:FlxBackdrop;
var bottomSpikesBackdrop:FlxBackdrop;
var playVideo:FlxVideoSprite;
var playVideoReady:Bool = false;
var playVideoStarted:Bool = false;

var previewSprites:Array<FunkinSprite> = [];
var menuButtons:Array<FunkinSprite> = [];
var glowLinks:Array<Dynamic> = [];
var buttonGlow:FunkinSprite;
var buttonGlowPulse = {alpha: 0.04};
var confirmSound:FlxSound;

function addGlowOverlay(source:FunkinSprite, minAlpha:Float, maxAlpha:Float, duration:Float, delay:Float = 0):FunkinSprite {
	var overlay = new FunkinSprite(source.x, source.y).loadGraphic(source.graphic);
	overlay.cameras = source.cameras;
	overlay.scrollFactor.copyFrom(source.scrollFactor);
	overlay.antialiasing = source.antialiasing;
	overlay.forceIsOnScreen = source.forceIsOnScreen;
	overlay.blend = BlendMode.ADD;
	overlay.alpha = minAlpha;
	add(overlay);
	var state = {alpha: minAlpha};
	FlxTween.tween(state, {alpha: maxAlpha}, duration, {ease: FlxEase.sineInOut, type: 4, startDelay: delay});
	glowLinks.push({src: source, dst: overlay, state: state});
	return overlay;
}

function create():Void {
	FlxG.camera.bgColor = FlxColor.BLACK;
	FlxG.camera.scroll.set();
	FlxG.mouse.visible = false;

	confirmSound = FlxG.sound.load(Paths.sound("menu/confirm"));
	if (FlxG.sound.music == null) CoolUtil.playMusic(Paths.music("menu"), true, 1, true);
	else { FlxG.sound.music.volume = 1; FlxG.sound.music.pitch = 1; }

	currentMenuIndex = FlxMath.wrap(currentMenuIndex, 0, MENU_OPTIONS.length - 1);
	menuWheelPosition = menuWheelTarget = currentMenuIndex;

	backgroundSprite = new FunkinSprite(0, 0, Paths.image("menus/main/background"));
	var cover = 2 * Math.sqrt(FlxG.width * FlxG.width + FlxG.height * FlxG.height) / Math.min(backgroundSprite.width, backgroundSprite.height);
	backgroundSprite.scale.set(cover, cover);
	backgroundSprite.updateHitbox();
	backgroundSprite.screenCenter();
	backgroundSprite.scrollFactor.set();
	backgroundSprite.antialiasing = Options.antialiasing;
	add(backgroundSprite);

	menuFrameSprite = new FunkinSprite(0, 0, Paths.image("menus/main/frame"));
	frameBase.scale = (FlxG.height * 1.42) / menuFrameSprite.height;
	menuFrameSprite.scale.set(frameBase.scale, frameBase.scale);
	menuFrameSprite.updateHitbox();
	menuFrameSprite.setPosition(FlxG.width * 0.265 - menuFrameSprite.width * 0.5, (FlxG.height - menuFrameSprite.height) * 0.5);
	menuFrameSprite.antialiasing = Options.antialiasing;
	frameBase.x = menuFrameSprite.x;
	frameBase.y = menuFrameSprite.y;

	previewRect.x = menuFrameSprite.x + 270 * frameBase.scale;
	previewRect.y = menuFrameSprite.y + 260 * frameBase.scale;
	previewRect.w = previewRect.baseW = 1040 * frameBase.scale;
	previewRect.h = previewRect.baseH = 1120 * frameBase.scale;

	camPreview = new FlxCamera(Std.int(previewRect.x), Std.int(previewRect.y), Std.int(previewRect.w), Std.int(previewRect.h));
	camMenu = new FlxCamera();
	for (cam in [camPreview, camMenu]) {
		cam.bgColor = 0x00000000;
		cam.scroll.set();
		FlxG.cameras.add(cam, false);
	}

	for (index => option in MENU_OPTIONS) {
		var sprite = new FunkinSprite(0, 0, Paths.image("menus/main/previews/" + option.preview));
		sprite.antialiasing = Options.antialiasing;
		sprite.cameras = [camPreview];
		sprite.alpha = index == currentMenuIndex ? 1 : 0;
		coverPreviewSprite(sprite);
		previewSprites.push(sprite);
		preserveMenuArt(sprite);
		add(sprite);
	}

	playVideo = new FlxVideoSprite();
	playVideo.cameras = [camPreview];
	playVideo.antialiasing = Options.antialiasing;
	playVideo.visible = false;
	playVideo.bitmap.onEndReached.add(() -> openSelection(0));
	playVideo.bitmap.onFormatSetup.add(() -> { if (playVideo != null && playVideo.bitmap != null && !playVideoStarted) playVideo.bitmap.volume = 0; });
	playVideo.load(Assets.getPath(Paths.video("MENU_Play")));
	playVideo.bitmap.volume = 0;
	preserveMenuArt(playVideo);
	insert(members.indexOf(previewSprites[0]) + 1, playVideo);
	playVideo.play();

	previewStaticSprite = new FunkinSprite(0, 0, Paths.image("menus/main/previewstatic"));
	previewStaticSprite.addAnim("idle", "Static instance 1", 24, true);
	previewStaticSprite.playAnim("idle");
	previewStaticSprite.visible = false;
	add(previewStaticSprite);

	previewFilterVideo.visible = false;
	add(previewFilterVideo);
	if (previewFilterVideo.load(Assets.getPath(Paths.file("videos/MENU_Static.mov")), ["input-repeat=65535"]))
		previewFilterVideo.play();

	var glassGraphic = FlxG.bitmap.add(Paths.image("menus/main/previewglass"));
	var glassBitmap = glassGraphic != null ? glassGraphic.bitmap : null;
	if (glassBitmap != null && previewStaticSprite.graphic != null) {
		previewBlend = new CustomShader("#MenuBlend");
		previewBlend.layer0 = previewStaticSprite.graphic.bitmap;
		previewBlend.layer1 = glassBitmap;
		previewBlend.layer2 = glassBitmap;
		previewBlend.layerRect0 = [0.0, 0.0, 1.0, 1.0];
		previewBlend.layerRect1 = [0.0, 0.0, 1.0, 1.0];
		previewBlend.layerRect2 = [0.0, 0.0, 1.0, 1.0];
		previewBlend.layerAlpha = [PREVIEW_STATIC_ALPHA, 1.0, 0.0];
		previewBlend.layerMode = [1.0, 2.0, 1.0];
		camPreview.addShader(previewBlend);
	}

	menuDiscSprite = new FunkinSprite(0, 0, Paths.image("menus/main/disc"));
	discBaseScale = (FlxG.height * 1.30) / menuDiscSprite.height;
	menuDiscSprite.scale.set(discBaseScale, discBaseScale);
	menuDiscSprite.updateHitbox();
	menuDiscSprite.setPosition(FlxG.width + 28 - menuDiscSprite.width * 0.5, FlxG.height * 0.5 - menuDiscSprite.height * 0.5);
	menuDiscSprite.antialiasing = Options.antialiasing;
	menuDiscSprite.cameras = [camMenu];
	menuDiscSprite.forceIsOnScreen = true;
	menuDiscSprite.graphic.persist = true;
	add(menuDiscSprite);
	addGlowOverlay(menuDiscSprite, 0.02, 0.20, 2.8, 0.0);

	menuFrameSprite.cameras = [camMenu];
	add(menuFrameSprite);
	addGlowOverlay(menuFrameSprite, 0.03, 0.24, 2.5, 0.6);

	selectorArrowSprite = new FunkinSprite(0, 0, Paths.image("menus/main/selectorarrow"));
	selectorArrowSprite.antialiasing = Options.antialiasing;
	selectorArrowSprite.cameras = [camMenu];
	selectorArrowSprite.scale.set(0.48, 0.48);
	selectorArrowSprite.updateHitbox();
	add(selectorArrowSprite);
	addGlowOverlay(selectorArrowSprite, 0.04, 0.30, 2.1, 1.1);

	for (index => option in MENU_OPTIONS) {
		var button = new FunkinSprite(0, 0);
		button.frames = Paths.getFrames("menus/main/menubuttons");
		button.addAnim("off", option.button + "0", 0, false);
		button.addAnim("on", option.button + "1", 0, false);
		button.playAnim(index == currentMenuIndex ? "on" : "off");
		button.antialiasing = Options.antialiasing;
		button.cameras = [camMenu];
		button.scrollFactor.set();
		menuButtons.push(button);
		add(button);
	}

	buttonGlow = new FunkinSprite(0, 0);
	buttonGlow.frames = Paths.getFrames("menus/main/menubuttons");
	for (option in MENU_OPTIONS) buttonGlow.addAnim(option.button, option.button + "1", 0, false);
	buttonGlow.playAnim(MENU_OPTIONS[currentMenuIndex].button);
	buttonGlow.antialiasing = Options.antialiasing;
	buttonGlow.cameras = [camMenu];
	buttonGlow.scrollFactor.set();
	buttonGlow.blend = BlendMode.ADD;
	add(buttonGlow);
	FlxTween.tween(buttonGlowPulse, {alpha: 0.32}, 2.2, {ease: FlxEase.sineInOut, type: 4, startDelay: 0.4});

	var buildInfo = new FunkinText(10, FlxG.height - 25, 460, "Irida V4 - 1.0.0a", 16, true);
	buildInfo.antialiasing = Options.antialiasing;
	buildInfo.cameras = [camMenu];
	buildInfo.scrollFactor.set();
	buildInfo.alpha = 0.78;
	add(buildInfo);

	topSpikesBackdrop = new FlxBackdrop(Paths.image("menus/main/spikestop"), FlxAxes.X);
	bottomSpikesBackdrop = new FlxBackdrop(Paths.image("menus/main/spikesbottom"), FlxAxes.X);
	for (i => spikes in [topSpikesBackdrop, bottomSpikesBackdrop]) {
		spikes.cameras = [camMenu];
		spikes.scrollFactor.set();
		spikes.velocity.x = i == 0 ? -42 : 50;
		spikes.scale.set(0.62, 0.62);
		spikes.updateHitbox();
		spikes.y = i == 0 ? -10 : FlxG.height - spikes.height + 10;
		spikes.antialiasing = Options.antialiasing;
		spikes.alpha = 0.84;
		add(spikes);
		FlxTween.tween(spikes, {alpha: 1.0}, 2.6, {ease: FlxEase.sineInOut, type: 4, startDelay: i * 1.1});
	}
}

function update(elapsed:Float):Void {
	animationTime += elapsed;
	backgroundSprite.angle = (backgroundSprite.angle + elapsed * 1.5) % 360;

	if (selectionTransitionActive && !selectionDestinationOpened && previewZoomActive) {
		previewZoomElapsed += elapsed;
		if (pendingMenuIndex == 0 && FlxG.sound.music != null) {
			FlxG.sound.music.volume = lerp(FlxG.sound.music.volume, 0, 0.08);
			FlxG.sound.music.pitch = lerp(FlxG.sound.music.pitch, 0.25, 0.08);
		}
		if (previewZoomElapsed >= 1.55) {
			selectionDestinationOpened = true;
			if (pendingMenuIndex == 0) {
				if (!playVideoStarted && playVideoReady) {
					playVideoStarted = true;
					playVideo.visible = true;
					var v = FlxG.sound.muted ? 0 : Std.int((FlxG.sound.applySoundCurve != null ? FlxG.sound.applySoundCurve(FlxG.sound.volume) : FlxG.sound.volume) * Options.volumeMusic * 100);
					playVideo.bitmap.volume = v;
					playVideo.resume();
				} else if (!playVideoReady) selectionDestinationOpened = false;
			} else openSelection(pendingMenuIndex);
		}
	}

	var zoomT = previewZoomActive ? FlxMath.bound(previewZoomElapsed / 1.55, 0, 1) : 0;
	var zoomEase = zoomT * zoomT * zoomT * (zoomT * (zoomT * 6 - 15) + 10);

	if (previewZoomActive) {
		previewRect.w = FlxMath.lerp(previewRect.baseW, FlxG.width, zoomEase);
		previewRect.h = FlxMath.lerp(previewRect.baseH, FlxG.height, zoomEase);
		camPreview.setPosition(FlxMath.lerp(previewRect.x, 0, zoomEase), FlxMath.lerp(previewRect.y, 0, zoomEase));
		camPreview.setSize(Std.int(previewRect.w), Std.int(previewRect.h));
		camPreview.zoom = 1;

		var frameZoom = frameBase.scale * (1 + zoomEase * 1.35);
		menuFrameSprite.scale.set(frameZoom, frameZoom);
		menuFrameSprite.updateHitbox();
		menuFrameSprite.setPosition(
			FlxMath.lerp(frameBase.x, -FlxG.width * 0.64, zoomEase),
			FlxMath.lerp(frameBase.y, -FlxG.height * 0.64, zoomEase)
		);
	}

	var filterFade = 1 - zoomEase;
	if (previewBlend != null && previewStaticSprite != null && previewStaticSprite.frame != null && previewStaticSprite.graphic != null) {
		var sf = previewStaticSprite.frame.frame;
		previewBlend.layerRect0[0] = (sf.x + 0.5) / previewStaticSprite.graphic.width;
		previewBlend.layerRect0[1] = (sf.y + 0.5) / previewStaticSprite.graphic.height;
		previewBlend.layerRect0[2] = (sf.width - 1) / previewStaticSprite.graphic.width;
		previewBlend.layerRect0[3] = (sf.height - 1) / previewStaticSprite.graphic.height;
		previewBlend.layerAlpha[0] = filterFade * PREVIEW_STATIC_ALPHA;
		previewBlend.layerAlpha[1] = filterFade;
		if (previewFilterVideo != null && previewFilterVideo.bitmap != null && previewFilterVideo.bitmap.bitmapData != null) {
			previewBlend.layer2 = previewFilterVideo.bitmap.bitmapData;
			previewBlend.layerAlpha[2] = filterFade;
		}
	}

	for (index => sprite in previewSprites) {
		sprite.alpha = lerp(sprite.alpha, index == currentMenuIndex ? 1 : 0, 0.12);
		coverPreviewSprite(
			sprite,
			previewZoomActive ? 0 : Math.sin(animationTime * 0.37 + index) * 10,
			previewZoomActive ? 0 : Math.cos(animationTime * 0.29 + index) * 6
		);
	}

	if (playVideoReady) {
		playVideo.alpha = currentMenuIndex == 0 && playVideoStarted ? 1 : 0;
		var fit = Math.max(previewRect.w / playVideo.frameWidth, previewRect.h / playVideo.frameHeight);
		playVideo.scale.set(fit, fit);
		playVideo.updateHitbox();
		playVideo.setPosition((previewRect.w - playVideo.width) * 0.5, (previewRect.h - playVideo.height) * 0.5);
	}

	var discCX = FlxG.width + 28;
	var discCY = FlxG.height * 0.5;
	menuWheelPosition = lerp(menuWheelPosition, menuWheelTarget, 0.16);
	var discScale = discBaseScale * (1 + Math.sin(animationTime * 1.15) * 0.006 + zoomEase * 0.32);
	menuDiscSprite.angle = lerp(menuDiscSprite.angle, menuWheelPosition * 32 + Math.sin(animationTime * 0.7) * 1.2, selectionTransitionActive ? 0.035 : 0.08);
	menuDiscSprite.scale.set(lerp(menuDiscSprite.scale.x, discScale, 0.03), lerp(menuDiscSprite.scale.y, discScale, 0.03));
	menuDiscSprite.updateHitbox();
	menuDiscSprite.setPosition(discCX - menuDiscSprite.width * 0.5 + zoomEase * 210, discCY - menuDiscSprite.height * 0.5);

	var arrowPulse = 0.48 * (1 + Math.sin(animationTime * 4.0) * 0.01);
	selectorArrowSprite.scale.set(arrowPulse, arrowPulse);
	selectorArrowSprite.updateHitbox();
	selectorArrowSprite.setPosition(
		discCX - 453 - selectorArrowSprite.width - zoomEase * 180 + Math.sin(animationTime * 1.6) * 2,
		discCY - selectorArrowSprite.height * 0.5
	);
	selectorArrowSprite.alpha = lerp(selectorArrowSprite.alpha, selectionTransitionActive ? 0 : 1, 0.08);
	backgroundSprite.setPosition(
		selectorArrowSprite.x + selectorArrowSprite.width * 0.5 - backgroundSprite.width * 0.5,
		selectorArrowSprite.y + selectorArrowSprite.height * 0.5 - backgroundSprite.height * 0.5
	);

	topSpikesBackdrop.y = -10 + Math.sin(animationTime * 1.1) * 3 - zoomEase * 45;
	bottomSpikesBackdrop.y = FlxG.height - bottomSpikesBackdrop.height + 10 + Math.cos(animationTime * 1.1) * 3 + zoomEase * 45;
	camMenu.zoom = 1 + zoomEase * 0.46;
	camMenu.alpha = backgroundSprite.alpha = 1 - zoomEase;

	var count = MENU_OPTIONS.length;
	var half = count * 0.5;
	for (index => button in menuButtons) {
		var vIdx:Float = index;
		while (vIdx - menuWheelTarget > half) vIdx -= count;
		while (vIdx - menuWheelTarget < -half) vIdx += count;
		var offset = vIdx - menuWheelPosition;
		var offsetAbs = Math.abs(offset);
		var optionAngle = 180 - offset * 32;
		var radius = 300 + offsetAbs * 8;
		var srcW = button.frameWidth > 0 ? button.frameWidth : button.width / Math.max(button.scale.x, 0.001);
		var targetScale = (index == currentMenuIndex ? 1.18 : 0.88 - offsetAbs * 0.05) * (previewZoomActive && index == currentMenuIndex ? 1.08 : 1);
		targetScale = Math.min(targetScale, 276 / srcW);

		button.scale.set(lerp(button.scale.x, targetScale, 0.18), lerp(button.scale.y, targetScale, 0.18));
		button.updateHitbox();
		var rad = optionAngle * Math.PI / 180;
		button.x = lerp(button.x, discCX + Math.cos(rad) * radius - button.width * 0.5, 0.18);
		button.y = lerp(button.y, discCY + Math.sin(rad) * radius - button.height * 0.5 + Math.sin(animationTime * 1.5 + index) * 2, 0.18);
		button.angle = lerp(button.angle, (optionAngle - 180) * 0.78, 0.16);

		var targetAlpha = selectionTransitionActive
			? (index == currentMenuIndex && !previewZoomActive ? 1 : 0)
			: (offsetAbs > 2.45 ? 0 : Math.max(0, 1 - offsetAbs * 0.28));
		button.alpha = !selectionTransitionActive && offsetAbs > 2.45 ? 0 : lerp(button.alpha, targetAlpha, 0.14);
	}

	for (link in glowLinks) {
		var s:FunkinSprite = link.src;
		var d:FunkinSprite = link.dst;
		d.scale.copyFrom(s.scale);
		d.updateHitbox();
		d.setPosition(s.x, s.y);
		d.angle = s.angle;
		d.alpha = s.alpha * link.state.alpha;
	}
	if (buttonGlow != null && menuButtons.length > currentMenuIndex) {
		var sel = menuButtons[currentMenuIndex];
		var animName = MENU_OPTIONS[currentMenuIndex].button;
		if (buttonGlow.getAnimName() != animName) buttonGlow.playAnim(animName);
		buttonGlow.scale.copyFrom(sel.scale);
		buttonGlow.updateHitbox();
		buttonGlow.setPosition(sel.x, sel.y);
		buttonGlow.angle = sel.angle;
		buttonGlow.visible = sel.visible;
		buttonGlow.alpha = sel.alpha * buttonGlowPulse.alpha;
	}

	if (selectionTransitionActive) return;

	var direction = (controls.UP_P || controls.LEFT_P ? -1 : 0) + (controls.DOWN_P || controls.RIGHT_P ? 1 : 0) - FlxG.mouse.wheel;
	if (direction != 0) {
		menuWheelTarget += direction;
		currentMenuIndex = FlxMath.wrap(menuWheelTarget, 0, count - 1);
		for (index => button in menuButtons) {
			var anim = index == currentMenuIndex ? "on" : "off";
			if (button.getAnimName() != anim) button.playAnim(anim);
		}
		FlxG.sound.play(Paths.sound("menu/scroll"), 0.7);
	}

	if (Options.devMode && FlxG.keys.justPressed.TAB) {
		confirmSound.play(true);
		persistentUpdate = false;
		persistentDraw = true;
		openSubState(new EditorPicker());
	}

	if (controls.BACK) FlxG.switchState(new TitleState());

	if (controls.ACCEPT) {
		selectionTransitionActive = true;
		selectionDestinationOpened = false;
		pendingMenuIndex = currentMenuIndex;
		previewZoomElapsed = 0;
		previewZoomActive = false;
		confirmSound.play(true);
		FlxFlicker.flicker(menuButtons[pendingMenuIndex], 0.56, Options.flashingMenu ? 0.06 : 0.15, false, false, (_) -> {
			if (!selectionDestinationOpened) { previewZoomActive = true; previewZoomElapsed = 0; }
		});
	}
}

function postUpdate():Void {
	if (!playVideoReady && playVideo.bitmap.bitmapData != null && playVideo.bitmap.time > 0) {
		playVideoReady = true;
		playVideo.pause();
		playVideo.bitmap.time = 0;
	}
}

function openSelection(selectedIndex:Int):Void {
	switch (selectedIndex) {
		case 0:
			MusicBeatState.skipTransOut = MusicBeatState.skipTransIn = true;
			PlayState.loadSong("irida", "normal");
			FlxG.switchState(new PlayState());
		case 1: FlxG.switchState(new ModState("irida/computer"));
		case 2: FlxG.switchState(new ModState("irida/gallery"));
		case 3: FlxG.switchState(new ModState("irida/credits"));
		case 4: FlxG.switchState(new OptionsMenu());
	}
}

function coverPreviewSprite(sprite:FunkinSprite, offsetX:Float = 0, offsetY:Float = 0):Void {
	var sw = sprite.frameWidth > 0 ? sprite.frameWidth : sprite.width;
	var sh = sprite.frameHeight > 0 ? sprite.frameHeight : sprite.height;
	var scale = Math.max(previewRect.w / sw, previewRect.h / sh);
	sprite.scale.set(scale, scale);
	sprite.updateHitbox();
	sprite.setPosition((previewRect.w - sprite.width) * 0.5 + offsetX, (previewRect.h - sprite.height) * 0.5 + offsetY);
}

function destroy():Void {
	for (v in [playVideo, previewFilterVideo])
		if (v != null && v.bitmap != null) v.stop();
	playVideo = previewFilterVideo = null;
	for (link in glowLinks) FlxTween.cancelTweensOf(link.state);
	glowLinks.resize(0);
	FlxTween.cancelTweensOf(buttonGlowPulse);
	for (spikes in [topSpikesBackdrop, bottomSpikesBackdrop]) if (spikes != null) FlxTween.cancelTweensOf(spikes);
	for (cam in [camPreview, camMenu]) if (cam != null && FlxG.cameras.list.contains(cam)) FlxG.cameras.remove(cam, true);
	camPreview = camMenu = null;
}
