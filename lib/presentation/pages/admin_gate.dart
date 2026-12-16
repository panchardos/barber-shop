import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../app_routes.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../theme/app_theme.dart';
import 'admin_login_page.dart';

class AdminGate extends StatelessWidget {
  final Widget child;
  final bool soloAdmin;

  const AdminGate({super.key, required this.child, this.soloAdmin = false});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        return switch (state) {
          AuthAuthenticated(:final sesion) when soloAdmin && !sesion.esAdmin =>
            const _AccesoDenegado(),
          AuthAuthenticated() => child,
          AuthUnauthenticated() ||
          AuthError() ||
          AuthLoading() => const AdminLoginPage(),
          AuthInitial() => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
        };
      },
    );
  }
}

class _AccesoDenegado extends StatelessWidget {
  const _AccesoDenegado();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline,
                  size: 46,
                  color: AppColors.grisTexto,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No tenés permisos para esta sección.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.grisTexto),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.of(
                    context,
                  ).pushReplacementNamed(AppRoutes.admin),
                  child: const Text('IR A MI AGENDA'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
