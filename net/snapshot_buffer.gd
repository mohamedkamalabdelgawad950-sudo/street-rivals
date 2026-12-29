extends RefCounted
class_name SnapshotBuffer

## Host snapshots arrive at 20 Hz and are played back 100 ms late, so the client
## always has two samples to interpolate between instead of jumping on each
## packet. Time here is the host's simulation time, carried in the packet.

const DELAY := 0.1
const MAX_SAMPLES := 64

var _times: Array[float] = []
var _data: Array[PackedFloat32Array] = []
var _since_latest := 0.0
var _latest := -1.0


func reset() -> void:
	_times.clear()
	_data.clear()
	_since_latest = 0.0
	_latest = -1.0


func is_ready() -> bool:
	return _times.size() > 0


func push(server_time: float, data: PackedFloat32Array) -> void:
	if server_time <= _latest:
		return
	_latest = server_time
	_times.append(server_time)
	_data.append(data)
	while _times.size() > MAX_SAMPLES:
		_times.pop_front()
		_data.pop_front()
	_since_latest = 0.0


func tick(delta: float) -> void:
	if _latest >= 0.0:
		_since_latest += delta


func render_time() -> float:
	return _latest + _since_latest - DELAY


func sample_count() -> int:
	return _times.size()


## Interpolated packet at the render time, or an empty array before the first
## two samples exist.
func sample() -> PackedFloat32Array:
	if _times.is_empty():
		return PackedFloat32Array()
	if _times.size() == 1:
		return _data[0]
	var target := render_time()
	if target >= _times[_times.size() - 1]:
		return _data[_data.size() - 1]
	if target <= _times[0]:
		return _data[0]
	var lo := 0
	for i in range(_times.size() - 1, 0, -1):
		if _times[i - 1] <= target:
			lo = i - 1
			break
	var a := _data[lo]
	var b := _data[lo + 1]
	var span := _times[lo + 1] - _times[lo]
	var f := 0.0 if span <= 0.0 else (target - _times[lo]) / span
	return _lerp_packet(a, b, clampf(f, 0.0, 1.0))


## Position, heading and velocity are blended. Race state is a step function, so
## it is taken from the newer sample rather than averaged.
func _lerp_packet(a: PackedFloat32Array, b: PackedFloat32Array, f: float) -> PackedFloat32Array:
	var out := b.duplicate()
	var n := mini(a.size(), b.size())
	# The packet starts with a two float header, so the first car does not begin
	# at index 0. Walking the groups from 0 blended the header into car 0 and
	# every car's tail into the next car's head, which averaged race state that
	# must be a step function (a finished car's total arrived as a fraction of
	# the host's, and its done flag arrived as the interpolation factor).
	var i := NetProtocol.HEADER_FIELDS
	while i + NetProtocol.CAR_FIELDS <= n:
		out[i + 0] = lerpf(a[i + 0], b[i + 0], f)
		out[i + 1] = lerpf(a[i + 1], b[i + 1], f)
		out[i + 2] = lerp_angle(a[i + 2], b[i + 2], f)
		out[i + 3] = lerpf(a[i + 3], b[i + 3], f)
		out[i + 4] = lerpf(a[i + 4], b[i + 4], f)
		out[i + 5] = lerpf(a[i + 5], b[i + 5], f)
		out[i + 6] = lerpf(a[i + 6], b[i + 6], f)
		i += NetProtocol.CAR_FIELDS
	return out
