import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart';
import '../../database/content_db/content_dao.dart';
import '../../database/content_db/content_database.dart' show WorldCity;
import '../../../features/prayer/domain/prayer_models.dart';

enum GpsDetectOutcome {
  success,
  serviceDisabled,
  permissionDenied,
  permissionPermanentlyDenied,
  error,
}

class GpsLocationResult {
  const GpsLocationResult({
    required this.outcome,
    this.location,
  });

  final GpsDetectOutcome outcome;
  final ResolvedLocation? location;
}

/// Resolves device GPS coordinates or falls back to the bundled offline city DB.
class LocationService {
  LocationService(this._contentDao);

  final ContentDao _contentDao;

  /// Searches the bundled FTS5 `world_cities` table offline.
  Future<List<WorldCity>> searchCities(String query) {
    return _contentDao.searchCitiesFts(query);
  }

  /// Detects device GPS position and resolves nearest offline city label + timezone.
  Future<GpsLocationResult> detectGpsLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const GpsLocationResult(
          outcome: GpsDetectOutcome.serviceDisabled,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const GpsLocationResult(
            outcome: GpsDetectOutcome.permissionDenied,
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const GpsLocationResult(
          outcome: GpsDetectOutcome.permissionPermanentlyDenied,
        );
      }

      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 10),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }
      if (pos == null) {
        return const GpsLocationResult(outcome: GpsDetectOutcome.error);
      }

      WorldCity? nearest;
      try {
        nearest = await _contentDao.findNearestCity(
          pos.latitude,
          pos.longitude,
        );
      } catch (_) {
        nearest = null;
      }
      final deviceTz = await _safeLocalTimezone();

      final label = nearest != null
          ? '${nearest.nameAscii}, ${nearest.countryCode}'
          : '${pos.latitude.toStringAsFixed(2)}, ${pos.longitude.toStringAsFixed(2)}';

      return GpsLocationResult(
        outcome: GpsDetectOutcome.success,
        location: ResolvedLocation(
          latitude: pos.latitude,
          longitude: pos.longitude,
          timezoneId: deviceTz,
          displayName: label,
          isGps: true,
          cityId: nearest?.id,
        ),
      );
    } catch (_) {
      return const GpsLocationResult(outcome: GpsDetectOutcome.error);
    }
  }

  static Future<String> _safeLocalTimezone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      return info.identifier;
    } catch (_) {
      return 'UTC';
    }
  }
}
