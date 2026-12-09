import 'package:flutter/foundation.dart';

/// Simple in-memory app settings shared across screens.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final AppSettings instance = AppSettings._();

  bool feedbackTatil = true;
  bool textToSpeech = true;
  double tamanhoFonte = 2;

  void setFeedbackTatil(bool v) {
    feedbackTatil = v;
    notifyListeners();
  }

  void setTextToSpeech(bool v) {
    textToSpeech = v;
    notifyListeners();
  }

  void setTamanhoFonte(double v) {
    tamanhoFonte = v;
    notifyListeners();
  }

  /// Maps the 0-4 slider to a text scale factor.
  double get textScaleFactor => 0.85 + (tamanhoFonte * 0.1);
}
