"""Run from the MediScan project root with python evaluation/ocr/scripts/replay_ocr.py."""
import csv
import json
import shutil
import subprocess
import tempfile
from datetime import datetime
from pathlib import Path

ROOT = Path.cwd()
REPORTS = ROOT / "evaluation/ocr/reports"
BASE = REPORTS / "baseline"
SERVICES = ROOT / "lib/features/scan/services"

# Only the raw scan strings are sent to the app code. The answers stay in Python.
DART = r"""
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediscan_ai/features/medicine/models/medicine_model.dart';
import 'package:mediscan_ai/features/scan/services/medicine_candidate_extractor.dart';
import 'package:mediscan_ai/features/scan/services/medicine_identification_service.dart';
import 'package:mediscan_ai/features/scan/services/match_assessment_service.dart';

void main() {
  test('Replay stored OCR through the local matcher', () async {
    final folder = Directory(__DIRECTORY__);
    final input = jsonDecode(File('${folder.path}/in.json').readAsStringSync())
        as Map<String, dynamic>;
    final catalog = List.generate(10, (i) {
      final id = (i + 1).toString().padLeft(2, '0');
      return Medicine(id: 'demo-$id', brandName: 'Demo Medicine $id',
        genericName: 'Demo Generic $id', activeIngredients: ['Fictional Ingredient $id'],
        company: 'Demo Company', category: 'Test Category', uses: 'Testing only',
        dosageInfo: 'Not applicable', sideEffects: 'Not evaluated',
        warnings: 'Fictional data. Not for medical use.', expiryInfo: 'Check packaging');
    });
    final service = MedicineIdentificationService(loadMedicines: () async => catalog);
    final extractor = MedicineCandidateExtractor();
    final assessor = MatchAssessmentService();
    final output = <String, dynamic>{};
    for (final entry in input.entries) {
      final names = extractor.extract(const LineSplitter().convert(entry.value as String));
      final assessment = assessor.assess(await service.identify(names.nameCandidates));
      final lead = assessment.leadingMatch;
      output[entry.key] = {
        'status': assessment.status.name,
        'id': lead?.medicine.id,
        'field': lead?.matchedField.name,
        'score': lead?.similarityPercentage,
        'count': assessment.rankedMatches.length,
        'exact': assessment.exactMatchCount,
        'margin': assessment.scoreMarginPercentagePoints,
        'candidate_ids': assessment.rankedMatches.map((m) => m.medicine.id).toList(),
      };
    }
    File('${folder.path}/out.json').writeAsStringSync(jsonEncode(output));
  });
}
"""

def read(name):
    with (BASE / name).open(encoding="utf-8-sig", newline="") as f:
        rows = list(csv.DictReader(f))
    data = {r["image_id"]: r for r in rows}
    if not data or "" in data or len(data) != len(rows):
        raise ValueError(f"Missing or duplicate IDs in {name}")
    return data

def replay(rows):
    flutter = shutil.which("flutter")
    if not flutter or not (ROOT / "pubspec.yaml").exists():
        raise SystemExit("Open PowerShell in the MediScan project root with Flutter on PATH.")
    if "NumericMatcher" not in (SERVICES / "medicine_identification_service.dart").read_text(encoding="utf-8"):
        raise SystemExit("NumericMatcher missing from local service. Check your branch.")
    with tempfile.TemporaryDirectory(dir=ROOT / "test", prefix="pilot_") as tmp:
        folder = Path(tmp)
        inputs = {k: v["raw_ocr_text"] for k, v in rows.items()}
        (folder / "in.json").write_text(json.dumps(inputs), encoding="utf-8")
        test = folder / "replay_test.dart"
        literal = json.dumps(folder.as_posix(), ensure_ascii=False).replace("$", r"\$")
        test.write_text(DART.replace("__DIRECTORY__", literal), encoding="utf-8")
        subprocess.run([flutter, "test", "--no-pub", str(test.relative_to(ROOT))], check=True)
        return json.loads((folder / "out.json").read_text(encoding="utf-8"))

def pct(a, b):
    return round(100 * a / b, 2) if b else None

def metrics(rows, key):
    pairs = [(r["known"], r[key]) for r in rows]
    tp, tn, fp, fn = [pairs.count(p) for p in [(1,1),(0,0),(0,1),(1,0)]]
    return dict(tp=tp, tn=tn, fp=fp, fn=fn, accuracy_pct=pct(tp+tn,len(rows)),
                precision_pct=pct(tp,tp+fp), recall_pct=pct(tp,tp+fn),
                specificity_pct=pct(tn,tn+fp), f1_pct=pct(2*tp,2*tp+fp+fn))

def compare(truth, old, fresh):
    if truth.keys() != old.keys() or fresh.keys() != old.keys():
        raise ValueError("Baseline and replay IDs must agree.")
    rows = []
    for key, b in old.items():
        t, n = truth[key], fresh[key]
        known = {"true":True,"false":False}[t["catalog_present"].lower()]
        expected = t["expected_medicine_id"].strip()
        if known != bool(expected):
            raise ValueError(f"Check expected medicine ID for {key}")
        rows.append(dict(image_id=key, known=known, expected_id=expected,
            before_status=b["match_status"], after_status=n["status"],
            before_id=b["predicted_medicine_id"], after_id=n["id"] or "",
            before_count=int(b["candidate_count"]), after_count=n["count"],
            before_any=int(b["candidate_count"])>0, after_any=n["count"]>0,
            before_unique=b["match_status"]=="unique_exact", after_unique=n["status"]=="uniqueExact",
            after_exact_count=n["exact"], after_field=n["field"], after_similarity_pct=n["score"],
            after_margin_pp=n["margin"]))
    report = {key:metrics(rows,key) for key in ("before_any","after_any","before_unique","after_unique")}
    known_rows = [r for r in rows if r["known"]]
    for side in ("before","after"):
        report[side+"_correct_leading_id_pct"] = pct(
            sum(r[side+"_id"]==r["expected_id"] for r in known_rows), len(known_rows))
    report.update(images=len(rows), known=len(known_rows),
        method="Recorded OCR text, in-memory demo catalog 01-10. Any = candidates returned. Unique = unique exact name. Both measure catalog presence. No new OCR, SQLite or timing measurements.")
    return rows, report

def main():
    truth, old = read("ground_truth.csv"), read("results.csv")
    if truth.keys()!=old.keys() or len(old)!=7:
        raise SystemExit("Expected seven paired baseline records.")
    fresh = replay(old)
    rows, report = compare(truth, old, fresh)
    stamp = datetime.now().strftime("%Y%m%d_%H%M%S_%f")
    out = REPORTS / "optimized" / stamp
    comp = REPORTS / "comparison" / stamp
    for folder in (out,comp):
        folder.mkdir(parents=True, exist_ok=False)
    (out / "matches.json").write_text(json.dumps(fresh,indent=2),encoding="utf-8")
    (comp / "summary.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    with (comp / "cases.csv").open("w",encoding="utf-8-sig",newline="") as f:
        writer=csv.DictWriter(f,fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)
    for r in rows:
        print(r["image_id"], r["before_status"], "->", r["after_status"],
              "candidates", r["before_count"], "->", r["after_count"], r["after_id"])
    print(json.dumps(report,indent=2))
    print("Saved",out,comp,sep="\n")

if __name__ == "__main__":
    main()
