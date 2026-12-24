import json
from pathlib import Path
from collections import Counter


# Dataset location
BASE_DIR = Path(__file__).resolve().parent
DATA_FILE = BASE_DIR / "raw" / "openfda_raw.json"


def load_dataset():
    """Load the original JSON dataset."""

    with DATA_FILE.open("r", encoding="utf-8") as file:
        data = json.load(file)

    if not isinstance(data, dict):
        raise ValueError("Invalid dataset structure.")

    records = data.get("results")

    if not isinstance(records, list) or not records:
        raise ValueError("No records found in the dataset.")

    if not all(isinstance(record, dict) for record in records):
        raise ValueError("Invalid medicine record found.")

    return records


def has_value(value):
    """Check whether a field contains a meaningful value."""

    if value is None:
        return False

    if isinstance(value, str):
        return bool(value.strip())

    if isinstance(value, list):
        return any(has_value(item) for item in value)

    if isinstance(value, dict):
        return any(has_value(item) for item in value.values())

    return True


def inspect_fields(records):
    """Analyze the completeness of important fields."""

    fields = {
        "Brand name": ("openfda", "brand_name"),
        "Generic name": ("openfda", "generic_name"),
        "Manufacturer": ("openfda", "manufacturer_name"),
        "Indications": ("indications_and_usage",),
        "Dosage information": ("dosage_and_administration",),
        "Warnings": ("warnings",),
        "Adverse reactions": ("adverse_reactions",),
        "Drug interactions": ("drug_interactions",),
        "Contraindications": ("contraindications",),
    }

    total = len(records)

    print("\nFIELD COMPLETENESS")
    print("-" * 60)

    for label, path in fields.items():
        available = 0

        for record in records:
            value = record

            for key in path:
                if isinstance(value, dict):
                    value = value.get(key)
                else:
                    value = None
                    break

            if has_value(value):
                available += 1

        missing = total - available
        percentage = (available / total) * 100

        print(
            f"{label:22} "
            f"Available: {available:3} "
            f"Missing: {missing:3} "
            f"({percentage:.1f}%)"
        )


def inspect_duplicates(records):
    """Check repeated source record identifiers."""

    ids = [
        record["id"]
        for record in records
        if isinstance(record.get("id"), str)
           and record["id"].strip()
    ]

    id_counts = Counter(ids)

    repeated_ids = {
        record_id: count
        for record_id, count in id_counts.items()
        if count > 1
    }

    extra_records = sum(
        count - 1 for count in repeated_ids.values()
    )

    print("\nDUPLICATE IDENTIFIER ANALYSIS")
    print("-" * 60)
    print(f"Records with IDs: {len(ids)}")
    print(f"Unique IDs: {len(id_counts)}")
    print(f"Repeated IDs: {len(repeated_ids)}")
    print(f"Additional repeated records: {extra_records}")


def main():
    print("=" * 60)
    print("MediScan AI - Dataset Inspection")
    print("=" * 60)

    try:
        records = load_dataset()

        print(f"\nTotal labeling records: {len(records)}")

        inspect_fields(records)
        inspect_duplicates(records)

        print("\nDataset inspection completed successfully.")

    except (ValueError, OSError) as error:
        print(f"Dataset error: {error}")
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())