import flixel.FlxCamera;
import flixel.addons.display.FlxBackdrop;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxAxes;
import funkin.backend.FunkinSprite;
import funkin.backend.FunkinText;
import funkin.backend.scripting.ModState;
import funkin.backend.utils.CoolUtil;
import hxvlc.flixel.FlxVideoSprite;
import openfl.display.BlendMode;
import openfl.utils.Assets;

var BORDER_HEIGHT:Int = 52;
var CAMERA_SWAY:Float = 0.01;
var MUSIC_FADE_SECONDS:Float = 1.2;
var ROOM_WIDTH:Int = 1920;

var CREDIT_ENTRIES:Array<Dynamic> = [
	{name: "BetaSheep", link: "https://www.youtube.com/@That0neZer0", silver: true},
	{name: "KaneSucks", link: "https://www.youtube.com/@KaneSucks", silver: true},
	{name: "BryceIsBryce", link: "https://bryceis.xyz/", silver: false},
	{name: "InfoRabbit", link: "https://twitter.com/InfoRabbitArt2", silver: false},
	{name: "Zoraah", link: "https://twitter.com/zoraahsalt", silver: false},
	{name: "IHaveWromz7", link: "https://www.youtube.com/@bobtheblob6749", silver: false}
];

var currentCreditIndex:Int = 0;
var currentRoomIndex:Int = 0;
var visibleCardRoomIndex:Int = 0;
var pendingCreditDirection:Int = 0;
var creditCardsAlpha:Float = 1;
var leavingCredits:Bool = false;
var roomCameraX:Float = 0;
var animationTime:Float = 0;
var roomCameraTween:FlxTween;
var cardFadeTween:FlxTween;

var camOverlay:FlxCamera;
var background:FlxBackdrop;
var dustVideo:FlxVideoSprite = new FlxVideoSprite();
var creditRooms:Array<Dynamic> = [];
var portraitGroup:FlxTypedGroup<FunkinSprite> = new FlxTypedGroup<FunkinSprite>();
var arrowGroup:FlxTypedGroup<FunkinSprite> = new FlxTypedGroup<FunkinSprite>();
var panelGroup:FlxTypedGroup<FunkinSprite> = new FlxTypedGroup<FunkinSprite>();

function create():Void {
	FlxG.mouse.visible = true;
	FlxG.camera.bgColor = 0xFF000000;
	FlxG.camera.scroll.set();

	camOverlay = new FlxCamera();
	camOverlay.bgColor = 0x00000000;
	FlxG.cameras.add(camOverlay, false);

	background = new FlxBackdrop(Paths.image("menus/credits/bg"), FlxAxes.X);
	background.antialiasing = Options.antialiasing;
	background.velocity.x = -14;
	background.scrollFactor.set(0.18, 0.18);
	background.x = -18;
	add(background);
	add(portraitGroup);
	add(arrowGroup);

	var creditBlend = new CustomShader("#MenuBlend");
	creditBlend.layer0 = FlxG.bitmap.add(Paths.image("menus/credits/overlay_1")).bitmap;
	creditBlend.layer1 = FlxG.bitmap.add(Paths.image("menus/credits/overlay_2")).bitmap;
	creditBlend.layer2 = FlxG.bitmap.add(Paths.image("menus/credits/overlay_multiply")).bitmap;
	creditBlend.layerRect0 = [0.0, 0.0, 1.0, 1.0];
	creditBlend.layerRect1 = [0.0, 0.0, 1.0, 1.0];
	creditBlend.layerRect2 = [0.0, 0.0, 1.0, 1.0];
	creditBlend.layerAlpha = [1.0, 1.0, 1.0];
	creditBlend.layerMode = [1.0, 1.0, 3.0];
	FlxG.camera.addShader(creditBlend);

	dustVideo.cameras = [camOverlay];
	dustVideo.antialiasing = Options.antialiasing;
	dustVideo.blend = BlendMode.ADD;
	dustVideo.scrollFactor.set();
	dustVideo.bitmap.onFormatSetup.add(() -> {
		if (dustVideo != null && dustVideo.bitmap != null && dustVideo.bitmap.bitmapData != null) {
			dustVideo.setGraphicSize(FlxG.width, FlxG.height);
			dustVideo.updateHitbox();
		}
	});
	add(dustVideo);

	panelGroup.cameras = [camOverlay];
	add(panelGroup);

	for (y in [0, FlxG.height - BORDER_HEIGHT]) {
		var border = new FunkinSprite(0, y).makeSolid(FlxG.width, BORDER_HEIGHT, 0xFF000000);
		border.scrollFactor.set();
		border.cameras = [camOverlay];
		add(border);
	}

	var titleText = new FunkinText(0, 0, FlxG.width, "C R E D I T S", 32, false);
	titleText.setFormat(Paths.font("Bradley Hand ITC Std Regular.otf"), 24, 0xFFFFFFFF, "center");
	titleText.antialiasing = Options.antialiasing;
	titleText.scrollFactor.set();
	titleText.cameras = [camOverlay];
	titleText.y = (BORDER_HEIGHT - titleText.height) * 0.5 - 2;
	add(titleText);

	constructRoom(0, 0);

	var startCreditsMusic = () -> {
		if (leavingCredits) return;
		CoolUtil.playMusic(Paths.music("credits"), true, 0, true);
		FlxG.sound.music.fadeIn(MUSIC_FADE_SECONDS, 0, 1);
	};
	if (FlxG.sound.music == null || !FlxG.sound.music.playing) startCreditsMusic();
	else FlxG.sound.music.fadeOut(MUSIC_FADE_SECONDS, 0, (_) -> startCreditsMusic());

	if (dustVideo.load(Assets.getPath(Paths.file("videos/MENU_CreditsDust.mp4")), ["input-repeat=65535"]))
		dustVideo.play();
}

function constructRoom(index:Int, room:Int):Dynamic {
	var entry = CREDIT_ENTRIES[index];
	var creditName = entry.name;
	var isSilver = entry.silver == true;
	var arrowSuffix = isSilver ? "_silver" : "";
	var makeArrow = (path:String) -> {
		var arrow = new FunkinSprite(0, 0, Paths.image(path));
		arrow.antialiasing = Options.antialiasing;
		arrow.scale.set(0.68, 0.68);
		arrow.updateHitbox();
		return arrow;
	};
	var creditRoom:Dynamic = {
		index: index,
		room: room,
		silver: isSilver,
		portrait: makeRoomSprite("menus/credits/portrait", creditName, 1340, 0.34),
		info: makeRoomSprite("menus/credits/info", creditName, 476, 0.66, true),
		quote: makeRoomSprite("menus/credits/quote", creditName, 476, 0.66, true),
		arrowLeft: makeArrow("menus/credits/arrow_left" + arrowSuffix),
		arrowRight: makeArrow("menus/credits/arrow_right" + arrowSuffix)
	};

	creditRoom.info.cameras = [camOverlay];
	creditRoom.quote.cameras = [camOverlay];

	portraitGroup.add(creditRoom.portrait);
	preserveMenuArt(creditRoom.portrait);
	arrowGroup.add(creditRoom.arrowLeft);
	arrowGroup.add(creditRoom.arrowRight);
	panelGroup.add(creditRoom.info);
	panelGroup.add(creditRoom.quote);
	for (sprite in [creditRoom.info, creditRoom.quote, creditRoom.arrowLeft, creditRoom.arrowRight])
		applyMenuTheme(sprite);
	creditRooms.push(creditRoom);

	var panelTop = BORDER_HEIGHT + 28;
	var contentCenterY = panelTop + (FlxG.height - panelTop * 2) * 0.5;
	layoutRoom(creditRoom, contentCenterY, 0);
	return creditRoom;
}

function makeRoomSprite(imagePath:String, animName:String, frameWidth:Int, scale:Float, fixedCard:Bool = false):FunkinSprite {
	var sprite = new FunkinSprite(0, 0, Paths.image(imagePath));
	sprite.antialiasing = Options.antialiasing;
	if (fixedCard) sprite.scrollFactor.set();
	sprite.addAnim(animName, animName, 0, false);
	sprite.playAnim(animName);
	sprite.setGraphicSize(Std.int(frameWidth * scale));
	sprite.updateHitbox();
	return sprite;
}

function layoutRoom(creditRoom:Dynamic, contentCenterY:Float, elapsed:Float):Void {
	var arrowBaseW = creditRoom.arrowLeft.frameWidth * 0.68;
	var contentW = creditRoom.info.width + arrowBaseW + creditRoom.portrait.width + arrowBaseW + creditRoom.quote.width;
	var gap = (FlxG.width - 48 - contentW) / 6;
	var cardRowLeft = (FlxG.width - (contentW + gap * 4)) * 0.5;
	var rowLeft = ROOM_WIDTH * creditRoom.room + cardRowLeft;
	var sideFloat = Math.sin(animationTime) * 3;
	var cardAlpha = creditRoom.room == visibleCardRoomIndex ? creditCardsAlpha : 0;
	var cardVisible = cardAlpha > 0.001;

	creditRoom.info.setPosition(cardRowLeft, contentCenterY - creditRoom.info.height * 0.5 + sideFloat);
	creditRoom.info.angle = -0.4 + Math.sin(animationTime * 0.65) * 0.3;
	creditRoom.info.alpha = cardAlpha;
	creditRoom.info.visible = cardVisible;

	creditRoom.portrait.setPosition(
		rowLeft + creditRoom.info.width + gap + arrowBaseW + gap,
		contentCenterY - creditRoom.portrait.height * 0.5 + Math.sin(animationTime * 1.2) * 8
	);
	creditRoom.portrait.angle = Math.sin(animationTime * 0.55) * 1.6;

	creditRoom.quote.setPosition(
		cardRowLeft + creditRoom.info.width + creditRoom.portrait.width + arrowBaseW * 2 + gap * 4,
		contentCenterY - creditRoom.quote.height * 0.5 - sideFloat
	);
	creditRoom.quote.angle = 0.4 - Math.sin(animationTime * 0.65) * 0.3;
	creditRoom.quote.alpha = cardAlpha;
	creditRoom.quote.visible = cardVisible;

	var canHover = creditRoom.room == currentRoomIndex && pendingCreditDirection == 0;
	var hoverColor = creditRoom.silver ? 0xFFE6EEFF : 0xFFFFE7A8;
	updateArrow(creditRoom.arrowLeft, canHover && FlxG.mouse.overlaps(creditRoom.arrowLeft), -1, hoverColor, elapsed);
	updateArrow(creditRoom.arrowRight, canHover && FlxG.mouse.overlaps(creditRoom.arrowRight), 1, hoverColor, elapsed);

	creditRoom.arrowLeft.setPosition(rowLeft + creditRoom.info.width + gap + (arrowBaseW - creditRoom.arrowLeft.width) * 0.5, contentCenterY - creditRoom.arrowLeft.height * 0.5);
	creditRoom.arrowRight.setPosition(creditRoom.portrait.x + creditRoom.portrait.width + gap + (arrowBaseW - creditRoom.arrowRight.width) * 0.5, contentCenterY - creditRoom.arrowRight.height * 0.5);
}

function update(elapsed:Float):Void {
	animationTime += elapsed;

	FlxG.camera.scroll.x = roomCameraX + (FlxG.mouse.screenX - FlxG.width * 0.5) * CAMERA_SWAY;
	FlxG.camera.scroll.y = FlxMath.lerp(FlxG.camera.scroll.y, (FlxG.mouse.screenY - 6 - FlxG.height * 0.5) * CAMERA_SWAY, 1.8 * elapsed);

	var panelTop = BORDER_HEIGHT + 28;
	var panelHeight = FlxG.height - panelTop * 2;
	var contentCenterY = panelTop + panelHeight * 0.5;
	var bannerScale = Math.max((FlxG.width + 160) / 1080, (panelHeight + 56) / 360) + Math.sin(animationTime * 0.2) * 0.01;
	background.scale.set(bannerScale, bannerScale);
	background.updateHitbox();
	background.y = panelTop + (panelHeight - background.height) * 0.5;

	for (creditRoom in creditRooms) layoutRoom(creditRoom, contentCenterY, elapsed);

	var activeRoom = getRoom(currentRoomIndex);
	var canMove = activeRoom != null && pendingCreditDirection == 0;
	var goLeft = canMove && (controls.LEFT_P || FlxG.keys.justPressed.LEFT || FlxG.keys.justPressed.A || (FlxG.mouse.justPressed && FlxG.mouse.overlaps(activeRoom.arrowLeft)));
	var goRight = canMove && (controls.RIGHT_P || FlxG.keys.justPressed.RIGHT || FlxG.keys.justPressed.D || (FlxG.mouse.justPressed && FlxG.mouse.overlaps(activeRoom.arrowRight)));

	if (goLeft || goRight) {
		var dir = goLeft ? -1 : 1;
		pendingCreditDirection = dir;
		currentRoomIndex += dir;
		currentCreditIndex = FlxMath.wrap(currentCreditIndex + dir, 0, CREDIT_ENTRIES.length - 1);
		if (getRoom(currentRoomIndex) == null) constructRoom(currentCreditIndex, currentRoomIndex);
		if (roomCameraTween != null) roomCameraTween.cancel();
		if (cardFadeTween != null) cardFadeTween.cancel();
		var targetRoom = currentRoomIndex;
		roomCameraTween = FlxTween.num(roomCameraX, ROOM_WIDTH * targetRoom, 1.05, {ease: FlxEase.quadInOut}, (pos) -> roomCameraX = pos);
		cardFadeTween = FlxTween.num(creditCardsAlpha, 0, 0.35, {ease: FlxEase.quadOut, onComplete: (_) -> {
			visibleCardRoomIndex = targetRoom;
			creditCardsAlpha = 0;
			cardFadeTween = FlxTween.num(0, 1, 0.45, {ease: FlxEase.quadInOut, onComplete: (_) -> {
				creditCardsAlpha = 1;
				pendingCreditDirection = 0;
			}}, (a) -> creditCardsAlpha = a);
		}}, (a) -> creditCardsAlpha = a);
	}

	if (controls.ACCEPT && pendingCreditDirection == 0) CoolUtil.openURL(CREDIT_ENTRIES[currentCreditIndex].link);

	if (controls.BACK && !leavingCredits) {
		leavingCredits = true;
		CoolUtil.playMusic(Paths.music("menu"), true, 0, true);
		FlxG.sound.music.pitch = 1;
		FlxG.sound.music.fadeIn(MUSIC_FADE_SECONDS, 0, 1);
		FlxG.switchState(new ModState("irida/mainmenu"));
	}
}

function getRoom(room:Int):Null<Dynamic> {
	for (creditRoom in creditRooms) if (creditRoom.room == room) return creditRoom;
	return null;
}

function updateArrow(arrow:FunkinSprite, hovered:Bool, direction:Int, hoverColor:Int, elapsed:Float):Void {
	var t = elapsed > 0 ? 1 - Math.exp(-14 * elapsed) : 1;
	var targetScale = hovered ? 0.76 : 0.68;
	arrow.scale.set(FlxMath.lerp(arrow.scale.x, targetScale, t), FlxMath.lerp(arrow.scale.y, targetScale, t));
	arrow.alpha = FlxMath.lerp(arrow.alpha, hovered ? 1 : 0.9, t);
	arrow.angle = FlxMath.lerp(arrow.angle, hovered ? direction * 7 : direction * 1.5, t);
	arrow.updateHitbox();
	arrow.color = hovered ? hoverColor : 0xFFFFFFFF;
}

function destroy():Void {
	if (roomCameraTween != null) roomCameraTween.cancel();
	if (cardFadeTween != null) cardFadeTween.cancel();
	if (dustVideo != null && dustVideo.bitmap != null) dustVideo.stop();
	dustVideo = null;
	if (camOverlay != null && FlxG.cameras.list.contains(camOverlay)) FlxG.cameras.remove(camOverlay, true);
	camOverlay = null;
}
