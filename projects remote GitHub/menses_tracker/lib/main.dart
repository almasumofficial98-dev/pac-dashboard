import 'package:material_ui/material_ui.dart';

import 'data/cycle_repository.dart';
import 'data/sqlite_cycle_repository.dart';
import 'screens/home_shell.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MensesTrackerApp(repository: SqliteCycleRepository()));
}

/// Root widget for CycleNote — a strictly offline, local-first wellness tracker.
class MensesTrackerApp extends StatelessWidget {
  const MensesTrackerApp({super.key, required this.repository});

  final CycleRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CycleNote',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: HomeShell(repository: repository),
    );
  }
}
