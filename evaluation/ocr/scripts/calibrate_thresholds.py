"""Run from MediScan's project root. Uses no images and no held-out inputs."""
import argparse
import csv
import json
import shutil
import subprocess
import tempfile
from datetime import datetime
from pathlib import Path

LEVELS = (70, 75, 80, 85, 90, 95)
DART = r"""
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediscan_ai/features/medicine/models/medicine_model.dart';
import 'package:mediscan_ai/features/scan/services/medicine_candidate_extractor.dart';
import 'package:mediscan_ai/features/scan/services/medicine_identification_service.dart';
import 'package:mediscan_ai/features/scan/services/match_assessment_service.dart';

import 'package:mediscan_ai/features/scan/services/string_matcher.dart';
import 'package:mediscan_ai/features/scan/models/name_match.dart';

// Test-only adapter. Keep all production rules except the threshold.
class TrialMatcher extends StringMatcher {
  final double threshold;
  TrialMatcher(this.threshold);

  @override
  List<NameMatch> rankMatches({
    required String query,
    required Iterable<String> referenceNames,
    double minimumSimilarity = 0.8,
    int maximumResults = 5,
  }) => super.rankMatches(
    query: query, referenceNames: referenceNames,
    minimumSimilarity: threshold, maximumResults: maximumResults,
  );
}

void main() {
  test('Compare six thresholds on controlled OCR strings', () async {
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

    const extractor = MedicineCandidateExtractor();
    final assessor = MatchAssessmentService();
    final rows = <Map<String, dynamic>>[];
    for (final pct in [70,75,80,85,90,95]) {
      final service = MedicineIdentificationService(
        loadMedicines: () async => catalog, matcher: TrialMatcher(pct / 100));
      for (final e in input.entries) {
        final names = extractor.extract(const LineSplitter().convert(e.value as String));
        final a = assessor.assess(await service.identify(names.nameCandidates));
        rows.add({
          'case_id': e.key, 'threshold_pct': pct, 'status': a.status.name,
          'leading_id': a.leadingMatch?.medicine.id ?? '',
          'candidates': a.rankedMatches.map((m) => m.medicine.id).toList(),
        });
      }
    }
    expect(rows.length, 600);
    File('${folder.path}/out.json').writeAsStringSync(jsonEncode(rows));
  });
}
"""


def build_cases():
    rows = []
    def add(kind, text, expected=''):
        rows.append(dict(case_id=f'C{len(rows)+1:03}', category=kind,
                         input_text=text, expected_id=expected))

    names = [(f'demo-{i:02}', f'demo {field} {i:02}')
             for field in ('medicine', 'generic') for i in (3, 5, 7, 9)]
    for expected, name in names:
        add('exact', name, expected)
    for i in (3, 5):
        add('exact', f'demo medicine {i:02}\ndemo generic {i:02}', f'demo-{i:02}')

    for count, total in [(1,15),(2,15),(3,10)]:
        for j in range(total):
            expected, name = names[j % len(names)]
            chars = list(name)
            # Substitute distinct letters, keeping the two-digit identifier.
            positions = [k for k in range(5,len(name)-3) if name[k] in 'ecingmr']
            start = (j + j//8) % len(positions)
            for offset in range(count):
                k = positions[(start+offset) % len(positions)]
                chars[k] = dict(e='3', c='o', i='1', n='m', g='q', m='n', r='t')[chars[k]]
            add(f'substitution_{count}', ''.join(chars), expected)
    for j in range(10):
        expected, name = names[j % 8]
        k = 6 + (j + j//8) % 4
        add('deletion', name[:k] + name[k+1:], expected)
        add('insertion', name[:k] + name[k] + name[k:], expected)

    for i in (11,12,13,14,15,16,17,18,19,99):
        add('identifier_conflict', f'demo medicine {i}')
    # Fictional out-of-catalog labels intentionally similar to the demo names.
    for text in ('demo medical 03','demo machine 05','demo medics 07',
                 'demo medicals 09','demo medicate 03','demo genetic 05',
                 'demo genesis 07','demo general 09','demo media 05','demo generator 03'):
        add('similar_negative', text)
    for text in ('city library','train ticket','blue umbrella','coffee shop','school bag',
                 'sports centre','book store','paper clip','morning bus','phone charger'):
        add('unrelated', text)
    if len({r['input_text'] for r in rows}) != 100 or len(rows) != 100:
        raise ValueError('Duplicate or missing inputs')
    return rows


def write_csv(path, rows):
    with path.open('x', encoding='utf-8-sig', newline='') as f:
        w = csv.DictWriter(f,fieldnames=rows[0].keys())
        w.writeheader()
        w.writerows(rows)


def run(root, cases):
    flutter = shutil.which('flutter')
    if not flutter:
        raise SystemExit('Flutter missing from PATH')
    with tempfile.TemporaryDirectory(dir=root/'test',prefix='calibration_') as tmp:
        work = Path(tmp)
        inputs = {c['case_id']:c['input_text'] for c in cases}
        (work/'in.json').write_text(json.dumps(inputs),encoding='utf8')
        source = DART.replace('__DIRECTORY__',json.dumps(work.as_posix(),ensure_ascii=False).replace('$',r'\$'))
        path = work/'threshold_test.dart'
        path.write_text(source,encoding='utf8')
        subprocess.run([flutter,'test',str(path.relative_to(root)),'--no-pub'],cwd=root,check=True)
        return json.loads((work/'out.json').read_text(encoding='utf8'))


def summarize(cases, predictions):
    index = {(p['case_id'],p['threshold_pct']):p for p in predictions}
    if len(index)!=600 or len(predictions)!=600:
        raise ValueError('Expected 600 distinct predictions')
    details, scores = [], []
    for level in LEVELS:
        tp = fp = tn = fn = correct = wrong = ambiguous = recovered = 0
        for c in cases:
            p = index[c['case_id'],level]
            expected, lead, ids = c['expected_id'], p['leading_id'], p['candidates']
            if expected:
                if ids: tp += 1
                else: fn += 1
                if lead == expected:
                    correct += 1
                    if c['category'] != 'exact': recovered += 1
                elif lead: wrong += 1
            elif ids: fp += 1
            else: tn += 1
            ambiguous += p['status'].startswith('ambiguous')
            details.append({**c,**p,'candidates':'|'.join(ids)})
        # Catalog retrieval and leading ID correctness are distinct.
        scores.append(dict(threshold_pct=level,tp=tp,fp=fp,tn=tn,fn=fn,
            precision_pct=round(100*tp/(tp+fp),2) if tp+fp else '',
            recall_pct=round(100*tp/70,2), f1_pct=round(200*tp/(2*tp+fp+fn),2),
            correct_leads_of_70=correct, noisy_correct_of_60=recovered,
            wrong_leads_on_known=wrong, ambiguous=ambiguous))
    return scores,details


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--prepare',action='store_true',help='Generate and check cases only')
    args=parser.parse_args()
    root=Path.cwd()
    if not (root/'pubspec.yaml').is_file() or not (root/'test').is_dir():
        raise SystemExit('Run from the MediScan project root.')
    cases=build_cases()
    path=root/'evaluation/ocr/datasets/calibration/cases.csv'
    path.parent.mkdir(parents=True,exist_ok=True)
    if not path.exists():
        write_csv(path,cases)
    with path.open(encoding='utf-8-sig',newline='') as f:
        if list(csv.DictReader(f))!=cases:
            raise SystemExit('Existing cases.csv differs. Left untouched.')
    print('Verified 100 inputs: 10 exact, 60 noisy, 30 out of catalog.',flush=True)
    if args.prepare:
        return
    scores,details=summarize(cases,run(root,cases))
    dest=root/'evaluation/ocr/reports/calibration'/datetime.now().strftime('%Y%m%d_%H%M%S_%f')
    dest.mkdir(parents=True)
    write_csv(dest/'summary.csv',scores)
    write_csv(dest/'details.csv',details)
    print('Threshold | Noisy correct /60 | FP /30 | Wrong known IDs | Retrieval F1')
    for r in scores:
        print('{threshold_pct:>8}% | {noisy_correct_of_60:>17} | {fp:>6} | {wrong_leads_on_known:>15} | {f1_pct}%'.format(**r))
    print('Reports:',dest)


if __name__=='__main__':
    main()
