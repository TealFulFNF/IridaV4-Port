// OG by Boboxslayer

import flixel.addons.effects.FlxSkewedSprite;
import flixel.math.FlxMatrix;
import openfl.display.BlendMode;

class Shadow {
	public var enabled:Bool = true;
	public var alpha:Float = 0.5;
	public var offset:FlxPoint = FlxPoint.get();
	public var skew:FlxPoint = FlxPoint.get();
	public var transformMatrix:FlxMatrix = new FlxMatrix(1, 0, 0, 1, 0, 0);
	public var matrixExposed:Bool = true;
	public var angle:Float = 0;
	public var color:FlxColor = 0xFF310015;
	public var blend:BlendMode = BlendMode.NORMAL;
	public var flipX:Null<Bool> = null;
	public var flipY:Null<Bool> = null;
	public var useBasePos:Bool = false;
	public var shader:CustomShader = null;
	public var onPreDraw:FlxSkewedSprite->Void = null;

	public var curSprite:FlxSkewedSprite;

	public function new(sprite:FlxSkewedSprite) {
		curSprite = sprite;
		if (curSprite != null) curSprite.onDraw = drawFunction;
	}

	private function drawFunction(sprite:FlxSkewedSprite):Void {
		if (!enabled) {
			sprite.draw();
			return;
		}
		if (onPreDraw != null) onPreDraw(sprite);
		if (!enabled) {
			sprite.draw();
			return;
		}

		var prevX = sprite.x;
		var prevY = sprite.y;
		var prevSkewX = sprite.skew.x;
		var prevSkewY = sprite.skew.y;
		var prevMatrix = sprite.transformMatrix;
		var prevExposed = sprite.matrixExposed;
		var prevAngle = sprite.angle;
		var prevFlipX = sprite.flipX;
		var prevFlipY = sprite.flipY;
		var prevFrameOffX = sprite.frameOffset.x;
		var prevFrameOffY = sprite.frameOffset.y;
		var prevOnScreen = sprite.forceIsOnScreen;
		var prevAlpha = sprite.alpha;
		var prevColor = sprite.color;
		var prevBlend = sprite.blend;
		var prevShader = sprite.shader;

		if (flipX != null) {
			sprite.flipX = flipX;
			sprite.frameOffset.x = sprite.flipX ? (sprite.frameWidth - sprite.frameOffset.x) : sprite.frameOffset.x;
		}
		if (flipY != null) {
			sprite.flipY = flipY;
			sprite.frameOffset.y = sprite.flipY ? (sprite.frameHeight - sprite.frameOffset.y) : sprite.frameOffset.y;
		}
		sprite.x += offset.x;
		sprite.y += (useBasePos ? 0 : sprite.height * 2) + offset.y;
		sprite.forceIsOnScreen = true;
		sprite.skew.x = skew.x;
		sprite.skew.y = skew.y;
		sprite.transformMatrix = transformMatrix;
		sprite.matrixExposed = matrixExposed;
		sprite.angle = angle;
		sprite.alpha *= alpha;
		sprite.color = color;
		sprite.blend = blend;
		if (Options.gameplayShaders) sprite.shader = shader;
		sprite.draw();

		sprite.x = prevX;
		sprite.y = prevY;
		sprite.skew.x = prevSkewX;
		sprite.skew.y = prevSkewY;
		sprite.transformMatrix = prevMatrix;
		sprite.matrixExposed = prevExposed;
		sprite.angle = prevAngle;
		sprite.flipX = prevFlipX;
		sprite.flipY = prevFlipY;
		sprite.frameOffset.x = prevFrameOffX;
		sprite.frameOffset.y = prevFrameOffY;
		sprite.forceIsOnScreen = prevOnScreen;
		sprite.alpha = prevAlpha;
		sprite.color = prevColor;
		sprite.blend = prevBlend;
		if (Options.gameplayShaders) sprite.shader = prevShader;
		sprite.draw();
	}

	public function changeSprite(sprite:FlxSkewedSprite):Void {
		if (curSprite != null) curSprite.onDraw = null;
		curSprite = sprite;
		if (curSprite != null) curSprite.onDraw = drawFunction;
	}

	public function detach():Void {
		if (curSprite != null) curSprite.onDraw = null;
		curSprite = null;
	}
}
