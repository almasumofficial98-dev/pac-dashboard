import 'package:material_ui/material_ui.dart';

import 'data/cycle_repository.dart';
import 'data/sqlite_cycle_repository.dart';
import 'screens/home_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MensesTrackerApp(repository: SqliteCycleRepository()));
}

/// Root widget for CycleNote — a strictly offline, local-first menses tracker.
class MensesTrackerApp extends StatelessWidget {
  const MensesTrackerApp({super.key, required this.repository});

  final CycleRepository repository;

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFFB84A62);
    const secondary = Color(0xFF6D5D6E);
    const background = Color(0xFFFAF7F5);
    const outlineVariant = Color(0xFFEDE6E2);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: primary,
      secondary: secondary,
      surface: background,
      outlineVariant: outlineVariant,
    );

    return MaterialApp(
      title: 'CycleNote',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: background,
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: outlineVariant),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: colorScheme.primaryContainer,
        ),
      ),
      home: HomeShell(repository: repository),
    );
  }
}
