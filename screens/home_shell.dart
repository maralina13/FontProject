import 'package:flutter/material.dart';

import '../widgets/app_scaffold.dart';
import '../widgets/custom_bottom_bar.dart';
import 'create_font_screen.dart';
import 'my_fonts_screen.dart';
import 'preview_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  static const routeName = '/home';

  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      const CreateFontScreen(),
      const PreviewScreen(),
      const MyFontsScreen(),
      const SettingsScreen(),
    ];

    return AppScaffold(
      bottomNavigationBar: CustomBottomBar(
        selectedIndex: selectedIndex,
        onTap: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
      ),
      child: screens[selectedIndex],
    );
  }
}