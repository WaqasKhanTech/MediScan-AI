"""Check the held-out set by default. Pass --run only after freezing annotations."""
import argparse
import base64
import csv
import hashlib
import json
from datetime import datetime
from pathlib import Path
from PIL import Image
from run_validation import OCR, run_device, score, detection

# File metadata supplied by the project owner. No OCR transcription inferred.
FILES = [
    "01_clear_medicine_box_flagyl",
    "02_angled_medicine_box_ponstan",
    "03_blurry_medicine_box_amoxil",
    "04_blister_strip_amoxil",
    "05_syrup_bottle_gaviscon",
    "06_multilingual_arinac_urdu"
]
BRANDS = ['flagyl', 'ponstan', 'amoxil', 'amoxil', 'gaviscon', 'arinac']
CONDITIONS = ['clear', 'angled', 'blurry', 'blister', 'bottle', 'multilingual']
DATA = OCR / 'datasets/test'
FIELDS = 'image_id image_path ground_truth_text expected_medicine_id catalog_present image_condition source_group category reference_scope'.split()


def read(path):
    with path.open(encoding='utf-8-sig', newline='') as f:
        return list(csv.DictReader(f))


def write(path, rows):
    with path.open('x', encoding='utf-8-sig', newline='') as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def prepare():
    synthetic = read(DATA/'synthetic_ground_truth.csv')
    draft = [dict(zip(FIELDS, [name, f'images/test/real/{name}.jpg', '', '', 'false',
                              condition, brand, 'real_packaging', 'catalog_only']))
             for name, brand, condition in zip(FILES, BRANDS, CONDITIONS, strict=True)]
    path = DATA/'real_ground_truth.csv'
    real = read(path) if path.exists() else draft
    rows = synthetic + real
    if len(synthetic)!=24 or len(real)!=6 or len({r['image_id'] for r in rows})!=30:
        raise ValueError('Expected 24 synthetic and six real images with unique IDs')
    if {r['image_path'] for r in real} != {r['image_path'] for r in draft}:
        raise ValueError('Review the six real image paths in real_ground_truth.csv')
    if any(r['expected_medicine_id'] or r['catalog_present'].lower()!='false'
           or r['reference_scope']=='visible_text' or r['reference_scope']=='full_label_recovery'
           for r in real):
        raise ValueError('Real packages require out-of-catalog labels and separate text scoring.')
    if sum(bool(r['expected_medicine_id']) for r in rows)!=18:
        raise ValueError('Expected 18 known and 12 out-of-catalog images')
    prior = set()
    for kind in ['real','synthetic']:
        prior.update(r['source_group'].lower() for r in read(OCR/f'datasets/validation/{kind}_ground_truth.csv'))
    seen = set()
    inputs = []
    for row in rows:
        image = (OCR/row['image_path']).resolve()
        if not image.is_relative_to((OCR/'images/test').resolve()) or image.stem!=row['image_id']:
            raise ValueError(f'Check image path and ID: {image}')
        if not row['source_group'].strip() or row['source_group'].lower() in prior:
            raise ValueError(f'Missing or overlapping validation group: {image}')
        if bool(row['expected_medicine_id']) != {'true':True,'false':False}[row['catalog_present'].lower()]:
            raise ValueError(f'Catalog flag mismatch: {image}')
        if row in synthetic and not row['ground_truth_text'].strip():
            raise ValueError(f'Missing synthetic reference: {image}')
        with Image.open(image) as im:
            if im.format not in ('PNG','JPEG'):
                raise ValueError(f'Actual format is {im.format}. Convert to JPEG or PNG: {image}')
            im.load()
        raw = image.read_bytes()
        digest = hashlib.sha256(raw).hexdigest()
        if digest in seen:
            raise ValueError(f'Duplicate image bytes: {image}')
        seen.add(digest)
        inputs.append(base64.b64encode(raw).decode('ascii'))
    if not path.exists():
        write(path,draft)
        print('Created',path)
    print('Checked 30 files: 24 synthetic, 6 real. Known: 18. Outside catalog: 12.')
    print('Real groups:', ', '.join(r['source_group'] for r in real))
    return rows, inputs


def main():
    parser=argparse.ArgumentParser()
    mode=parser.add_mutually_exclusive_group()
    mode.add_argument('--check',action='store_true')
    mode.add_argument('--run',action='store_true')
    parser.add_argument('--device',default='emulator-5554')
    args=parser.parse_args()
    rows, inputs=prepare()
    if not args.run:
        print('Preflight only. No OCR or matching performed.')
        return
    cases, summary=score(rows,run_device(args.device,inputs))
    summary['real_packages_any_candidate']=detection(cases[24:],'any_candidate')
    summary['real_groups']=len({r['source_group'] for r in cases[24:]})
    summary['note']='Real photos scored for catalog rejection only. No full-text error rate for real packaging.'
    folder=OCR/'reports/test'/datetime.now().strftime('%Y%m%d_%H%M%S_%f')
    folder.mkdir(parents=True)
    write(folder/'results.csv',cases)
    report=json.dumps(summary,indent=2)
    (folder/'summary.json').write_text(report,encoding='utf-8')
    print(report)
    print('Saved reports in',folder)


if __name__=='__main__':
    main()
