extends RefCounted
## A02 / C78-08 / C83-01. Metadata-only checks, never a release permission.
## Domain schemas, rights, formula semantics and complete dependency discovery
## remain separate gates. No runtime loader or legacy catalog mutation here.

const VERIFIED := ["USER_APPROVED", "REFERENCE_VERIFIED"]
const COMMON := ["schemaVersion", "contentVersion", "status", "fieldProvenance", "approvalRef", "synthetic", "productionEnabled"]


static func validate(records: Array, schema_version: String, receipts: Dictionary, required_fields: PackedStringArray) -> PackedStringArray:
	var errors := PackedStringArray()
	if schema_version.is_empty():
		errors.append("schemaVersion: missing expected version")
	var seen := {}
	var stable_id := RegEx.new()
	stable_id.compile("^[A-Za-z0-9_-]+:[A-Za-z0-9_-]+:[A-Za-z0-9_-]+$")
	for index in records.size():
		var row: Variant = records[index]
		var prefix := "record[%d]: " % index
		if not row is Dictionary:
			errors.append(prefix + "record must be a dictionary")
			continue
		for field: String in COMMON:
			if not row.has(field):
				errors.append(prefix + "missing " + field)
		var id: Variant = row.get("id")
		var version: Variant = row.get("contentVersion")
		if not id is String or stable_id.search(id) == null:
			errors.append(prefix + "invalid stable ID")
		if not version is String or version.is_empty():
			errors.append(prefix + "missing content version")
		elif id is String:
			var key := [id, version]
			if seen.has(key):
				errors.append(prefix + "duplicate ID/version")
			seen[key] = true
		if row.get("schemaVersion") != schema_version:
			errors.append(prefix + "schema version mismatch")
		if row.get("status") not in VERIFIED:
			errors.append(prefix + "unverified status")
		if not row.get("synthetic") is bool or row.get("synthetic") != false:
			errors.append(prefix + "synthetic or unknown origin prohibited")
		if not row.get("productionEnabled") is bool:
			errors.append(prefix + "productionEnabled must be explicit boolean")
		if not _receipt_exists(row.get("approvalRef"), receipts):
			errors.append(prefix + "unknown approval receipt")
		var provenance: Variant = row.get("fieldProvenance")
		if not provenance is Dictionary:
			errors.append(prefix + "fieldProvenance must be a dictionary")
			continue
		for field: String in required_fields:
			if not row.has(field) or row[field] == null:
				errors.append(prefix + "required operation value missing: " + field)
			var source: Variant = provenance.get(field)
			if not source is Dictionary or source.get("status") not in VERIFIED or not _receipt_exists(source.get("approvalRef"), receipts):
				errors.append(prefix + "unverified field provenance: " + field)
	return errors


static func _receipt_exists(value: Variant, receipts: Dictionary) -> bool:
	# Receipt values are externally validated evidence, not approval inferred here.
	return value is String and not value.is_empty() and receipts.has(value) and receipts[value] is Dictionary and not receipts[value].is_empty()


static func validate_reference(records: Array, id: String, pinned_version: Variant) -> PackedStringArray:
	# Caller supplies the typed target table. Never select newest implicitly.
	if not pinned_version is String or pinned_version.is_empty():
		return PackedStringArray(["reference version is not pinned"])
	var matches := 0
	for row: Variant in records:
		if row is Dictionary and row.get("id") == id and row.get("contentVersion") == pinned_version:
			matches += 1
	if matches != 1:
		return PackedStringArray(["reference must resolve exactly once"])
	return PackedStringArray()
