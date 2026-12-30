"""Build an identity-only, unreviewed catalog from the Phase 3 local exports."""

import argparse
import hashlib
import json
from collections import Counter
from pathlib import Path


def text_list(value):
    if not isinstance(value, list):
        return []
    return [item.strip() for item in value if isinstance(item, str) and item.strip()]


def build_catalog(raw, cleaned):
    results = raw.get("results")
    records = cleaned.get("records")
    if not isinstance(results, list) or not isinstance(records, list):
        raise ValueError("Expected openFDA results and cleaned records.")
    if cleaned.get("schema_version") != 1 or cleaned.get("record_count") != len(records):
        raise ValueError("Invalid cleaned dataset metadata.")

    raw_by_id = {}
    for record in results:
        if not isinstance(record, dict) or not isinstance(record.get("id"), str):
            raise ValueError("Missing raw label ID.")
        if record["id"] in raw_by_id:
            raise ValueError("Duplicate raw label ID.")
        raw_by_id[record["id"]] = record

    entries = []
    excluded = Counter()
    seen = set()
    for record in records:
        source = record.get("source", {})
        record_id = source.get("record_id")
        if not isinstance(record_id, str) or record_id in seen:
            raise ValueError("Missing or duplicate cleaned label ID.")
        seen.add(record_id)
        if source.get("name") != "openFDA" or source.get("market") != "US":
            raise ValueError("Unexpected source or market.")
        if record.get("verification_status") != "unreviewed" or record.get("clinical_use_allowed") is not False:
            raise ValueError("Unexpected review status.")
        original = raw_by_id.get(record_id)
        if original is None:
            raise ValueError("Cleaned record has no corresponding raw label.")
        fields = original.get("openfda", {})
        keys = ("brand_name", "generic_name", "manufacturer_name", "product_ndc", "route")
        values = {key: text_list(fields.get(key)) for key in keys}
        if any(len(values[key]) != 1 for key in keys):
            excluded["ambiguous_or_missing_identity"] += 1
            continue
        substances = text_list(fields.get("substance_name"))
        if not substances:
            excluded["missing_listed_substances"] += 1
            continue
        # Avoid homeopathic labels, which cannot be represented by this schema.
        ingredient_text = " ".join(text_list(original.get("active_ingredient"))).lower()
        if any(term in ingredient_text for term in ("homeopathic", "hpus")):
            excluded["homeopathic_label"] += 1
            continue
        identity = record.get("identity", {})
        if (text_list(identity.get("brand_names")) != values["brand_name"]
                or text_list(identity.get("generic_names")) != values["generic_name"]
                or text_list(identity.get("manufacturers")) != values["manufacturer_name"]):
            excluded["identity_disagreement"] += 1
            continue
        entries.append({
            "source_record_id": record_id,
            "brand_name": values["brand_name"][0],
            "generic_name": values["generic_name"][0],
            "manufacturer": values["manufacturer_name"][0],
            "product_ndc": values["product_ndc"][0],
            "route": values["route"][0],
            "listed_substances": substances,
        })

    entries.sort(key=lambda entry: entry["source_record_id"])
    revision = hashlib.sha256(
        json.dumps(entries, sort_keys=True, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    ).hexdigest()
    return {
        "schema_version": 1,
        "revision": revision,
        "source_name": "openFDA",
        "source_market": "US",
        "verification_status": "unreviewed",
        "clinical_use_allowed": False,
        "input_records": len(records),
        "excluded": dict(sorted(excluded.items())),
        "records": entries,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--raw", type=Path, required=True)
    parser.add_argument("--cleaned", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    catalog = build_catalog(
        json.loads(args.raw.read_text(encoding="utf-8")),
        json.loads(args.cleaned.read_text(encoding="utf-8")),
    )
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Included {len(catalog['records'])} of {catalog['input_records']} labels.")
    print(f"Excluded: {catalog['excluded']}")
    print(f"Revision: {catalog['revision']}")


if __name__ == "__main__":
    main()
