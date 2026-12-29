"""MediScan AI: run validation only, from the project root. No pubspec edits."""
import argparse
import base64
import csv
import json
import re
import shutil
import statistics
import subprocess
import tempfile
from datetime import datetime
from pathlib import Path

from PIL import Image
from evaluate_ocr import levenshtein_distance, normalize_line_endings

OCR = Path(__file__).resolve().parents[1]
ROOT = OCR.parents[1]
DART = r"""
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:mediscan_ai/core/database/database_helper.dart';
import 'package:mediscan_ai/core/database/medicine_seeder.dart';
import 'package:mediscan_ai/features/medicine/data/medicine_dao.dart';
import 'package:mediscan_ai/features/medicine/data/medicine_repository.dart';
import 'package:mediscan_ai/features/scan/services/mlkit_ocr_service.dart';
import 'package:mediscan_ai/features/scan/services/medicine_candidate_extractor.dart';
import 'package:mediscan_ai/features/scan/services/medicine_identification_service.dart';
import 'package:mediscan_ai/features/scan/services/match_assessment_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('MediScan validation batch', (tester) async {
    final dir = await Directory.systemTemp.createTemp('mediscan_validation_');
    addTearDown(() async { await dir.delete(recursive: true); });
    final path = p.join(await getDatabasesPath(),
        'validation_${DateTime.now().microsecondsSinceEpoch}.db');
    final helper = DatabaseHelper.forTesting(path);
    final db = await helper.database;
    addTearDown(() async {
      await db.close();
      await deleteDatabase(path);
    });
    await MedicineSeeder.seed(db);
    final repo = MedicineRepository(medicineDao: MedicineDao(databaseHelper: helper));
    final records = await repo.getAllMedicines();
    expect(records.length, 10);
    final service = MedicineIdentificationService(loadMedicines: repo.getAllMedicines);
    final engine = MlKitOcrService();
    const extractor = MedicineCandidateExtractor();
    final assessor = MatchAssessmentService();
    const images = <String>[/*INPUTS*/];
    for (var i = 0; i < images.length; i++) {
      final bytes = base64Decode(images[i]);
      final file = File(p.join(dir.path, bytes.first == 137 ? 'scan_$i.png' : 'scan_$i.jpg'));
      await file.writeAsBytes(bytes, flush: true);
      final result = await engine.recognizeText(file.path);
      final clock = Stopwatch()..start();
      final names = extractor.extract(result.lines).nameCandidates;
      final a = assessor.assess(await service.identify(names));
      clock.stop();
      final lead = a.leadingMatch;
      final payload = base64Encode(utf8.encode(jsonEncode({
        'raw_ocr_text': result.rawText,
        'recognized_lines': result.lines.length,
        'ocr_processing_time_ms': result.processingTimeMs,
        'matching_time_us': clock.elapsedMicroseconds,
        'match_status': a.status.name,
        'predicted_medicine_id': lead?.medicine.id ?? '',
        'predicted_medicine_name': lead?.medicine.brandName ?? '',
        'matched_field': lead?.matchedField.name ?? '',
        'name_similarity_percent': lead == null ? null : lead.similarity * 100,
        'exact_match_count': a.exactMatchCount,
        'candidate_count': a.rankedMatches.length,
        'score_margin_percentage_points': a.scoreMarginPercentagePoints,
        'candidate_ids': a.rankedMatches.map((m) => m.medicine.id).join('|'),
      })));
      // Short ASCII chunks keep Unicode and multiline text intact through Flutter logs.
      final count = (payload.length + 359) ~/ 360;
      for (var j = 0; j < count; j++) {
        final part = payload.substring(j * 360, j + 1 == count ? payload.length : (j + 1) * 360);
        // ignore: avoid_print
        print('MSVAL|$i|$j|$count|$part|ENDMS');
      }
      await file.delete();
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
"""


def load_inputs():
    rows, inputs = [], []
    for kind, size in [('synthetic', 16), ('real', 4)]:
        path = OCR / 'datasets' / 'validation' / f'{kind}_ground_truth.csv'
        with path.open(encoding='utf-8-sig', newline='') as f:
            batch = list(csv.DictReader(f))
        if len(batch) != size:
            raise ValueError(f'{path}: expected {size} records')
        for row in batch:
            image = (OCR / row['image_path']).resolve()
            if not image.is_relative_to((OCR / 'images/validation').resolve()):
                raise ValueError(f'Outside validation: {image}')
            if image.stem != row['image_id'] or not row['ground_truth_text'].strip():
                raise ValueError(f'Check annotation for {image}')
            known = {'true': True, 'false': False}[row['catalog_present'].lower()]
            if known != bool(row['expected_medicine_id'].strip()):
                raise ValueError(f'Check catalog flag for {image}')
            with Image.open(image) as pic:
                if pic.format not in ('PNG', 'JPEG'):
                    raise ValueError(f'Expected PNG or JPEG: {image}')
                pic.load()
            inputs.append(base64.b64encode(image.read_bytes()).decode('ascii'))
            rows.append(row)
    if len({r['image_id'] for r in rows}) != 20:
        raise ValueError('Duplicate validation ID')
    print('Verified 20 validation images and CSV records (16 synthetic, 4 real).')
    return rows, inputs


def run_device(device, inputs):
    flutter = shutil.which('flutter')
    if not flutter:
        raise SystemExit('Flutter missing from PATH.')
    chunks = {}
    marker = re.compile(r'MSVAL\|(\d+)\|(\d+)\|(\d+)\|([A-Za-z0-9+/=]+)\|ENDMS')
    # No labels, expected IDs or ground truth are passed to the device.
    source = DART.replace('/*INPUTS*/', ',\n'.join(json.dumps(x) for x in inputs))
    with tempfile.TemporaryDirectory(dir=ROOT / 'integration_test', prefix='validation_') as tmp:
        script = Path(tmp) / 'batch_test.dart'
        script.write_text(source, encoding='utf-8')
        cmd = [flutter, 'test', str(script.relative_to(ROOT)), '-d', device,
               '--no-pub', '--reporter', 'expanded', '--timeout', '30m']
        with subprocess.Popen(cmd, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                              encoding='utf-8', errors='replace') as proc:
            for line in proc.stdout:
                found = marker.findall(line)
                if not found:
                    print(line.rstrip(), flush=True)
                for i, j, n, data in found:
                    i, j, n = int(i), int(j), int(n)
                    parts = chunks.setdefault(i, {})
                    parts[j] = data
                    if len(parts) == n:
                        print(f'Collected scan {i+1}/{len(inputs)}', flush=True)
            if proc.wait():
                raise SystemExit('Flutter test failed. No metrics published.')
    results = []
    for i in range(len(inputs)):
        # Each complete JSON object must decode before publishing.
        parts = chunks.get(i, {})
        if not parts:
            raise ValueError(f'Missing output for scan {i+1}')
        encoded = ''.join(parts[j] for j in range(len(parts)))
        results.append(json.loads(base64.b64decode(encoded, validate=True)))
    return results


def pct(a, b):
    return round(100*a/b, 2) if b else None


def detection(rows, field):
    pairs = [(bool(r['expected_medicine_id']), r[field]) for r in rows]
    tp, tn, fp, fn = [pairs.count(k) for k in [(1,1), (0,0), (0,1), (1,0)]]
    return dict(tp=tp, tn=tn, fp=fp, fn=fn, accuracy_pct=pct(tp+tn,len(rows)),
                precision_pct=pct(tp,tp+fp), recall_pct=pct(tp,tp+fn),
                specificity_pct=pct(tn,tn+fp), f1_pct=pct(2*tp,2*tp+fp+fn))


def score(rows, results):
    cases, text_scores = [], {}
    for truth, scan in zip(rows, results, strict=True):
        ref = normalize_line_endings(truth['ground_truth_text'])
        raw = normalize_line_endings(scan['raw_ocr_text'])
        r = {**truth, **scan, 'any_candidate': scan['candidate_count'] > 0,
             'unique_exact': scan['match_status'] == 'uniqueExact',
             'empty_ocr': not raw.strip(), 'cer_pct': None, 'wer_pct': None}
        scope = truth['reference_scope']
        if scope in ('visible_text', 'full_label_recovery'):
            words = ref.split()
            ce = levenshtein_distance(ref, raw)
            we = levenshtein_distance(words, raw.split())
            r.update(cer_pct=pct(ce,len(ref)), wer_pct=pct(we,len(words)))
            t = text_scores.setdefault(scope, dict(images=0, chars=0, words=0,
                                                   char_errors=0, word_errors=0))
            for key, val in zip(t, [1,len(ref),len(words),ce,we]):
                t[key] += val
        cases.append(r)
    for t in text_scores.values():
        t.update(cer_pct=pct(t['char_errors'],t['chars']), wer_pct=pct(t['word_errors'],t['words']))
    known = [r for r in cases if r['expected_medicine_id']]
    times = [r['ocr_processing_time_ms'] for r in cases]
    summary = dict(images=len(cases), known=len(known), empty_ocr=sum(r['empty_ocr'] for r in cases),
                   correct_leading_ids=sum(r['predicted_medicine_id']==r['expected_medicine_id'] for r in known),
                   any_candidate=detection(cases,'any_candidate'), unique_exact=detection(cases,'unique_exact'),
                   text_by_scope=text_scores, excluded_from_full_text_scoring=sum(r['cer_pct'] is None for r in cases),
                   mean_ocr_ms=round(statistics.mean(times),2), median_ocr_ms=statistics.median(times),
                   mean_matching_ms=round(statistics.mean(r['matching_time_us'] for r in cases)/1000,3))
    return cases, summary


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true', help='Validate files without launching Flutter')
    parser.add_argument('--device', default='emulator-5554')
    args = parser.parse_args()
    rows, inputs = load_inputs()
    if args.check:
        return
    cases, summary = score(rows, run_device(args.device, inputs))
    dest = OCR / 'reports/validation' / datetime.now().strftime('%Y%m%d_%H%M%S_%f')
    dest.mkdir(parents=True)
    with (dest / 'results.csv').open('w',encoding='utf-8-sig',newline='') as f:
        writer = csv.DictWriter(f,fieldnames=list(cases[0]))
        writer.writeheader()
        writer.writerows(cases)
    report = json.dumps(summary,indent=2)
    (dest / 'summary.json').write_text(report,encoding='utf-8')
    print(report)
    print('Saved reports in',dest)


if __name__ == '__main__':
    main()
