import funkin.backend.utils.DiscordUtil;
import funkin.game.PlayState;

function onMenuLoaded(name:String):Void {
	DiscordUtil.changePresenceSince("In The Menus", name);
}

function onPlayStateUpdate():Void {
	var game = PlayState.instance;
	if (game == null) return;
	var song = PlayState.SONG.meta.displayName + " (" + PlayState.difficulty + ")";
	if (game.paused) DiscordUtil.changePresence("Paused", song, game.getIconRPC());
	else DiscordUtil.changeSongPresence("Playing Irida", song, game.inst, game.getIconRPC());
}

function onGameOver():Void {
	DiscordUtil.changePresence("Game Over", "Irida (" + PlayState.difficulty + ")");
}