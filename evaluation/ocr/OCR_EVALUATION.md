# MediScan AI | Phase 5 OCR evaluation

**29 December 2026 · Evidence through commit 8569015**

The Android test batch produced the correct catalog decision for 30 of 30 images. All 18 positive cases were synthetic images of six demo IDs. The six real packaging images were outside the demo catalog, so the experiment measured their rejection only. It does not establish real medicine identification accuracy or reliable strength extraction.

## Evidence and method

| Stage | Input | Purpose |
| --- | --- | --- |
| Pilot | 7 images | Explore errors and replay recorded OCR after numeric matching changes |
| Validation | 16 synthetic and 4 real images | Check the Android pipeline during development |
| Calibration | 100 controlled text inputs across 6 thresholds | Measure candidate retrieval under simulated OCR noise |
| Independent test | 24 synthetic and 6 real images | Evaluate held-out image groups on Android 11, API 30, debug build |

The pilot replay removed one false suggestion for demo 99. It reused recorded text and measured no new OCR timings. Validation and test synthetic IDs were separate, but both sets used the same label generator. Repeated views of a product are correlated.

## Threshold audit

The generator reproduced all 100 committed cases. All input strings were distinct. C015 uses `demo genetic 03` as a simulated error for demo-03. C086 uses `demo genetic 05` as a fictional negative. The same spelling pattern has different intended meanings. Text alone gives weak evidence for distinguishing them. The recorded predictions matched the case labels and text by case ID, and recomputing the summary from 600 saved predictions reproduced all six rows.

| Threshold | Noisy IDs correct / 60 | False positives / 30 | Retrieval recall | Retrieval F1 |
| --- | ---: | ---: | ---: | ---: |
| 70% | 60 | 10 | 100% | 93.33% |
| 75% | 60 | 10 | 100% | 93.33% |
| 80% | 60 | 7 | 100% | 95.24% |
| 85% | 50 | 4 | 85.71% | 89.55% |
| 90% | 35 | 1 | 64.29% | 77.59% |
| 95% | 0 | 0 | 14.29% | 25.00% |

80% had the highest retrieval F1 among the six tested thresholds. All seven false positives at that setting were fuzzy suggestions. Similarity scores do not measure the probability of correct identification. Keep suggestions separate from verified matches.

## Android results

| Measure | Validation | Independent test |
| --- | ---: | ---: |
| Correct leading IDs among known images | 12/12 | 18/18 |
| Correctly rejected negatives | 8/8 | 12/12 |
| Visible synthetic CER / WER | 0% / 0% | 0.15% / 0.83% |
| Partial full-label CER / WER | 9.38% / 50% | 9.38% / 50% |
| Mean OCR time | 1,654 ms | 1,170.27 ms |
| Mean matching time | 67.193 ms | 33.324 ms |

Both any-candidate and unique-exact detection produced 18 true positives, 12 true negatives and no errors on the test set. Median OCR time was 782 ms. Different batches and emulator conditions prevent attributing timing differences to optimization.

- Across 21 visible synthetic images, the blurry demo-01 generic line read `O1` instead of `01`. The brand line was correct. This produced one character error in 675 characters and one word error in 120 words.
- In partial images 02, 06 and 10, OCR returned `D D MO` for `DEMO`. The generic lines remained intact. Scoring against the complete labels gave 9 character errors in 96 and 9 word errors in 18.
- Six real packages were excluded from full-text scoring. Examples include `S00 mg` for `500 mg` and `6Omg` for `60mg`. Treat conflicting readings as requiring verification. The GSK blister was grouped with Amoxil by filename. The visible foil does not confirm that brand.

## Reproduction and limitations

Run from the project root with Flutter dependencies installed, the Python environment active and local image files available. Original images are excluded locally from Git. Check the referenced files and use the same demo catalog before rerunning. Preserve the original reports and use fresh data to evaluate future changes.

```powershell
python -m pip install -r evaluation/ocr/requirements.txt
python evaluation/ocr/scripts/calibrate_thresholds.py --prepare
python evaluation/ocr/scripts/calibrate_thresholds.py
python evaluation/ocr/scripts/run_validation.py --check
python evaluation/ocr/scripts/run_validation.py --device emulator-5554
python evaluation/ocr/scripts/run_independent_test.py --check
python evaluation/ocr/scripts/run_independent_test.py --run --device emulator-5554
```

### Archived evidence

- [Calibration cases](datasets/calibration/cases.csv) and [threshold summary](reports/calibration/20261229_193901_986822/summary.csv)
- [Validation summary](reports/validation/20261229_192500_833518/summary.json)
- [Independent cases](reports/test/20261229_201240_471663/results.csv) and [test summary](reports/test/20261229_201240_471663/summary.json)
