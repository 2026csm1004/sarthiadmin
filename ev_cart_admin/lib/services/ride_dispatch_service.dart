import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/cart_location.dart';
import '../models/ride_request.dart';
import '../utils/campus_locations.dart';

/// Represents a driver/cart option evaluated for a specific ride request.
class DriverCandidate {
  const DriverCandidate({
    required this.cart,
    required this.distanceMeters,
    required this.isAssigned,
  });

  final CartLocation cart;
  final double? distanceMeters;
  final bool isAssigned;

  bool get isDriverMarkedOnline =>
      cart.driverOnline && cart.status.trim().toLowerCase() != 'offline';

  bool get isUnassignedAndAvailable => !isAssigned && isDriverMarkedOnline;

  String get availabilityLabel {
    if (isAssigned) return 'Assigned';
    if (cart.isOnline) return 'Unassigned · Online';
    if (isDriverMarkedOnline) return 'Unassigned';
    return 'Offline';
  }

  String get distanceLabel => CampusLocations.formatDistance(distanceMeters);
}

/// Pure ranking & closest-driver selection logic for ride dispatch.
class RideDispatchHelper {
  static const activeAssignedStatuses = {'accepted', 'arriving', 'in_progress'};

  /// Returns the set of cart IDs currently assigned to active rides.
  static Set<String> assignedCartIds(
    List<RideRequest> rides, {
    String? excludeRideId,
  }) {
    final ids = <String>{};
    for (final ride in rides) {
      if (excludeRideId != null && ride.id == excludeRideId) continue;
      if (!activeAssignedStatuses.contains(ride.status)) continue;
      final cartId = ride.assignedCartId;
      if (cartId != null && cartId.isNotEmpty) {
        ids.add(cartId);
      }
    }
    return ids;
  }

  /// Ranks all carts by availability (unassigned + online first) and distance
  /// to the ride's pickup source location.
  static List<DriverCandidate> rankDriversForRide(
    RideRequest ride,
    List<CartLocation> carts,
    List<RideRequest> allRides,
  ) {
    final pickupCoord = CampusLocations.find(ride.pickup);
    final busyCartIds = assignedCartIds(allRides, excludeRideId: ride.id);

    final candidates = carts.map((cart) {
      final distance = pickupCoord == null
          ? null
          : CampusLocations.distanceInMeters(
              pickupCoord.latitude,
              pickupCoord.longitude,
              cart.latitude,
              cart.longitude,
            );
      return DriverCandidate(
        cart: cart,
        distanceMeters: distance,
        isAssigned: busyCartIds.contains(cart.id),
      );
    }).toList();

    candidates.sort((a, b) {
      final tierCompare = _tier(a).compareTo(_tier(b));
      if (tierCompare != 0) return tierCompare;

      final distA = a.distanceMeters;
      final distB = b.distanceMeters;
      if (distA != null && distB != null) {
        final cmp = distA.compareTo(distB);
        if (cmp != 0) return cmp;
      } else if (distA != null) {
        return -1;
      } else if (distB != null) {
        return 1;
      }
      return a.cart.name.toLowerCase().compareTo(b.cart.name.toLowerCase());
    });

    return candidates;
  }

  /// Returns the closest unassigned available driver, or null if none exist.
  static DriverCandidate? closestUnassignedDriver(
    List<DriverCandidate> ranked,
  ) {
    for (final candidate in ranked) {
      if (candidate.isUnassignedAndAvailable) {
        return candidate;
      }
    }
    return null;
  }

  static int _tier(DriverCandidate c) {
    if (!c.isAssigned && c.cart.isOnline) return 0;
    if (!c.isAssigned && c.isDriverMarkedOnline) return 1;
    if (!c.isAssigned) return 2;
    return 3;
  }
}

/// Firestore service for streaming rides/carts and dispatching ride approvals.
class RideDispatchService {
  RideDispatchService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _customFirestore = firestore,
        _customAuth = auth;

  final FirebaseFirestore? _customFirestore;
  final FirebaseAuth? _customAuth;

  FirebaseFirestore get _firestore =>
      _customFirestore ?? FirebaseFirestore.instance;

  String get _adminEmail {
    if (_customAuth != null) {
      return _customAuth.currentUser?.email ?? 'Admin';
    }
    if (Firebase.apps.isNotEmpty) {
      return FirebaseAuth.instance.currentUser?.email ?? 'Admin';
    }
    return 'Admin';
  }

  Stream<List<RideRequest>> streamRides() {
    return _firestore.collection('rides').snapshots().map((snapshot) {
      final list = snapshot.docs.map(RideRequest.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<CartLocation>> streamCartLocations() {
    return _firestore.collection('locations').snapshots().map((snapshot) {
      return snapshot.docs.map(CartLocation.fromDoc).toList();
    });
  }

  /// Approves a pending ride (or reassigns an active ride) to the chosen driver.
  Future<void> approveAndAssignRide({
    required String rideId,
    required CartLocation driver,
  }) async {
    await _firestore.collection('rides').doc(rideId).update({
      'status': 'accepted',
      'assignedCartId': driver.id,
      'assignedCartName': driver.name,
      'approvedBy': _adminEmail,
      'approvedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Rejects a student ride request so the student app shows a declined notice.
  Future<void> rejectRide({required String rideId}) async {
    await _firestore.collection('rides').doc(rideId).update({
      'status': 'rejected',
      'assignedCartId': null,
      'assignedCartName': null,
      'rejectedBy': _adminEmail,
      'rejectedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
