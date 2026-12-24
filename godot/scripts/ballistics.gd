extends RefCounted
## Balistik rekaan Greyford, salinan ballistics.js. Satu satuan peta = 10 meter, utara = atas peta.
## Angkanya dicocokkan dengan versi web oleh tests/test_prototype.gd.

const METERS_PER_UNIT := 10.0
const TURRET := Vector2(80, 425)
const CHARGE_RANGE := {1: 3000.0, 2: 4600.0, 3: 6500.0}
const EL_MIN := 15.0
const EL_MAX := 45.0
const DISPERSION := 28.0

const WINDS := [
	{"from": "utara", "to": "selatan", "x": 0.0, "y": -1.0},
	{"from": "selatan", "to": "utara", "x": 0.0, "y": 1.0},
	{"from": "barat", "to": "timur", "x": 1.0, "y": 0.0},
	{"from": "timur", "to": "barat", "x": -1.0, "y": 0.0},
]


## Posisi meter relatif terhadap turret (x timur, y utara) dari titik peta.
static func to_meters(map_x: float, map_y: float) -> Dictionary:
	return {"x": (map_x - TURRET.x) * METERS_PER_UNIT, "y": (TURRET.y - map_y) * METERS_PER_UNIT}


static func to_map(point: Dictionary) -> Vector2:
	return Vector2(TURRET.x + point.x / METERS_PER_UNIT, TURRET.y - point.y / METERS_PER_UNIT)


static func polar(map_x: float, map_y: float) -> Dictionary:
	var p := to_meters(map_x, map_y)
	return {"bearing": fposmod(rad_to_deg(atan2(p.x, p.y)), 360.0), "range": sqrt(p.x * p.x + p.y * p.y)}


static func map_point(bearing: float, distance: float) -> Vector2:
	return to_map({"x": sin(deg_to_rad(bearing)) * distance, "y": cos(deg_to_rad(bearing)) * distance})


static func range_for(charge: int, el: float) -> float:
	return CHARGE_RANGE[charge] * sin(deg_to_rad(2.0 * el))


## Elevasi untuk jarak tertentu; -1 bila isian ini tidak bisa mencapainya.
static func elevation_for(charge: int, distance: float) -> float:
	var ratio: float = distance / CHARGE_RANGE[charge]
	if ratio > 1.0:
		return -1.0
	var el := rad_to_deg(asin(ratio)) / 2.0
	return el if el >= EL_MIN and el <= EL_MAX else -1.0


## random adalah Callable yang mengembalikan angka 0..1.
static func random_wind(random: Callable) -> Dictionary:
	var wind: Dictionary = WINDS[mini(int(random.call() * WINDS.size()), WINDS.size() - 1)].duplicate()
	var strong: bool = random.call() < 0.5
	wind["strength"] = "sedang" if strong else "lemah"
	wind["drift"] = 160.0 if strong else 80.0
	return wind


## Titik jatuh: arah laras, isian, dan elevasi, digeser angin dan sebaran kecil.
## scatter_x dan scatter_y bernilai 0..1; 0,5 berarti tanpa sebaran.
static func impact(az: float, el: float, charge: int, wind: Dictionary, scatter_x := 0.5, scatter_y := 0.5, spread := 1.0) -> Dictionary:
	var distance := range_for(charge, el)
	var drift: float = wind.drift * distance / 4000.0
	return {
		"x": sin(deg_to_rad(az)) * distance + wind.x * drift + (scatter_x * 2.0 - 1.0) * DISPERSION * spread,
		"y": cos(deg_to_rad(az)) * distance + wind.y * drift + (scatter_y * 2.0 - 1.0) * DISPERSION * spread,
		"range": distance,
	}


## Selisih searah garis turret-sasaran: along positif berarti lewat, cross positif berarti ke kanan.
static func offset(point: Dictionary, target_x: float, target_y: float) -> Dictionary:
	var goal := to_meters(target_x, target_y)
	var length: float = sqrt(goal.x * goal.x + goal.y * goal.y)
	var ux: float = goal.x / length
	var uy: float = goal.y / length
	var dx: float = point.x - goal.x
	var dy: float = point.y - goal.y
	return {"along": dx * ux + dy * uy, "cross": dx * uy - dy * ux, "distance": sqrt(dx * dx + dy * dy)}


static func wrap_degrees(value: float) -> float:
	return fposmod(value, 360.0)
