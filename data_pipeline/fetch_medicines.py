import argparse
import json
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import urlopen
from urllib.error import HTTPError, URLError


# API configuration
API_URL = "https://api.fda.gov/drug/label.json"
RECORD_LIMIT = 50
TIMEOUT = 60

SEARCH_QUERY = (
    "_exists_:openfda.brand_name AND "
    "_exists_:openfda.generic_name AND "
    "_exists_:openfda.manufacturer_name"
)


# File configuration
BASE_DIR = Path(__file__).resolve().parent
RAW_DIR = BASE_DIR / "raw"

ORIGINAL_FILE = RAW_DIR / "openfda_raw.json"
TARGETED_FILE = RAW_DIR / "openfda_targeted_raw.json"


def build_api_url(targeted=False):
    """Build the API URL with optional server-side filtering."""

    params = {
        "limit": RECORD_LIMIT
    }

    if targeted:
        params["search"] = SEARCH_QUERY

    return f"{API_URL}?{urlencode(params)}"


def fetch_medicines(targeted=False):
    """Download medicine labeling records from openFDA."""

    url = build_api_url(targeted)

    print("Connecting to openFDA API...")
    print(f"API URL: {url}")

    with urlopen(url, timeout=TIMEOUT) as response:
        data = json.load(response)

    if not isinstance(data, dict):
        raise ValueError("Invalid API response.")

    results = data.get("results")

    if not isinstance(results, list) or not results:
        raise ValueError("No medicine records found.")

    if not all(isinstance(record, dict) for record in results):
        raise ValueError("Invalid labeling record.")

    print(f"Downloaded {len(results)} labeling records.")

    return data


def save_dataset(data, output_file):
    """Save the complete API response as JSON."""

    RAW_DIR.mkdir(parents=True, exist_ok=True)

    temp_file = output_file.with_suffix(".tmp")

    with temp_file.open("w", encoding="utf-8") as file:
        json.dump(
            data,
            file,
            indent=2,
            ensure_ascii=False
        )

    temp_file.replace(output_file)

    print(f"Dataset saved to: {output_file}")


def main():
    parser = argparse.ArgumentParser(
        description="MediScan AI Medicine Data Extraction"
    )

    parser.add_argument(
        "--targeted",
        action="store_true",
        help="Request records containing identification fields."
    )

    args = parser.parse_args()

    output_file = (
        TARGETED_FILE if args.targeted else ORIGINAL_FILE
    )

    print("=" * 60)
    print("MediScan AI - Medicine Data Extraction")
    print("=" * 60)

    if args.targeted:
        print("Extraction mode: Targeted")
    else:
        print("Extraction mode: Original")

    try:
        data = fetch_medicines(args.targeted)

        save_dataset(data, output_file)

        print("Data extraction completed successfully.")

    except HTTPError as error:
        print(f"API HTTP error: {error.code}")
        return 1

    except (URLError, TimeoutError) as error:
        print(f"Connection error: {error}")
        return 1

    except (ValueError, OSError) as error:
        print(f"Data or file error: {error}")
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())