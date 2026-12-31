var transitionTop:FunkinSprite;
var transitionBottom:FunkinSprite;

function create(event = null):Void {
	if (event == null) return;
	event.cancel();
	transitionCamera.flipY = false;
	transitionCamera.scroll.set();
	transitionTop = new FunkinSprite(0, 0, Paths.image("menus/transition/top"));
	transitionBottom = new FunkinSprite(0, 0, Paths.image("menus/transition/bottom"));
	for (sprite in [transitionTop, transitionBottom]) {
		sprite.setGraphicSize(FlxG.width);
		sprite.updateHitbox();
		sprite.scrollFactor.set();
		sprite.antialiasing = Options.antialiasing;
		applyMenuTheme(sprite);
		add(sprite);
	}
	transitionTop.y = newState != null ? -transitionTop.height : 0;
	transitionBottom.y = newState != null ? FlxG.height : FlxG.height - transitionBottom.height;
	FlxTween.tween(transitionTop, {y: newState != null ? 0 : -transitionTop.height}, 1, {ease: FlxEase.circInOut});
	transitionTween = FlxTween.tween(transitionBottom,
		{y: newState != null ? FlxG.height - transitionBottom.height : FlxG.height}, 1,
		{ease: FlxEase.circInOut, onComplete: function(_) { finish(); }});
}

function destroy():Void {
	if (transitionTop != null) FlxTween.cancelTweensOf(transitionTop);
	if (transitionBottom != null) FlxTween.cancelTweensOf(transitionBottom);
}