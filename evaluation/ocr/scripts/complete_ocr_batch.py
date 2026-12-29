"""Finish the four manually scanned MediScan OCR pilot cases safely.

Run from the MediScan project root, or pass --project-root.
No third-party dependencies. No Flutter source files are changed.
"""
from __future__ import annotations

import argparse
import csv
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from datetime import datetime

GROUND_FIELDS = [
    "image_id", "image_path", "ground_truth_text", "expected_medicine_id",
    "catalog_present", "image_condition",
]
RESULT_FIELDS = [
    "image_id", "raw_ocr_text", "predicted_medicine_id",
    "predicted_medicine_name", "match_status", "matched_field",
    "name_similarity_percent", "exact_match_count", "candidate_count",
    "score_margin_percentage_points", "ocr_processing_time_ms",
    "recognized_lines", "catalog_match_reported",
]
BATCH_IDS = {"known_03", "known_04", "unknown_02", "unknown_03"}
BASE_IDS = {"known_01", "known_02", "unknown_01"}


def read_csv(path, expected_fields):
    with path.open("r", encoding="utf-8-sig", newline="") as source:
        reader = csv.DictReader(source)
        if reader.fieldnames != expected_fields:
            raise ValueError(f"Unexpected CSV header in {path}. No changes made.")
        rows = list(reader)
    ids = [r["image_id"] for r in rows]
    if not all(ids) or len(ids) != len(set(ids)):
        raise ValueError(f"Blank or duplicate image IDs in {path}.")
    if any(None in row or any(v is None for v in row.values()) for row in rows):
        raise ValueError(f"Malformed CSV row in {path}.")
    return rows, set(ids)


def write_csv(path, fields, rows):
    with path.open("w", encoding="utf-8-sig", newline="") as output:
        writer = csv.DictWriter(output, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


def multiline(prompt):
    print(f"\n{prompt}")
    print("Paste/type the text exactly, then enter END on its own line.")
    lines = []
    while True:
        line = input()
        if line == "END":
            break
        lines.append(line)
    value = "\n".join(lines)
    if not value.strip():
        raise ValueError("Empty text was provided. No changes made.")
    return value


def confirm(prompt):
    if input(f"{prompt} [y/N]: ").strip().lower() not in {"y", "yes"}:
        raise ValueError("Confirmation not provided. No changes made.")


def condition(label, default):
    value = input(f"Image condition for {label} [{default}]: ").strip()
    return value or default


def integer(prompt, default):
    value = input(f"{prompt} [{default}]: ").strip()
    number = int(value) if value else default
    if number < 0:
        raise ValueError("The measurement cannot be negative.")
    return number


def synthetic_text(num):
    return f"DEMO MEDICINE {num}\nDEMO GENERIC {num}"


def ground_row(image_id, image_path, text, medicine_id, condition_name):
    return dict(zip(GROUND_FIELDS, [
        image_id, image_path, text, medicine_id,
        "true" if medicine_id else "false", condition_name,
    ]))


def result_row(image_id, text, predicted_id, name, status, similarity,
               exact, candidates, margin, milliseconds, lines):
    return dict(zip(RESULT_FIELDS, [
        image_id, text, predicted_id, name, status,
        "brand" if predicted_id else "", similarity, exact, candidates,
        margin, milliseconds, lines, "true" if candidates else "false",
    ]))


def save_pair(ground_path, result_path, ground_rows, result_rows):
    """Stage both files, keep backups, and restore if replacing either fails."""
    backup_root = ground_path.parent / "reports" / "batch_backups"
    backup_root.mkdir(parents=True, exist_ok=True)
    suffix = datetime.now().strftime("%Y%m%d_%H%M%S_%f")
    backup_dir = backup_root / suffix
    backup_dir.mkdir()
    backups = [backup_dir / ground_path.name, backup_dir / result_path.name]
    originals = [ground_path, result_path]
    for source, target in zip(originals, backups):
        shutil.copy2(source, target)

    with tempfile.TemporaryDirectory(dir=ground_path.parent) as work:
        work = Path(work)
        staged = [work / ground_path.name, work / result_path.name]
        write_csv(staged[0], GROUND_FIELDS, ground_rows)
        write_csv(staged[1], RESULT_FIELDS, result_rows)

        # Verify staged files before replacing the originals.
        _, staged_ground_ids = read_csv(staged[0], GROUND_FIELDS)
        _, staged_result_ids = read_csv(staged[1], RESULT_FIELDS)
        if staged_ground_ids != staged_result_ids:
            raise ValueError("Staged CSVs contain different image IDs.")

        try:
            for source, target in zip(staged, originals):
                os.replace(source, target)
        except OSError:
            for backup, original in zip(backups, originals):
                shutil.copy2(backup, original)
            raise

    return backup_dir


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project-root", type=Path, default=Path.cwd())
    parser.add_argument("--no-evaluate", action="store_true",
                        help="Save the CSVs without running the evaluator.")
    args = parser.parse_args()
    root = args.project_root.resolve()
    ocr_dir = root / "evaluation" / "ocr"
    ground_path = ocr_dir / "ground_truth.csv"
    result_path = ocr_dir / "results.csv"
    evaluator = ocr_dir / "scripts" / "evaluate_ocr.py"

    ground, ground_ids = read_csv(ground_path, GROUND_FIELDS)
    results, result_ids = read_csv(result_path, RESULT_FIELDS)
    if ground_ids != result_ids or not BASE_IDS.issubset(ground_ids):
        raise ValueError("The two existing CSVs must have matching IDs and contain the first three cases.")
    if BATCH_IDS.issubset(ground_ids):
        print("The four batch records are already present in both files. Nothing was appended.")
        return
    if BATCH_IDS & ground_ids:
        raise ValueError("Part of this batch already exists. Stop to avoid duplicate or inconsistent entries.")

    images = {
        "known_03": "images/known/demo-05.png",
        "known_04": "images/known/demo-09.png",
        "unknown_02": "images/unknown/unknown_02.jpg",
        "unknown_03": "images/unknown/unknown_03.png",
    }
    for rel in images.values():
        if not (ocr_dir / rel).is_file():
            raise ValueError(f"Missing local image: {ocr_dir / rel}")
    if not args.no_evaluate and not evaluator.is_file():
        raise ValueError(f"Evaluation script not found: {evaluator}")

    print("\nMEDISCAN AI - COMPLETE FOUR OCR TEST RECORDS")
    print("The matching outcomes and times were transcribed from your supplied screenshots.")
    print("Check the ORIGINAL images before confirming ground truth, not OCR screenshots.")
    print("These four scans happened before final annotation; treat them as exploratory pilot cases.")
    confirm("Do demo-05.png, demo-09.png and unknown_03.png contain exactly the planned two-line demo labels (05, 09 and 99)?")
    confirm("Are demo-05 and demo-09 in the catalog, and both unknown_02 and demo-99 absent from the catalog?")

    condition_05 = condition("demo-05.png", "blurry")
    condition_09 = condition("demo-09.png", "angled")
    condition_02 = condition("unknown_02.jpg", "clear")
    condition_99 = condition("unknown_03.png", "clear")

    unknown_gt = multiline(
        "Manually transcribe the legible text from the ORIGINAL unknown_02.jpg, "
        "in a consistent reading order. Do not use the OCR result as ground truth."
    )
    unknown_raw = multiline(
        "Paste the EXACT Copy Raw text for unknown_02. Do not correct OCR errors."
    )
    confirm("Does the same unknown_02 scan report 'No matching records' with zero exact and possible matches?")
    unknown_time = integer("OCR processing time in milliseconds for that scan", 22061)
    unknown_lines = integer("Recognized line count for that scan", 8)

    new_ground = [
        ground_row("known_03", images["known_03"], synthetic_text("05"), "demo-05", condition_05),
        ground_row("known_04", images["known_04"], synthetic_text("09"), "demo-09", condition_09),
        ground_row("unknown_02", images["unknown_02"], unknown_gt, "", condition_02),
        ground_row("unknown_03", images["unknown_03"], synthetic_text("99"), "", condition_99),
    ]
    new_results = [
        result_row("known_03", synthetic_text("05"), "demo-05", "Demo Medicine 05", "unique_exact", 100, 1, 10, 6.25, 5194, 2),
        result_row("known_04", synthetic_text("09"), "demo-09", "Demo Medicine 09", "unique_exact", 100, 1, 10, 6.25, 5734, 2),
        result_row("unknown_02", unknown_raw, "", "", "no_match", "", 0, 0, "", unknown_time, unknown_lines),
        result_row("unknown_03", synthetic_text("99"), "demo-09", "Demo Medicine 09", "fuzzy_suggestion", 93.8, 0, 10, 6.25, 5337, 2),
    ]

    print("\nReady to append these four cases:")
    for item in new_results:
        print(f"  {item['image_id']}: {item['match_status']} | {item['ocr_processing_time_ms']} ms")
    confirm("Save both CSV files and preserve backups?")
    backup_dir = save_pair(ground_path, result_path, ground + new_ground, results + new_results)
    print(f"\nSaved {len(ground) + 4} records in each CSV.")
    print(f"Original CSV backups: {backup_dir}")
    print("The 93.8% similarity is the displayed rounded score, not a confidence probability.")
    if not args.no_evaluate:
        outcome = subprocess.run([sys.executable, str(evaluator)], cwd=root, check=False)
        if outcome.returncode:
            raise RuntimeError("CSV records were saved, but the evaluator failed. Check its error above.")
        print("\nEvaluation and summary reports updated successfully.")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, RuntimeError, EOFError, KeyboardInterrupt) as error:
        print(f"\nStopped: {error}", file=sys.stderr)
        sys.exit(1)
