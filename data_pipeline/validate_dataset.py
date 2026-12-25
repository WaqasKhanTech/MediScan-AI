import json
from pathlib import Path


# File configuration
BASE_DIR = Path(__file__).resolve().parent

RAW_FILE = (
        BASE_DIR / "raw" / "openfda_targeted_raw.json"
)

PROCESSED_FILE = (
        BASE_DIR / "processed" / "medicines_cleaned.json"
)


IDENTITY_FIELDS = {
    "brand_names": "brand_name",
    "generic_names": "generic_name",
    "manufacturers": "manufacturer_name"
}


LABEL_FIELDS = (
    "indications_and_usage",
    "dosage_and_administration",
    "warnings",
    "adverse_reactions",
    "drug_interactions",
    "contraindications"
)


def load_json(file_path):
    """Read a JSON file."""

    with file_path.open("r", encoding="utf-8") as file:
        return json.load(file)


def text_values(value):
    """Return non-empty original text values."""

    if isinstance(value, str):
        return [value] if value.strip() else []

    if isinstance(value, list):
        return [
            item for item in value
            if isinstance(item, str) and item.strip()
        ]

    return []


def expected_search_values(values):
    """Calculate expected normalized search values."""

    normalized = [
        " ".join(value.split()).casefold()
        for value in values
    ]

    return list(dict.fromkeys(normalized))


def validate_dataset(
        raw_data,
        processed_data,
        expected_source_filename=RAW_FILE.name
):
    """Validate processed records against the raw dataset."""

    raw_records = raw_data["results"]
    processed_records = processed_data["records"]

    errors = []

    # Check schema and record counts
    if processed_data.get("schema_version") != 1:
        errors.append("Invalid schema version.")

    if len(raw_records) != len(processed_records):
        errors.append("Raw and processed record counts differ.")

    if processed_data.get("record_count") != len(processed_records):
        errors.append("Incorrect declared record count.")

    if processed_data.get("source_file") != expected_source_filename:
        errors.append("Incorrect source filename.")

    if processed_data.get("source_metadata") != raw_data.get("meta"):
        errors.append("Original source metadata was changed.")

    # Create a lookup dictionary using original record IDs
    raw_lookup = {
        record["id"]: record
        for record in raw_records
    }

    if len(raw_lookup) != len(raw_records):
        errors.append("Repeated IDs in the raw dataset.")

    seen_ids = set()

    for index, record in enumerate(
            processed_records,
            start=1
    ):

        source = record.get("source", {})
        identity = record.get("identity", {})
        search = record.get("search", {})
        label_information = record.get(
            "label_information", {}
        )

        record_id = source.get("record_id")

        prefix = f"Record {index}"

        # Validate the record ID
        if not isinstance(record_id, str) or not record_id.strip():
            errors.append(f"{prefix}: Missing source ID.")
            continue

        if record_id in seen_ids:
            errors.append(f"{prefix}: Repeated source ID.")

        seen_ids.add(record_id)

        if record_id not in raw_lookup:
            errors.append(f"{prefix}: Unknown source ID.")
            continue

        original = raw_lookup[record_id]
        original_openfda = original.get("openfda", {})

        # Validate medicine identification and search values
        for field, original_field in IDENTITY_FIELDS.items():

            expected = text_values(
                original_openfda.get(original_field)
            )

            actual = identity.get(field)

            if not actual:
                errors.append(
                    f"{prefix}: Missing {field}."
                )

            if actual != expected:
                errors.append(
                    f"{prefix}: Original {field} changed."
                )

            expected_search = expected_search_values(
                expected
            )

            if search.get(field) != expected_search:
                errors.append(
                    f"{prefix}: Incorrect normalized {field}."
                )

        # Validate additional product identity fields
        for field, original_field in (
                ("product_types", "product_type"),
                ("routes", "route"),
                ("product_ndcs", "product_ndc")
        ):

            expected = text_values(
                original_openfda.get(original_field)
            )

            if identity.get(field) != expected:
                errors.append(
                    f"{prefix}: Incorrect {field}."
                )

        # Ensure original medical label text is preserved
        for field in LABEL_FIELDS:

            values = text_values(
                original.get(field)
            )

            expected = values if values else None

            if field not in label_information:
                errors.append(
                    f"{prefix}: Missing label field {field}."
                )

            elif label_information[field] != expected:
                errors.append(
                    f"{prefix}: Label field {field} changed."
                )

        # Validate source information
        if source.get("name") != "openFDA":
            errors.append(
                f"{prefix}: Incorrect source name."
            )

        if source.get("market") != "US":
            errors.append(
                f"{prefix}: Incorrect source market."
            )

        for field in (
                "set_id",
                "version",
                "effective_time"
        ):

            if source.get(field) != original.get(field):
                errors.append(
                    f"{prefix}: Source {field} changed."
                )

        # Validate safety status
        if record.get("verification_status") != "unreviewed":
            errors.append(
                f"{prefix}: Incorrect verification status."
            )

        if record.get("clinical_use_allowed") is not False:
            errors.append(
                f"{prefix}: Incorrect clinical use status."
            )

    # Verify that no original record IDs were lost
    if seen_ids != set(raw_lookup):
        errors.append("Original and processed IDs do not match.")

    return errors


def main():

    print("=" * 65)
    print("MediScan AI - Processed Dataset Validation")
    print("=" * 65)

    try:

        raw_data = load_json(RAW_FILE)

        processed_data = load_json(PROCESSED_FILE)

        errors = validate_dataset(
            raw_data,
            processed_data
        )

        print(
            f"Raw records: {len(raw_data['results'])}"
        )

        print(
            f"Processed records: "
            f"{len(processed_data['records'])}"
        )

        print(f"Validation errors: {len(errors)}")

        if errors:

            print("\nVALIDATION FAILED")

            for error in errors:
                print(f"- {error}")

            return 1

        print("\nVALIDATION PASSED")
        print("Record counts are correct.")
        print("Source record IDs are unique and preserved.")
        print("Identification fields are preserved.")
        print("Normalized search values are correct.")
        print("Medical label information is unchanged.")
        print("Source information is preserved.")
        print("Verification and safety statuses are correct.")
        print("\nDataset validation completed successfully.")

    except (
            ValueError,
            OSError,
            KeyError,
            TypeError,
            AttributeError
    ) as error:

        print(f"Validation error: {error}")

        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())