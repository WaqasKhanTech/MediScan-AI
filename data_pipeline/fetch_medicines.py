import json
from pathlib import Path
from urllib.request import urlopen
from urllib.error import HTTPError, URLError


# API configuration
API_URL = "https://api.fda.gov/drug/label.json"
RECORD_LIMIT = 50
TIMEOUT = 60


# File configuration
BASE_DIR = Path(__file__).resolve().parent
RAW_DIR = BASE_DIR / "raw"
OUTPUT_FILE = RAW_DIR / "openfda_raw.json"


def fetch_medicines():
    """Download medicine labeling records from openFDA."""

    url = f"{API_URL}?limit={RECORD_LIMIT}"

    print("Connecting to openFDA API...")

    with urlopen(url, timeout=TIMEOUT) as response:
        data = json.load(response)

    if not isinstance(data, dict):
        raise ValueError("Invalid API response.")

    results = data.get("results")

    if not isinstance(results, list) or not results:
        raise ValueError("No medicine records found.")

    print(f"Downloaded {len(results)} labeling records.")

    return data


def save_dataset(data):
    """Save the original API response as JSON."""

    RAW_DIR.mkdir(parents=True, exist_ok=True)

    with OUTPUT_FILE.open("w", encoding="utf-8") as file:
        json.dump(data, file, indent=2, ensure_ascii=False)

    print(f"Dataset saved to: {OUTPUT_FILE}")


def main():
    print("=" * 50)
    print("MediScan AI - Medicine Data Extraction")
    print("=" * 50)

    try:
        data = fetch_medicines()
        save_dataset(data)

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