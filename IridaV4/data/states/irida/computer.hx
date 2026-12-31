import StringTools;
import flixel.FlxCamera;
import flixel.addons.display.FlxTiledSprite;
import flixel.group.FlxGroup;
import flixel.text.FlxText.FlxTextBorderStyle;
import hxvlc.flixel.FlxVideoSprite;
import openfl.display.BlendMode;
import openfl.utils.Assets;

var camInterface:FlxCamera;
var camForeground:FlxCamera;

var screenTexture:FunkinSprite;
var screenDiamonds:FlxTiledSprite;
var screenGlitch:FunkinSprite;
var screenGlow:FunkinSprite;
var screenJitter:CustomShader;

var typedCode:FunkinText;
var resultText:FunkinText;
var promptTitle:FunkinText;
var shuckies:FlxGroup = new FlxGroup();
var activeVideo:FlxVideoSprite = null;
var videoPlaying:Bool = false;
var videoPausedMusic:Bool = false;
var frostyLocked:Bool = false;
var frostyBg:FunkinSprite = null;
var frostySprite:FunkinSprite = null;

var laptopHum:Dynamic;
var revealTimer:FlxTimer;
var glitchTimer:FlxTimer;

var revealing:Bool = false;
var screenOn:Bool = false;
var animationTime:Float = 0;

function create():Void {
	FlxG.camera.bgColor = FlxColor.BLACK;
	camInterface = new FlxCamera();
	camForeground = new FlxCamera();
	for (camTarget in [camInterface, camForeground]) {
		camTarget.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(camTarget, false);
	}
	add(new FunkinSprite(0, 0, Paths.image("menus/computer/bg")));

	screenTexture = new FunkinSprite(405, 117, Paths.image("menus/computer/screentexture"));
	screenDiamonds = new FlxTiledSprite(Paths.image("menus/computer/screendiamond"), 470, 260);
	screenDiamonds.setPosition(405, 112);
	for (sprite in [screenTexture, screenDiamonds]) {
		sprite.camera = camInterface;
		sprite.antialiasing = Options.antialiasing;
		sprite.alpha = 0;
		add(sprite);
	}

	typedCode = new FunkinText(410, 244, 460, "|", 24, false);
	resultText = new FunkinText(410, 284, 460, "", 24, false);
	promptTitle = new FunkinText(405, 192, 470, "Enter Text", 30, false);
	for (text in [typedCode, resultText, promptTitle]) {
		text.camera = camInterface;
		text.setFormat(Paths.font(text == promptTitle ? "MARIO_Font_v3_Solid.otf" : "vcr.ttf"), text == promptTitle ? 30 : 24, 0xFFFFC6C6);
		text.alignment = "center";
		text.borderStyle = FlxTextBorderStyle.OUTLINE;
		text.borderColor = FlxColor.BLACK;
		text.borderSize = 1;
		text.antialiasing = Options.antialiasing;
		add(text);
	}
	resultText.alpha = 0;

	screenGlitch = new FunkinSprite(405, 116).makeSolid(470, 260, FlxColor.RED);
	screenGlitch.camera = camInterface;
	screenGlitch.blend = BlendMode.ADD;
	screenGlitch.alpha = 0;
	add(screenGlitch);

	camInterface.alpha = 0;
	var bloom = new CustomShader("ZGE_Youlean Bloom");
	bloom.amount = 0.12; bloom.threshold = 0.6; bloom.radius = 8; bloom.zgeMode = 0;
	bloom.radiusMultiplier = 1; bloom.gamma = 1; bloom.opacity = 1; bloom.effectMix = 1;
	camInterface.addShader(bloom);

	screenJitter = new CustomShader("ZGE_Dubswitcher Jitter Glitch");
	screenJitter.iTime = 0; screenJitter.iterate = 0; screenJitter.sliceScale = 0; screenJitter.frameBlend = 0;
	screenJitter.effectMix = 0.08; screenJitter.strength = 0.0008; screenJitter.sliceAngle = 0.25; screenJitter.sliceLength = 0.0001;
	camInterface.addShader(screenJitter);

	var computer = new FunkinSprite(0, 0, Paths.image("menus/computer/computer"));
	screenGlow = new FunkinSprite(0, 0, Paths.image("menus/computer/screenglow"));
	for (sprite in [computer, screenGlow]) {
		sprite.camera = camForeground;
		sprite.antialiasing = Options.antialiasing;
		add(sprite);
	}
	screenGlow.blend = BlendMode.ADD;
	screenGlow.alpha = 0;

	shuckies.cameras = [camForeground];
	add(shuckies);

	FlxG.mouse.visible = true;
	laptopHum = FlxG.sound.load(Paths.sound("codes/hum-laptop"), 1.6, true);
	FlxG.stage.window.onTextInput.add(onTypeCode);
}

function update(elapsed:Float):Void {
	animationTime += elapsed;
	screenJitter.iTime = animationTime;
	var cameraLerp = revealing ? 0.09 : 0.04;
	FlxG.camera.zoom = lerp(FlxG.camera.zoom, screenOn && !revealing ? 1.75 : 1, cameraLerp);
	FlxG.camera.scroll.y = lerp(FlxG.camera.scroll.y, screenOn && !revealing ? -112.5 : 0, cameraLerp);
	camInterface.alpha = screenOn ? 1 : 0;
	screenGlow.alpha = screenOn ? 0.96 + Math.sin(animationTime * 11) * 0.025 : 0;
	for (camTarget in [camInterface, camForeground]) {
		camTarget.zoom = FlxG.camera.zoom;
		camTarget.scroll.copyFrom(FlxG.camera.scroll);
	}
	screenTexture.alpha = lerp(screenTexture.alpha, 0.62, 0.18);
	screenDiamonds.alpha = lerp(screenDiamonds.alpha, 0.45, 0.18);
	screenDiamonds.scrollX -= elapsed * 18;
	screenDiamonds.scrollY += elapsed * 12;

	var index = shuckies.members.length;
	while (index-- > 0) {
		var sprite = shuckies.members[index];
		if (sprite == null || sprite.x + sprite.width >= 0) continue;
		shuckies.remove(sprite, true);
		sprite.destroy();
	}

	if (frostyLocked) return;

	if (videoPlaying) {
		if (activeVideo != null && activeVideo.bitmap != null)
			activeVideo.bitmap.volume = getGameVideoVolume();
		if (controls.BACK && !FlxG.keys.justPressed.BACKSPACE) stopComputerVideo();
		return;
	}
	if (controls.BACK && !FlxG.keys.justPressed.BACKSPACE) {
		FlxG.switchState(new ModState("irida/mainmenu"));
		return;
	}
	if (!screenOn) {
		var clickedMonitor = FlxG.mouse.justPressed && FlxG.mouse.x >= 405 && FlxG.mouse.x <= 875 && FlxG.mouse.y >= 120 && FlxG.mouse.y <= 380;
		if (clickedMonitor || controls.ACCEPT) {
			screenOn = true;
			FlxG.stage.window.textInputEnabled = true;
			FlxG.sound.play(Paths.sound("codes/start-laptop"), 2);
			laptopHum.play();
		}
		return;
	}
	if (revealing) return;

	if (FlxG.keys.justPressed.BACKSPACE) {
		typedCode.visible = true;
		typedCode.text = typedCode.text.substr(0, Math.max(0, typedCode.text.length - 1));
		if (typedCode.text == "") typedCode.text = "|";
		FlxG.sound.play(Paths.sound("codes/windows-menu-command", null, "wav"), 3.5);
	}

	if (FlxG.keys.justPressed.ENTER) {
		FlxTween.cancelTweensOf(resultText);
		var accepted = true;
		switch (StringTools.trim(typedCode.text).toUpperCase()) {
			case "SHUCKIES":
				resultText.text = "Go my shucklings";
				for (sprite in shuckies.members) if (sprite != null) sprite.destroy();
				shuckies.clear();
				FlxG.sound.play(Paths.sound("MENU_Shuckies"), 2);
				revealing = true;
				typedCode.visible = false;
				for (i in 0...FlxG.random.int(5, 15)) {
					var sprite = new FunkinSprite();
					sprite.frames = Paths.getSparrowAtlas("menus/computer/shuckies");
					sprite.animation.addByPrefix("run", "shuckyrun", 72, true);
					sprite.playAnim("run");
					sprite.camera = camForeground;
					preserveMenuArt(sprite);
					sprite.antialiasing = Options.antialiasing;
					sprite.scale.set(0.5, 0.5);
					sprite.updateHitbox();
					sprite.setPosition(FlxG.width + 200 * i, FlxG.height - sprite.height - 50);
					sprite.velocity.x = -FlxG.random.int(500, 1000);
					sprite.moves = true;
					shuckies.add(sprite);
				}
				revealTimer = new FlxTimer().start(3, (_) -> { revealing = false; typedCode.visible = true; });
			case "PLUSH", "PLUSHIE":
				FlxG.save.data.iridaPlushie = !FlxG.save.data.iridaPlushie;
				FlxG.save.flush();
				resultText.text = "Plushie: " + (FlxG.save.data.iridaPlushie ? "Enabled" : "Disabled");
			case "ATOMBOMB":
				startComputerVideo("computer/atombomb", true);
				resultText.text = "";
			case "SPLINKY":
				startComputerVideo(FlxG.random.bool(50) ? "computer/splinky1" : "computer/splinky2", false);
				resultText.text = "";
			case "ENDLESS":
				accepted = false;
				resultText.text = "You tried lol";
			case "RAINY":
				resultText.text = "Thank you for everything";
			case "TO LOVE AGAIN":
				resultText.text = "shush";
			case "FROSTY":
				activateFrosty();
				return;
			default:
				accepted = false;
				resultText.text = "Code: DENIED";
		}
		FlxG.sound.play(Paths.sound("codes/" + (accepted ? "windows-pop-up-blocked" : "windows-critical-stop"), null, "wav"), 3.6);
		typedCode.text = "|";
		resultText.alpha = 1;
		FlxTween.tween(resultText, {alpha: 0}, 2, {startDelay: 0.5});
		if (glitchTimer != null) glitchTimer.cancel();
		glitchTimer = new FlxTimer().start(0.035, (timer) -> {
			var strength = Math.pow(1 - timer.elapsedLoops / timer.loops, 1.7);
			screenGlitch.alpha = (timer.elapsedLoops % 2 == 1 ? 0.65 : 0.12) * strength;
		}, 10);
	}
}

function getGameVideoVolume():Int {
	if (FlxG.sound.muted) return 0;
	var master = FlxG.sound.applySoundCurve != null ? FlxG.sound.applySoundCurve(FlxG.sound.volume) : FlxG.sound.volume;
	return Std.int(Math.max(0, Math.min(100, Math.round(master * Options.volumeMusic * 100))));
}

function activateFrosty():Void {
	stopComputerVideo();
	frostyLocked = true;
	FlxG.stage.window.textInputEnabled = false;
	typedCode.visible = false;
	promptTitle.visible = false;
	resultText.visible = false;
	FlxG.sound.play(Paths.sound("codes/windows-pop-up-blocked", null, "wav"), 3.6);

	frostyBg = new FunkinSprite(405, 117).makeSolid(470, 258, FlxColor.BLACK);
	frostyBg.camera = camInterface;
	preserveMenuArt(frostyBg);
	insert(members.indexOf(screenGlitch), frostyBg);

	frostySprite = new FunkinSprite(405, 117, Paths.image("menus/computer/frosty"));
	var sc = Math.min(470 / Math.max(1, frostySprite.width), 258 / Math.max(1, frostySprite.height));
	frostySprite.scale.set(sc, sc);
	frostySprite.updateHitbox();
	frostySprite.setPosition(405 + (470 - frostySprite.width) * 0.5, 117 + (258 - frostySprite.height) * 0.5);
	frostySprite.camera = camInterface;
	frostySprite.antialiasing = Options.antialiasing;
	preserveMenuArt(frostySprite);
	insert(members.indexOf(screenGlitch), frostySprite);
}

function onTypeCode(input:String):Void {
	if (!screenOn || revealing || videoPlaying || frostyLocked) return;
	var code = typedCode.text == "|" ? "" : typedCode.text;
	for (index in 0...input.length) {
		var ch = input.charAt(index).toUpperCase();
		if (code.length < 32 && "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 ".indexOf(ch) >= 0) code += ch;
	}
	if (code == "" || code == typedCode.text) return;
	typedCode.text = code;
	typedCode.visible = true;
	FlxG.sound.play(Paths.sound("codes/windows-menu-command", null, "wav"), 3.5);
}

function startComputerVideo(videoName:String, pauseMusic:Bool):Void {
	stopComputerVideo();
	var vidPath = Paths.video(videoName);
	if (!Assets.exists(vidPath)) return;
	videoPlaying = true;
	videoPausedMusic = pauseMusic;
	typedCode.visible = false;
	promptTitle.visible = false;
	resultText.visible = false;
	if (pauseMusic && FlxG.sound.music != null) FlxG.sound.music.pause();
	if (laptopHum != null) laptopHum.pause();

	var video = new FlxVideoSprite(405, 117);
	activeVideo = video;
	video.camera = camInterface;
	video.antialiasing = false;
	preserveMenuArt(video);
	if (video.bitmap != null) {
		video.bitmap.onFormatSetup.add(() -> {
			if (activeVideo != video || video.bitmap == null || video.bitmap.bitmapData == null) return;
			video.setGraphicSize(470, 258);
			video.updateHitbox();
			video.setPosition(405, 117);
			video.bitmap.volume = getGameVideoVolume();
		});
		video.bitmap.onEndReached.add(() -> stopComputerVideo());
	}
	insert(members.indexOf(screenGlitch), video);
	if (video.load(Assets.getPath(vidPath))) video.play();
}

function stopComputerVideo():Void {
	var resumeMusic = videoPausedMusic;
	videoPlaying = false;
	videoPausedMusic = false;
	if (activeVideo != null) {
		if (activeVideo.bitmap != null) {
			activeVideo.bitmap.onFormatSetup.removeAll();
			activeVideo.bitmap.onEndReached.removeAll();
			activeVideo.stop();
		}
		remove(activeVideo, true);
		activeVideo.destroy();
		activeVideo = null;
	}
	typedCode.visible = !frostyLocked;
	promptTitle.visible = !frostyLocked;
	resultText.visible = !frostyLocked;
	if (resumeMusic && FlxG.sound.music != null) FlxG.sound.music.resume();
	if (laptopHum != null && screenOn) laptopHum.resume();
}

function beatHit(curBeat:Int):Void {
	typedCode.visible = !revealing && !videoPlaying && !frostyLocked && (typedCode.text != "|" || !typedCode.visible);
}

function destroy():Void {
	if (activeVideo != null && activeVideo.bitmap != null) activeVideo.stop();
	activeVideo = null;
	if (videoPausedMusic && FlxG.sound.music != null && !FlxG.sound.music.playing) FlxG.sound.music.resume();
	FlxG.stage.window.textInputEnabled = false;
	FlxG.stage.window.onTextInput.remove(onTypeCode);
	FlxTween.cancelTweensOf(resultText);
	if (revealTimer != null) revealTimer.cancel();
	if (glitchTimer != null) glitchTimer.cancel();
	if (laptopHum != null) laptopHum.destroy();
	for (camTarget in [camInterface, camForeground])
		if (camTarget != null && FlxG.cameras.list.contains(camTarget)) FlxG.cameras.remove(camTarget, true);
}
