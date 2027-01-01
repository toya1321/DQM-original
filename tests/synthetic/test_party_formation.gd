extends SceneTree
## SYNTHETIC: no real monsters, saves, or gameplay records.
const Validator := preload("res://scripts/validation/party_formation_validator.gd")
const A := "00000000-0000-0000-0000-000000000001"
const B := "00000000-0000-0000-0000-000000000002"
const BRANCH := "00000000-0000-0000-0000-000000000003"
var checks := 0
var failures := 0


func check(formation: Dictionary, widths: Dictionary, valid: bool, label: String) -> void:
	checks += 1
	var before := var_to_bytes([formation, widths])
	var errors := Validator.validate(formation, widths)
	if errors.is_empty() != valid or before != var_to_bytes([formation, widths]):
		failures += 1
		printerr(label, ": ", errors)


func _init() -> void:
	var f := {"branchId": BRANCH, "revision": 0, "front": [A], "reserve": [B], "storage": []}
	check(f, {A: 4, B: 4}, true, "each field permits width 4")
	check({"branchId": BRANCH, "revision": 0, "front": [], "reserve": [], "storage": []}, {}, true, "explicit empty branch")
	var bad := f.duplicate(true)
	bad.front.append(B)
	check(bad, {A: 4, B: 4}, false, "duplicate across locations and overflow")
	bad = f.duplicate(true)
	bad.front = [A, A]
	check(bad, {A: 1, B: 1}, false, "duplicate in same location")
	bad = f.duplicate(true)
	bad.reserve = []
	check(bad, {A: 1, B: 1}, false, "unassigned individual")
	check(f, {A: 1}, false, "unknown reference")
	bad = f.duplicate(true)
	bad.front = [A, B]
	bad.reserve = []
	check(bad, {A: 3, B: 1}, true, "combined width exactly 4")
	check(bad, {A: 3, B: 2}, false, "combined width 5")
	bad = f.duplicate(true)
	bad.front = ["00000000-0000-0000-0000-00000000000A"]
	check(bad, {A: 1, B: 1}, false, "reject noncanonical UUID; no aliases")
	for width: Variant in [null, 0, 5, 1.0, true, "1"]:
		check(f, {A: width, B: 1}, false, "no default or coercion")
	for revision: Variant in [null, -1, 1.0, true]:
		bad = f.duplicate(true)
		bad.revision = revision
		check(bad, {A: 1, B: 1}, false, "revision type")
	bad = f.duplicate(true)
	bad.erase("storage")
	check(bad, {A: 1, B: 1}, false, "missing differs from empty")
	bad = f.duplicate(true)
	bad.branchId = "legacy-id"
	check(bad, {A: 1, B: 1}, false, "no invented UUID")
	var roster := {}
	var storage := []
	for i in range(5001):
		var id := "10000000-0000-0000-0000-%012x" % i
		roster[id] = 4
		storage.append(id)
	bad = {"branchId": BRANCH, "revision": 0, "front": [], "reserve": [], "storage": storage}
	check(bad, roster, false, "storage count 5001")
	roster.erase(storage.pop_back())
	check(bad, roster, true, "storage count 5000; width irrelevant in storage")
	print("SYNTHETIC formation: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
