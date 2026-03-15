import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class BottomBarItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const BottomBarItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class CustomBottomBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const CustomBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      BottomBarItemData(
        icon: Icons.edit_outlined,
        activeIcon: Icons.edit,
        label: 'Create',
      ),
      BottomBarItemData(
        icon: Icons.preview_outlined,
        activeIcon: Icons.preview,
        label: 'Preview',
      ),
      BottomBarItemData(
        icon: Icons.folder_outlined,
        activeIcon: Icons.folder,
        label: 'My Fonts',
      ),
      BottomBarItemData(
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings,
        label: 'Settings',
      ),
    ];

    return SafeArea(
      top: false,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.bottomBarBackground,
          border: Border(
            top: BorderSide(
              color: Colors.black.withValues(alpha: 0.06),
            ),
          ),
        ),
        child: Row(
          children: List.generate(items.length, (index) {
            final item = items[index];
            final selected = index == selectedIndex;

            return Expanded(
              child: _BottomBarItem(
                icon: selected ? item.activeIcon : item.icon,
                label: item.label,
                selected: selected,
                onTap: () => onTap(index),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _BottomBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _BottomBarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = AppColors.bottomBarActive;
    final inactiveColor = AppColors.bottomBarInactive;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        height: double.infinity,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.bottomBarActiveBackground
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                size: 22,
                color: selected ? activeColor : inactiveColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}