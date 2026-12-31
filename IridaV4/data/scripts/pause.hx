import openfl.display.BlendMode;

if (!PlayState.instance.inCutscene) {
	var shader_Grayscale:CustomShader = new CustomShader("Grayscale");
	var redOverlay:FunkinSprite = new FunkinSprite().makeSolid(FlxG.width, FlxG.height, 0xFFCC0062);
	var camPause:FlxCamera = null;
	var leftPanel:FlxGroup = new FlxGroup();
	var rightPanel:FlxGroup = new FlxGroup();
	var glowSprites:FlxGroup = new FlxGroup();

	var pauseButtons = [
		{name: "resume", y: 5, glowY: 0},
		{name: "restart", y: 197, glowY: 131},
		{name: "exit", y: 462, glowY: 472}
	];
	var IRIDA_RENDERS:Array<Dynamic> = [
		{beat: 2069, name: "P7_PauseRender", maxW: 640, maxH: 560, offX: -112.0, offY: -30.0},
		{beat: 1748, name: "P6_PauseRender", maxW: 620, maxH: 610, offX: -100.0, offY: 0.0},
		{beat: 1206, name: "P5_PauseRender", maxW: 620, maxH: 610, offX: -95.0,  offY: -10.0},
		{beat: 1060, name: "P4_PauseRender", maxW: 620, maxH: 610, offX: -95.0,  offY: -10.0},
		{beat: 856,  name: "P3_PauseRender", maxW: 620, maxH: 610, offX: -95.0,  offY: -10.0},
		{beat: 204,  name: "P2_PauseRender", maxW: 610, maxH: 600, offX: -116.0, offY: -20.0},
		{beat: -1,   name: "P1_PauseRender", maxW: 560, maxH: 620, offX: -118.0, offY: 40.0}
	];

	var selectedPauseIndex:Int = 0;
	var selectionLocked:Bool = false;
	var darkPause:Bool = false;

	function create(event):Void {
		var songName = PlayState.SONG.meta.name.toLowerCase();
		var songPauseMusic = "pause-" + songName;
		event.music = Assets.exists(Paths.music(songPauseMusic)) ? songPauseMusic : "breakfast";
		event.cancel();

		var shader_PauseCorrection:CustomShader = null;
		var shader_PauseOptions:CustomShader = null;
		var beat = Conductor.curBeatFloat;
		if (songName == "irida" && ((beat >= 1206 && beat < 1844) || beat >= 1948)) {
			darkPause = beat >= 1711 && beat < 1844;
			var makeCC = (b:Float, c:Float, g:Float, v:Float) -> {
				var s = new CustomShader("ZGE_Youlean Color Correction");
				s.brightness = b; s.contrast = c; s.gamma = g; s.colorValue = v;
				s.hue = darkPause ? 0 : 110;
				s.saturation = darkPause ? 0 : 0.75;
				s.effectMix = 1;
				return s;
			};
			shader_PauseCorrection = makeCC(darkPause ? -0.02 : 0, 0, darkPause ? 1.8 : 1, darkPause ? 0.16 : 0.85);
			shader_PauseOptions = makeCC(darkPause ? -0.015 : 0, darkPause ? 0.015 : 0, 1, darkPause ? 0.82 : 0.85);
			redOverlay.color = darkPause ? 0xFF252525 : 0xFF253E90;
		}

		shader_Grayscale.amt = 1;
		for (camTarget in FlxG.cameras.list) camTarget.addShader(shader_Grayscale);

		FlxG.cameras.add(camera = camPause = new FlxCamera(), false).bgColor = FlxColor.TRANSPARENT;
		camPause.alpha = 0;
		camPause.zoom = 1.25;
		FlxTween.tween(camPause, {alpha: 1, zoom: 1}, 0.5, {ease: FlxEase.cubeOut});
		add(redOverlay).blend = BlendMode.MULTIPLY;

		var leftBar = new FunkinSprite(-300, 0, Paths.image("menus/pause/barl"));
		leftPanel.add(leftBar).antialiasing = Options.antialiasing;
		leftBar.shader = shader_PauseCorrection;
		FlxTween.tween(leftBar, {x: 0}, 1.3, {ease: FlxEase.expoOut});

		for (i => button in pauseButtons) {
			var btn = new FunkinSprite(-300, button.y, Paths.image("menus/pause/" + button.name));
			leftPanel.add(btn).antialiasing = Options.antialiasing;
			btn.shader = shader_PauseOptions;
			FlxTween.tween(btn, {x: 0}, i + 3, {ease: FlxEase.expoOut});

			var glow = new FunkinSprite(-300, button.glowY, Paths.image("menus/pause/" + button.name + "-glow"));
			glowSprites.add(glow).antialiasing = Options.antialiasing;
			glow.shader = shader_PauseOptions;
			glow.ID = i;
			glow.blend = BlendMode.ADD;
			FlxTween.tween(glow, {x: 0}, i + 3, {ease: FlxEase.expoOut});
		}

		var addRightBar = (name:String, targetX:Float, y:Float, duration:Float) -> {
			var spr = new FunkinSprite(targetX + 300, y, Paths.image("menus/pause/" + name));
			rightPanel.add(spr).antialiasing = Options.antialiasing;
			spr.shader = shader_PauseCorrection;
			FlxTween.tween(spr, {x: targetX}, duration, {ease: FlxEase.expoOut});
		};
		addRightBar("barr", FlxG.width - 641, 0, 1.2);

		var renderCfg:Dynamic = null;
		var renderName:String = "null";
		if (songName == "irida") {
			for (cfg in IRIDA_RENDERS) if (beat >= cfg.beat) { renderCfg = cfg; renderName = cfg.name; break; }
		} else if (Assets.exists(Paths.image("menus/pause/renders/" + songName))) renderName = songName;

		var renderPath = "menus/pause/renders/" + renderName.toLowerCase();
		var isAnimRender = renderName == "P7_PauseRender";
		if (!Assets.exists(Paths.image(renderPath)) || (isAnimRender && !Assets.exists(Paths.file("images/" + renderPath + ".xml")))) {
			renderName = "null";
			renderPath = "menus/pause/renders/null";
			isAnimRender = false;
		}

		var pauseRender = isAnimRender ? new FunkinSprite() : new FunkinSprite(0, 0, Paths.image(renderPath));
		if (isAnimRender) {
			pauseRender.frames = Paths.getFrames(renderPath);
			pauseRender.animation.addByPrefix("idle", "JimmyPauseArt instance", 10, true);
			pauseRender.animation.play("idle");
		}
		rightPanel.add(pauseRender).antialiasing = Options.antialiasing;

		if (renderCfg != null) {
			var s = Math.min(renderCfg.maxW / pauseRender.width, renderCfg.maxH / pauseRender.height);
			if (!Math.isNaN(s) && s > 0) { pauseRender.scale.set(s, s); pauseRender.updateHitbox(); }
		}
		var offX:Float = renderCfg != null ? renderCfg.offX : -100.0;
		var offY:Float = renderCfg != null ? renderCfg.offY : 0.0;
		pauseRender.setPosition(
			FlxG.width + pauseRender.width + offX,
			(FlxG.height - pauseRender.height) * 0.5 + offY - (songName == "irida" ? 20 : 0)
		);
		FlxTween.tween(pauseRender, {x: FlxG.width - pauseRender.width + offX}, 1.5, {ease: FlxEase.expoOut});

		addRightBar("barroversmall", FlxG.width - 442, FlxG.height - 280, 2);
		addRightBar("barroverlong", FlxG.width - 818, FlxG.height - 215, 1.5);
		addRightBar("barrover", FlxG.width - 201, 0, 2);

		add(rightPanel);
		add(leftPanel);
		add(glowSprites);
	}

	function update(elapsed:Float):Void {
		if (!selectionLocked) {
			var dir = (controls.UP_P ? -1 : 0) + (controls.DOWN_P ? 1 : 0) + (FlxG.mouse.wheel != 0 ? (FlxG.mouse.wheel > 0 ? -1 : 1) : 0);
			if (dir != 0) {
				CoolUtil.playMenuSFX(0, 0.15);
				selectedPauseIndex = FlxMath.wrap(selectedPauseIndex + dir, 0, pauseButtons.length - 1);
			}
			if (controls.ACCEPT) {
				selectionLocked = true;
				glowSprites.members[selectedPauseIndex].colorTransform.color = 0xFFFFCCF8;
				pauseMusic.fadeOut(0.5, 0);
				CoolUtil.playMenuSFX(selectedPauseIndex == 2 ? 2 : 1, 0.3);

				for (entry in [[leftPanel, -FlxG.width], [glowSprites, -FlxG.width], [rightPanel, FlxG.width]]) {
					var grp:FlxGroup = entry[0];
					var dx:Float = entry[1];
					for (sprite in grp.members) if (sprite != null) {
						FlxTween.cancelTweensOf(sprite);
						FlxTween.tween(sprite, {x: sprite.x + dx}, 5, {ease: FlxEase.expoOut});
					}
				}

				FlxTween.num(1, 0, 0.5, {
					onComplete: (_) -> switch (selectedPauseIndex) {
						case 1: FlxG.switchState(new PlayState());
						case 2: FlxG.switchState(new FreeplayState());
						default: close();
					}
				}, (v) -> { shader_Grayscale.amt = v; redOverlay.alpha = v; });
			}
		}

		for (glow in glowSprites.members) {
			if (glow == null) continue;
			var targetAlpha = selectionLocked ? 0.1 : (selectedPauseIndex == glow.ID ? (darkPause ? 0.45 : 1) : (darkPause ? 0.04 : 0.1));
			glow.alpha = lerp(glow.alpha, targetAlpha, 0.11);
		}
	}

	function destroy():Void {
		FlxTween.cancelTweensOf(camPause);
		for (grp in [leftPanel, rightPanel, glowSprites])
			for (sprite in grp.members) if (sprite != null) FlxTween.cancelTweensOf(sprite);
		for (camTarget in FlxG.cameras.list) camTarget.removeShader(shader_Grayscale);
	}
} else {
	function create(event):Void { event.cancel(); }
	function postCreate():Void { menuItems = ["Skip Cutscene"]; selectOption(); }
}
