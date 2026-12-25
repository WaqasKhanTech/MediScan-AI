import json
from pathlib import Path
from collections import Counter


# File configuration
BASE_DIR = Path(__file__).resolve().parent
RAW_DIR = BASE_DIR / "raw"

ORIGINAL_FILE = RAW_DIR / "openfda_targeted_raw.json"
EXPANDED_FILE = RAW_DIR / "openfda_expanded_raw.json"


# Fields used for quality analysis.
FIELDS = {
    "Brand name": "openfda.brand_name",
    "Generic name": "openfda.generic_name",
    "Manufacturer": "openfda.manufacturer_name",
    "Indications": "indications_and_usage",
    "Dosage information": "dosage_and_administration",
    "Warnings": "warnings",
    "Adverse reactions": "adverse_reactions",
    "Drug interactions": "drug_interactions",
    "Contraindications": "contraindications",
}


def load_dataset(file_path):
    """Load records from a raw openFDA JSON file."""

    with file_path.open("r", encoding="utf-8") as file:
        data = json.load(file)

    if not isinstance(data, dict):
        raise ValueError("Invalid dataset structure.")

    records = data.get("results")

    if not isinstance(records, list) or not records:
        raise ValueError("Dataset contains no records.")

    if not all(isinstance(record, dict) for record in records):
        raise ValueError("Invalid record structure.")

    return records


def get_field(record, field_path):
    """Retrieve a field from a nested dictionary."""

    value = record

    for key in field_path.split("."):
        if not isinstance(value, dict):
            return None

        value = value.get(key)

    return value


def get_valid_values(value):
    """Return only nonempty text values."""

    if isinstance(value, str):
        values = [value]

    elif isinstance(value, list):
        values = value

    else:
        return []

    return [
        item.strip()
        for item in values
        if isinstance(item, str) and item.strip()
    ]


def normalize_text(value):
    """Normalize text for consistent comparison."""

    return " ".join(value.split()).casefold()


def calculate_completeness(records):
    """Calculate field completeness statistics."""

    statistics = {}

    for field_name, field_path in FIELDS.items():

        available = sum(
            bool(get_valid_values(
                get_field(record, field_path)
            ))
            for record in records
        )

        missing = len(records) - available

        percentage = available / len(records) * 100

        statistics[field_name] = {
            "available": available,
            "missing": missing,
            "percentage": percentage,
        }

    identification_count = sum(
        all(
            get_valid_values(
                get_field(record, field)
            )
            for field in [
                "openfda.brand_name",
                "openfda.generic_name",
                "openfda.manufacturer_name",
            ]
        )
        for record in records
    )

    statistics["Complete identification"] = {
        "available": identification_count,
        "missing": len(records) - identification_count,
        "percentage": (
                identification_count / len(records) * 100
        ),
    }

    return statistics


def get_record_ids(records):
    """Retrieve valid source record identifiers."""

    return [
        record["id"]
        for record in records
        if isinstance(record.get("id"), str)
           and record["id"].strip()
    ]


def analyze_identifiers(records):
    """Measure missing and duplicate record IDs."""

    ids = get_record_ids(records)

    id_counts = Counter(ids)

    repeated_ids = {
        record_id: count
        for record_id, count in id_counts.items()
        if count > 1
    }

    return {
        "total": len(records),
        "valid": len(ids),
        "missing": len(records) - len(ids),
        "unique": len(id_counts),
        "repeated_ids": len(repeated_ids),
        "additional_duplicates": (
                len(ids) - len(id_counts)
        ),
    }


def get_unique_values(records, field_path):
    """Collect distinct normalized field values."""

    unique_values = set()

    for record in records:

        values = get_valid_values(
            get_field(record, field_path)
        )

        for value in values:
            unique_values.add(
                normalize_text(value)
            )

    return unique_values


def print_completeness_comparison(original, expanded):
    """Compare field completeness percentages."""

    original_stats = calculate_completeness(original)

    expanded_stats = calculate_completeness(expanded)

    print("\nFIELD COMPLETENESS COMPARISON")
    print("=" * 78)

    print(
        f"{'Field':<28}"
        f"{'Original':>12}"
        f"{'Expanded':>12}"
        f"{'Change (pp)':>15}"
    )

    print("-" * 78)

    for field_name in original_stats:

        old_percentage = (
            original_stats[field_name]["percentage"]
        )

        new_percentage = (
            expanded_stats[field_name]["percentage"]
        )

        difference = new_percentage - old_percentage

        print(
            f"{field_name:<28}"
            f"{old_percentage:>11.1f}%"
            f"{new_percentage:>11.1f}%"
            f"{difference:>+15.1f}"
        )


def print_expanded_completeness(records):
    """Display field availability in expanded data."""

    statistics = calculate_completeness(records)

    print("\nEXPANDED DATASET FIELD DETAILS")
    print("=" * 78)

    for field_name, result in statistics.items():

        print(
            f"{field_name:<28}"
            f"Available: {result['available']:>4}  "
            f"Missing: {result['missing']:>4}  "
            f"({result['percentage']:.1f}%)"
        )


def print_identifier_analysis(records):
    """Display identifier quality statistics."""

    result = analyze_identifiers(records)

    print("\nEXPANDED DATASET IDENTIFIERS")
    print("=" * 78)

    print(f"Total records: {result['total']}")
    print(f"Records with IDs: {result['valid']}")
    print(f"Missing IDs: {result['missing']}")
    print(f"Unique IDs: {result['unique']}")
    print(f"Repeated IDs: {result['repeated_ids']}")

    print(
        "Additional duplicate records: "
        f"{result['additional_duplicates']}"
    )


def print_unique_values(original, expanded):
    """Compare distinct identification values."""

    identity_fields = {
        "Brand names": "openfda.brand_name",
        "Generic names": "openfda.generic_name",
        "Manufacturers": "openfda.manufacturer_name",
    }

    print("\nUNIQUE IDENTIFICATION VALUES")
    print("=" * 78)

    print(
        f"{'Field':<28}"
        f"{'Original':>12}"
        f"{'Expanded':>12}"
    )

    print("-" * 78)

    for name, path in identity_fields.items():

        old_values = get_unique_values(
            original,
            path,
        )

        new_values = get_unique_values(
            expanded,
            path,
        )

        print(
            f"{name:<28}"
            f"{len(old_values):>12}"
            f"{len(new_values):>12}"
        )


def print_dataset_overlap(original, expanded):
    """Compare records using source identifiers."""

    original_ids = set(get_record_ids(original))

    expanded_ids = set(get_record_ids(expanded))

    shared_ids = original_ids & expanded_ids

    expanded_only = expanded_ids - original_ids

    original_only = original_ids - expanded_ids

    combined_ids = original_ids | expanded_ids

    # Compare shared records for changes in raw payload.
    original_counts = Counter(get_record_ids(original))
    expanded_counts = Counter(get_record_ids(expanded))

    original_by_id = {
        record["id"]: record
        for record in original
        if isinstance(record.get("id"), str)
           and original_counts[record["id"]] == 1
    }

    expanded_by_id = {
        record["id"]: record
        for record in expanded
        if isinstance(record.get("id"), str)
           and expanded_counts[record["id"]] == 1
    }

    comparable_ids = (
            shared_ids
            & original_by_id.keys()
            & expanded_by_id.keys()
    )

    changed_ids = {
        record_id
        for record_id in comparable_ids
        if original_by_id[record_id]
           != expanded_by_id[record_id]
    }

    print("\nDATASET OVERLAP ANALYSIS")
    print("=" * 78)

    print(f"Original unique IDs: {len(original_ids)}")
    print(f"Expanded unique IDs: {len(expanded_ids)}")
    print(f"Shared IDs: {len(shared_ids)}")
    print(f"New IDs in expanded dataset: {len(expanded_only)}")
    print(f"Original-only IDs: {len(original_only)}")
    print(f"Combined unique IDs: {len(combined_ids)}")

    print(
        "Shared IDs available for payload comparison: "
        f"{len(comparable_ids)}"
    )

    print(
        "Shared IDs with different raw payloads: "
        f"{len(changed_ids)}"
    )


def main():
    print("=" * 78)
    print("MediScan AI - Expanded Dataset Quality Analysis")
    print("=" * 78)

    try:
        original = load_dataset(ORIGINAL_FILE)

        expanded = load_dataset(EXPANDED_FILE)

        print(f"\nOriginal records: {len(original)}")
        print(f"Expanded records: {len(expanded)}")

        growth = (
                (len(expanded) - len(original))
                / len(original) * 100
        )

        print(f"Dataset growth: {growth:.1f}%")

        print_completeness_comparison(
            original,
            expanded,
        )

        print_expanded_completeness(expanded)

        print_identifier_analysis(expanded)

        print_unique_values(
            original,
            expanded,
        )

        print_dataset_overlap(
            original,
            expanded,
        )

        print("\n" + "=" * 78)
        print("Dataset quality analysis completed successfully.")
        print("Clinical validation is still required.")
        print("Development data only.")
        print("=" * 78)

    except (OSError, ValueError) as error:
        print(f"\nAnalysis error: {error}")
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())