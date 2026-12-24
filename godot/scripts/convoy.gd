extends RefCounted
## Aturan kawal konvoi, salinan convoy.js. Jarak dalam meter; titik [x, y] dalam satuan peta.

const UNIT := 10.0


static func dist(a: Array, b: Array) -> float:
	var dx: float = a[0] - b[0]
	var dy: float = a[1] - b[1]
	return sqrt(dx * dx + dy * dy) * UNIT


## Panjang kumulatif rute, dihitung sekali per misi.
static func measure(def: Dictionary) -> Array:
	if def.has("marks"):
		return def.marks
	var marks: Array = [0.0]
	for i in range(1, def.route.size()):
		marks.append(marks[i - 1] + dist(def.route[i], def.route[i - 1]))
	def["marks"] = marks
	return marks


static func length(def: Dictionary) -> float:
	return measure(def)[def.route.size() - 1]


## Titik peta pada jarak s meter dari awal rute.
static func point_at(def: Dictionary, s: float) -> Array:
	var marks := measure(def)
	var route: Array = def.route
	if s <= 0.0:
		return route[0]
	if s >= length(def):
		return route[route.size() - 1]
	var i := 1
	while marks[i] < s:
		i += 1
	var t: float = (s - marks[i - 1]) / (marks[i] - marks[i - 1])
	return [route[i - 1][0] + (route[i][0] - route[i - 1][0]) * t, route[i - 1][1] + (route[i][1] - route[i - 1][1]) * t]


## Potongan rute antara dua jarak, untuk digambar.
static func slice(def: Dictionary, from: float, to: float) -> Array:
	var marks := measure(def)
	var out: Array = [point_at(def, from)]
	for i in def.route.size():
		if marks[i] > from and marks[i] < to:
			out.append(def.route[i])
	out.append(point_at(def, to))
	return out


static func create(def: Dictionary) -> Dictionary:
	return {"s": 0.0, "trucks": int(def.trucks), "effects": [], "gun": true,
		"lit": false, "covered": false, "in_zone": false, "exposed": 0.0, "next_hit": float(def.hit.first), "half": false}


## radius < 0 berarti memakai radius efeknya sendiri.
static func _near(state: Dictionary, kind: String, point: Array, radius := -1.0) -> bool:
	for effect in state.effects:
		if effect.kind == kind and dist(effect.at, point) <= (effect.radius if radius < 0.0 else radius):
			return true
	return false


## Maju dt detik. now = waktu misi dalam ms. Mengembalikan daftar kejadian untuk radio.
static func step(state: Dictionary, def: Dictionary, dt: float, now: float) -> Array:
	var events: Array = []
	state.effects = state.effects.filter(func(e): return e.until > now)
	var head := point_at(def, state.s)
	var lit := _near(state, "light", head)
	if lit != state.lit:
		state.lit = lit
		events.append("lit" if lit else "dark")
	state.s = minf(length(def), state.s + (def.speed.lit if lit else def.speed.dark) * dt)

	var in_zone: bool = state.gun and state.s >= def.zone[0] and state.s < def.zone[1]
	var covered: bool = _near(state, "smoke", head) or _near(state, "smoke", def.target, def.smoke.blind)
	if in_zone and not state.in_zone:
		state.exposed = 0.0
		state.next_hit = float(def.hit.first)
		if not covered:
			events.append("zone")
	if in_zone and covered and not state.covered:
		events.append("smoke")
	state.in_zone = in_zone
	state.covered = covered
	if in_zone and not covered:
		state.exposed += dt
		if state.exposed >= state.next_hit:
			state.next_hit += def.hit.every
			state.trucks -= 1
			events.append("hit" if state.trucks > 0 else "lost")
	if not state.half and state.s >= length(def) / 2.0:
		state.half = true
		events.append("half")
	if state.trucks > 0 and state.s >= length(def):
		events.append("arrive")
	return events


## Peluru mendarat di titik peta `at`. scale: penyempitan cahaya oleh kabut (1 = penuh).
static func land(state: Dictionary, def: Dictionary, shell: String, at: Array, now: float, scale := 1.0) -> Dictionary:
	var head := point_at(def, state.s)
	# Jalan yang masih akan dilewati: dari kepala konvoi sampai 1,2 km ke depan.
	var to_road := INF
	var s: float = state.s
	while s <= minf(length(def), state.s + 1200.0):
		to_road = minf(to_road, dist(point_at(def, s), at))
		s += 60.0
	var far := {"events": ["far"], "report": "Jauh dari jalan konvoi", "wanted": point_at(def, state.s + def.lead)}
	if shell == "Lentera":
		var radius: float = def.light.radius * scale
		state.effects.append({"kind": "light", "at": at, "radius": radius, "until": now + def.light.seconds * 1000.0})
		if dist(head, at) <= radius:
			return {"events": [], "report": "Cahaya menerangi konvoi"}
		return {"events": ["ahead"], "report": "Cahaya di jalan depan konvoi"} if to_road <= radius else far
	if shell == "Tirai":
		state.effects.append({"kind": "smoke", "at": at, "radius": float(def.smoke.radius), "until": now + def.smoke.seconds * 1000.0})
		if state.gun and dist(def.target, at) <= def.smoke.blind:
			return {"events": [] if state.in_zone else ["smoke"], "report": "Asap membutakan meriam musuh"}
		return {"events": [], "report": "Asap menutup jalan konvoi"} if to_road <= def.smoke.radius else far
	# Peluru ledak.
	if dist(head, at) <= def.blast.friendly:
		state.trucks = maxi(0, state.trucks - 2)
		return {"events": ["own" if state.trucks > 0 else "ownLost"], "report": "Peluru ledak jatuh di konvoi"}
	if state.gun and dist(def.target, at) <= def.blast.gun:
		state.gun = false
		return {"events": ["gunDown"], "report": "Meriam musuh hancur"}
	return {"events": ["boom"], "report": "Ledakan, tidak mengenai apa-apa"}
