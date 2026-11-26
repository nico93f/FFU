class_name FeelDial
extends ParamDial
## The "lazy to rushed" knob of a drum voice: the track's `offset`, shown the
## way a drummer says it. Behind the beat is lazy, ahead of it rushed, in
## hundredths of a step (the same measure as a hit's nudge).


func text() -> String:
	var hundredths: int = roundi(value() * 100.0)
	if hundredths == 0:
		return "on beat"
	return "%s %d" % ["lazy" if hundredths > 0 else "rush", absi(hundredths)]
