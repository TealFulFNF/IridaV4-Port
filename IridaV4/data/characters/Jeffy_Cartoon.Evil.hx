function onPlayAnim(event):Void {
	if (Conductor.curBeatFloat < 1096 || Conductor.curBeatFloat >= 1100) return;
	if (event.animName == "Laugh") return;
	event.animName = "Laugh";
	event.context = "LOCK";
	event.force = getAnimName() != "Laugh";
}