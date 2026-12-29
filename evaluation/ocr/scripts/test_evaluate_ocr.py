import csv
import io
import json
import tempfile
import unittest

from contextlib import redirect_stdout
from pathlib import Path
from unittest.mock import patch

from evaluate_ocr import (
    levenshtein_distance,
    calculate_cer,
    calculate_wer,
    normalize_line_endings,
    percentage,
    parse_bool,
    load_csv,
    save_reports,
    main
)


# ================= LEVENSHTEIN DISTANCE TESTS =================

class TestLevenshteinDistance(unittest.TestCase):

    def test_exact_match(self):

        self.assertEqual(
            levenshtein_distance("MEDICINE", "MEDICINE"),
            0
        )

    def test_substitution(self):

        self.assertEqual(
            levenshtein_distance("MEDICINE", "MED1CINE"),
            1
        )

    def test_deletion(self):

        self.assertEqual(
            levenshtein_distance("MEDICINE", "MEDCINE"),
            1
        )

    def test_insertion(self):

        self.assertEqual(
            levenshtein_distance("MEDICINE", "MEDXICINE"),
            1
        )

    def test_empty_strings(self):

        self.assertEqual(
            levenshtein_distance("", ""),
            0
        )

        self.assertEqual(
            levenshtein_distance("MEDICINE", ""),
            8
        )

        self.assertEqual(
            levenshtein_distance("", "MEDICINE"),
            8
        )


# ================= CER AND WER TESTS =================

class TestTextMetrics(unittest.TestCase):

    def test_character_error_rate(self):

        self.assertAlmostEqual(
            calculate_cer("MEDICINE", "MEDICINE"),
            0.0
        )

        self.assertAlmostEqual(
            calculate_cer("MEDICINE", "MED1CINE"),
            12.5
        )

    def test_word_error_rate(self):

        self.assertAlmostEqual(
            calculate_wer(
                "DEMO MEDICINE 03",
                "DEMO MED1CINE 03"
            ),
            100 / 3
        )

        self.assertAlmostEqual(
            calculate_wer(
                "DEMO MEDICINE 03",
                "DEMO 03"
            ),
            100 / 3
        )

        self.assertAlmostEqual(
            calculate_wer(
                "DEMO MEDICINE 03",
                "DEMO EXTRA MEDICINE 03"
            ),
            100 / 3
        )

    def test_empty_reference(self):

        self.assertIsNone(
            calculate_cer("", "MEDICINE")
        )

        self.assertIsNone(
            calculate_wer("", "MEDICINE")
        )

    def test_line_endings(self):

        self.assertEqual(
            normalize_line_endings("DEMO\r\nMEDICINE"),
            "DEMO\nMEDICINE"
        )


# ================= HELPER FUNCTION TESTS =================

class TestHelperFunctions(unittest.TestCase):

    def test_percentage(self):

        self.assertAlmostEqual(
            percentage(1, 4),
            25.0
        )

    def test_zero_denominator(self):

        self.assertIsNone(
            percentage(1, 0)
        )

    def test_parse_bool(self):

        self.assertTrue(
            parse_bool("true")
        )

        self.assertTrue(
            parse_bool(" TRUE ")
        )

        self.assertFalse(
            parse_bool("false")
        )

    def test_invalid_boolean(self):

        with self.assertRaises(ValueError):

            parse_bool("unknown")


# ================= CSV TESTS =================

class TestCsvReader(unittest.TestCase):

    def test_multiline_csv(self):

        with tempfile.TemporaryDirectory() as directory:

            file_path = Path(directory) / "test.csv"

            with open(
                    file_path,
                    "w",
                    encoding="utf-8-sig",
                    newline=""
            ) as file:

                writer = csv.DictWriter(
                    file,
                    fieldnames=["image_id", "text"]
                )

                writer.writeheader()

                writer.writerow({
                    "image_id": "test_01",
                    "text": "DEMO MEDICINE 03\nDEMO GENERIC 03"
                })

            records = load_csv(file_path)

            self.assertEqual(
                len(records),
                1
            )

            self.assertEqual(
                records["test_01"]["text"],
                "DEMO MEDICINE 03\nDEMO GENERIC 03"
            )

    def test_duplicate_image_id(self):

        with tempfile.TemporaryDirectory() as directory:

            file_path = Path(directory) / "duplicate.csv"

            file_path.write_text(
                "image_id,text\n"
                "test_01,First record\n"
                "test_01,Second record\n",
                encoding="utf-8"
            )

            with self.assertRaises(ValueError):

                load_csv(file_path)


# ================= REPORT GENERATION TEST =================

class TestReportGeneration(unittest.TestCase):

    def test_report_files(self):

        with tempfile.TemporaryDirectory() as directory:

            base_dir = Path(directory)

            summary = {
                "total_images": 1,
                "overall_cer_percent": 0.0,
                "specificity_percent": None
            }

            with patch("evaluate_ocr.BASE_DIR", base_dir):

                with redirect_stdout(io.StringIO()):

                    save_reports(summary)

            csv_path = (
                    base_dir / "reports" / "ocr_summary.csv"
            )

            json_path = (
                    base_dir / "reports" / "ocr_summary.json"
            )

            self.assertTrue(csv_path.exists())

            self.assertTrue(json_path.exists())

            with open(
                    json_path,
                    "r",
                    encoding="utf-8"
            ) as file:

                saved_report = json.load(file)

            self.assertEqual(
                saved_report,
                summary
            )

            with open(
                    csv_path,
                    "r",
                    encoding="utf-8-sig",
                    newline=""
            ) as file:

                records = list(csv.DictReader(file))

            self.assertEqual(
                records[0]["total_images"],
                "1"
            )

            self.assertEqual(
                records[0]["specificity_percent"],
                ""
            )

    def test_end_to_end_metrics(self):

        with tempfile.TemporaryDirectory() as directory:

            base_dir = Path(directory)

            ground_truth_path = base_dir / "ground_truth.csv"

            results_path = base_dir / "results.csv"

            # Fictional test cases for TP, TN, FP and FN.

            cases = [
                ("test_01", True, "A", True, "A"),
                ("test_02", True, "B", True, "A"),
                ("test_03", True, "C", False, ""),
                ("test_04", False, "", True, "A"),
                ("test_05", False, "", False, "")
            ]

            with open(
                    ground_truth_path,
                    "w",
                    encoding="utf-8-sig",
                    newline=""
            ) as file:

                writer = csv.writer(file)

                writer.writerow([
                    "image_id",
                    "ground_truth_text",
                    "catalog_present",
                    "expected_medicine_id"
                ])

                for image_id, present, expected, _, _ in cases:

                    writer.writerow([
                        image_id,
                        "TEST LABEL",
                        str(present).lower(),
                        expected
                    ])

            with open(
                    results_path,
                    "w",
                    encoding="utf-8-sig",
                    newline=""
            ) as file:

                writer = csv.writer(file)

                writer.writerow([
                    "image_id",
                    "raw_ocr_text",
                    "catalog_match_reported",
                    "predicted_medicine_id",
                    "ocr_processing_time_ms"
                ])

                for image_id, _, _, reported, predicted in cases:

                    writer.writerow([
                        image_id,
                        "TEST LABEL",
                        str(reported).lower(),
                        predicted,
                        100
                    ])

            with patch.multiple(
                    "evaluate_ocr",
                    BASE_DIR=base_dir,
                    GROUND_TRUTH_FILE=ground_truth_path,
                    RESULTS_FILE=results_path
            ):

                with redirect_stdout(io.StringIO()):

                    main()

            report_path = (
                    base_dir / "reports" / "ocr_summary.json"
            )

            with open(
                    report_path,
                    "r",
                    encoding="utf-8"
            ) as file:

                report = json.load(file)

            self.assertEqual(report["total_images"], 5)

            self.assertEqual(report["known_images"], 3)

            self.assertEqual(
                report["correct_identifications"],
                1
            )

            self.assertEqual(report["true_positive"], 2)

            self.assertEqual(report["true_negative"], 1)

            self.assertEqual(report["false_positive"], 1)

            self.assertEqual(report["false_negative"], 1)

            self.assertAlmostEqual(
                report["top1_accuracy_percent"],
                100 / 3
            )

            self.assertAlmostEqual(
                report["specificity_percent"],
                50.0
            )

            self.assertAlmostEqual(
                report["overall_cer_percent"],
                0.0
            )

            self.assertAlmostEqual(
                report["overall_wer_percent"],
                0.0
            )

            self.assertAlmostEqual(
                report["average_ocr_time_ms"],
                100.0
            )


# ================= TEST ENTRY POINT =================

if __name__ == "__main__":
    unittest.main()