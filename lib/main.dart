import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nitya_japa/l10n/app_localizations.dart';

import 'src/data/data_sources/local/count_db.dart';
import 'src/presentation/cubit/count_cubit.dart';
import 'src/presentation/cubit/locale_cubit.dart';
import 'src/presentation/cubit/theme_cubit.dart';
import 'src/presentation/screens/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final countDb = CountDb();

  runApp(MyApp(countDb: countDb));
}

class MyApp extends StatelessWidget {
  final CountDb countDb;

  const MyApp({super.key, required this.countDb});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [RepositoryProvider<CountDb>.value(value: countDb)],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<CountCubit>(
            create: (context) =>
                CountCubit(db: context.read<CountDb>())..initialize(),
          ),
          BlocProvider<ThemeCubit>(create: (context) => ThemeCubit()),
          BlocProvider<LocaleCubit>(create: (context) => LocaleCubit()),
        ],
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) {
            return BlocBuilder<LocaleCubit, Locale>(
              builder: (context, locale) {
                return MaterialApp(
                  title: 'NityaJapa',
                  debugShowCheckedModeBanner: false,
                  themeMode: themeMode,
                  locale: locale,
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates: [
                    AppLocalizations.delegate,
                    ...GlobalMaterialLocalizations.delegates,
                  ],
                  theme: ThemeData(
                    colorScheme: ColorScheme.fromSeed(
                      seedColor: Colors.orange,
                      brightness: Brightness.light,
                    ),
                    useMaterial3: true,
                  ),
                  darkTheme: ThemeData(
                    colorScheme: ColorScheme.fromSeed(
                      seedColor: Colors.orange,
                      brightness: Brightness.dark,
                    ),
                    useMaterial3: true,
                  ),
                  home: const MainShellScreen(),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
