import funkin.backend.FunkinSprite;

public var disableGhosts:Bool = false;
var doubleNotes:Array<Dynamic> = [];
var characterGhosts:Array<Dynamic> = [];

function postCreate():Void {
	for (lane in strumLines.members)
		doubleNotes.push({lane: lane, times: [-9999.0, -9999.0, -9999.0, -9999.0], holdEnds: [-9999.0, -9999.0, -9999.0, -9999.0]});
}

function initialize_Ghost(source:Character):Dynamic {
	for (entry in characterGhosts) if (entry.source == source) return entry;
	var isAtlas = source.animateAtlas != null;
	var ghost:FlxSprite = isAtlas
		? new Character(source.x, source.y, source.curCharacter, source.isPlayer, true, true)
		: new FunkinSprite(source.x, source.y);
	ghost.alpha = 0;
	ghost.visible = ghost.active = false;
	if (isAtlas) {
		ghost.danceOnBeat = false;
		ghost.holdTime = 9999999;
	}
	var idx = members.indexOf(source);
	if (idx >= 0) insert(idx, ghost); else add(ghost);
	var entry = {source: source, sprite: ghost, isAtlas: isAtlas, fade: null};
	characterGhosts.push(entry);
	return entry;
}

function beatHit(curBeat:Int):Void {
	if (curBeat != 1744) return;
	for (ch in strumLines.members[0].characters)
		if (ch != null && ch.exists && ch.curCharacter == "Jeffy_Breakdown") initialize_Ghost(ch);
}

function onNoteHit(event):Void {
	if (event.cancelled || event.animCancelled || disableGhosts || event.note == null) return;
	var target = null;
	for (entry in doubleNotes) if (entry.lane == event.note.strumLine) { target = entry; break; }
	if (target == null) return;

	var dir = event.direction;
	if (dir < 0 || dir >= 4) return;
	var t = event.note.strumTime;
	var doubleNote = false;
	for (d in 0...4) {
		if (d == dir) continue;
		if (Math.abs(t - target.times[d]) <= 15.0 || t < target.holdEnds[d] - 5.0) {
			doubleNote = true;
			break;
		}
	}
	target.times[dir] = t;
	if (event.note.sustainLength > 0 || event.note.isSustainNote) {
		var endTime = t + Math.max(event.note.sustainLength, Conductor.stepCrochet * 1.15);
		if (endTime > target.holdEnds[dir]) target.holdEnds[dir] = endTime;
	}
	if (!doubleNote) return;

	for (source in event.characters) {
		if (source == null || !source.visible || !source.active) continue;
		var animationName = source.getAnimName();
		if (animationName == null || !StringTools.startsWith(animationName, "sing")) continue;
		var entry = initialize_Ghost(source);
		var ghost = entry.sprite;
		if (entry.fade != null) entry.fade.cancel();
		if (entry.isAtlas) {
			ghost.playerOffsets = source.playerOffsets;
			ghost.globalOffset.copyFrom(source.globalOffset);
			ghost.extraOffset.copyFrom(source.extraOffset);
			for (name in source.animOffsets.keys()) {
				var offset = source.animOffsets.get(name);
				var ghostOffset = ghost.animOffsets.get(name);
				if (ghostOffset == null) ghost.addOffset(name, offset.x, offset.y);
				else ghostOffset.copyFrom(offset);
			}
			ghost.scale.copyFrom(source.scale);
			ghost.flipX = source.flipX;
			ghost.flipY = source.flipY;
			ghost.playAnim(animationName, true, "LOCK", false, source.globalCurFrame);
			ghost.updateHitbox();
			ghost.origin.copyFrom(source.origin);
		} else {
			if (source.frame == null) continue;
			if (ghost.frames != source.frames) ghost.frames = source.frames;
			ghost.frame = source.frame;
			ghost.scale.copyFrom(source.scale);
			ghost.origin.copyFrom(source.origin);
			ghost.offset.copyFrom(source.offset);
			ghost.frameOffset.copyFrom(source.frameOffset);
			ghost.frameOffsetAngle = source.frameOffsetAngle;
			ghost.flipX = source.flipX;
			ghost.flipY = source.flipY;
		}
		ghost.setPosition(source.x, source.y);
		ghost.scrollFactor.copyFrom(source.scrollFactor);
		ghost.skew.copyFrom(source.skew);
		ghost.cameras = source.cameras;
		ghost.angle = source.angle;
		ghost.antialiasing = source.antialiasing;
		ghost.color = source.color;
		ghost.shader = null;
		ghost.visible = ghost.active = true;
		ghost.alpha = source.alpha * 0.8;
		entry.fade = FlxTween.tween(ghost, {alpha: 0}, getBeatSeconds(1.5));
	}
}

public function retireGhost(source:Character):Void {
	var index = characterGhosts.length;
	while (index-- > 0) {
		var entry = characterGhosts[index];
		if (entry.source != source) continue;
		if (entry.fade != null) entry.fade.cancel();
		if (!entry.isAtlas) entry.sprite.frames = null;
		remove(entry.sprite, true);
		entry.sprite.destroy();
		characterGhosts.splice(index, 1);
	}
}

function postUpdate(elapsed:Float):Void {
	var index = characterGhosts.length;
	while (index-- > 0) {
		var entry = characterGhosts[index];
		var ghost = entry.sprite;
		if (entry.source == null || !entry.source.exists) {
			if (entry.fade != null) entry.fade.cancel();
			if (!entry.isAtlas) ghost.frames = null;
			remove(ghost, true);
			ghost.destroy();
			characterGhosts.splice(index, 1);
			continue;
		}
		if (disableGhosts || !entry.source.visible || !entry.source.active) {
			if (entry.fade != null) entry.fade.cancel();
			ghost.alpha = 0;
		}
		ghost.visible = ghost.active = ghost.alpha > 0;
		if (ghost.visible) ghost.setPosition(entry.source.x, entry.source.y);
	}
}

function destroy():Void {
	for (entry in characterGhosts) {
		if (entry.fade != null) entry.fade.cancel();
		if (!entry.isAtlas) entry.sprite.frames = null;
		remove(entry.sprite, true);
		entry.sprite.destroy();
	}
	characterGhosts.resize(0);
}
