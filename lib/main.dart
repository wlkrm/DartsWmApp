import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';
import 'data/repository.dart';
import 'ui/home.dart';
import 'ui/strings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState(Repository(await SharedPreferences.getInstance()));
  state.start();
  runApp(DartsApp(state: state));
}

class DartsApp extends StatelessWidget {
  const DartsApp({super.key, required this.state});
  final AppState state;

  static ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF0B6B3A),
      brightness: brightness,
    ),
  );

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: ListenableBuilder(
      listenable: state,
      builder: (context, home) => MaterialApp(
        onGenerateTitle: (context) => S.of(context).appTitle,
        locale: state.language == null ? null : Locale(state.language!),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: S.locales,
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        home: home,
      ),
      child: const HomePage(),
    ),
  );
}
