import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../localization/locale_cubit.dart';

class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<LocaleCubit>().state.languageCode == 'ar';
    return TextButton(
      onPressed: () => context.read<LocaleCubit>().toggle(),
      child: Text(isArabic ? 'EN' : 'AR'),
    );
  }
}
