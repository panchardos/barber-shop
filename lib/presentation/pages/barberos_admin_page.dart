import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/barbero.dart';
import '../../injection_container.dart';
import '../blocs/barberos_admin/barberos_admin_bloc.dart';
import '../blocs/barberos_admin/barberos_admin_event.dart';
import '../blocs/barberos_admin/barberos_admin_state.dart';
import '../theme/app_theme.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/section_title.dart';

class BarberosAdminPage extends StatelessWidget {
  const BarberosAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<BarberosAdminBloc>()..add(const BarberosAdminCargados()),
      child: const _BarberosAdminView(),
    );
  }
}

class _BarberosAdminView extends StatelessWidget {
  const _BarberosAdminView();

  Future<void> _abrirFormulario(BuildContext context, Barbero? barbero) async {
    final data = await showDialog<_BarberoFormData>(
      context: context,
      builder: (_) => _BarberoFormDialog(barbero: barbero),
    );
    if (data == null || !context.mounted) return;

    final bloc = context.read<BarberosAdminBloc>();
    if (barbero == null) {
      bloc.add(
        BarberoAgregado(
          nombre: data.nombre,
          usuario: data.usuario,
          password: data.password ?? '',
        ),
      );
    } else {
      bloc.add(
        BarberoActualizado(
          id: barbero.id,
          nombre: data.nombre,
          usuario: data.usuario,
          activo: data.activo,
          password: data.password,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<BarberosAdminBloc, BarberosAdminState>(
      listenWhen: (previous, current) =>
          current is BarberosAdminLoaded &&
          (current.errorMessage != null || current.successMessage != null),
      listener: (context, state) {
        if (state is! BarberosAdminLoaded) return;
        final mensaje = state.errorMessage ?? state.successMessage;
        if (mensaje == null) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensaje)));
        context.read<BarberosAdminBloc>().add(
          const BarberosAdminMensajeLimpiado(),
        );
      },
      child: BlocBuilder<BarberosAdminBloc, BarberosAdminState>(
        builder: (context, state) {
          return AdminScaffold(
            selected: AdminSection.barberos,
            body: switch (state) {
              BarberosAdminInitial() || BarberosAdminLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
              BarberosAdminError(:final message) => _BarberosError(
                message: message,
                onRetry: () => context.read<BarberosAdminBloc>().add(
                  const BarberosAdminCargados(),
                ),
              ),
              BarberosAdminLoaded() => _contenido(context, state),
            },
          );
        },
      ),
    );
  }

  Widget _contenido(BuildContext context, BarberosAdminLoaded state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Barberos'),
          const Text(
            'Los barberos inactivos no pueden iniciar sesión ni recibir turnos nuevos.',
            style: AppTextStyles.muted,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: state.guardando
                ? null
                : () => _abrirFormulario(context, null),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('NUEVO BARBERO'),
          ),
          const SizedBox(height: 16),
          if (state.guardando)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (state.barberos.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'No hay barberos cargados.',
                textAlign: TextAlign.center,
                style: AppTextStyles.muted,
              ),
            )
          else
            ...state.barberos.map(
              (barbero) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BarberoCard(
                  barbero: barbero,
                  onEdit: state.guardando
                      ? null
                      : () => _abrirFormulario(context, barbero),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BarberoCard extends StatelessWidget {
  final Barbero barbero;
  final VoidCallback? onEdit;

  const _BarberoCard({required this.barbero, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: AppColors.grisFondo,
              foregroundColor: AppColors.negro,
              child: Icon(Icons.person_outline),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(barbero.nombre, style: AppTextStyles.cardTitle),
                  const SizedBox(height: 4),
                  Text('@${barbero.usuario}', style: AppTextStyles.muted),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: barbero.activo
                          ? AppColors.grisFondo
                          : AppColors.rojo.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      barbero.activo ? 'Activo' : 'Inactivo',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: barbero.activo
                            ? AppColors.negro
                            : AppColors.rojo,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Editar barbero',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarberoFormDialog extends StatefulWidget {
  final Barbero? barbero;

  const _BarberoFormDialog({this.barbero});

  @override
  State<_BarberoFormDialog> createState() => _BarberoFormDialogState();
}

class _BarberoFormDialogState extends State<_BarberoFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _usuarioCtrl;
  final _passwordCtrl = TextEditingController();
  late bool _activo;

  bool get _esEdicion => widget.barbero != null;

  @override
  void initState() {
    super.initState();
    _nombreCtrl = TextEditingController(text: widget.barbero?.nombre ?? '');
    _usuarioCtrl = TextEditingController(text: widget.barbero?.usuario ?? '');
    _activo = widget.barbero?.activo ?? true;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _usuarioCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _BarberoFormData(
        nombre: _nombreCtrl.text.trim(),
        usuario: _usuarioCtrl.text.trim(),
        password: _passwordCtrl.text.isEmpty ? null : _passwordCtrl.text,
        activo: _activo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_esEdicion ? 'Editar barbero' : 'Nuevo barbero'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nombreCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresá el nombre';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _usuarioCtrl,
                decoration: const InputDecoration(labelText: 'Usuario'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresá el usuario';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: _esEdicion
                      ? 'Nueva contraseña (opcional)'
                      : 'Contraseña',
                ),
                validator: (value) {
                  if (!_esEdicion && (value == null || value.isEmpty)) {
                    return 'Ingresá una contraseña';
                  }
                  return null;
                },
              ),
              if (_esEdicion) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('barbero-activo'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Activo'),
                  subtitle: const Text(
                    'Desactivado no puede iniciar sesión ni recibir turnos nuevos.',
                    style: AppTextStyles.muted,
                  ),
                  value: _activo,
                  onChanged: (value) => setState(() => _activo = value),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          onPressed: _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _BarberoFormData {
  final String nombre;
  final String usuario;
  final String? password;
  final bool activo;

  const _BarberoFormData({
    required this.nombre,
    required this.usuario,
    this.password,
    required this.activo,
  });
}

class _BarberosError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _BarberosError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 46, color: AppColors.rojo),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grisTexto),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: onRetry, child: const Text('REINTENTAR')),
          ],
        ),
      ),
    );
  }
}
