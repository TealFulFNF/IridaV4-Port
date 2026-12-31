import flixel.sound.FlxSound;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;
import openfl.display.BlendMode;
import Sys;
import funkin.backend.utils.DiscordUtil;

var camGameOver:FlxCamera;
var gameOverMusic:FlxSound;
var flashSound:FlxSound;

var rippleShader:CustomShader;
var vhsShader:CustomShader;

var sceneSprites:Array<FunkinSprite> = [];
var sequenceTimers:Array<FlxTimer> = [];

var retrySprite:FunkinSprite;
var jeffySprite:FunkinSprite;
var blackCover:FunkinSprite;
var flashSprites:Array<FunkinSprite> = [];

var endingActive:Bool = false;
var effectTime:Float = 0;

function create(event):Void {
	event.cancel();
	DiscordUtil.call("onGameOver", []);
	FlxG.sound.music.stop();

	camGameOver = new FlxCamera();
	camGameOver.bgColor = FlxColor.BLACK;
	FlxG.cameras.add(camera = camGameOver, false);

	rippleShader = new CustomShader("ZGE_Distortion Ripple");
	rippleShader.positionX = 1.0;
	rippleShader.positionY = 1.0;
	rippleShader.amount = 0.25;
	rippleShader.intensity = 0.5;
	rippleShader.iTime = 0;
	vhsShader = new CustomShader("ZGE_VHS Backroom");
	vhsShader.noiseAmount = 1.0;
	vhsShader.streakAmount = 1.0;
	vhsShader.luminance = 0.5;
	vhsShader.iTime = 0;
	camGameOver.addShader(vhsShader);

	for (asset in ["Background", "Jeffy", "Marvin", "Light", "Retry", "Flash_Jeffy", "Flash_FinalJeffy"]) {
		var sprite = new FunkinSprite(0, 0, Paths.image("menus/gameover/irida/" + asset.toLowerCase()));
		var scale = Math.max(FlxG.width / sprite.width, FlxG.height / sprite.height);
		sprite.scale.set(scale, scale);
		sprite.updateHitbox();
		sprite.screenCenter();
		sprite.camera = camGameOver;
		sprite.scrollFactor.set();
		sprite.antialiasing = Options.antialiasing;
		add(sprite);
		switch (asset) {
			case "Jeffy": jeffySprite = sprite;
			case "Light":
				sprite.blend = BlendMode.ADD;
				sprite.alpha = 0.22;
			case "Retry":
				retrySprite = sprite;
				sprite.alpha = 0;
				sprite.shader = rippleShader;
			case "Flash_Jeffy", "Flash_FinalJeffy":
				sprite.visible = false;
				flashSprites.push(sprite);
		}

		if (!StringTools.startsWith(asset, "Flash_")) sceneSprites.push(sprite);
	}
	blackCover = new FunkinSprite().makeSolid(FlxG.width, FlxG.height, FlxColor.BLACK);
	blackCover.camera = camGameOver;
	blackCover.visible = true;
	insert(members.indexOf(flashSprites[0]), blackCover);

	var jeffyEndY = jeffySprite.y;
	jeffySprite.y += 260;
	FlxTween.tween(blackCover, {alpha: 0}, 2, {
		ease: FlxEase.sineInOut,
		onComplete: function(_) {
			blackCover.visible = false;
			FlxTween.tween(retrySprite, {alpha: 1}, 0.6, {ease: FlxEase.quadOut});
		}
	});
	sequenceTimers.push(new FlxTimer().start(8, function(_) {
		FlxTween.tween(jeffySprite, {y: jeffyEndY}, 12, {ease: FlxEase.sineInOut});
	}));
	gameOverMusic = FlxG.sound.load(Paths.music("irida-gameover"), 1, false);
	flashSound = FlxG.sound.load(Paths.sound("GAMEOVER_Flash"), 1, false);
	gameOverMusic.onComplete = function() {
		endingActive = true;
		for (sprite in sceneSprites) {
			FlxTween.cancelTweensOf(sprite);
			sprite.visible = false;
		}

		blackCover.visible = true;
		FlxTween.cancelTweensOf(blackCover);
		blackCover.alpha = 1;

		sequenceTimers.push(new FlxTimer().start(0.35, function(timer) {
			switch (timer.elapsedLoops) {
				case 1:
					flashSprites[0].visible = true;
					flashSound.play();
				case 2: flashSprites[0].visible = false;
				case 3: flashSprites[1].visible = true;
				case 4: Sys.exit(1);
			}
		}, 4));
	};
	gameOverMusic.play();
	if (gameOverMusic.length > 4000) {
		sequenceTimers.push(new FlxTimer().start(gameOverMusic.length / 1000 - 4, function(_) {
			for (sprite in sceneSprites) {
				if (sprite == jeffySprite) continue;
				FlxTween.tween(sprite, {alpha: 0}, 2, {ease: FlxEase.quadInOut});
			}
		}));
	}
}

function update(elapsed:Float):Void {
	effectTime += elapsed;
	rippleShader.iTime = effectTime;
	vhsShader.iTime = effectTime;
	if (endingActive || (!controls.ACCEPT && !controls.BACK)) return;
	gameOverMusic.stop();
	FlxG.switchState(controls.ACCEPT ? new PlayState() : new MainMenuState());
}

function destroy():Void {
	FlxTween.cancelTweensOf(blackCover);
	for (timer in sequenceTimers) timer.cancel();
	for (sprite in sceneSprites) FlxTween.cancelTweensOf(sprite);

	gameOverMusic.onComplete = null;
	gameOverMusic.stop();
	flashSound.stop();
	FlxG.cameras.remove(camGameOver);
}