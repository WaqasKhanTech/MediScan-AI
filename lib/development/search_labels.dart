import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../features/medicine/data/medicine_label_candidate_repository.dart';
import '../features/medicine/models/medicine_label_candidate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kDebugMode) {
    throw UnsupportedError(
      'Development search is not available in release mode.',
    );
  }

  runApp(const LabelSearchApp());
}

class LabelSearchApp extends StatelessWidget {
  const LabelSearchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MediScan AI - Label Search',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const LabelSearchScreen(),
    );
  }
}

class LabelSearchScreen extends StatefulWidget {
  const LabelSearchScreen({super.key});

  @override
  State<LabelSearchScreen> createState() => _LabelSearchScreenState();
}

class _LabelSearchScreenState extends State<LabelSearchScreen> {
  final MedicineLabelCandidateRepository _repository =
      MedicineLabelCandidateRepository();

  final TextEditingController _searchController = TextEditingController();

  late final Future<int> _verification;

  late Future<List<MedicineLabelCandidate>> _resultsFuture;

  @override
  void initState() {
    super.initState();

    _verification = _verifyDao();
    _resultsFuture = _loadAllCandidates();
  }

  // Development smoke tests for the DAO.
  Future<int> _verifyDao() async {
    final count = await _repository.getCandidateCount();

    final records = await _repository.getAllCandidates();

    if (count == 0 || records.length != count) {
      throw StateError('Dataset is empty or record counts do not match.');
    }

    final first = records.first;

    // Test source ID lookup.
    final found = await _repository.getCandidateById(first.sourceRecordId);

    _check(found?.sourceRecordId == first.sourceRecordId, 'Source ID lookup');

    // Test brand, generic and manufacturer searches.
    final searchValues = {
      'Brand name search': first.brandNames.first,
      'Generic name search': first.genericNames.first,
      'Manufacturer search': first.manufacturers.first,
    };

    for (final entry in searchValues.entries) {
      final matches = await _repository.searchCandidates(entry.value);

      _check(
        matches.any(
          (candidate) => candidate.sourceRecordId == first.sourceRecordId,
        ),
        entry.key,
      );
    }

    // Test case-insensitive and whitespace search.
    final normalizedMatches = await _repository.searchCandidates(
      '  ${first.brandNames.first.toLowerCase()}  ',
    );

    _check(
      normalizedMatches.any(
        (candidate) => candidate.sourceRecordId == first.sourceRecordId,
      ),
      'Case and whitespace normalization',
    );

    // Test empty search.
    final emptyResults = await _repository.searchCandidates('');

    _check(emptyResults.isEmpty, 'Empty search handling');

    // Test unknown medicine search.
    final unknownResults = await _repository.searchCandidates(
      'mediscan_no_matching_label_987654321',
    );

    _check(unknownResults.isEmpty, 'Unknown medicine handling');

    // Verify development-only safety status.
    _check(
      records.every(
        (candidate) =>
            !candidate.clinicalUseAllowed &&
            candidate.verificationStatus == 'unreviewed',
      ),
      'Candidate safety status',
    );

    debugPrint('All DAO smoke checks passed. Records: $count');

    return count;
  }

  void _check(bool condition, String testName) {
    if (!condition) {
      throw StateError('$testName failed.');
    }

    debugPrint('PASS: $testName');
  }

  Future<List<MedicineLabelCandidate>> _loadAllCandidates() async {
    await _verification;
    return _repository.getAllCandidates();
  }

  Future<List<MedicineLabelCandidate>> _searchCandidates(String query) async {
    await _verification;
    return _repository.searchCandidates(query);
  }

  void _search() {
    final query = _searchController.text.trim();

    setState(() {
      _resultsFuture = _searchCandidates(query);
    });
  }

  void _showAll() {
    _searchController.clear();

    setState(() {
      _resultsFuture = _loadAllCandidates();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Medicine Label Search')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Card(
                color: Color(0xFFFFF3CD),
                child: ListTile(
                  leading: Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.orange,
                  ),
                  title: Text('Development data only'),
                  subtitle: Text(
                    'Unreviewed US medicine labels. '
                    'Not approved for clinical use.',
                  ),
                ),
              ),

              const SizedBox(height: 12),

              FutureBuilder<int>(
                future: _verification,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text(
                      'DAO verification failed: '
                      '${snapshot.error}',
                      style: const TextStyle(color: Colors.red),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Text('Verifying database...');
                  }

                  return Text(
                    'Database records: ${snapshot.data}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              TextField(
                controller: _searchController,
                onSubmitted: (_) => _search(),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Brand, generic or manufacturer',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _search,
                      child: const Text('Search'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _showAll,
                      child: const Text('Show all'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Expanded(
                child: FutureBuilder<List<MedicineLabelCandidate>>(
                  future: _resultsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Text('Search error: ${snapshot.error}'),
                      );
                    }

                    final candidates = snapshot.data ?? [];

                    if (candidates.isEmpty) {
                      return const Center(
                        child: Text('No medicine labels found.'),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Results: ${candidates.length}'),
                        const SizedBox(height: 8),
                        Expanded(
                          child: ListView.builder(
                            itemCount: candidates.length,
                            itemBuilder: (context, index) {
                              return _buildCandidateCard(candidates[index]);
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCandidateCard(MedicineLabelCandidate candidate) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.medication_outlined)),
        title: Text(
          candidate.brandNames.join(', '),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            Text(
              'Generic: '
              '${candidate.genericNames.join(', ')}',
            ),
            Text(
              'Manufacturer: '
              '${candidate.manufacturers.join(', ')}',
            ),
            Text(
              'Source: ${candidate.sourceName} '
              '(${candidate.sourceMarket})',
            ),
            const SizedBox(height: 6),
            const Text(
              'Unreviewed',
              style: TextStyle(
                color: Colors.deepOrange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
