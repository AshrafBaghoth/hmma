import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/validators/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/app_user.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, required this.role});

  final UserRole role;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    context.read<AuthCubit>().register(
          email: _email.text.trim(),
          password: _password.text,
          fullName: _name.text.trim(),
          role: widget.role,
          phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final isTalent = widget.role == UserRole.talent;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: BlocListener<AuthCubit, AuthState>(
          listenWhen: (_, current) => current is AuthFailure,
          listener: (context, state) {
            final message = (state as AuthFailure).message;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(message),
                  backgroundColor: AppColors.error,
                ),
              );
            context.read<AuthCubit>().clearFailure();
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final form = Form(
                key: _formKey,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: ListView(
                    shrinkWrap: true,
                    padding: EdgeInsets.all(wide ? AppSpacing.xl : AppSpacing.lg),
                    children: [
                      Text(
                        context.tr('createYourAccount'),
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.ms,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: AppRadius.pill,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isTalent
                                    ? Icons.person_search_rounded
                                    : Icons.storefront_rounded,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                context.tr(isTalent ? 'talent' : 'businessOwner'),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppTextField(
                        controller: _name,
                        label: context.tr('fullName'),
                        prefixIcon: Icons.person_outline_rounded,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          final key = Validators.requiredText(value, min: 2);
                          return key == null ? null : context.tr(key);
                        },
                      ),
                      const SizedBox(height: AppSpacing.ms),
                      AppTextField(
                        controller: _email,
                        label: context.tr('email'),
                        prefixIcon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          final key = Validators.email(value);
                          return key == null ? null : context.tr(key);
                        },
                      ),
                      const SizedBox(height: AppSpacing.ms),
                      AppTextField(
                        controller: _phone,
                        label: context.tr('phone'),
                        prefixIcon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.ms),
                      AppTextField(
                        controller: _password,
                        label: context.tr('password'),
                        prefixIcon: Icons.lock_outline_rounded,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        validator: (value) {
                          final key = Validators.password(value);
                          return key == null ? null : context.tr(key);
                        },
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                          ),
                          onPressed: () =>
                              setState(() => _obscure = !_obscure),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      BlocSelector<AuthCubit, AuthState, bool>(
                        selector: (state) => state is AuthLoading,
                        builder: (context, loading) => AppButton(
                          label: context.tr('register'),
                          loading: loading,
                          onPressed: _submit,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        context.tr('roleLocked'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
              );

              return Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(wide ? AppSpacing.xl : 0),
                  child: wide
                      ? Card(
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: AppSpacing.md),
                            child: form,
                          ),
                        )
                      : form,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
