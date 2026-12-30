import 'package:flutter/material.dart';

import 'app/app.dart';
import 'features/medicine/data/medicine_reference_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MediScanBootstrap());
}

/// Initializes the bundled reference catalog in debug and release builds.
class MediScanBootstrap extends StatefulWidget {
  const MediScanBootstrap({super.key});

  @override
  State<MediScanBootstrap> createState() => _MediScanBootstrapState();
}

class _MediScanBootstrapState extends State<MediScanBootstrap> {
  late Future<void> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = MedicineReferenceStore().initialize();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError) {
          return const MediScanApp();
        }
        return MaterialApp(
          home: Scaffold(
            body: Center(
              child: snapshot.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Unable to initialize the medicine reference catalog.',
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => setState(() {
                            _initialization = MedicineReferenceStore()
                                .initialize();
                          }),
                          child: const Text('Retry'),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
        );
      },
    );
  }
}
