import hashlib
from pathlib import Path

from validate_dataset import (
    load_json,
    validate_dataset,
)


# File configuration
BASE_DIR = Path(__file__).resolve().parent

RAW_FILE = (
        BASE_DIR / "raw" / "openfda_expanded_raw.json"
)

PROCESSED_FILE = (
        BASE_DIR
        / "processed"
        / "medicines_expanded_cleaned.json"
)

ORIGINAL_FILE = (
        BASE_DIR
        / "processed"
        / "medicines_cleaned.json"
)

EXPECTED_RECORDS = 500


def calculate_sha256(file_path):
    """Calculate the SHA-256 fingerprint of a file."""

    with file_path.open("rb") as file:
        return hashlib.file_digest(
            file,
            "sha256",
        ).hexdigest()


def validate_dataset_structure(raw_data, processed_data):
    """Validate expanded dataset structure."""

    errors = []

    raw_records = raw_data.get("results")
    processed_records = processed_data.get("records")

    if not isinstance(raw_records, list):
        errors.append("Raw records must be a list.")
        return errors

    if not isinstance(processed_records, list):
        errors.append("Processed records must be a list.")
        return errors

    if not all(
            isinstance(record, dict)
            for record in raw_records
    ):
        errors.append("Invalid raw record structure.")

    if not all(
            isinstance(record, dict)
            for record in processed_records
    ):
        errors.append("Invalid cleaned record structure.")

    if len(raw_records) != EXPECTED_RECORDS:
        errors.append(
            f"Expected {EXPECTED_RECORDS} raw records."
        )

    if len(processed_records) != EXPECTED_RECORDS:
        errors.append(
            f"Expected {EXPECTED_RECORDS} cleaned records."
        )

    schema_version = processed_data.get("schema_version")

    if type(schema_version) is not int or schema_version != 1:
        errors.append("Invalid schema version.")

    record_count = processed_data.get("record_count")

    if (
            type(record_count) is not int
            or record_count != len(processed_records)
    ):
        errors.append("Invalid declared record count.")

    return errors


def validate_original_records(original, expanded):
    """Ensure original cleaned records are preserved."""

    errors = []

    original_records = original["records"]
    expanded_records = expanded["records"]

    original_index = {
        record["source"]["record_id"]: record
        for record in original_records
    }

    expanded_index = {
        record["source"]["record_id"]: record
        for record in expanded_records
    }

    if original.get("record_count") != len(original_records):
        errors.append("Original record count mismatch.")

    if len(original_index) != len(original_records):
        errors.append("Duplicate IDs in original dataset.")

    if len(expanded_index) != len(expanded_records):
        errors.append("Duplicate IDs in expanded dataset.")

    missing_ids = []

    changed_ids = []

    for record_id, original_record in original_index.items():

        if record_id not in expanded_index:
            missing_ids.append(record_id)

        elif expanded_index[record_id] != original_record:
            changed_ids.append(record_id)

    for record_id in missing_ids:
        errors.append(
            f"Original record missing: {record_id}"
        )

    for record_id in changed_ids:
        errors.append(
            f"Original record changed: {record_id}"
        )

    new_ids = set(expanded_index) - set(original_index)

    print("\nORIGINAL RECORD PRESERVATION")
    print("-" * 70)

    print(f"Original records: {len(original_index)}")
    print(f"New records: {len(new_ids)}")
    print(f"Missing original records: {len(missing_ids)}")
    print(f"Changed original records: {len(changed_ids)}")

    return errors


def main():
    print("=" * 70)
    print("MediScan AI - Expanded Dataset Validation")
    print("=" * 70)

    try:
        raw_data = load_json(RAW_FILE)

        processed_data = load_json(PROCESSED_FILE)

        original_data = load_json(ORIGINAL_FILE)

        # Step 1: Validate dataset structure.
        errors = validate_dataset_structure(
            raw_data,
            processed_data,
        )

        # Step 2: Reuse our existing validation engine.
        if not errors:
            errors.extend(
                validate_dataset(
                    raw_data,
                    processed_data,
                    expected_source_filename=RAW_FILE.name,
                )
            )

        # Step 3: Verify original records are unchanged.
        if not errors:
            errors.extend(
                validate_original_records(
                    original_data,
                    processed_data,
                )
            )

        print("\nVALIDATION SUMMARY")
        print("-" * 70)

        print(f"Validation errors: {len(errors)}")

        if errors:

            print("\nVALIDATION FAILED")

            for error in errors:
                print(f"- {error}")

            return 1

        print("\nVALIDATION PASSED")

        print("Raw and processed counts are correct.")
        print("Source identifiers are unique and preserved.")
        print("Original identity fields are preserved.")
        print("Normalized search values are correct.")
        print("Selected label text is unchanged.")
        print("Source information is correct.")
        print("Original records are unchanged.")
        print("Verification and safety statuses are correct.")

        # Step 4: Generate a file integrity fingerprint.
        file_hash = calculate_sha256(PROCESSED_FILE)

        print("\nFILE INTEGRITY")
        print("-" * 70)
        print(f"SHA-256: {file_hash}")

        print("\nDataset validation completed successfully.")
        print("Development data only.")
        print("Not approved for clinical use.")

    except (
            ValueError,
            OSError,
            KeyError,
            TypeError,
            AttributeError,
    ) as error:

        print(f"\nValidation error: {error}")

        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())