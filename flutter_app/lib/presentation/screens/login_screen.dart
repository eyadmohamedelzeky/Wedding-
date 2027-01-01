import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../l10n/app_localizations.dart';
import '../../core/api_exception.dart';
import '../../core/brand.dart';
import '../blocs/auth_cubit.dart';
import '../widgets/brand_mark.dart';
import '../widgets/language_switch.dart';

/// One login for all three surfaces: the API decides what the person can see
/// from their memberships and the platform-admin flag.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'owner@nilegrand.test');
  final _passwordController = TextEditingController(text: 'Password123!');

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await context.read<AuthCubit>().signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            const Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: LanguageSwitch(),
              ),
            ),
            Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: BlocBuilder<AuthCubit, AuthState>(
                builder: (context, state) {
                  return Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              gradient: Brand.gradient,
                              borderRadius: BorderRadius.circular(21),
                              boxShadow: [
                                BoxShadow(
                                  color: Brand.violetDeep.withValues(alpha: 0.28),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: const Center(child: BrandMark(size: 46)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.appTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.authSubtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: theme.colorScheme.outline),
                        ),
                        const SizedBox(height: 28),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(labelText: l10n.email),
                          validator: (value) =>
                              (value == null || !value.contains('@')) ? l10n.email : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          autofillHints: const [AutofillHints.password],
                          decoration: InputDecoration(labelText: l10n.password),
                          validator: (value) =>
                              (value == null || value.isEmpty) ? l10n.password : null,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        if (state.error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            // Only a real credential rejection says so. A dead
                            // server or a dropped connection must not read as a
                            // wrong password.
                            _isCredentialError(state.error!)
                                ? l10n.authSignInFailed
                                : l10n.authServerUnreachable,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: state.submitting ? null : _submit,
                          child: state.submitting
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(l10n.signIn),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.authDemoHint,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: theme.colorScheme.outline),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            ),
            ),
          ],
        ),
      ),
    );
  }

  /// A rejected sign-in is a 401 (or the API's credential code); anything else
  /// is the server being unreachable or unhappy, which is a different message.
  bool _isCredentialError(ApiException error) =>
      error.statusCode == 401 || error.code == 'INVALID_CREDENTIALS';
}
