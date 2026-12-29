import csv
import json
from pathlib import Path


# ================= FILE PATHS =================

BASE_DIR = Path(__file__).resolve().parent.parent

GROUND_TRUTH_FILE = BASE_DIR / "ground_truth.csv"

RESULTS_FILE = BASE_DIR / "results.csv"


# ================= CSV READER =================

def load_csv(file_path):

    records = {}

    with open(
            file_path,
            "r",
            encoding="utf-8-sig",
            newline=""
    ) as file:

        reader = csv.DictReader(file)

        for row in reader:

            image_id = row["image_id"]

            if image_id in records:
                raise ValueError(
                    f"Duplicate image ID: {image_id}"
                )

            records[image_id] = row

    return records


# ================= TEXT PREPARATION =================

def normalize_line_endings(text):

    return text.replace("\r\n", "\n").replace("\r", "\n")


# ================= LEVENSHTEIN DISTANCE =================

def levenshtein_distance(reference, prediction):

    rows = len(reference) + 1

    columns = len(prediction) + 1

    matrix = [
        [0] * columns
        for _ in range(rows)
    ]

    for i in range(rows):
        matrix[i][0] = i

    for j in range(columns):
        matrix[0][j] = j

    for i in range(1, rows):

        for j in range(1, columns):

            cost = (
                0
                if reference[i - 1] == prediction[j - 1]
                else 1
            )

            matrix[i][j] = min(
                matrix[i - 1][j] + 1,
                matrix[i][j - 1] + 1,
                matrix[i - 1][j - 1] + cost
            )

    return matrix[-1][-1]


# ================= CHARACTER ERROR RATE =================

def calculate_cer(reference, prediction):

    if not reference:
        return None

    errors = levenshtein_distance(
        reference,
        prediction
    )

    return errors / len(reference) * 100


# ================= WORD ERROR RATE =================

def calculate_wer(reference, prediction):

    reference_words = reference.split()

    prediction_words = prediction.split()

    if not reference_words:
        return None

    errors = levenshtein_distance(
        reference_words,
        prediction_words
    )

    return errors / len(reference_words) * 100


# ================= HELPER FUNCTIONS =================

def percentage(numerator, denominator):

    if denominator == 0:
        return None

    return numerator / denominator * 100


def format_percentage(value):

    if value is None:
        return "N/A"

    return f"{value:.2f}%"


def parse_bool(value):

    normalized = value.strip().lower()

    if normalized == "true":
        return True

    if normalized == "false":
        return False

    raise ValueError(f"Invalid boolean value: {value}")


# ================= REPORT GENERATION =================

def save_reports(summary):

    # Create the reports directory if required.

    reports_dir = BASE_DIR / "reports"

    reports_dir.mkdir(
        parents=True,
        exist_ok=True
    )

    # Define output file paths.

    csv_path = reports_dir / "ocr_summary.csv"

    json_path = reports_dir / "ocr_summary.json"

    # ================= SAVE CSV REPORT =================

    with open(
            csv_path,
            "w",
            encoding="utf-8-sig",
            newline=""
    ) as file:

        writer = csv.DictWriter(
            file,
            fieldnames=list(summary.keys())
        )

        writer.writeheader()

        writer.writerow(summary)

    # ================= SAVE JSON REPORT =================

    with open(
            json_path,
            "w",
            encoding="utf-8"
    ) as file:

        json.dump(
            summary,
            file,
            indent=4,
            allow_nan=False
        )

    print(f"\nCSV report saved: {csv_path}")

    print(f"JSON report saved: {json_path}")


# ================= MAIN PROGRAM =================

def main():

    ground_truth = load_csv(GROUND_TRUTH_FILE)

    results = load_csv(RESULTS_FILE)

    if not ground_truth:
        raise ValueError("Ground truth dataset is empty.")

    missing = ground_truth.keys() - results.keys()

    unexpected = results.keys() - ground_truth.keys()

    if missing or unexpected:

        raise ValueError(
            f"Dataset mismatch. Missing: {sorted(missing)}, "
            f"Unexpected: {sorted(unexpected)}"
        )

    # ================= TEXT EVALUATION COUNTERS =================

    total_characters = 0

    total_character_errors = 0

    total_words = 0

    total_word_errors = 0

    # ================= MEDICINE IDENTIFICATION COUNTERS =================

    known_images = 0

    correct_identifications = 0

    # ================= CONFUSION MATRIX COUNTERS =================

    tp = 0
    tn = 0
    fp = 0
    fn = 0

    # ================= OCR PROCESSING TIMES =================

    processing_times = []

    print("=" * 50)
    print("MEDISCAN AI - OCR EVALUATION")
    print("=" * 50)

    print(f"Total test images: {len(ground_truth)}")

    # Evaluate every image in the dataset.

    for image_id, truth in ground_truth.items():

        result = results[image_id]

        reference = normalize_line_endings(
            truth["ground_truth_text"]
        )

        prediction = normalize_line_endings(
            result["raw_ocr_text"]
        )

        # ================= TEXT EVALUATION =================

        reference_words = reference.split()

        prediction_words = prediction.split()

        if not reference_words:
            raise ValueError(
                f"Empty ground truth for {image_id}"
            )

        character_errors = levenshtein_distance(
            reference,
            prediction
        )

        word_errors = levenshtein_distance(
            reference_words,
            prediction_words
        )

        total_characters += len(reference)

        total_character_errors += character_errors

        total_words += len(reference_words)

        total_word_errors += word_errors

        cer = calculate_cer(reference, prediction)

        wer = calculate_wer(reference, prediction)

        # ================= MEDICINE IDENTIFICATION =================

        catalog_present = parse_bool(
            truth["catalog_present"]
        )

        match_reported = parse_bool(
            result["catalog_match_reported"]
        )

        expected_id = truth["expected_medicine_id"].strip()

        predicted_id = result["predicted_medicine_id"].strip()

        if catalog_present:

            if not expected_id:
                raise ValueError(
                    f"Missing expected medicine ID: {image_id}"
                )

            known_images += 1

            if match_reported and predicted_id == expected_id:

                correct_identifications += 1

        # ================= CONFUSION MATRIX =================

        if catalog_present and match_reported:

            tp += 1

        elif catalog_present and not match_reported:

            fn += 1

        elif not catalog_present and match_reported:

            fp += 1

        else:

            tn += 1

        # ================= PROCESSING TIME =================

        processing_time = int(
            result["ocr_processing_time_ms"]
        )

        if processing_time < 0:
            raise ValueError(
                f"Invalid processing time: {image_id}"
            )

        processing_times.append(processing_time)

        # ================= INDIVIDUAL RESULTS =================

        print("\n" + "-" * 50)

        print(f"Image ID: {image_id}")

        print(f"CER: {format_percentage(cer)}")

        print(f"WER: {format_percentage(wer)}")

        print(f"Expected medicine ID: {expected_id}")

        print(f"Predicted medicine ID: {predicted_id}")

        print(f"OCR time: {processing_time} ms")

    # ================= OVERALL METRICS =================

    overall_cer = percentage(
        total_character_errors,
        total_characters
    )

    overall_wer = percentage(
        total_word_errors,
        total_words
    )

    top1_accuracy = percentage(
        correct_identifications,
        known_images
    )

    detection_accuracy = percentage(
        tp + tn,
        tp + tn + fp + fn
    )

    precision = percentage(
        tp,
        tp + fp
    )

    recall = percentage(
        tp,
        tp + fn
    )

    specificity = percentage(
        tn,
        tn + fp
    )

    f1_score = percentage(
        2 * tp,
        2 * tp + fp + fn
    )

    average_time = (
            sum(processing_times) / len(processing_times)
    )

    # ================= FINAL REPORT =================

    print("\n" + "=" * 50)

    print("OVERALL EVALUATION SUMMARY")

    print("=" * 50)

    print(f"Total images: {len(ground_truth)}")

    print(f"Total characters: {total_characters}")

    print(f"Character errors: {total_character_errors}")

    print(f"Total words: {total_words}")

    print(f"Word errors: {total_word_errors}")

    print(f"Overall CER: {format_percentage(overall_cer)}")

    print(f"Overall WER: {format_percentage(overall_wer)}")

    print(f"Top-1 accuracy: {format_percentage(top1_accuracy)}")

    # ================= CONFUSION MATRIX REPORT =================

    print("\nCONFUSION MATRIX")

    print(f"True Positive: {tp}")
    print(f"True Negative: {tn}")
    print(f"False Positive: {fp}")
    print(f"False Negative: {fn}")

    # ================= CATALOG DETECTION REPORT =================

    print("\nCATALOG DETECTION METRICS")

    print(
        f"Accuracy: {format_percentage(detection_accuracy)}"
    )

    print(f"Precision: {format_percentage(precision)}")

    print(f"Recall: {format_percentage(recall)}")

    print(f"Specificity: {format_percentage(specificity)}")

    print(f"F1-score: {format_percentage(f1_score)}")

    # ================= PERFORMANCE REPORT =================

    print("\nPERFORMANCE")

    print(f"Average OCR time: {average_time:.2f} ms")

    print(f"Average OCR time: {average_time / 1000:.3f} seconds")

    # ================= PREPARE EVALUATION SUMMARY =================

    summary = {
        "total_images": len(ground_truth),

        "known_images": known_images,

        "correct_identifications": correct_identifications,

        "total_characters": total_characters,

        "character_errors": total_character_errors,

        "total_words": total_words,

        "word_errors": total_word_errors,

        "overall_cer_percent": overall_cer,

        "overall_wer_percent": overall_wer,

        "top1_accuracy_percent": top1_accuracy,

        "true_positive": tp,

        "true_negative": tn,

        "false_positive": fp,

        "false_negative": fn,

        "catalog_detection_accuracy_percent": detection_accuracy,

        "precision_percent": precision,

        "recall_percent": recall,

        "specificity_percent": specificity,

        "f1_score_percent": f1_score,

        "average_ocr_time_ms": average_time,

        "average_ocr_time_seconds": average_time / 1000
    }

    # ================= GENERATE REPORT FILES =================

    save_reports(summary)

    print("\nEvaluation completed successfully.")


# ================= ENTRY POINT =================

if __name__ == "__main__":
    main()