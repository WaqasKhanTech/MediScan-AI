import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../features/medicine/data/medicine_label_candidate_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kDebugMode) {
    throw UnsupportedError('Benchmarking is development-only.');
  }

  runApp(const BenchmarkApp());
}

class BenchmarkApp extends StatelessWidget {
  const BenchmarkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MediScan AI Benchmark',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const BenchmarkScreen(),
    );
  }
}

class BenchmarkScreen extends StatefulWidget {
  const BenchmarkScreen({super.key});

  @override
  State<BenchmarkScreen> createState() => _BenchmarkScreenState();
}

class _BenchmarkScreenState extends State<BenchmarkScreen> {
  final MedicineLabelCandidateRepository _repository =
      MedicineLabelCandidateRepository();

  static const int _iterations = 3;

  late final Future<String> _benchmarkFuture;

  @override
  void initState() {
    super.initState();

    _benchmarkFuture = _runBenchmark();
  }

  // Measure an asynchronous operation.
  Future<String> _measure(
    String operationName,
    Future<int> Function() operation,
  ) async {
    // Warm-up operation.
    final expectedResultCount = await operation();

    final durations = <double>[];

    for (int i = 0; i < _iterations; i++) {
      final stopwatch = Stopwatch()..start();

      final resultCount = await operation();

      stopwatch.stop();

      if (resultCount != expectedResultCount) {
        throw StateError('$operationName returned inconsistent results.');
      }

      final elapsedMs = stopwatch.elapsedMicroseconds / 1000;

      durations.add(elapsedMs);
    }

    durations.sort();

    final minimum = durations.first;

    final maximum = durations.last;

    final median = durations[durations.length ~/ 2];

    final average = durations.reduce((a, b) => a + b) / durations.length;

    final result =
        '''
Operation: $operationName
Result count: $expectedResultCount
Iterations: $_iterations
Minimum: ${minimum.toStringAsFixed(2)} ms
Median: ${median.toStringAsFixed(2)} ms
Average: ${average.toStringAsFixed(2)} ms
Maximum: ${maximum.toStringAsFixed(2)} ms
''';

    debugPrint(result);

    return result;
  }

  Future<String> _runBenchmark() async {
    // Give the loading screen time to render.
    await Future<void>.delayed(const Duration(milliseconds: 500));

    final report = StringBuffer();

    debugPrint('=' * 65);
    debugPrint('MediScan AI - Search Performance Benchmark');
    debugPrint('=' * 65);

    final totalRecords = await _repository.getCandidateCount();

    if (totalRecords == 0) {
      throw StateError('No candidate records found. Import the dataset first.');
    }

    final candidates = await _repository.getAllCandidates();

    final first = candidates.first;

    final brandQuery = first.brandNames.first;

    final genericQuery = first.genericNames.first;

    final manufacturerQuery = first.manufacturers.first;

    final sourceId = first.sourceRecordId;

    report.writeln('Total records: $totalRecords');
    report.writeln('Iterations: $_iterations');
    report.writeln('Build mode: Debug');
    report.writeln('');

    debugPrint('Total records: $totalRecords');
    debugPrint('Iterations: $_iterations');

    // Benchmark 1: Count records.
    report.writeln(
      await _measure('Count records', () => _repository.getCandidateCount()),
    );

    // Benchmark 2: Source ID lookup.
    report.writeln(
      await _measure('Source ID lookup', () async {
        final candidate = await _repository.getCandidateById(sourceId);

        return candidate == null ? 0 : 1;
      }),
    );

    // Benchmark 3: Brand name search.
    report.writeln(
      await _measure('Brand name search', () async {
        final results = await _repository.searchCandidates(brandQuery);

        return results.length;
      }),
    );

    // Benchmark 4: Generic name search.
    report.writeln(
      await _measure('Generic name search', () async {
        final results = await _repository.searchCandidates(genericQuery);

        return results.length;
      }),
    );

    // Benchmark 5: Manufacturer search.
    report.writeln(
      await _measure('Manufacturer search', () async {
        final results = await _repository.searchCandidates(manufacturerQuery);

        return results.length;
      }),
    );

    // Benchmark 6: Unknown medicine search.
    report.writeln(
      await _measure('Unknown medicine search', () async {
        final results = await _repository.searchCandidates(
          'mediscan_nonexistent_987654321',
        );

        return results.length;
      }),
    );

    // Benchmark 7: Empty search.
    report.writeln(
      await _measure('Empty search', () async {
        final results = await _repository.searchCandidates('');

        return results.length;
      }),
    );

    // Benchmark 8: Retrieve all candidates.
    report.writeln(
      await _measure('Retrieve all candidates', () async {
        final results = await _repository.getAllCandidates();

        return results.length;
      }),
    );

    debugPrint('=' * 65);
    debugPrint('Benchmark completed successfully.');
    debugPrint('=' * 65);

    return report.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search Benchmark')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<String>(
          future: _benchmarkFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text('Benchmark error: ${snapshot.error}'));
            }

            if (!snapshot.hasData) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Running performance benchmarks...'),
                    SizedBox(height: 8),
                    Text('Please wait.'),
                  ],
                ),
              );
            }

            return SingleChildScrollView(
              child: SelectableText(
                snapshot.data!,
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
            );
          },
        ),
      ),
    );
  }
}
