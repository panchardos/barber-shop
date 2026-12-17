import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/barbero.dart';
import '../../domain/entities/pausa.dart';
import '../../injection_container.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/pausas_admin/pausas_admin_bloc.dart';
import '../blocs/pausas_admin/pausas_admin_event.dart';
import '../blocs/pausas_admin/pausas_admin_state.dart';
import '../theme/app_theme.dart';
import '../utils/date_formatters.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/section_title.dart';

class PausasAdminPage extends StatelessWidget {
  const PausasAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<PausasAdminBloc>()..add(const PausasAdminCargadas()),
      child: const _PausasAdminView(),
    );
  }
}

class _PausasAdminView extends StatelessWidget {
  const _PausasAdminView();

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final sesion = authState is AuthAuthenticated ? authState.sesion : null;
    final esBarbero = sesion?.esBarbero ?? false;
    final barberoId = sesion?.barberoId;
    final barberoNombre = sesion?.nombre;

    return BlocListener<PausasAdminBloc, PausasAdminState>(
      listenWhen: (previous, current) =>
          current is PausasAdminLoaded &&
          (current.errorMessage != null || current.successMessage != null),
      listener: (context, state) {
        if (state is! PausasAdminLoaded) return;
        final mensaje = state.errorMessage ?? state.successMessage;
        if (mensaje == null) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensaje)));
        context.read<PausasAdminBloc>().add(
          const PausasAdminMensajeLimpiado(),
        );
      },
      child: BlocBuilder<PausasAdminBloc, PausasAdminState>(
        builder: (context, state) {
          final body = switch (state) {
            PausasAdminInitial() || PausasAdminLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            PausasAdminError(:final message) => _PausasError(
              message: message,
              onRetry: () => context.read<PausasAdminBloc>().add(
                const PausasAdminCargadas(),
              ),
            ),
            PausasAdminLoaded() => _PausasContenido(
              state: state,
              esBarbero: esBarbero,
              barberoId: barberoId,
              barberoNombre: barberoNombre,
            ),
          };
          return AdminScaffold(selected: AdminSection.pausas, body: body);
        },
      ),
    );
  }
}

class _PausasContenido extends StatelessWidget {
  final PausasAdminLoaded state;
  final bool esBarbero;
  final String? barberoId;
  final String? barberoNombre;

  const _PausasContenido({
    required this.state,
    required this.esBarbero,
    required this.barberoId,
    required this.barberoNombre,
  });

  static const _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  List<Pausa> get _pausasVisibles {
    if (esBarbero && barberoId != null) {
      return state.pausas
          .where((pausa) => pausa.barberoId == barberoId)
          .toList();
    }
    return state.pausas;
  }

  Future<void> _abrirFormulario(BuildContext context) async {
    if (esBarbero && barberoId == null) return;
    final data = await showDialog<_PausaFormData>(
      context: context,
      builder: (_) => _PausaFormDialog(
        barberos: state.barberos,
        barberoFijoId: esBarbero ? barberoId : null,
        barberoFijoNombre: esBarbero ? barberoNombre : null,
        permitirGeneral: !esBarbero,
      ),
    );
    if (data == null || !context.mounted) return;
    context.read<PausasAdminBloc>().add(
      PausaAgregada(
        tipo: data.tipo,
        diasSemana: data.diasSemana,
        fechaInicio: data.fechaInicio,
        fechaFin: data.fechaFin,
        todoElDia: data.todoElDia,
        horaInicio: data.horaInicio,
        horaFin: data.horaFin,
        barberoId: data.barberoId,
      ),
    );
  }

  Future<void> _eliminar(BuildContext context, Pausa pausa) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar pausa'),
        content: const Text('¿Querés eliminar esta pausa?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmado == true && context.mounted) {
      context.read<PausasAdminBloc>().add(PausaEliminada(pausa.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pausasVisibles = _pausasVisibles;
    final puedeAgregar = !(esBarbero && barberoId == null);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Pausas'),
          Text(
            esBarbero
                ? 'Solo podés gestionar tus propias pausas. Las pausas generales las administra el administrador.'
                : 'Las pausas generales se aplican a todos los barberos y se suman a las pausas individuales.',
            style: AppTextStyles.muted,
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed:
                !puedeAgregar || state.guardando || state.eliminando
                ? null
                : () => _abrirFormulario(context),
            icon: const Icon(Icons.add),
            label: const Text('AGREGAR PAUSA'),
          ),
          const SizedBox(height: 12),
          if (state.guardando || state.eliminando)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (pausasVisibles.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'No hay pausas configuradas.',
                textAlign: TextAlign.center,
                style: AppTextStyles.muted,
              ),
            )
          else
            ...pausasVisibles.map(
              (pausa) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PausaCard(
                  pausa: pausa,
                  barberos: state.barberos,
                  esBarbero: esBarbero,
                  onDelete: state.eliminando
                      ? null
                      : () => _eliminar(context, pausa),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PausaCard extends StatelessWidget {
  final Pausa pausa;
  final List<Barbero> barberos;
  final bool esBarbero;
  final VoidCallback? onDelete;

  const _PausaCard({
    required this.pausa,
    required this.barberos,
    required this.esBarbero,
    required this.onDelete,
  });

  String _fechaTexto(String? fecha) {
    if (fecha == null) return '-';
    final parsed = DateTime.tryParse(fecha);
    if (parsed == null) return fecha;
    final dia = parsed.day.toString().padLeft(2, '0');
    final mes = parsed.month.toString().padLeft(2, '0');
    return '$dia/$mes/${parsed.year}';
  }

  String _tipoTexto() {
    switch (pausa.tipo) {
      case TipoPausa.semanal:
        if (pausa.diasSemana.length == 7) {
          return 'Semanal: todos los días';
        }
        final dias = pausa.diasSemana.toList()..sort();
        final etiquetas = dias
            .map((dia) => _PausasContenido._dias[dia - 1])
            .join(', ');
        return 'Semanal: $etiquetas';
      case TipoPausa.fecha:
        return 'Fecha específica: ${_fechaTexto(pausa.fechaInicio)}';
      case TipoPausa.rango:
        return 'Rango: ${_fechaTexto(pausa.fechaInicio)} al ${_fechaTexto(pausa.fechaFin)}';
    }
  }

  String _horarioTexto() {
    if (pausa.todoElDia) return 'Todo el día';
    return '${pausa.horaInicio ?? ''} a ${pausa.horaFin ?? ''}';
  }

  String _barberoTexto() {
    if (pausa.barberoId == null) return 'General (todos los barberos)';
    for (final barbero in barberos) {
      if (barbero.id == pausa.barberoId) return 'Barbero: ${barbero.nombre}';
    }
    return 'Barbero: ${pausa.barberoId}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.grisFondo,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.free_breakfast_outlined,
                color: AppColors.negro,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_horarioTexto(), style: AppTextStyles.cardTitle),
                  const SizedBox(height: 4),
                  Text(_tipoTexto(), style: AppTextStyles.muted),
                  const SizedBox(height: 2),
                  if (!esBarbero)
                    Text(_barberoTexto(), style: AppTextStyles.muted),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Eliminar pausa',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, color: AppColors.rojo),
            ),
          ],
        ),
      ),
    );
  }
}

class _PausasError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _PausasError({required this.message, required this.onRetry});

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

class _PausaFormData {
  final TipoPausa tipo;
  final Set<int> diasSemana;
  final String? fechaInicio;
  final String? fechaFin;
  final bool todoElDia;
  final String? horaInicio;
  final String? horaFin;
  final String? barberoId;

  const _PausaFormData({
    required this.tipo,
    required this.diasSemana,
    this.fechaInicio,
    this.fechaFin,
    required this.todoElDia,
    this.horaInicio,
    this.horaFin,
    this.barberoId,
  });
}

class _PausaFormDialog extends StatefulWidget {
  final List<Barbero> barberos;
  final String? barberoFijoId;
  final String? barberoFijoNombre;
  final bool permitirGeneral;

  const _PausaFormDialog({
    required this.barberos,
    this.barberoFijoId,
    this.barberoFijoNombre,
    this.permitirGeneral = true,
  });

  @override
  State<_PausaFormDialog> createState() => _PausaFormDialogState();
}

class _PausaFormDialogState extends State<_PausaFormDialog> {
  static const _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  final _inicioCtrl = TextEditingController();
  final _finCtrl = TextEditingController();
  TipoPausa _tipo = TipoPausa.semanal;
  final Set<int> _diasSeleccionados = {};
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  bool _todoElDia = false;
  String? _barberoId;
  String? _error;

  @override
  void dispose() {
    _inicioCtrl.dispose();
    _finCtrl.dispose();
    super.dispose();
  }

  int? _horaAMinutos(String hora) {
    final partes = hora.split(':');
    if (partes.length != 2) return null;
    final horas = int.tryParse(partes[0]);
    final minutos = int.tryParse(partes[1]);
    if (horas == null || minutos == null) return null;
    return (horas * 60) + minutos;
  }

  String _fechaTexto(DateTime? fecha) {
    if (fecha == null) return 'Elegir fecha';
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year}';
  }

  Future<void> _elegirFecha({required bool esFin}) async {
    final actual = esFin ? _fechaFin : _fechaInicio;
    final fecha = await showDatePicker(
      context: context,
      initialDate: actual ?? DateTime.now(),
      firstDate: DateTime(2025),
      lastDate: DateTime(2035),
    );
    if (fecha == null) return;
    setState(() {
      if (esFin) {
        _fechaFin = fecha;
      } else {
        _fechaInicio = fecha;
      }
      _error = null;
    });
  }

  void _guardar() {
    final esRango = _tipo == TipoPausa.rango;
    final todoElDia = esRango || _todoElDia;
    final inicio = _inicioCtrl.text.trim();
    final fin = _finCtrl.text.trim();

    String? fechaInicio;
    String? fechaFin;
    switch (_tipo) {
      case TipoPausa.semanal:
        if (_diasSeleccionados.isEmpty) {
          setState(() => _error = 'Seleccioná al menos un día.');
          return;
        }
      case TipoPausa.fecha:
        if (_fechaInicio == null) {
          setState(() => _error = 'Elegí una fecha.');
          return;
        }
        fechaInicio = fechaYMD(_fechaInicio!);
        fechaFin = fechaInicio;
      case TipoPausa.rango:
        if (_fechaInicio == null || _fechaFin == null) {
          setState(() => _error = 'Elegí la fecha de inicio y la de fin.');
          return;
        }
        if (_fechaFin!.isBefore(_fechaInicio!)) {
          setState(() {
            _error = 'La fecha de fin no puede ser anterior a la de inicio.';
          });
          return;
        }
        fechaInicio = fechaYMD(_fechaInicio!);
        fechaFin = fechaYMD(_fechaFin!);
    }

    if (!todoElDia) {
      final regex = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
      if (!regex.hasMatch(inicio) || !regex.hasMatch(fin)) {
        setState(() => _error = 'Usá horas con formato HH:MM.');
        return;
      }
      final inicioMin = _horaAMinutos(inicio);
      final finMin = _horaAMinutos(fin);
      if (inicioMin == null || finMin == null || inicioMin >= finMin) {
        setState(() => _error = 'La pausa debe comenzar antes de terminar.');
        return;
      }
    }

    Navigator.pop(
      context,
      _PausaFormData(
        tipo: _tipo,
        diasSemana: _tipo == TipoPausa.semanal
            ? {..._diasSeleccionados}
            : const {},
        fechaInicio: fechaInicio,
        fechaFin: fechaFin,
        todoElDia: todoElDia,
        horaInicio: todoElDia ? null : inicio,
        horaFin: todoElDia ? null : fin,
        barberoId: widget.barberoFijoId ?? _barberoId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final barberosActivos = widget.barberos
        .where((barbero) => barbero.activo)
        .toList();
    final esRango = _tipo == TipoPausa.rango;
    final todoElDia = esRango || _todoElDia;
    return AlertDialog(
      title: const Text('Nueva pausa'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<TipoPausa>(
              initialValue: _tipo,
              decoration: const InputDecoration(
                labelText: 'Tipo de pausa',
                prefixIcon: Icon(Icons.event_repeat),
              ),
              items: const [
                DropdownMenuItem(
                  value: TipoPausa.semanal,
                  child: Text('Semanal (días de la semana)'),
                ),
                DropdownMenuItem(
                  value: TipoPausa.fecha,
                  child: Text('Fecha específica'),
                ),
                DropdownMenuItem(
                  value: TipoPausa.rango,
                  child: Text('Rango de fechas'),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  final tipoAnterior = _tipo;
                  _tipo = value;
                  if (value == TipoPausa.rango) {
                    _todoElDia = true;
                  } else if (tipoAnterior == TipoPausa.rango) {
                    _todoElDia = false;
                  }
                  _error = null;
                });
              },
            ),
            const SizedBox(height: 12),
            if (_tipo == TipoPausa.semanal) ...[
              const Text('Días', style: AppTextStyles.muted),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(_dias.length, (index) {
                  final dia = index + 1;
                  return FilterChip(
                    label: Text(_dias[index]),
                    selected: _diasSeleccionados.contains(dia),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _diasSeleccionados.add(dia);
                        } else {
                          _diasSeleccionados.remove(dia);
                        }
                        _error = null;
                      });
                    },
                  );
                }),
              ),
            ] else if (_tipo == TipoPausa.fecha) ...[
              OutlinedButton.icon(
                onPressed: () => _elegirFecha(esFin: false),
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text('Fecha: ${_fechaTexto(_fechaInicio)}'),
              ),
            ] else ...[
              OutlinedButton.icon(
                onPressed: () => _elegirFecha(esFin: false),
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text('Desde: ${_fechaTexto(_fechaInicio)}'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _elegirFecha(esFin: true),
                icon: const Icon(Icons.event_outlined),
                label: Text('Hasta: ${_fechaTexto(_fechaFin)}'),
              ),
            ],
            if (!esRango) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Todo el día'),
                value: _todoElDia,
                onChanged: (value) {
                  setState(() {
                    _todoElDia = value;
                    _error = null;
                  });
                },
              ),
            ],
            if (!todoElDia) ...[
              TextField(
                controller: _inicioCtrl,
                decoration: const InputDecoration(
                  labelText: 'Inicio (HH:MM)',
                  prefixIcon: Icon(Icons.access_time),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _finCtrl,
                decoration: const InputDecoration(
                  labelText: 'Fin (HH:MM)',
                  prefixIcon: Icon(Icons.more_time),
                ),
              ),
            ],
            if (widget.barberoFijoId != null) ...[
              const SizedBox(height: 12),
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Aplica a',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                child: Text(
                  widget.barberoFijoNombre ?? widget.barberoFijoId!,
                ),
              ),
            ] else if (barberosActivos.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _barberoId,
                decoration: const InputDecoration(
                  labelText: 'Aplica a',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                items: [
                  if (widget.permitirGeneral)
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('General (todos los barberos)'),
                    ),
                  ...barberosActivos.map(
                    (barbero) => DropdownMenuItem<String?>(
                      value: barbero.id,
                      child: Text(barbero.nombre),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _barberoId = value),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.rojo, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
