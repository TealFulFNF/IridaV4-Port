import StringTools;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import haxe.Json;
import hxvlc.flixel.FlxVideoSprite;
import openfl.display.BlendMode;

var galleryGroups:Array<Dynamic> = Json.parse(Assets.getText(Paths.file("data/gallery.json")));

var artwork:FunkinSprite;
var outgoingArtwork:FunkinSprite;
var artworkVideo:FlxVideoSprite;
var staticVideo:FlxVideoSprite = new FlxVideoSprite();
var arrows:Array<Dynamic> = [];
var header:FunkinSprite;
var title:FunkinText;
var titleBaseY:Float = 0;
var animationTime:Float = 0;

static var galleryCategory:Int = 0;
static var galleryIndex:Int = 0;

function create():Void {
	FlxG.mouse.visible = false;
	staticVideo.load(Assets.getPath(Paths.file("videos/MENU_Static.mov")), ["input-repeat=65535"]);
	staticVideo.play();
	add(staticVideo);

	outgoingArtwork = new FunkinSprite();
	outgoingArtwork.visible = false;
	preserveMenuArt(outgoingArtwork);
	add(outgoingArtwork);

	artwork = new FunkinSprite();
	preserveMenuArt(artwork);
	add(artwork);

	var multiply = new FunkinSprite(0, 0, Paths.image("menus/gallery/multiply"));
	multiply.blend = BlendMode.MULTIPLY;
	add(multiply);
	add(new FunkinSprite(0, 0, Paths.image("menus/gallery/border")));

	header = new FunkinSprite(0, 0, Paths.image("menus/gallery/ui"));
	header.addAnim("category", "category");
	header.playAnim("category");
	header.scale.set(0.68, 0.68);
	header.updateHitbox();
	header.setPosition(FlxG.width - header.width - 116, 18);
	header.antialiasing = Options.antialiasing;
	add(header);

	title = new FunkinText(header.x + 14, header.y, header.width - 28, "", 18, false);
	title.alignment = "center";
	title.antialiasing = Options.antialiasing;
	titleBaseY = header.y + (header.height - 22) * 0.5;
	title.y = titleBaseY;
	add(title);

	var arrowDefs:Array<Dynamic> = [
		{dir: "left",  angle: -90, ax: -1, ay: 0},
		{dir: "right", angle:  90, ax:  1, ay: 0},
		{dir: "up",    angle:   0, ax:  0, ay: -1},
		{dir: "down",  angle: 180, ax:  0, ay:  1}
	];
	for (def in arrowDefs) {
		var sprite = new FunkinSprite(0, 0, Paths.image("menus/gallery/ui"));
		sprite.addAnim("idle", "idlearrow");
		sprite.addAnim("pressed", "pressedarrow");
		sprite.playAnim("idle");
		sprite.scale.set(0.62, 0.62);
		sprite.updateHitbox();
		sprite.angle = def.angle;
		sprite.antialiasing = Options.antialiasing;
		var bx:Float = def.ax < 0 ? 12.0 : (def.ax > 0 ? FlxG.width - sprite.width - 12.0 : (FlxG.width - sprite.width) * 0.5);
		var by:Float = def.ay < 0 ? 10.0 : (def.ay > 0 ? FlxG.height - sprite.height - 10.0 : (FlxG.height - sprite.height) * 0.5);
		sprite.setPosition(bx, by);
		add(sprite);
		arrows.push({sprite: sprite, dir: def.dir, ax: def.ax, ay: def.ay, x: bx, y: by});
	}

	changeArtwork(0, 0);
}

function fitArtwork(spr:FunkinSprite):Void {
	var scale = Math.min(960 / Math.max(1, spr.frameWidth), 480 / Math.max(1, spr.frameHeight));
	spr.scale.set(scale, scale);
	spr.updateHitbox();
	spr.screenCenter();
	spr.antialiasing = Options.antialiasing;
}

function changeArtwork(horizontal:Int, vertical:Int):Void {
	var slideX:Float = horizontal != 0 ? (horizontal > 0 ? 180.0 : -180.0) : 0.0;
	var slideY:Float = vertical != 0 ? (vertical > 0 ? 120.0 : -120.0) : 0.0;
	var hasSlide = slideX != 0 || slideY != 0;

	if (hasSlide && artwork.visible && artwork.graphic != null) {
		FlxTween.cancelTweensOf(outgoingArtwork);
		outgoingArtwork.loadGraphic(artwork.graphic);
		outgoingArtwork.scale.copyFrom(artwork.scale);
		outgoingArtwork.updateHitbox();
		outgoingArtwork.setPosition(artwork.x, artwork.y);
		outgoingArtwork.alpha = artwork.alpha;
		outgoingArtwork.antialiasing = Options.antialiasing;
		outgoingArtwork.visible = true;
		FlxTween.tween(outgoingArtwork, {
			x: outgoingArtwork.x - slideX,
			y: outgoingArtwork.y - slideY,
			alpha: 0
		}, 0.24, {ease: FlxEase.quartOut, onComplete: (_) -> outgoingArtwork.visible = false});
	} else {
		FlxTween.cancelTweensOf(outgoingArtwork);
		outgoingArtwork.visible = false;
	}

	galleryCategory = FlxMath.wrap(galleryCategory + vertical, 0, galleryGroups.length - 1);
	if (vertical != 0) galleryIndex = 0;
	var group = galleryGroups[galleryCategory];
	var files:Array<String> = group.items;
	galleryIndex = FlxMath.wrap(galleryIndex + horizontal, 0, files.length - 1);
	title.text = group.name + " (" + (galleryIndex + 1) + "/" + files.length + ")";
	titleBaseY = header.y + (header.height - title.height) * 0.5;

	if (artworkVideo != null) {
		FlxTween.cancelTweensOf(artworkVideo);
		remove(artworkVideo, true);
		artworkVideo.destroy();
		artworkVideo = null;
	}

	var path = files[galleryIndex];
	var isVideo = StringTools.endsWith(path, ".mp4") || StringTools.endsWith(path, ".mov");
	artwork.visible = !isVideo;
	if (!isVideo) {
		FlxTween.cancelTweensOf(artwork);
		artwork.loadGraphic(Paths.file(path));
		fitArtwork(artwork);
		var targetX = artwork.x;
		var targetY = artwork.y;
		artwork.alpha = 0;
		if (hasSlide) artwork.setPosition(targetX + slideX, targetY + slideY);
		FlxTween.tween(artwork, {x: targetX, y: targetY, alpha: 1}, hasSlide ? 0.26 : 0.2, {ease: FlxEase.quartOut});
		return;
	}

	var video = new FlxVideoSprite();
	artworkVideo = video;
	preserveMenuArt(video);
	video.alpha = 0;
	video.bitmap.onFormatSetup.add(() -> {
		if (artworkVideo != video || video.bitmap.bitmapData == null) return;
		var scale = Math.min(960 / video.bitmap.bitmapData.width, 480 / video.bitmap.bitmapData.height);
		video.scale.set(scale, scale);
		video.updateHitbox();
		video.screenCenter();
		video.bitmap.volume = 0;
		var targetX = video.x;
		var targetY = video.y;
		if (hasSlide) video.setPosition(targetX + slideX * 0.6, targetY + slideY * 0.6);
		FlxTween.tween(video, {x: targetX, y: targetY, alpha: 1}, 0.24, {ease: FlxEase.quartOut});
	});
	insert(members.indexOf(artwork), video);
	video.antialiasing = Options.antialiasing;
	if (video.load(Assets.getPath(Paths.file(path)), [":no-audio", ":input-repeat=65535"])) video.play();
}

function update(elapsed:Float):Void {
	animationTime += elapsed;
	title.y = titleBaseY + Math.sin(animationTime * 1.4) * 1.5;
	if (controls.LEFT_P || controls.RIGHT_P) {
		FlxG.sound.play(Paths.sound("menu/scroll"), 0.6);
		changeArtwork(controls.LEFT_P ? -1 : 1, 0);
	} else if (controls.UP_P || controls.DOWN_P || FlxG.mouse.wheel != 0) {
		FlxG.sound.play(Paths.sound("menu/scroll"), 0.6);
		changeArtwork(0, controls.UP_P || FlxG.mouse.wheel > 0 ? -1 : 1);
	}

	var pulse = Math.sin(animationTime * 2.8) * 4;
	for (arrow in arrows) {
		var held = switch (arrow.dir) {
			case "left": controls.LEFT;
			case "right": controls.RIGHT;
			case "up": controls.UP;
			case "down": controls.DOWN;
			default: false;
		};
		arrow.sprite.playAnim(held ? "pressed" : "idle");
		arrow.sprite.setPosition(arrow.x + arrow.ax * pulse, arrow.y + arrow.ay * pulse);
	}
	if (controls.BACK) FlxG.switchState(new ModState("irida/mainmenu"));
}

function destroy():Void {
	FlxTween.cancelTweensOf(artwork);
	FlxTween.cancelTweensOf(outgoingArtwork);
	for (v in [artworkVideo, staticVideo]) if (v != null && v.bitmap != null) v.stop();
	artworkVideo = staticVideo = null;
}
