import 'package:flutter/foundation.dart';
import '../../models/channel_attempt.dart';

/// Stage controls for the demo. The hidden command center exposes toggles so
/// the presenter can simulate infrastructure failure live and let the
/// audience watch the Communication Resilience Layer cascade down to the next
/// available pathway. None of this exists in a production build — it only
/// shapes the SIMULATED radio channels and lets you fake a connectivity
/// blackout for the REAL ones.
class DemoControls extends ChangeNotifier {
  DemoControls._();
  static final DemoControls instance = DemoControls._();

  /// Force the real channels to "fail" to demonstrate fallthrough, even if
  /// the device actually has internet / signal.
  bool blackoutInternet = false;
  bool blackoutSms = false;

  /// Whether each simulated radio peer/gateway is "in range" right now.
  /// Default: all reachable, so whichever channel the cascade FALLS THROUGH to
  /// actually delivers (the layer only advances when the previous method
  /// fails). Toggle individual ones off to demonstrate deeper fallback.
  final Map<ChannelType, bool> inRange = {
    ChannelType.mesh: true,
    ChannelType.lora: true,
    ChannelType.ultrasonic: true,
    ChannelType.satellite: true,
  };

  bool isInRange(ChannelType t) => inRange[t] ?? false;

  void setBlackoutInternet(bool v) {
    blackoutInternet = v;
    notifyListeners();
  }

  void setBlackoutSms(bool v) {
    blackoutSms = v;
    notifyListeners();
  }

  void setInRange(ChannelType t, bool v) {
    inRange[t] = v;
    notifyListeners();
  }

  /// One-tap "total infrastructure blackout": kill internet + SMS, leave only
  /// satellite reachable. The classic wilderness / disaster-zone demo.
  void simulateTotalBlackout() {
    blackoutInternet = true;
    blackoutSms = true;
    inRange[ChannelType.mesh] = false;
    inRange[ChannelType.lora] = false;
    inRange[ChannelType.ultrasonic] = false;
    inRange[ChannelType.satellite] = true;
    notifyListeners();
  }

  void reset() {
    blackoutInternet = false;
    blackoutSms = false;
    for (final k in inRange.keys) {
      inRange[k] = true;
    }
    notifyListeners();
  }
}
