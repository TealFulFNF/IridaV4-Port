import funkin.options.type.Checkbox;
import funkin.options.type.OptionType;

var HIDDEN_OPTIONS:Array<String> = [
	"naughtyness",
	"colorHealthBar",
	"week6PixelPerfect",
	"allowConfigWarning",
	"betaUpdates"
];
var prunedScreens:Array<Dynamic> = [];
var lastTopScreen:Dynamic = null;

function postCreate():Void {
	pruneCurrentScreen();
}

function postUpdate(elapsed:Float):Void {
	var top = tree.length > 0 ? tree[tree.length - 1] : null;
	if (top != lastTopScreen) {
		lastTopScreen = top;
		pruneCurrentScreen();
	}
}

function pruneCurrentScreen():Void {
	if (tree.length == 0) return;
	var screen = tree[tree.length - 1];
	if (screen == null || prunedScreens.indexOf(screen) >= 0) return;
	prunedScreens.push(screen);

	var toRemove:Array<Dynamic> = [];
	for (member in screen.members) {
		if (member == null) continue;
		if (Std.isOfType(member, Checkbox) && HIDDEN_OPTIONS.indexOf(member.optionName) >= 0)
			toRemove.push(member);
		else if (Std.isOfType(member, OptionType) && member.text != null && member.text.toLowerCase().indexOf("check for updates") >= 0)
			toRemove.push(member);
	}

	if (toRemove.length == 0) return;
	for (item in toRemove) {
		screen.remove(item, true);
		item.destroy();
	}
	if (screen.curSelected >= screen.length) screen.changeSelection(0, true);
	screen.updateItems(true);
	updateLabels();
}
