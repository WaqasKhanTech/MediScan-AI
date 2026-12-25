import json
from pathlib import Path
from datetime import datetime, timezone
from urllib.parse import urlencode
from urllib.request import urlopen
from urllib.error import HTTPError, URLError


# API configuration
API_URL = "https://api.fda.gov/drug/label.json"
RECORD_LIMIT = 500
TIMEOUT = 120


# File configuration
BASE_DIR = Path(__file__).resolve().parent
RAW_DIR = BASE_DIR / "raw"

OUTPUT_FILE = RAW_DIR / "openfda_expanded_raw.json"


# Require important identification fields.
SEARCH_QUERY = (
    "_exists_:openfda.brand_name AND "
    "_exists_:openfda.generic_name AND "
    "_exists_:openfda.manufacturer_name"
)


def build_api_url():
    """Construct the API request URL."""

    parameters = {
        "limit": RECORD_LIMIT,
        "search": SEARCH_QUERY,
    }

    return f"{API_URL}?{urlencode(parameters)}"


def fetch_dataset():
    """Download an expanded medicine labeling dataset."""

    url = build_api_url()

    print("Connecting to openFDA API...")
    print(f"Requested records: {RECORD_LIMIT}")

    with urlopen(url, timeout=TIMEOUT) as response:
        data = json.load(response)

    if not isinstance(data, dict):
        raise ValueError("Invalid API response.")

    records = data.get("results")

    if not isinstance(records, list) or not records:
        raise ValueError("No labeling records found.")

    if not all(isinstance(record, dict) for record in records):
        raise ValueError("Invalid labeling record format.")

    print(f"Downloaded records: {len(records)}")

    return data


def inspect_identifiers(records):
    """Perform initial source identifier checks."""

    valid_ids = [
        record["id"]
        for record in records
        if isinstance(record.get("id"), str)
           and record["id"].strip()
    ]

    unique_ids = set(valid_ids)

    missing_ids = len(records) - len(valid_ids)

    duplicate_ids = len(valid_ids) - len(unique_ids)

    print("\nINITIAL DATA QUALITY CHECK")

    print(f"Total records: {len(records)}")
    print(f"Records with IDs: {len(valid_ids)}")
    print(f"Unique IDs: {len(unique_ids)}")
    print(f"Missing IDs: {missing_ids}")
    print(f"Additional duplicate IDs: {duplicate_ids}")


def save_dataset(data):
    """Save the expanded raw dataset separately."""

    RAW_DIR.mkdir(parents=True, exist_ok=True)

    if OUTPUT_FILE.exists():
        raise FileExistsError(
            "Expanded dataset already exists. "
            "Archive the existing file before downloading again."
        )

    temporary_file = OUTPUT_FILE.with_suffix(".tmp")

    try:
        with temporary_file.open(
                "w",
                encoding="utf-8",
        ) as file:
            json.dump(
                data,
                file,
                indent=2,
                ensure_ascii=False,
            )

        temporary_file.replace(OUTPUT_FILE)

    finally:
        if temporary_file.exists():
            temporary_file.unlink()

    file_size_mb = OUTPUT_FILE.stat().st_size / (1024 * 1024)

    print("\nFILE INFORMATION")
    print(f"Saved to: {OUTPUT_FILE}")
    print(f"File size: {file_size_mb:.2f} MB")


def main():
    print("=" * 65)
    print("MediScan AI - Expanded Dataset Extraction")
    print("=" * 65)

    print(f"Source: openFDA")
    print(f"Target records: {RECORD_LIMIT}")
    print(
        "Extraction started:",
        datetime.now(timezone.utc).isoformat(),
    )

    try:
        if OUTPUT_FILE.exists():
            raise FileExistsError(
                "Expanded dataset already exists."
            )

        data = fetch_dataset()

        records = data["results"]

        inspect_identifiers(records)

        save_dataset(data)

        if len(records) != RECORD_LIMIT:
            print(
                f"\nWARNING: Requested {RECORD_LIMIT} records "
                f"but received {len(records)}."
            )

        print("\nData extraction completed successfully.")
        print("Further cleaning and validation are required.")
        print("Development data only.")

    except HTTPError as error:
        print(f"\nAPI HTTP error: {error.code}")
        return 1

    except (URLError, TimeoutError) as error:
        print(f"\nConnection error: {error}")
        return 1

    except (ValueError, OSError) as error:
        print(f"\nData or file error: {error}")
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())