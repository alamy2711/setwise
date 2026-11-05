import 'package:flutter/material.dart';

import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'pressable.dart';
import '../icons/sw_icons.dart';

class SwNavItem {
  const SwNavItem({required this.icon, required this.label});

  final SwIconData icon;
  final String label;
}

/// Bottom navigation. Navigation recedes: inactive items are faint, the active one turns ink and
/// gains a small accent dot (the selector pin).
class SwBottomNav extends StatelessWidget {
  const SwBottomNav({super.key, required this.items, required this.currentIndex, required this.onSelect});

  final List<SwNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final duration = SwMotion.duration(context, SwMotion.base);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: sw.colors.surface,
        border: Border(top: BorderSide(color: sw.colors.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: SwSize.navBar,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: SwPressable(
                    onTap: () => onSelect(i),
                    haptic: SwHaptic.selection,
                    selected: i == currentIndex,
                    semanticLabel: items[i].label,
                    pressedScale: 0.94,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SwIcon(
                          items[i].icon,
                          size: 22,
                          color: i == currentIndex ? sw.colors.ink : sw.colors.faint,
                        ),
                        const SizedBox(height: SwSpace.xs),
                        AnimatedDefaultTextStyle(
                          duration: duration,
                          style: sw.text.caption.copyWith(
                            color: i == currentIndex ? sw.colors.ink : sw.colors.faint,
                            fontVariations: [
                              FontVariation('wght', i == currentIndex ? 620 : 460),
                              const FontVariation('wdth', 100),
                            ],
                          ),
                          child: Text(items[i].label, maxLines: 1),
                        ),
                        const SizedBox(height: SwSpace.xs),
                        AnimatedContainer(
                          duration: duration,
                          curve: SwMotion.emphasized,
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == currentIndex ? sw.colors.accent : const Color(0x00000000),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
