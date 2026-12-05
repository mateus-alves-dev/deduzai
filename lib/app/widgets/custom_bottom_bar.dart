import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:flutter/material.dart';

/// Adaptive 4-destination bottom navigation bar for DeduzAí.
///
/// Renders clean hairline-bordered iOS tab items on Apple platforms and a
/// Material 3 [NavigationBar] on Android/other platforms.
class CustomBottomBar extends StatelessWidget {
  const CustomBottomBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const _items = [
    _NavItem(
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
      label: 'Gastos',
    ),
    _NavItem(
      icon: Icons.bar_chart_outlined,
      selectedIcon: Icons.bar_chart_rounded,
      label: 'Resumo',
    ),
    _NavItem(
      icon: Icons.lightbulb_outline,
      selectedIcon: Icons.lightbulb,
      label: 'Dicas',
    ),
    _NavItem(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      label: 'Config',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.deduzaiColors;
    final isApple = theme.platform == TargetPlatform.iOS ||
        theme.platform == TargetPlatform.macOS;

    if (isApple) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.ledgerSurface,
          border: Border(
            top: BorderSide(color: tokens.ledgerBorder),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 58,
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: _AppleTabItem(
                      item: _items[i],
                      isSelected: selectedIndex == i,
                      activeColor: colorScheme.primary,
                      inactiveColor: colorScheme.onSurfaceVariant,
                      onTap: () => onDestinationSelected(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: tokens.ledgerBorder),
        ),
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onDestinationSelected,
        backgroundColor: tokens.ledgerSurface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer,
        elevation: 0,
        height: 68,
        destinations: _items
            .map(
              (item) => NavigationDestination(
                icon: Icon(item.icon, color: colorScheme.onSurfaceVariant),
                selectedIcon: Icon(
                  item.selectedIcon,
                  color: colorScheme.primary,
                ),
                label: item.label,
              ),
            )
            .toList(),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class _AppleTabItem extends StatelessWidget {
  const _AppleTabItem({
    required this.item,
    required this.isSelected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final _NavItem item;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? activeColor : inactiveColor;
    return Semantics(
      selected: isSelected,
      button: true,
      label: item.label,
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        child: SizedBox(
          height: 56,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected ? item.selectedIcon : item.icon,
                color: color,
                size: 24,
              ),
              const SizedBox(height: 3),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelMedium.copyWith(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
