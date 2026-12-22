class_name NetSmooth
extends RefCounted
## P16-09: turns the updates that trickle in from another machine into steady motion. Updates carry the sender's own clock;
## they are kept for a moment and played back slightly late, so there is always a next one to glide towards. How late
## depends on the line: about 0.07 s on a good one, never more than MAX_LATE_MS.
## A sample is [ms, position, rotation, tag, extra]. A change of tag (picked up, let go) is a cut, never a glide.

enum { MS, POS, ROT, TAG, EXTRA }

const SEND_S: float = 0.033  # how often the synchronizers send
const MIN_LATE_MS: float = 70.0
const MAX_LATE_MS: float = 170.0
const WINDOW: int = 40  # updates used to judge the line
const PAUSE_MS: int = 120  # longer than this without an update: it was lying still, not gliding
const JUMP_M: float = 0.8  # a step this big...
const JUMP_SPEED: float = 25.0  # ...at this speed (m/s) is a teleport

var every_ms: float = SEND_S * 1000.0  # how often updates come while it moves
var rests: bool = false  # the sender says nothing while the thing lies still
var _buf: Array[Array] = []
var _trips: Array[float] = []  # arrival time minus sending time: the clocks' difference plus the trip
var _gaps: Array[float] = []  # time between the updates that did arrive (longer than every_ms: some were lost)
var _late: float = 0.0  # sender's clock + _late = when we show it


func _init(lies_still: bool = false, interval_ms: float = SEND_S * 1000.0) -> void:
	rests = lies_still
	every_ms = interval_ms


## The sender's clock: it ticks with the physics, so equal steps in time are equal steps in motion.
static func clock_ms() -> int:
	return int(Engine.get_physics_frames() * 1000 / Engine.physics_ticks_per_second)


static func pack(at: Vector3, turned: Vector3, more: Array[int] = []) -> PackedInt32Array:
	return pack_at(clock_ms(), at, turned, more)


static func pack_at(ms: int, at: Vector3, turned: Vector3, more: Array[int] = []) -> PackedInt32Array:
	## Time, then tenths of a millimetre and ten-thousandths of a radian: small, and exact enough for paper on a desk.
	var out := PackedInt32Array([ms])
	for v: float in [at.x, at.y, at.z, turned.x, turned.y, turned.z]:
		out.append(roundi(v * 10000.0))
	out.append_array(PackedInt32Array(more))
	return out


func push(state: PackedInt32Array, tag: int = 0, extra: float = 0.0) -> void:
	if state.size() < 7 or (not _buf.is_empty() and state[0] <= int(_buf.back()[MS])):
		return
	var at := Vector3(state[1], state[2], state[3]) / 10000.0
	var rot := Quaternion.from_euler(Vector3(state[4], state[5], state[6]) / 10000.0)
	_judge(Time.get_ticks_usec() / 1000.0 - state[0])
	if not rests and not _buf.is_empty():
		_gaps.append(minf(state[0] - int(_buf.back()[MS]), 200.0))
		if _gaps.size() > WINDOW:
			_gaps.pop_front()
	if rests and not _buf.is_empty() and state[0] - int(_buf.back()[MS]) > maxf(PAUSE_MS, every_ms * 3.0):
		var still := (_buf.back() as Array).duplicate()
		still[MS] = state[0] - int(every_ms)
		_buf.append(still)
	_buf.append([state[0], at, rot, tag, extra])


func _judge(trip: float) -> void:
	_trips.append(trip)
	if _trips.size() > WINDOW:
		_trips.pop_front()
	var best: float = _trips.min()
	var gap := every_ms if _gaps.size() == WINDOW else every_ms * 2.0  # careful until we know the line
	if not _gaps.is_empty():
		gap = maxf(gap, _gaps.max())
	var want := best + clampf(float(_trips.max()) - best + gap, MIN_LATE_MS, MAX_LATE_MS)
	if _trips.size() == 1 or absf(want - _late) > 400.0:
		_late = want
	else:
		_late += clampf(want - _late, -0.06 * every_ms, 0.08 * every_ms)  # a few percent faster or slower: nobody sees it


func is_empty() -> bool:
	return _buf.is_empty()


func newest() -> Array:
	return [] if _buf.is_empty() else _buf.back()


## Forget how it got here: show the newest update straight away.
func cut() -> void:
	if _buf.size() > 1:
		_buf = [_buf.back()]


## The moment on the sender's clock that we are showing now.
func play_ms() -> float:
	return Time.get_ticks_usec() / 1000.0 - _late


## Where it is on our screen right now ([] = never heard of it).
func sample() -> Array:
	if _buf.is_empty():
		return []
	var play := play_ms()
	while _buf.size() > 1 and float(_buf[1][MS]) <= play:
		_buf.pop_front()
	var a := _buf[0]
	if _buf.size() == 1 or play <= float(a[MS]):
		return a
	var b := _buf[1]
	var span := float(b[MS]) - float(a[MS])
	var step := (a[POS] as Vector3).distance_to(b[POS])
	if a[TAG] != b[TAG] or (step > JUMP_M and step > JUMP_SPEED * span / 1000.0):
		return a
	var w := (play - float(a[MS])) / span
	return [a[MS], (a[POS] as Vector3).lerp(b[POS], w), (a[ROT] as Quaternion).slerp(b[ROT], w), a[TAG], lerpf(a[EXTRA], b[EXTRA], w)]
