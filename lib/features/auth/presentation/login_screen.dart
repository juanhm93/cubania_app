import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/cubania_logo.dart';
import '../../../core/widgets/cubania_ui.dart';
import '../application/auth_controller.dart';
import '../domain/student_identifier.dart';
import 'verify_code_screen.dart';

enum IdentifierType { email, dni }

/// Step 1: the student enters their email or cédula and asks for a code.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.initialMessage});

  /// Shown above the form, for example when the session expired.
  final String? initialMessage;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();

  IdentifierType _type = IdentifierType.email;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _errorMessage = widget.initialMessage;
  }

  @override
  void dispose() {
    _identifierController.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final trimmed = value?.trim() ?? '';

    if (trimmed.isEmpty) {
      return _type == IdentifierType.email
          ? 'Ingresa tu correo.'
          : 'Ingresa tu cédula.';
    }

    if (_type == IdentifierType.email && !_emailPattern.hasMatch(trimmed)) {
      return 'Ese correo no parece válido.';
    }

    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    final value = _identifierController.text.trim();
    final identifier = _type == IdentifierType.email
        ? StudentIdentifier.email(value.toLowerCase())
        : StudentIdentifier.dni(value);

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final request = await ref
          .read(authRepositoryProvider)
          .requestCode(identifier);
      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              VerifyCodeScreen(identifier: identifier, codeRequest: request),
        ),
      );
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            exception.fieldErrors[identifier.isEmail ? 'email' : 'dni'] ??
            exception.message;
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _selectType(IdentifierType type) {
    if (_isSubmitting || type == _type) return;
    setState(() {
      _type = type;
      _identifierController.clear();
      _errorMessage = null;
      _formKey.currentState?.reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEmail = _type == IdentifierType.email;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CubaniaLogo(height: 165),
                  const SizedBox(height: 30),
                  Text(
                    'Entra a tu repaso',
                    textAlign: TextAlign.center,
                    style: CubaniaText.display(36),
                  ),
                  const SizedBox(height: 10),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      'Usa el correo o la cédula con que te inscribiste. '
                      'Te enviamos un código a tu correo.',
                      textAlign: TextAlign.center,
                      style: CubaniaText.lead,
                    ),
                  ),
                  const SizedBox(height: 26),
                  _IdentifierToggle(
                    selected: _type,
                    onSelected: _isSubmitting ? null : _selectType,
                  ),
                  const SizedBox(height: 22),
                  Text(
                    isEmail ? 'Correo' : 'Cédula',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: CubaniaColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: const Key('identifierField'),
                    controller: _identifierController,
                    enabled: !_isSubmitting,
                    keyboardType: isEmail
                        ? TextInputType.emailAddress
                        : TextInputType.text,
                    autocorrect: false,
                    textInputAction: TextInputAction.send,
                    autofillHints: isEmail
                        ? const [AutofillHints.email]
                        : const <String>[],
                    style: const TextStyle(fontSize: 16),
                    decoration: InputDecoration(
                      hintText: isEmail ? 'tu@correo.com' : 'V-12345678',
                    ),
                    validator: _validate,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    ErrorBanner(message: _errorMessage!),
                  ],
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    child: _isSubmitting
                        ? const ButtonSpinner()
                        : const Text('Enviarme el código'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Correo" or "Cédula": the selected one is raised, with its icon in gold.
class _IdentifierToggle extends StatelessWidget {
  const _IdentifierToggle({required this.selected, required this.onSelected});

  final IdentifierType selected;
  final ValueChanged<IdentifierType>? onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: CubaniaColors.surface,
        borderRadius: CubaniaRadius.control,
        border: Border.all(color: CubaniaColors.line),
      ),
      child: Row(
        children: [
          _segment(IdentifierType.email, 'Correo', Icons.mail_outline_rounded),
          _segment(IdentifierType.dni, 'Cédula', Icons.badge_outlined),
        ],
      ),
    );
  }

  Widget _segment(IdentifierType type, String label, IconData icon) {
    final isOn = type == selected;
    final onSelected = this.onSelected;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isOn,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSelected == null ? null : () => onSelected(type),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 44,
            decoration: BoxDecoration(
              color: isOn ? CubaniaColors.surfaceHigh : Colors.transparent,
              borderRadius: CubaniaRadius.chip,
              border: Border.all(
                color: isOn ? const Color(0xFF34303B) : Colors.transparent,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: isOn ? CubaniaColors.gold : CubaniaColors.textMuted,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isOn ? CubaniaColors.text : CubaniaColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
