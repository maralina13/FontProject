import 'package:flutter/material.dart';

class SettingsStore extends ChangeNotifier {

  double previewLetterGap = 0;
  double previewSpaceWidth = 16;

  bool showGuides = true;

  void setPreviewLetterGap(double value) {
    previewLetterGap = value;
    notifyListeners();
  }

  void setPreviewSpaceWidth(double value) {
    previewSpaceWidth = value;
    notifyListeners();
  }

  void setShowGuides(bool value) {
    showGuides = value;
    notifyListeners();
  }
}

final settingsStore = SettingsStore();