extends RefCounted

class_name QuarterTurnAngle

# One camera angle's 90-degree steps, kept as a whole count modulo four over
# the angle they started from. Four steps return exactly that angle: a turn
# changes only the count, so no rounding builds up.
var _start := 0.0
var _count := 0


# The angle one step from `angle`. An angle moved by anything else since the
# last step becomes the new start; a whole revolution is no move.
func turned(angle: float, direction: int) -> float:
	if wrapf(angle, -PI, PI) != wrapf(_value(), -PI, PI):
		_start = angle
		_count = 0
	_count = posmod(_count + signi(direction), 4)
	return _value()


func _value() -> float:
	return _start + float(_count) * PI * 0.5
