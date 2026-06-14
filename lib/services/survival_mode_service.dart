import 'package:battery_plus/battery_plus.dart';
import '../config/aegis_config.dart';

/// Ultra Survival Mode.
///
/// When battery drops below the threshold, Aegis stretches the rescue window
/// by slowing GPS cycling, compressing packets, and prioritising the cheapest
/// reliable channels. This service just reports the battery state and the
/// derived survival decisions; the orchestrator acts on them.
class SurvivalModeService {
  SurvivalModeService._();
  static final SurvivalModeService instance = SurvivalModeService._();

  final Battery _battery = Battery();

  Future<int?> batteryLevel() async {
    try {
      return await _battery.batteryLevel;
    } catch (_) {
      return null;
    }
  }

  Future<bool> shouldEngageSurvivalMode() async {
    final level = await batteryLevel();
    if (level == null) return false;
    return level <= AegisConfig.survivalModeThreshold;
  }

  /// Location update interval in seconds, adapted to battery state.
  Future<int> locationIntervalSec() async {
    return (await shouldEngageSurvivalMode())
        ? AegisConfig.survivalLocationIntervalSec
        : AegisConfig.normalLocationIntervalSec;
  }
}
