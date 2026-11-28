import 'package:ev_cart_admin/models/cart_location.dart';
import 'package:ev_cart_admin/models/ride_request.dart';
import 'package:ev_cart_admin/services/ride_dispatch_service.dart';
import 'package:ev_cart_admin/utils/campus_locations.dart';
import 'package:ev_cart_admin/widgets/ride_dispatch_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RideDispatchHelper Tests', () {
    final now = DateTime.now();

    final pendingRide = RideRequest(
      id: 'ride-1',
      pickup: 'Satluj Hostel',
      drop: 'J.C. Bose Block',
      userId: 'stu-1',
      userName: 'Aarav',
      status: 'pending',
      createdAt: now,
    );

    final activeRideAssignedToCart1 = RideRequest(
      id: 'ride-2',
      pickup: 'Main Gate',
      drop: 'Nalanda Library',
      userId: 'stu-2',
      userName: 'Meera',
      status: 'in_progress',
      assignedCartId: 'cart-1',
      assignedCartName: 'EV Cart 1',
      createdAt: now.subtract(const Duration(minutes: 3)),
    );

    // Closest to Satluj Hostel (30.96920, 76.46846), but already assigned
    final cart1Assigned = CartLocation(
      id: 'cart-1',
      name: 'EV Cart 1',
      latitude: 30.96921,
      longitude: 76.46846,
      status: 'active',
      driverOnline: true,
      updatedAt: now,
    );

    // Closest unassigned online driver (~150m away at Beas Hostel)
    final cart2ClosestUnassigned = CartLocation(
      id: 'cart-2',
      name: 'EV Cart 2',
      latitude: 30.96905,
      longitude: 76.46692,
      status: 'active',
      driverOnline: true,
      updatedAt: now,
    );

    // Farther unassigned online driver (at Main Gate)
    final cart3FarUnassigned = CartLocation(
      id: 'cart-3',
      name: 'EV Cart 3',
      latitude: 30.97132,
      longitude: 76.47316,
      status: 'active',
      driverOnline: true,
      updatedAt: now,
    );

    // Offline driver right next to Satluj Hostel
    final cart4Offline = CartLocation(
      id: 'cart-4',
      name: 'EV Cart 4',
      latitude: 30.96920,
      longitude: 76.46845,
      status: 'offline',
      driverOnline: false,
      updatedAt: now,
    );

    test('CampusLocations.find resolves exact and case-insensitive names', () {
      expect(CampusLocations.find('Satluj Hostel'), isNotNull);
      expect(CampusLocations.find('  satluj hostel '), isNotNull);
      expect(CampusLocations.find('Unknown Place'), isNull);
    });

    test('selects closest unassigned online driver, skipping assigned and offline carts', () {
      final ranked = RideDispatchHelper.rankDriversForRide(
        pendingRide,
        [cart1Assigned, cart3FarUnassigned, cart4Offline, cart2ClosestUnassigned],
        [pendingRide, activeRideAssignedToCart1],
      );

      final closest = RideDispatchHelper.closestUnassignedDriver(ranked);
      expect(closest, isNotNull);
      expect(closest!.cart.id, 'cart-2');
      expect(ranked.last.cart.id, 'cart-1');
      expect(ranked.last.isAssigned, isTrue);
    });
  });

  group('RideDispatchCard Widget Tests', () {
    testWidgets(
      'auto-selects closest unassigned driver, lets admin change via dropdown, and approves/rejects',
      (tester) async {
        final now = DateTime.now();
        final ride = RideRequest(
          id: 'ride-10',
          pickup: 'Satluj Hostel',
          drop: 'Nalanda Library',
          userId: 'stu-10',
          userName: 'Rohan Sharma',
          userEmail: 'rohan@iitrpr.ac.in',
          status: 'pending',
          createdAt: now,
        );

        final cartNear = CartLocation(
          id: 'cart-near',
          name: 'EV Cart Alpha',
          latitude: 30.96910,
          longitude: 76.46840,
          status: 'active',
          driverOnline: true,
          updatedAt: now,
        );

        final cartFar = CartLocation(
          id: 'cart-far',
          name: 'EV Cart Beta',
          latitude: 30.97130,
          longitude: 76.47310,
          status: 'active',
          driverOnline: true,
          updatedAt: now,
        );

        CartLocation? approvedDriver;
        bool rejected = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: RideDispatchCard(
                  ride: ride,
                  carts: [cartFar, cartNear],
                  allRides: [ride],
                  onApprove: (driver) async {
                    approvedDriver = driver;
                  },
                  onReject: () async {
                    rejected = true;
                  },
                ),
              ),
            ),
          ),
        );

        // Closest unassigned driver is highlighted and pre-selected
        expect(
          find.textContaining('Closest unassigned driver to Satluj Hostel: EV Cart Alpha'),
          findsOneWidget,
        );
        expect(find.textContaining('EV Cart Alpha'), findsWidgets);

        // Admin opens dropdown and switches to EV Cart Beta
        await tester.tap(find.byType(DropdownButton<String>));
        await tester.pumpAndSettle();

        await tester.tap(find.textContaining('EV Cart Beta').last);
        await tester.pumpAndSettle();

        // Approve & Assign passes the dropdown-selected driver
        await tester.tap(find.text('Approve & Assign'));
        await tester.pumpAndSettle();

        expect(approvedDriver?.id, 'cart-far');
        expect(approvedDriver?.name, 'EV Cart Beta');

        // Reject button triggers onReject
        await tester.tap(find.text('Reject'));
        await tester.pumpAndSettle();

        expect(rejected, isTrue);
      },
    );
  });
}
