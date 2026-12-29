extends SceneTree
## SYNTHETIC fixtures only; false synthetic flags exercise malicious input checks.
const Validator := preload("res://scripts/validation/master_envelope_validator.gd")
const RECEIPTS := {"synthetic-receipt": {"fixture": true}}
var checks := 0
var failures := 0


func fixture() -> Dictionary:
	return {"id": "synthetic:ability:fixture", "schemaVersion": "synthetic-schema", "contentVersion": "fixture-v1", "status": "USER_APPROVED", "synthetic": false, "productionEnabled": false, "approvalRef": "synthetic-receipt", "amount": 7, "fieldProvenance": {"amount": {"status": "USER_APPROVED", "approvalRef": "synthetic-receipt"}}}


func check(rows: Array, valid: bool, label: String) -> void:
	checks += 1
	var before := var_to_bytes(rows)
	var errors := Validator.validate(rows, "synthetic-schema", RECEIPTS, PackedStringArray(["amount"]))
	if errors.is_empty() != valid or before != var_to_bytes(rows):
		failures += 1
		printerr(label, ": ", errors)


func reference_check(rows: Array, version: Variant, valid: bool) -> void:
	checks += 1
	if Validator.validate_reference(rows, "synthetic:ability:fixture", version).is_empty() != valid:
		failures += 1
		printerr("reference closure")


func _init() -> void:
	check([fixture()], true, "metadata-valid fixture is not release permission")
	check([fixture(), fixture()], false, "duplicate")
	check([null], false, "null record")
	for field: String in Validator.COMMON:
		var row := fixture()
		row.erase(field)
		check([row], false, "required common field " + field)
	for value: Variant in [null, true, "false", 0]:
		var row := fixture()
		row.synthetic = value
		check([row], false, "synthetic flag strictly false")
	for value: Variant in ["UNKNOWN", "CANDIDATE", "CONFLICT", "OBSERVED", null]:
		var row := fixture()
		row.status = value
		check([row], false, "unapproved")
	for field in ["id", "contentVersion", "approvalRef", "schemaVersion"]:
		var row := fixture()
		row[field] = ""
		check([row], false, "empty identifier/version/receipt")
	var row := fixture()
	row.amount = null
	check([row], false, "missing is not zero")
	row = fixture()
	row.fieldProvenance = {}
	check([row], false, "missing provenance")
	row = fixture()
	row.fieldProvenance.amount.status = "UNKNOWN"
	check([row], false, "unapproved field")
	row = fixture()
	row.approvalRef = "unknown"
	check([row], false, "unregistered receipt")
	row = fixture()
	row.productionEnabled = "false"
	check([row], false, "production flag strictly boolean")
	row = fixture()
	row.erase("amount")
	check([row], false, "required operation field absent")
	checks += 1
	if Validator.validate([fixture()], "synthetic-schema", {"synthetic-receipt": null}, PackedStringArray(["amount"])).is_empty():
		failures += 1
	var other := fixture()
	other.contentVersion = "fixture-v2"
	reference_check([fixture(), other], "fixture-v1", true)
	reference_check([fixture(), other], "fixture-v2", true)
	reference_check([fixture()], "fixture-v1", true)
	reference_check([fixture()], "fixture-v2", false)
	reference_check([fixture()], null, false)
	reference_check([], "fixture-v1", false)
	reference_check([fixture(), fixture()], "fixture-v1", false)
	print("SYNTHETIC master envelope: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
