import flixel.group.FlxGroup.FlxTypedGroup;
import funkin.backend.utils.WindowUtils;
import funkin.backend.utils.DiscordUtil;
import funkin.backend.scripting.ModState;
import funkin.options.OptionsMenu;
import openfl.utils.Assets;

var menuCorrection:CustomShader;
var menuArt:Array<Dynamic> = [];
var iridaBlueSession:Bool = false;
var cursorLoaded:Bool = false;

function initCursor():Void {
	FlxG.mouse.useSystemCursor = false;
	if (!cursorLoaded) {
		var bmp = Assets.getBitmapData(Paths.image("cursor"));
		if (bmp != null) {
			FlxG.mouse.load(bmp, 0.75);
			cursorLoaded = true;
		}
	}
}

function preStateSwitch():Void {
	menuArt.resize(0);
}

function new():Void {
	for (saveDefault in [
		["iridaCutscenes", true],
		["iridaTimer", false],
		["iridaCombos", true],
		["iridaBloom", true],
		["iridaColorCorrect", true]
	]) {
		var fieldName:String = saveDefault[0];
		if (Reflect.field(FlxG.save.data, fieldName) == null)
			Reflect.setField(FlxG.save.data, fieldName, saveDefault[1]);
	}

	if (FlxG.save.data.iridaV4ForcedOptions != true) {
		Options.streamedMusic = true;
		Options.streamedVocals = true;
		FlxG.save.data.iridaV4ForcedOptions = true;
	}
	initCursor();
	FlxG.mouse.visible = false;
}

function tintMembers(members:Array<Dynamic>):Void {
	if (members == null) return;
	for (member in members) {
		if (member == null || menuArt.indexOf(member) >= 0) continue;
		if (Std.isOfType(member, FlxSprite)) applyMenuTheme(member);
		if (Std.isOfType(member, FlxTypedGroup)) tintMembers(member.members);
	}
}

function postStateSwitch():Void {
	WindowUtils.setWindow("Jeffy Infinite Irida", "Icon");
	initCursor();
	if (iridaBlueSession && (Std.isOfType(FlxG.state, ModState) || Std.isOfType(FlxG.state, OptionsMenu)))
		tintMembers(FlxG.state.members);
	if (!Std.isOfType(FlxG.state, ModState)) {
		FlxG.mouse.visible = false;
		return;
	}
	var sn = FlxG.state.scriptName;
	FlxG.mouse.visible = sn == "irida/credits" || sn == "irida/computer";
	var menu = switch (sn) {
		case "irida/mainmenu": "Main Menu";
		case "irida/computer": "Computer";
		case "irida/gallery": "Gallery";
		case "irida/credits": "Credits";
		case "irida/title": "Title Screen";
		case "irida/warning": "Warning Screen";
		default: null;
	};
	if (menu != null) DiscordUtil.call("onMenuLoaded", [menu]);
}

function onScriptCreated(script, type:String):Void {
	script.set("applyMenuTheme", applyMenuTheme);
	script.set("preserveMenuArt", preserveMenuArt);
	script.set("setIridaBlueSession", setIridaBlueSession);
}

function setIridaBlueSession(on:Bool):Void {
	iridaBlueSession = on;
}

function preserveMenuArt(sprite):Void {
	menuArt.push(sprite);
}

function applyMenuTheme(sprite:FlxSprite):Void {
	if (!iridaBlueSession || menuArt.indexOf(sprite) >= 0 || sprite.shader != null) return;
	if (menuCorrection == null) {
		menuCorrection = new CustomShader("ZGE_Youlean Color Correction");
		menuCorrection.brightness = 0;
		menuCorrection.contrast = 0;
		menuCorrection.gamma = 1;
		menuCorrection.hue = 110;
		menuCorrection.saturation = 0.75;
		menuCorrection.colorValue = 0.85;
		menuCorrection.effectMix = 1;
	}
	sprite.shader = menuCorrection;
}