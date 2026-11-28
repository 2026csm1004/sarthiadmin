import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/cart_location.dart';
import '../models/ride_request.dart';
import '../services/ride_dispatch_service.dart';
import '../widgets/ride_dispatch_card.dart';

const _green = Color(0xFF087F5B);
const _mint = Color(0xFFE7F6EF);
const _ink = Color(0xFF18231F);
const _muted = Color(0xFF7B8983);
const _line = Color(0xFFE7ECE9);
const _pageBackground = Color(0xFFF5F7F6);

enum _RideFilter { all, pending, active, closed }

class CartLocationManagementScreen extends StatelessWidget {
  const CartLocationManagementScreen({super.key});

  @override
  Widget build(BuildContext context) => _AdminFirestoreListScreen(
    title: 'EV cart locations',
    subtitle:
        'Live location and status records; this is not a registered fleet inventory',
    collection: 'locations',
    searchHint: 'Search cart name or status...',
    searchText: (data, id) =>
        '$id ${data['name'] ?? ''} ${data['status'] ?? ''}',
    rowBuilder: (context, doc) {
      final cart = CartLocation.fromDoc(doc);
      final data = doc.data();
      final hasCoordinates =
          data['latitude'] is num && data['longitude'] is num;
      final location = hasCoordinates
          ? '${cart.latitude}, ${cart.longitude}'
          : 'Coordinates unavailable';
      final name = data['name']?.toString();
      final battery = data['batteryLevel'];
      final driverOnline = data['driverOnline'];
      return _RecordCard(
        icon: Icons.electric_car_outlined,
        title: name?.isNotEmpty == true ? name! : 'Cart name unavailable',
        subtitle: 'Location: $location',
        details:
            '${battery is num ? 'Battery: ${battery.toInt()}%' : 'Battery unavailable'} · ${driverOnline is bool ? 'Driver online: ${driverOnline ? 'Yes' : 'No'}' : 'Driver online status unavailable'}${data['updatedAt'] == null ? '' : ' · Updated ${_storedDate(data['updatedAt'])}'}',
        status: data['status']?.toString() ?? 'Status unavailable',
        statusGood: data['status'] is String && cart.isOnline,
      );
    },
  );
}

class RideManagementScreen extends StatefulWidget {
  const RideManagementScreen({super.key, this.dispatchService});

  final RideDispatchService? dispatchService;

  @override
  State<RideManagementScreen> createState() => _RideManagementScreenState();
}

class _RideManagementScreenState extends State<RideManagementScreen> {
  final _searchController = TextEditingController();
  late final RideDispatchService _dispatchService;
  late Stream<List<RideRequest>> _ridesStream;
  late Stream<List<CartLocation>> _cartsStream;
  String _search = '';
  _RideFilter _filter = _RideFilter.all;

  @override
  void initState() {
    super.initState();
    _dispatchService = widget.dispatchService ?? RideDispatchService();
    _ridesStream = _dispatchService.streamRides();
    _cartsStream = _dispatchService.streamCartLocations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _ridesStream = _dispatchService.streamRides();
      _cartsStream = _dispatchService.streamCartLocations();
    });
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFFC92A2A) : _green,
      ),
    );
  }

  bool _matchesFilter(RideRequest ride) {
    switch (_filter) {
      case _RideFilter.all:
        return true;
      case _RideFilter.pending:
        return ride.status == 'pending';
      case _RideFilter.active:
        return ride.status == 'accepted' ||
            ride.status == 'arriving' ||
            ride.status == 'in_progress';
      case _RideFilter.closed:
        return ride.status == 'completed' ||
            ride.status == 'rejected' ||
            ride.status == 'cancelled';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBackground,
      body: Column(
        children: [
          _ScreenTopBar(title: 'Rides & bookings', onRefresh: _refresh),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'RIDES & DISPATCH',
                        style: TextStyle(
                          color: _green,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'Rides & bookings',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Review student ride requests, assign the closest unassigned driver (or change in the dropdown), and approve or reject bookings.',
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                      const SizedBox(height: 22),
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(
                          () => _search = value.trim().toLowerCase(),
                        ),
                        decoration: InputDecoration(
                          hintText:
                              'Search student, pickup, drop-off, cart, or status...',
                          prefixIcon: const Icon(Icons.search, color: _muted),
                          suffixIcon: _search.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _search = '');
                                  },
                                  icon: const Icon(Icons.close, color: _muted),
                                ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _line),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _line),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _FilterPill(
                            label: 'All',
                            selected: _filter == _RideFilter.all,
                            onTap: () =>
                                setState(() => _filter = _RideFilter.all),
                          ),
                          _FilterPill(
                            label: 'Pending Approval',
                            selected: _filter == _RideFilter.pending,
                            onTap: () =>
                                setState(() => _filter = _RideFilter.pending),
                          ),
                          _FilterPill(
                            label: 'Assigned / Active',
                            selected: _filter == _RideFilter.active,
                            onTap: () =>
                                setState(() => _filter = _RideFilter.active),
                          ),
                          _FilterPill(
                            label: 'Completed / Rejected',
                            selected: _filter == _RideFilter.closed,
                            onTap: () =>
                                setState(() => _filter = _RideFilter.closed),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      StreamBuilder<List<CartLocation>>(
                        stream: _cartsStream,
                        builder: (context, cartSnap) {
                          final carts = cartSnap.data ?? const <CartLocation>[];
                          return StreamBuilder<List<RideRequest>>(
                            stream: _ridesStream,
                            builder: (context, rideSnap) {
                              if (rideSnap.hasError) {
                                return _ListMessage(
                                  icon: Icons.cloud_off_outlined,
                                  message: _firestoreError(rideSnap.error),
                                );
                              }
                              if (rideSnap.connectionState ==
                                  ConnectionState.waiting) {
                                return const Padding(
                                  padding: EdgeInsets.all(48),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: _green,
                                    ),
                                  ),
                                );
                              }

                              final allRides =
                                  rideSnap.data ?? const <RideRequest>[];
                              final filtered = allRides.where((ride) {
                                if (!_matchesFilter(ride)) return false;
                                if (_search.isEmpty) return true;
                                final haystack =
                                    '${ride.id} ${ride.userName} ${ride.userEmail} ${ride.pickup} ${ride.drop} ${ride.status} ${ride.assignedCartName ?? ''}'
                                        .toLowerCase();
                                return haystack.contains(_search);
                              }).toList();

                              // Keep pending requests at the top so admin sees new bookings first.
                              filtered.sort((a, b) {
                                final aPending = a.status == 'pending' ? 0 : 1;
                                final bPending = b.status == 'pending' ? 0 : 1;
                                if (aPending != bPending) {
                                  return aPending.compareTo(bPending);
                                }
                                return b.createdAt.compareTo(a.createdAt);
                              });

                              if (allRides.isEmpty) {
                                return const _ListMessage(
                                  icon: Icons.inbox_outlined,
                                  message:
                                      'No ride requests found in the rides collection.',
                                );
                              }

                              if (filtered.isEmpty) {
                                return const _ListMessage(
                                  icon: Icons.search_off,
                                  message: 'No ride requests match your filter.',
                                );
                              }

                              return Column(
                                children: filtered.map((ride) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: RideDispatchCard(
                                      key: ValueKey(ride.id),
                                      ride: ride,
                                      carts: carts,
                                      allRides: allRides,
                                      onApprove: (driver) async {
                                        try {
                                          await _dispatchService
                                              .approveAndAssignRide(
                                            rideId: ride.id,
                                            driver: driver,
                                          );
                                          _showSnack(
                                            'Ride approved and assigned to ${driver.name}.',
                                          );
                                        } catch (e) {
                                          _showSnack(
                                            'Failed to approve ride: $e',
                                            isError: true,
                                          );
                                        }
                                      },
                                      onReject: () async {
                                        try {
                                          await _dispatchService.rejectRide(
                                            rideId: ride.id,
                                          );
                                          _showSnack('Ride request rejected.');
                                        } catch (e) {
                                          _showSnack(
                                            'Failed to reject ride: $e',
                                            isError: true,
                                          );
                                        }
                                      },
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _mint : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? _green : _line),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? _green : _ink,
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScreenTopBar extends StatelessWidget {
  const _ScreenTopBar({required this.title, required this.onRefresh});

  final String title;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _line)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back to Dashboard',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back, color: _ink),
          ),
          const SizedBox(width: 8),
          const Text(
            'Workspace  /  ',
            style: TextStyle(color: _muted, fontSize: 13),
          ),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            tooltip: 'Refresh records',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh, color: _green),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _mint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield_outlined, size: 14, color: _green),
                SizedBox(width: 6),
                Text(
                  'Admin Access',
                  style: TextStyle(
                    color: _green,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

typedef _SearchText = String Function(Map<String, dynamic> data, String id);
typedef _RecordBuilder = Widget Function(
  BuildContext context,
  QueryDocumentSnapshot<Map<String, dynamic>> doc,
);

class _AdminFirestoreListScreen extends StatefulWidget {
  const _AdminFirestoreListScreen({
    required this.title,
    required this.subtitle,
    required this.collection,
    required this.searchHint,
    required this.searchText,
    required this.rowBuilder,
  });

  final String title;
  final String subtitle;
  final String collection;
  final String searchHint;
  final _SearchText searchText;
  final _RecordBuilder rowBuilder;

  @override
  State<_AdminFirestoreListScreen> createState() =>
      _AdminFirestoreListScreenState();
}

class _AdminFirestoreListScreenState extends State<_AdminFirestoreListScreen> {
  final _searchController = TextEditingController();
  late Stream<QuerySnapshot<Map<String, dynamic>>> _records;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _records = FirebaseFirestore.instance
        .collection(widget.collection)
        .snapshots();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _records = FirebaseFirestore.instance
          .collection(widget.collection)
          .snapshots();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBackground,
      body: Column(
        children: [
          _ScreenTopBar(title: widget.title, onRefresh: _refresh),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title.toUpperCase(),
                        style: const TextStyle(
                          color: _green,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        widget.title,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.subtitle,
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                      const SizedBox(height: 22),
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(
                          () => _search = value.trim().toLowerCase(),
                        ),
                        decoration: InputDecoration(
                          hintText: widget.searchHint,
                          prefixIcon: const Icon(Icons.search, color: _muted),
                          suffixIcon: _search.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _search = '');
                                  },
                                  icon: const Icon(Icons.close, color: _muted),
                                ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _line),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _line),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: _records,
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return _ListMessage(
                              icon: Icons.cloud_off_outlined,
                              message: _firestoreError(snapshot.error),
                            );
                          }
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Padding(
                              padding: EdgeInsets.all(48),
                              child: Center(
                                child: CircularProgressIndicator(color: _green),
                              ),
                            );
                          }
                          final docs = snapshot.data?.docs ?? [];
                          final filtered = docs
                              .where(
                                (doc) =>
                                    _search.isEmpty ||
                                    widget
                                        .searchText(doc.data(), doc.id)
                                        .toLowerCase()
                                        .contains(_search),
                              )
                              .toList();
                          if (docs.isEmpty) {
                            return const _ListMessage(
                              icon: Icons.inbox_outlined,
                              message:
                                  'No records are available in this collection.',
                            );
                          }
                          if (filtered.isEmpty) {
                            return const _ListMessage(
                              icon: Icons.search_off,
                              message: 'No records match your search.',
                            );
                          }
                          return Column(
                            children: filtered
                                .map(
                                  (doc) => Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: widget.rowBuilder(context, doc),
                                  ),
                                )
                                .toList(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.details,
    required this.status,
    required this.statusGood,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String details;
  final String status;
  final bool statusGood;

  @override
  Widget build(BuildContext context) {
    final statusColor = statusGood ? _green : const Color(0xFFA96508);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06203B2B),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _mint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _green, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.isEmpty ? 'Record' : title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(color: _muted, fontSize: 11),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Text(
                  details,
                  style: const TextStyle(color: _muted, fontSize: 10),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: statusGood ? _mint : const Color(0xFFFFF5DF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              status.isEmpty ? 'Unknown' : status,
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListMessage extends StatelessWidget {
  const _ListMessage({required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(40),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _muted, size: 28),
        const SizedBox(height: 10),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
      ],
    ),
  );
}

String _firestoreError(Object? error) {
  if (error is FirebaseException) {
    if (error.code == 'permission-denied' || error.code == 'unauthenticated') {
      return 'Access denied. Check that Firestore rules allow this admin account to read these records.';
    }
    if (error.code == 'unavailable' ||
        error.code == 'deadline-exceeded' ||
        error.code == 'network-request-failed') {
      return 'Could not reach Firestore. Check the network and try refreshing.';
    }
    return 'Firestore could not load these records (${error.code}).';
  }
  return 'Could not load these records. Try refreshing.';
}

String _formatDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day}/${local.month}/${local.year} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String _storedDate(Object? value) {
  if (value is Timestamp) return _formatDate(value.toDate());
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return _formatDate(parsed);
  }
  return 'timestamp unavailable';
}
