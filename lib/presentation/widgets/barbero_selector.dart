import 'package:flutter/material.dart';

import '../../domain/entities/barbero.dart';

class BarberoSelector extends StatelessWidget {
  final List<Barbero> barberos;
  final Barbero? seleccionado;
  final ValueChanged<Barbero?> onChanged;
  final bool permitirCualquiera;

  const BarberoSelector({
    super.key,
    required this.barberos,
    required this.seleccionado,
    required this.onChanged,
    this.permitirCualquiera = true,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (permitirCualquiera)
          ChoiceChip(
            label: const Text('Cualquiera disponible'),
            selected: seleccionado == null,
            onSelected: (_) => onChanged(null),
          ),
        ...barberos.map(
          (barbero) => ChoiceChip(
            label: Text(barbero.nombre),
            selected: seleccionado?.id == barbero.id,
            onSelected: (_) => onChanged(barbero),
          ),
        ),
      ],
    );
  }
}
