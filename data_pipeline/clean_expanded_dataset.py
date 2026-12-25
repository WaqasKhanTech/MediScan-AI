import json
from pathlib import Path

from clean_dataset import clean_dataset as clean_records


# File configuration
BASE_DIR = Path(__file__).resolve().parent

RAW_DIR = BASE_DIR / "raw"
PROCESSED_DIR = BASE_DIR / "processed"

INPUT_FILE = RAW_DIR / "openfda_expanded_raw.json"

ORIGINAL_FILE = PROCESSED_DIR / "medicines_cleaned.json"

OUTPUT_FILE = (
        PROCESSED_DIR / "medicines_expanded_cleaned.json"
)

EXPECTED_RECORDS = 500


def load_json(file_path):
    """Load and validate a JSON document."""

    with file_path.open("r", encoding="utf-8") as file:
        data = json.load(file)

    if not isinstance(data, dict):
        raise ValueError("Invalid JSON structure.")

    return data


def index_records(records):
    """Index cleaned records using source record IDs."""

    if not isinstance(records, list):
        raise ValueError("Records must be a list.")

    indexed = {}

    for record in records:

        if not isinstance(record, dict):
            raise ValueError("Invalid cleaned record.")

        source = record.get("source")

        if not isinstance(source, dict):
            raise ValueError("Invalid source information.")

        record_id = source.get("record_id")

        if not isinstance(record_id, str):
            raise ValueError("Invalid source record ID.")

        if not record_id.strip():
            raise ValueError("Empty source record ID.")

        if record_id in indexed:
            raise ValueError(
                f"Duplicate record ID: {record_id}"
            )

        indexed[record_id] = record

    return indexed


def compare_cleaned_datasets(original, expanded):
    """Compare original and expanded cleaned records."""

    original_index = index_records(original)

    expanded_index = index_records(expanded)

    original_ids = set(original_index)

    expanded_ids = set(expanded_index)

    shared_ids = original_ids & expanded_ids

    new_ids = expanded_ids - original_ids

    original_only_ids = original_ids - expanded_ids

    unchanged_ids = {
        record_id
        for record_id in shared_ids
        if original_index[record_id]
           == expanded_index[record_id]
    }

    changed_ids = shared_ids - unchanged_ids

    print("\nCLEANED DATASET COMPARISON")
    print("-" * 70)

    print(f"Original records: {len(original_ids)}")
    print(f"Expanded records: {len(expanded_ids)}")
    print(f"Shared record IDs: {len(shared_ids)}")
    print(f"New record IDs: {len(new_ids)}")
    print(f"Original-only IDs: {len(original_only_ids)}")

    print(
        "Unchanged shared records: "
        f"{len(unchanged_ids)}"
    )

    print(
        "Changed shared records: "
        f"{len(changed_ids)}"
    )

    print(
        "Combined unique IDs: "
        f"{len(original_ids | expanded_ids)}"
    )

    if changed_ids:
        print(
            "\nWARNING: Some existing record IDs "
            "contain different cleaned data."
        )

        print(
            "These records require conflict review "
            "before database import."
        )

        for record_id in sorted(changed_ids):
            print(f"Changed record: {record_id}")

    return changed_ids


def save_dataset(records, source_metadata):
    """Save the expanded dataset without overwriting it."""

    PROCESSED_DIR.mkdir(
        parents=True,
        exist_ok=True,
    )

    if OUTPUT_FILE.exists():
        raise FileExistsError(
            "Expanded cleaned dataset already exists."
        )

    output = {
        "schema_version": 1,
        "source_file": INPUT_FILE.name,
        "source_metadata": source_metadata,
        "record_count": len(records),
        "records": records,
    }

    temporary_file = OUTPUT_FILE.with_suffix(".tmp")

    try:
        with temporary_file.open(
                "w",
                encoding="utf-8",
        ) as file:

            json.dump(
                output,
                file,
                indent=2,
                ensure_ascii=False,
            )

        temporary_file.replace(OUTPUT_FILE)

    finally:
        if temporary_file.exists():
            temporary_file.unlink()

    print(f"\nProcessed dataset saved to: {OUTPUT_FILE}")


def print_file_statistics():
    """Compare original and cleaned file sizes."""

    raw_size = INPUT_FILE.stat().st_size

    cleaned_size = OUTPUT_FILE.stat().st_size

    raw_mb = raw_size / (1024 * 1024)

    cleaned_mb = cleaned_size / (1024 * 1024)

    reduction = (
            (raw_size - cleaned_size)
            / raw_size * 100
    )

    print("\nFILE SIZE ANALYSIS")
    print("-" * 70)

    print(f"Raw dataset size: {raw_mb:.2f} MB")

    print(f"Cleaned dataset size: {cleaned_mb:.2f} MB")

    print(
        f"File size reduction: {reduction:.2f}%"
    )


def main():
    print("=" * 70)
    print("MediScan AI - Expanded Dataset Cleaning")
    print("=" * 70)

    try:
        if OUTPUT_FILE.exists():
            raise FileExistsError(
                "Expanded cleaned dataset already exists."
            )

        raw_data = load_json(INPUT_FILE)

        raw_records = raw_data.get("results")

        if not isinstance(raw_records, list):
            raise ValueError("Invalid raw records.")

        if len(raw_records) != EXPECTED_RECORDS:
            raise ValueError(
                f"Expected {EXPECTED_RECORDS} records, "
                f"but found {len(raw_records)}."
            )

        if not all(
                isinstance(record, dict)
                for record in raw_records
        ):
            raise ValueError("Invalid labeling record.")

        print(f"\nRaw records: {len(raw_records)}")

        # Reuse our existing cleaning logic.
        cleaned_records = clean_records(raw_records)

        print(
            f"Cleaned records: {len(cleaned_records)}"
        )

        if len(cleaned_records) != len(raw_records):
            raise ValueError(
                "Record count changed during cleaning."
            )

        original_data = load_json(ORIGINAL_FILE)

        original_records = original_data.get("records")

        if not isinstance(original_records, list):
            raise ValueError(
                "Invalid original cleaned dataset."
            )

        if original_data.get("record_count") != len(
                original_records
        ):
            raise ValueError(
                "Original dataset count mismatch."
            )

        changed_ids = compare_cleaned_datasets(
            original_records,
            cleaned_records,
        )

        save_dataset(
            cleaned_records,
            raw_data.get("meta"),
        )

        print_file_statistics()

        print("\n" + "=" * 70)
        print("Expanded dataset cleaning completed successfully.")
        print("Further validation is required.")

        if changed_ids:
            print(
                "Resolve shared record conflicts "
                "before importing."
            )

        print("Development data only.")
        print("=" * 70)

    except (ValueError, OSError) as error:
        print(f"\nData cleaning error: {error}")
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())