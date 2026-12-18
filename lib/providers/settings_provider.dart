import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  // Consent flags — every protective layer is opt-in/opt-out, fully transparent.
  bool consentBehavioralAnalysis = true;
  bool consentImageScanning = true;
  bool consentRealtimeStream = true;
  bool consentNotifications = true;

  // Display
  bool autoBlurHighRisk = true;
  bool calmMode = true;
  bool ephemeralMode = true; // discard raw content after analysis
  bool onDeviceFirst = true; // prefer on-device inference

  // Overlay / Accessibility Service
  bool overlayServiceEnabled = false; // reflects whether user intended to enable the service

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    consentBehavioralAnalysis = p.getBool('c_behavioral') ?? true;
    consentImageScanning = p.getBool('c_image') ?? true;
    consentRealtimeStream = p.getBool('c_rt') ?? true;
    consentNotifications = p.getBool('c_notif') ?? true;
    autoBlurHighRisk = p.getBool('d_blur') ?? true;
    calmMode = p.getBool('d_calm') ?? true;
    ephemeralMode = p.getBool('p_ephemeral') ?? true;
    onDeviceFirst = p.getBool('p_onDevice') ?? true;
    overlayServiceEnabled = p.getBool('overlay_enabled') ?? false;
    notifyListeners();
  }

  Future<void> _save(String key, bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, v);
  }

  void setBehavioral(bool v) {
    consentBehavioralAnalysis = v;
    _save('c_behavioral', v);
    notifyListeners();
  }

  void setImageScanning(bool v) {
    consentImageScanning = v;
    _save('c_image', v);
    notifyListeners();
  }

  void setRealtimeStream(bool v) {
    consentRealtimeStream = v;
    _save('c_rt', v);
    notifyListeners();
  }

  void setNotifications(bool v) {
    consentNotifications = v;
    _save('c_notif', v);
    notifyListeners();
  }

  void setAutoBlur(bool v) {
    autoBlurHighRisk = v;
    _save('d_blur', v);
    notifyListeners();
  }

  void setCalmMode(bool v) {
    calmMode = v;
    _save('d_calm', v);
    notifyListeners();
  }

  void setEphemeral(bool v) {
    ephemeralMode = v;
    _save('p_ephemeral', v);
    notifyListeners();
  }

  void setOnDevice(bool v) {
    onDeviceFirst = v;
    _save('p_onDevice', v);
    notifyListeners();
  }

  void setOverlayService(bool v) {
    overlayServiceEnabled = v;
    _save('overlay_enabled', v);
    notifyListeners();
  }
}
