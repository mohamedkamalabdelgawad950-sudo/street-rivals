extends RefCounted
class_name NetProtocol

## Wire format for the LAN slice.
##
## Everything that crosses the wire is one flat PackedFloat32Array with a fixed
## field order: two header floats, then 14 floats per car. The readable
## boundary stays Car.snapshot() / apply_snapshot(): pack_car() calls snapshot()
## and appends the race state, unpack_car() returns a dictionary with those same
## keys (plus the race state), so it can be handed straight to apply_snapshot().

const VERSION := 1

## header
const HEADER_FIELDS := 2          # [version, host sim time]

## per car: the 7 dynamics floats from Car.snapshot(), then the race state
const CAR_KEYS := [
	"x", "z", "yaw", "v_long", "v_lat", "yaw_rate", "steer_angle",
	"lap", "cp", "place", "best", "lap_start", "total", "done",
]
const CAR_FIELDS := 14
const CAR_COUNT := 4
const PACKET_FIELDS := HEADER_FIELDS + CAR_FIELDS * CAR_COUNT

## Control packet: throttle, brake, steer, handbrake, sequence
const CONTROL_FIELDS := 5

## Crockford base32: no I, L, O or U, so a code read aloud does not turn into
## the wrong address. I and L are read back as 1, O as 0.
const CODE_ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const CODE_LEN := 10              # 50 bits for a 48 bit address (ipv4 + port)


static func pack_car(car: Car, lap: int, cp: int, place: int, best: float, lap_start: float, total: float, done: bool) -> PackedFloat32Array:
	var s := car.snapshot()
	var a := PackedFloat32Array()
	a.resize(CAR_FIELDS)
	a[0] = s["x"]
	a[1] = s["z"]
	a[2] = s["yaw"]
	a[3] = s["v_long"]
	a[4] = s["v_lat"]
	a[5] = s["yaw_rate"]
	a[6] = s["steer_angle"]
	a[7] = float(lap)
	a[8] = float(cp)
	a[9] = float(place)
	a[10] = best if is_finite(best) else -1.0
	a[11] = lap_start
	a[12] = total
	a[13] = 1.0 if done else 0.0
	return a


static func unpack_car(a: PackedFloat32Array, off: int) -> Dictionary:
	var best := a[off + 10]
	return {
		"x": a[off + 0],
		"z": a[off + 1],
		"yaw": a[off + 2],
		"v_long": a[off + 3],
		"v_lat": a[off + 4],
		"yaw_rate": a[off + 5],
		"steer_angle": a[off + 6],
		"lap": int(a[off + 7]),
		"cp": int(a[off + 8]),
		"place": int(a[off + 9]),
		"best": INF if best < 0.0 else best,
		"lap_start": a[off + 11],
		"total": a[off + 12],
		"done": a[off + 13] > 0.5,
	}


static func pack_control(throttle: float, brake: float, steer: float, handbrake: bool, seq: int) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(CONTROL_FIELDS)
	a[0] = throttle
	a[1] = brake
	a[2] = steer
	a[3] = 1.0 if handbrake else 0.0
	a[4] = float(seq)
	return a


static func unpack_control(a: PackedFloat32Array) -> Dictionary:
	if a.size() < CONTROL_FIELDS:
		return {}
	return {
		"throttle": a[0],
		"brake": a[1],
		"steer": a[2],
		"handbrake": a[3] > 0.5,
		"seq": int(a[4]),
	}


## A join code is only a friendlier way to carry "ip:port". It is not a room on
## a server: decode it and you have the host's LAN address, nothing more.
static func encode_address(ip: String, port: int) -> String:
	var parts := ip.split(".")
	if parts.size() != 4:
		return ""
	var v := 0
	for p in parts:
		var o := int(p)
		if o < 0 or o > 255:
			return ""
		v = (v << 8) | o
	v = (v << 16) | (port & 0xFFFF)
	var out := ""
	for i in CODE_LEN:
		out = CODE_ALPHABET[v & 31] + out
		v = v >> 5
	return out


static func decode_address(code: String) -> Dictionary:
	var c := normalise_code(code)
	if c.length() != CODE_LEN:
		return {"ok": false}
	var v := 0
	for i in c.length():
		var idx := CODE_ALPHABET.find(c[i])
		if idx < 0:
			return {"ok": false}
		v = (v << 5) | idx
	if v >= (1 << 48):
		return {"ok": false}
	var port := v & 0xFFFF
	var ipv := (v >> 16) & 0xFFFFFFFF
	return {
		"ok": true,
		"ip": "%d.%d.%d.%d" % [(ipv >> 24) & 255, (ipv >> 16) & 255, (ipv >> 8) & 255, ipv & 255],
		"port": port,
	}


static func normalise_code(s: String) -> String:
	var out := ""
	var up := s.to_upper()
	for i in up.length():
		var ch := up[i]
		if ch == "-" or ch == " " or ch == ".":
			continue
		if ch == "I" or ch == "L":
			out += "1"
		elif ch == "O":
			out += "0"
		elif CODE_ALPHABET.find(ch) >= 0:
			out += ch
		else:
			return ""
	return out


## Accepts a join code or a literal ip:port. Returns {"ok", "ip", "port"}.
static func parse_target(text: String, default_port: int) -> Dictionary:
	var t := text.strip_edges()
	if t.contains(":") and t.contains("."):
		var bits := t.split(":")
		if bits.size() == 2:
			return {"ok": true, "ip": bits[0], "port": int(bits[1])}
	if t.contains(".") and not t.contains(":"):
		return {"ok": true, "ip": t, "port": default_port}
	var d := decode_address(t)
	if d.get("ok", false):
		return d
	return {"ok": false}
