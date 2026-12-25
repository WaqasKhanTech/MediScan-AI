import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'package:mediscan_ai/core/database/database_constants.dart';
import 'package:mediscan_ai/core/database/database_helper.dart';

import 'package:mediscan_ai/features/medicine/data/medicine_label_importer.dart';


Future<void> main() async {

  WidgetsFlutterBinding.ensureInitialized();

  String message;

  try {

    // Restrict this program to development.
    if (!kDebugMode) {
      throw UnsupportedError(
        'This importer is only available in debug mode.',
      );
    }

    debugPrint('=' * 60);
    debugPrint('MediScan AI - Development Dataset Import');
    debugPrint('=' * 60);

    // Read the file path provided through --dart-define.
    const filePath = String.fromEnvironment(
      'MEDISCAN_IMPORT_PATH',
    );

    if (filePath.isEmpty) {
      throw const FormatException(
        'MEDISCAN_IMPORT_PATH was not provided.',
      );
    }

    final file = File(filePath);

    if (!await file.exists()) {
      throw FileSystemException(
        'Dataset file does not exist.',
        filePath,
      );
    }

    debugPrint('Dataset file found.');

    // Read the complete JSON dataset.
    final jsonContent = await file.readAsString();

    debugPrint('JSON dataset loaded successfully.');

    final helper = DatabaseHelper.instance;

    final database = await helper.database;

    final medicinesBefore = Sqflite.firstIntValue(
      await database.rawQuery(
        'SELECT COUNT(*) FROM '
            '${DatabaseConstants.medicinesTable}',
      ),
    ) ?? 0;

    final importer = MedicineLabelImporter(
      databaseHelper: helper,
    );

    // Import the medicine labeling records.
    final result = await importer.importJson(
      jsonContent,
    );

    // Verify the staging table record count.
    final totalStored = Sqflite.firstIntValue(
      await database.rawQuery(
        'SELECT COUNT(*) FROM '
            '${DatabaseConstants.labelCandidatesTable}',
      ),
    ) ?? 0;

    final medicinesAfter = Sqflite.firstIntValue(
      await database.rawQuery(
        'SELECT COUNT(*) FROM '
            '${DatabaseConstants.medicinesTable}',
      ),
    ) ?? 0;

    if (medicinesBefore != medicinesAfter) {
      throw StateError(
        'Main medicines table count changed.',
      );
    }

    message = '''
Dataset import completed successfully.

Total input records: ${result.totalRecords}
Inserted records: ${result.insertedRecords}
Skipped records: ${result.skippedRecords}
Total staging records: $totalStored

Existing medicine count: $medicinesAfter

Development data only.
Not approved for clinical use.
''';

    debugPrint(message);

  } catch (error) {

    message = 'Dataset import failed.\n$error';

    debugPrint(message);
  }

  runApp(
    ImportResultApp(message: message),
  );
}


// Display the result of the development import.
class ImportResultApp extends StatelessWidget {

  final String message;

  const ImportResultApp({
    super.key,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {

    return MaterialApp(

      debugShowCheckedModeBanner: false,

      home: Scaffold(

        appBar: AppBar(
          title: const Text('MediScan AI - Dataset Import'),
        ),

        body: Padding(

          padding: const EdgeInsets.all(24),

          child: SingleChildScrollView(

            child: SelectableText(

              message,

              style: const TextStyle(
                fontSize: 18,
                height: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}