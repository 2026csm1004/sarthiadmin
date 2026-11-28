import 'dart:math' as math;

class CampusCoordinate {
  const CampusCoordinate(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
}

/// Verified IIT Ropar campus stop coordinates matching Sarthi_APP's CampusMapView.
class CampusLocations {
  static const Map<String, CampusCoordinate> stops = {
    'Satluj Hostel': CampusCoordinate(30.969204784595604, 76.46845671595626),
    'Beas Hostel': CampusCoordinate(30.96905470714629, 76.466918963477),
    'Ravi Hostel': CampusCoordinate(30.9669, 76.4699),
    'Chenab Hostel': CampusCoordinate(30.969049347233025, 76.4657500215517),
    'Chintpurni Hostel': CampusCoordinate(30.967393808746436, 76.46853066350704),
    'Shivalik Mess': CampusCoordinate(30.9662, 76.4713),
    'Utility Block': CampusCoordinate(30.9678, 76.4699),
    'Nalanda Library': CampusCoordinate(30.967083205173665, 76.47319568293965),
    'Super Academic Building': CampusCoordinate(30.9674, 76.4744),
    'J.C. Bose Block': CampusCoordinate(30.968849935723348, 76.4747739852841),
    'S. Ramanujan Block': CampusCoordinate(30.9688, 76.4757),
    'M2 Lecture Hall': CampusCoordinate(30.9677, 76.4719),
    'Guest House': CampusCoordinate(30.9713, 76.4771),
    'Main Gate': CampusCoordinate(30.9713209900892, 76.47316043205988),
    'Brahmaputra Boys Hostel': CampusCoordinate(30.96698039823692, 76.46695646963504),
    'Annapurna Mess': CampusCoordinate(30.96711274436866, 76.46785994454856),
    'S. Bhatnagar Block': CampusCoordinate(30.9690164322192, 76.4706036424563),
    'Satish Dhawan Block': CampusCoordinate(30.96887474417408, 76.47173175877887),
    'M. Visvesvaraya Block (Administrative Block)': CampusCoordinate(
      30.96864829094076,
      76.47327428144052,
    ),
  };

  /// Looks up coordinates for a pickup stop name (exact or case-insensitive).
  static CampusCoordinate? find(String stopName) {
    final trimmed = stopName.trim();
    if (trimmed.isEmpty) return null;
    final exact = stops[trimmed];
    if (exact != null) return exact;

    final lower = trimmed.toLowerCase();
    for (final entry in stops.entries) {
      if (entry.key.toLowerCase() == lower) {
        return entry.value;
      }
    }
    return null;
  }

  /// Computes great-circle distance in meters using the Haversine formula.
  static double distanceInMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusMeters = 6371000.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180.0;

  /// Formats meters into a concise human-readable distance label.
  static String formatDistance(double? meters) {
    if (meters == null) return 'Distance N/A';
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }
}
