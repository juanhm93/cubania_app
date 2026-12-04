import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/cubania_ui.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/student_profile.dart';

/// "Mi perfil": the student's data and current level.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, required this.student});

  final StudentProfile student;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isSigningOut = false;

  Future<void> _refresh() async {
    try {
      await ref.read(authControllerProvider.notifier).refreshProfile();
    } on ApiException catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(exception.message)));
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showConfirmSheet(
      context: context,
      icon: Icons.logout_rounded,
      title: '¿Cerrar sesión?',
      message: 'Para volver a entrar te enviaremos un código a tu correo.',
      confirmLabel: 'Salir',
      cancelLabel: 'Cancelar',
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSigningOut = true);
    await ref.read(authControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.student;
    final level = student.currentLevel;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi perfil'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: _isSigningOut ? null : _confirmSignOut,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: CubaniaColors.gold,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              children: [
                StudentAvatar(name: student.firstName, size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    '¡Hola, ${student.firstName}!',
                    style: CubaniaText.display(34),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _LevelCard(level: level),
            const SizedBox(height: 24),
            Text(
              'TUS DATOS',
              style: CubaniaText.eyebrow.copyWith(color: CubaniaColors.textDim),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    _InfoTile(
                      icon: Icons.person_outline_rounded,
                      label: 'Nombre',
                      value: student.name,
                    ),
                    _InfoTile(
                      icon: Icons.alternate_email_rounded,
                      label: 'Correo',
                      value: student.email,
                    ),
                    _InfoTile(
                      icon: Icons.badge_outlined,
                      label: 'Cédula',
                      value: student.dni,
                    ),
                    _InfoTile(
                      icon: Icons.phone_outlined,
                      label: 'Teléfono',
                      value: student.phone,
                    ),
                    _InfoTile(
                      icon: Icons.cake_outlined,
                      label: 'Cumpleaños',
                      value: student.birthday == null
                          ? null
                          : _formatDate(student.birthday!),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.level});

  final Level? level;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: level == null
            ? const Text(
                'No tienes un curso activo en este momento.',
                style: CubaniaText.lead,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    level!.danceType?.name ?? 'Tu nivel',
                    style: CubaniaText.eyebrow,
                  ),
                  const SizedBox(height: 6),
                  Text(level!.name, style: CubaniaText.display(40)),
                  const SizedBox(height: 10),
                  const LevelChip(label: 'Nivel actual'),
                ],
              ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final missing = value == null || value!.isEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          IconTile(icon: icon),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: CubaniaText.rowSubtitle),
                const SizedBox(height: 2),
                Text(
                  missing ? 'No registrado' : value!,
                  style: missing
                      ? CubaniaText.rowTitle.copyWith(
                          color: CubaniaColors.textDim,
                        )
                      : CubaniaText.rowTitle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
