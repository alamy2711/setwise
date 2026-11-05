import 'package:flutter/material.dart';

import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'recovery_format.dart';

/// Five faces for energy 1 (drained) to 5 (great). Tapping the chosen one again clears it.
class EnergyFaces extends StatelessWidget {
  const EnergyFaces({super.key, required this.value, required this.onSelect});

  final int? value;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    return Row(
      children: [
        for (var e = 1; e <= 5; e++) ...[
          if (e > 1) const SizedBox(width: SwSpace.xs + 2),
          Expanded(
            child: SwPressable(
              onTap: () => onSelect(e),
              haptic: SwHaptic.selection,
              selected: value == e,
              borderRadius: SwRadius.mdAll,
              pressedScale: 0.9,
              semanticLabel: l.checkinEnergySemantics(e, energyLabel(e, l)),
              child: AnimatedContainer(
                duration: SwMotion.duration(context, SwMotion.fast),
                height: 52,
                decoration: BoxDecoration(
                  color: value == e ? c.accent : c.raised,
                  borderRadius: SwRadius.mdAll,
                ),
                alignment: Alignment.center,
                child: SwIcon(
                  HomeIcons.energy(e),
                  size: 26,
                  color: value == e ? c.onAccent : (value == null ? c.ink : c.faint),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
