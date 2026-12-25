import argparse
import json
from pathlib import Path
from collections import Counter


# Dataset locations
BASE_DIR = Path(__file__).resolve().parent

ORIGINAL_FILE = BASE_DIR / "raw" / "openfda_raw.json"
TARGETED_FILE = BASE_DIR / "raw" / "openfda_targeted_raw.json"


# Fields to inspect
FIELDS = {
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


def load_dataset(file_path):
    """Load and validate a JSON dataset."""

    with file_path.open("r", encoding="utf-8") as file:
        data = json.load(file)

    if not isinstance(data, dict):
        raise ValueError("Invalid dataset structure.")

    records = data.get("results")

    if not isinstance(records, list) or not records:
        raise ValueError("No records found.")

    if not all(isinstance(record, dict) for record in records):
        raise ValueError("Invalid labeling record.")

    return records


def has_value(value):
    """Check whether a field contains a value."""

    if value is None:
        return False

    if isinstance(value, str):
        return bool(value.strip())

    if isinstance(value, list):
        return any(has_value(item) for item in value)

    if isinstance(value, dict):
        return any(has_value(item) for item in value.values())

    return True


def get_nested_value(record, path):
    """Retrieve a value from a nested dictionary."""

    value = record

    for key in path:
        if not isinstance(value, dict):
            return None

        value = value.get(key)

    return value


def analyze_fields(records):
    """Calculate field completeness."""

    total = len(records)
    report = {}

    for label, path in FIELDS.items():

        available = sum(
            has_value(get_nested_value(record, path))
            for record in records
        )

        report[label] = {
            "available": available,
            "missing": total - available,
            "percentage": (available / total) * 100
        }

    identification_count = sum(
        all(
            has_value(get_nested_value(record, FIELDS[field]))
            for field in (
                "Brand name",
                "Generic name",
                "Manufacturer"
            )
        )
        for record in records
    )

    report["Complete identification"] = {
        "available": identification_count,
        "missing": total - identification_count,
        "percentage": (identification_count / total) * 100
    }

    return report


def inspect_duplicates(records):
    """Analyze repeated source record identifiers."""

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

    print(f"Records with IDs: {len(ids)}")
    print(f"Records missing IDs: {len(records) - len(ids)}")
    print(f"Unique IDs: {len(id_counts)}")
    print(f"Repeated IDs: {len(repeated_ids)}")

    extra_records = sum(
        count - 1 for count in repeated_ids.values()
    )

    print(f"Additional repeated records: {extra_records}")


def print_report(records):
    """Display an individual dataset report."""

    report = analyze_fields(records)

    print(f"\nTotal labeling records: {len(records)}")
    print("\nFIELD COMPLETENESS")
    print("-" * 75)

    for label, values in report.items():

        print(
            f"{label:25} "
            f"Available: {values['available']:3} "
            f"Missing: {values['missing']:3} "
            f"({values['percentage']:.1f}%)"
        )

    print("\nDUPLICATE IDENTIFIER ANALYSIS")
    print("-" * 75)

    inspect_duplicates(records)


def compare_datasets():
    """Compare original and targeted datasets."""

    original_records = load_dataset(ORIGINAL_FILE)
    targeted_records = load_dataset(TARGETED_FILE)

    original_report = analyze_fields(original_records)
    targeted_report = analyze_fields(targeted_records)

    print("\nDATASET COMPARISON")
    print("=" * 75)

    print(f"Original records: {len(original_records)}")
    print(f"Targeted records: {len(targeted_records)}")

    print(
        f"\n{'Field':25} "
        f"{'Original':>12} "
        f"{'Targeted':>12} "
        f"{'Change (pp)':>14}"
    )

    print("-" * 75)

    for label in original_report:

        before = original_report[label]["percentage"]
        after = targeted_report[label]["percentage"]
        difference = after - before

        print(
            f"{label:25} "
            f"{before:>11.1f}% "
            f"{after:>11.1f}% "
            f"{difference:>+14.1f}"
        )

    print("\nORIGINAL DATASET IDENTIFIERS")
    print("-" * 75)
    inspect_duplicates(original_records)

    print("\nTARGETED DATASET IDENTIFIERS")
    print("-" * 75)
    inspect_duplicates(targeted_records)


def main():

    parser = argparse.ArgumentParser(
        description="MediScan AI Dataset Inspection"
    )

    parser.add_argument(
        "--targeted",
        action="store_true",
        help="Inspect the targeted dataset."
    )

    parser.add_argument(
        "--compare",
        action="store_true",
        help="Compare original and targeted datasets."
    )

    args = parser.parse_args()

    print("=" * 75)
    print("MediScan AI - Dataset Inspection")
    print("=" * 75)

    try:

        if args.compare:
            compare_datasets()

        else:

            file_path = (
                TARGETED_FILE
                if args.targeted
                else ORIGINAL_FILE
            )

            records = load_dataset(file_path)

            print_report(records)

        print("\nDataset inspection completed successfully.")

    except (ValueError, OSError) as error:
        print(f"Dataset error: {error}")
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())