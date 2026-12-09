import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../core/di/injection_container.dart';
import '../core/localization/app_localizations.dart';
import '../core/localization/locale_cubit.dart';
import '../features/auth/presentation/cubit/auth_cubit.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class AdenApp extends StatefulWidget {
  const AdenApp({super.key});

  @override
  State<AdenApp> createState() => _AdenAppState();
}

class _AdenAppState extends State<AdenApp> {
  late final AuthCubit _authCubit = sl<AuthCubit>();
  late final LocaleCubit _localeCubit = sl<LocaleCubit>();
  late final GoRouter _router = createAppRouter(_authCubit);

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>.value(value: _authCubit),
        BlocProvider<LocaleCubit>.value(value: _localeCubit),
      ],
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) {
          return MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: _router,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            onGenerateTitle: (context) =>
                AppLocalizations.of(context).t('appName'),
            theme: locale.languageCode == 'ar'
                ? AppTheme.arabicTheme
                : AppTheme.lightTheme,
          );
        },
      ),
    );
  }
}
