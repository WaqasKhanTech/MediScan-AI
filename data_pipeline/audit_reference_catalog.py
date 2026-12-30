import json
from collections import Counter
from pathlib import Path

base = Path(__file__).parent

raw = json.loads(
    (base / "raw/openfda_expanded_raw.json").read_text(encoding="utf-8")
)
cleaned = json.loads(
    (base / "processed/medicines_expanded_cleaned.json")
    .read_text(encoding="utf-8")
)

raw_by_id = {record["id"]: record for record in raw["results"]}
excluded = Counter()
included = 0

def text_list(value):
    if not isinstance(value, list):
        return []
    return [s.strip() for s in value if isinstance(s, str) and s.strip()]

for record in cleaned["records"]:
    source = record["source"]
    original = raw_by_id[source["record_id"]]
    fields = original.get("openfda", {})

    keys = [
        "brand_name", "generic_name",
        "manufacturer_name", "product_ndc", "route"
    ]

    if any(len(text_list(fields.get(key))) != 1 for key in keys):
        excluded["ambiguous_or_missing_identity"] += 1
        continue

    if not text_list(fields.get("substance_name")):
        excluded["missing_listed_substances"] += 1
        continue

    ingredient_text = " ".join(
        text_list(original.get("active_ingredient"))
    ).lower()

    if "homeopathic" in ingredient_text or "hpus" in ingredient_text:
        excluded["homeopathic_label"] += 1
        continue

    identity = record["identity"]
    pairs = [
        ("brand_names", "brand_name"),
        ("generic_names", "generic_name"),
        ("manufacturers", "manufacturer_name"),
    ]

    if any(
            text_list(identity.get(a)) != text_list(fields.get(b))
            for a, b in pairs
    ):
        excluded["identity_disagreement"] += 1
        continue

    included += 1

print("Total records:", len(cleaned["records"]))
print("Included:", included)
print("Excluded:", sum(excluded.values()))
print("Reasons:", dict(excluded))