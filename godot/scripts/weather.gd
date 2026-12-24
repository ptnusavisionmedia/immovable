extends RefCounted
## Cuaca Greyford, salinan weather.js: kabut hanyut searah angin, angin bisa berubah.
## random adalah Callable yang mengembalikan angka 0..1.

const W := 700.0
const H := 480.0


static func _between(random: Callable, from: float, to: float) -> float:
	return from + random.call() * (to - from)


static func _blob(random: Callable, kind: String, from: float, to: float) -> Dictionary:
	var x := _between(random, 60.0, W - 60.0)
	var y := _between(random, 50.0, H - 50.0)
	return {"kind": kind, "x": x, "y": y, "r": _between(random, from, to)}


static func create(wind: Dictionary, random: Callable) -> Dictionary:
	# dense: kabut pekat. clear: celah kabut. Di luar keduanya kabut tebal biasa.
	var blobs: Array = []
	for spec in [["dense", 95.0, 130.0], ["dense", 85.0, 120.0], ["dense", 80.0, 110.0], ["clear", 85.0, 115.0], ["clear", 75.0, 100.0]]:
		blobs.append(_blob(random, spec[0], spec[1], spec[2]))
	return {"wind": wind, "blobs": blobs, "next_shift": _between(random, 100.0, 160.0) * 1000.0}


## 0 tipis (celah), 1 tebal, 2 pekat.
static func density(state: Dictionary, point: Array) -> int:
	var dense := false
	var clear := false
	for b in state.blobs:
		var dx: float = b.x - point[0]
		var dy: float = b.y - point[1]
		if sqrt(dx * dx + dy * dy) <= b.r:
			if b.kind == "dense":
				dense = true
			else:
				clear = true
	if dense and clear:
		return 1
	return 2 if dense else (0 if clear else 1)


## Maju dt detik. Mengembalikan ["shift"] bila angin berubah.
static func step(state: Dictionary, dt: float, now: float, pick_wind: Callable, random: Callable) -> Array:
	var events: Array = []
	if now >= state.next_shift:
		var next: Dictionary = pick_wind.call(random)
		var i := 0
		while i < 8 and next.from == state.wind.from and next.strength == state.wind.strength:
			next = pick_wind.call(random)
			i += 1
		if next.from != state.wind.from or next.strength != state.wind.strength:
			state.wind = next
			events.append("shift")
		state.next_shift = now + _between(random, 100.0, 160.0) * 1000.0
	var wind: Dictionary = state.wind
	var move: float = (1.4 if wind.strength == "sedang" else 0.8) * dt
	for b in state.blobs:
		b.x += wind.x * move
		b.y -= wind.y * move
		# Gumpalan yang keluar lembar masuk lagi dari sisi datangnya angin.
		if b.x > W + b.r:
			b.x = -b.r
			b.y = _between(random, 0.0, H)
		elif b.x < -b.r:
			b.x = W + b.r
			b.y = _between(random, 0.0, H)
		elif b.y > H + b.r:
			b.y = -b.r
			b.x = _between(random, 0.0, W)
		elif b.y < -b.r:
			b.y = H + b.r
			b.x = _between(random, 0.0, W)
	return events
