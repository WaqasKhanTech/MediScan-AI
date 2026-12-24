import json
from pathlib import Path


# File configuration
BASE_DIR = Path(__file__).resolve().parent

INPUT_FILE = (
        BASE_DIR / "raw" / "openfda_targeted_raw.json"
)

PROCESSED_DIR = BASE_DIR / "processed"

OUTPUT_FILE = (
        PROCESSED_DIR / "medicines_cleaned.json"
)


# Label sections to preserve
LABEL_FIELDS = (
    "indications_and_usage",
    "dosage_and_administration",
    "warnings",
    "adverse_reactions",
    "drug_interactions",
    "contraindications",
)


def load_dataset():
    """Load the targeted raw dataset."""

    with INPUT_FILE.open("r", encoding="utf-8") as file:
        data = json.load(file)

    if not isinstance(data, dict):
        raise ValueError("Invalid dataset structure.")

    records = data.get("results")

    if not isinstance(records, list) or not records:
        raise ValueError("No records found.")

    if not all(isinstance(record, dict) for record in records):
        raise ValueError("Invalid labeling record.")

    return data


def extract_text_values(value):
    """Extract non-empty text values without altering their text."""

    if value is None:
        return []

    if isinstance(value, str):
        return [value] if value.strip() else []

    if not isinstance(value, list):
        raise ValueError("Unexpected field data type.")

    if not all(isinstance(item, str) for item in value):
        raise ValueError("Unexpected non-text field value.")

    return [
        item for item in value
        if item.strip()
    ]


def normalize_name(name):
    """Normalize medicine names for searching."""

    return " ".join(name.split()).casefold()


def normalize_names(values):
    """Create unique normalized search values."""

    normalized = [
        normalize_name(value)
        for value in values
    ]

    return list(dict.fromkeys(normalized))


def clean_record(record):
    """Convert a raw labeling record into a consistent structure."""

    openfda = record.get("openfda", {})

    if not isinstance(openfda, dict):
        raise ValueError("Invalid openFDA metadata.")

    brand_names = extract_text_values(
        openfda.get("brand_name")
    )

    generic_names = extract_text_values(
        openfda.get("generic_name")
    )

    manufacturers = extract_text_values(
        openfda.get("manufacturer_name")
    )

    if not all((brand_names, generic_names, manufacturers)):
        raise ValueError("Incomplete identification fields.")

    source_id = record.get("id")

    if not isinstance(source_id, str) or not source_id.strip():
        raise ValueError("Missing source record ID.")

    label_sections = {}

    for field in LABEL_FIELDS:

        values = extract_text_values(
            record.get(field)
        )

        label_sections[field] = values if values else None

    cleaned_record = {
        "identity": {
            "brand_names": brand_names,
            "generic_names": generic_names,
            "manufacturers": manufacturers,

            "product_types": extract_text_values(
                openfda.get("product_type")
            ),

            "routes": extract_text_values(
                openfda.get("route")
            ),

            "product_ndcs": extract_text_values(
                openfda.get("product_ndc")
            )
        },

        "search": {
            "brand_names": normalize_names(
                brand_names
            ),

            "generic_names": normalize_names(
                generic_names
            ),

            "manufacturers": normalize_names(
                manufacturers
            )
        },

        "label_information": label_sections,

        "source": {
            "name": "openFDA",
            "market": "US",
            "record_id": source_id,
            "set_id": record.get("set_id"),
            "version": record.get("version"),
            "effective_time": record.get("effective_time")
        },

        "verification_status": "unreviewed",

        "clinical_use_allowed": False
    }

    return cleaned_record


def clean_dataset(records):
    """Process every record and detect repeated source IDs."""

    cleaned_records = []
    seen_ids = set()

    for index, record in enumerate(records, start=1):

        try:
            cleaned = clean_record(record)

            record_id = cleaned["source"]["record_id"]

            if record_id in seen_ids:
                raise ValueError("Repeated source record ID.")

            seen_ids.add(record_id)

            cleaned_records.append(cleaned)

        except ValueError as error:

            raise ValueError(
                f"Record {index}: {error}"
            ) from error

    return cleaned_records


def save_dataset(cleaned_records, source_metadata):
    """Save the processed dataset."""

    PROCESSED_DIR.mkdir(parents=True, exist_ok=True)

    output = {
        "schema_version": 1,
        "source_file": INPUT_FILE.name,
        "source_metadata": source_metadata,
        "record_count": len(cleaned_records),
        "records": cleaned_records
    }

    temp_file = OUTPUT_FILE.with_suffix(".tmp")

    with temp_file.open("w", encoding="utf-8") as file:

        json.dump(
            output,
            file,
            indent=2,
            ensure_ascii=False
        )

    temp_file.replace(OUTPUT_FILE)

    print(f"Processed dataset saved to: {OUTPUT_FILE}")


def main():

    print("=" * 65)
    print("MediScan AI - Data Cleaning and Normalization")
    print("=" * 65)

    try:

        data = load_dataset()

        raw_records = data["results"]

        print(f"Raw records: {len(raw_records)}")

        cleaned_records = clean_dataset(raw_records)

        print(f"Processed records: {len(cleaned_records)}")

        save_dataset(
            cleaned_records,
            data.get("meta")
        )

        print("Data cleaning completed successfully.")

    except (ValueError, OSError) as error:

        print(f"Data cleaning error: {error}")

        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())