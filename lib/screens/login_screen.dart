import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../routes.dart';
import '../services/auth_service.dart';
import '../theme/theme.dart';

/// Login screen, implemented from the Figma "Login" design
/// (file neRKyJz313WM7CEdoZdgGl, node 2:10), reusing the tokens in
/// `lib/theme/`.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  /// Runs [action] with both buttons disabled, showing any failure.
  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failure.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleContinue() {
    FocusScope.of(context).unfocus();
    final email = _emailController.text;
    return _run(() async {
      await AuthService.sendCode(email);
      if (!mounted) return;
      unawaited(
        Navigator.of(context).pushNamed(
          AppRoutes.codigoVerificacion,
          arguments: email,
        ),
      );
    });
  }

  Future<void> _handleContinueWithGoogle() =>
      _run(AuthService.signInWithGoogle);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Hero(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg)
                    .copyWith(bottom: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Headlines(),
                    const SizedBox(height: AppSpacing.lg),
                    _EmailInput(controller: _emailController),
                    const SizedBox(height: AppSpacing.lg),
                    _ContinueButton(onPressed: _busy ? null : _handleContinue),
                    const SizedBox(height: AppSpacing.lg),
                    const _OrDivider(),
                    const SizedBox(height: AppSpacing.lg),
                    _GoogleButton(
                      onPressed: _busy ? null : _handleContinueWithGoogle,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Decorative hero: two soft color blobs behind the "FletesFlex" logo mark.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 320,
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(
              left: -40,
              top: -40,
              child: _Blob(size: 260, color: AppColors.heroBlobYellow),
            ),
            Positioned(
              left: 240,
              top: 120,
              child: _Blob(size: 180, color: AppColors.heroBlobGray),
            ),
            const Center(child: _Logo()),
          ],
        ),
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.textPrimary,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: AppShadows.soft,
          ),
          child: SvgPicture.asset(
            'assets/icons/truck.svg',
            width: 36,
            height: 36,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('FletesFlex', style: AppTypography.logo),
      ],
    );
  }
}

class _Headlines extends StatelessWidget {
  const _Headlines();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Mudate sin estrés', style: AppTypography.headline),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Ingresá tu email para recibir cotizaciones al instante en '
          'Argentina.',
          style: AppTypography.subtitle,
        ),
      ],
    );
  }
}

class _EmailInput extends StatelessWidget {
  const _EmailInput({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Email', style: AppTypography.label),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          cursorColor: AppColors.accent,
          style: AppTypography.inputValue,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            hintText: 'nombre@ejemplo.com',
            hintStyle: AppTypography.inputValue
                .copyWith(color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}

class _ContinueButton extends StatelessWidget {
  const _ContinueButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.buttonVertical,
          ),
        ),
        child: const Text('Continuar'),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: _DividerLine()),
        const SizedBox(width: AppSpacing.sm),
        Text('o continuar con', style: AppTypography.caption),
        const SizedBox(width: AppSpacing.sm),
        const Expanded(child: _DividerLine()),
      ],
    );
  }
}

class _DividerLine extends StatelessWidget {
  const _DividerLine();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1.5,
      child: SvgPicture.asset(
        'assets/icons/line.svg',
        fit: BoxFit.fill,
      ),
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.buttonVertical,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              'assets/icons/google.svg',
              width: 20,
              height: 20,
            ),
            const SizedBox(width: AppSpacing.xs),
            const Text('Continuar con Google'),
          ],
        ),
      ),
    );
  }
}
