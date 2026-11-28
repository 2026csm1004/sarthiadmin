import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../auth/admin_auth_service.dart';
import 'bus_management_screens.dart';
import 'bus_schedule_screen.dart';
import 'student_management_screen.dart';

const _green = Color(0xFF087F5B);
const _mint = Color(0xFFE7F6EF);
const _ink = Color(0xFF18231F);
const _muted = Color(0xFF7B8983);
const _line = Color(0xFFE7ECE9);
const _pageBackground = Color(0xFFF5F7F6);

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _firestore = FirebaseFirestore.instance;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late Future<_BusMetrics> _metrics;

  String get _adminEmail => FirebaseAuth.instance.currentUser?.email ?? 'Admin';

  @override
  void initState() {
    super.initState();
    _metrics = _loadMetrics();
  }

  Future<int?> _safeCount(Query<Map<String, dynamic>> query) async {
    try {
      final result = await query.count().get();
      return result.count;
    } catch (_) {
      return null;
    }
  }

  Future<_BusMetrics> _loadMetrics() async {
    final counts = await Future.wait<int?>([
      _safeCount(
        _firestore.collection('users').where('role', isEqualTo: 'student'),
      ),
      _safeCount(
        _firestore.collection('buses').where('isActive', isEqualTo: true),
      ),
      _safeCount(_firestore.collection('tickets')),
      _safeCount(
        _firestore.collection('tickets').where('isUsed', isEqualTo: false),
      ),
    ]);

    return _BusMetrics(
      students: counts[0],
      activeBuses: counts[1],
      totalTickets: counts[2],
      validTickets: counts[3],
    );
  }

  Future<void> _signOut() async {
    await AdminAuthService().signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  void _openStudents() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const StudentManagementScreen()),
    );
  }

  void _openBusSchedules() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const BusScheduleScreen(),
      ),
    );
  }

  void _openBuses() => _openManagementScreen(const BusManagementScreen());

  void _openTickets() => _openManagementScreen(const TicketManagementScreen());

  void _openManagementScreen(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  void _refresh() {
    setState(() => _metrics = _loadMetrics());
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final showSidebar = constraints.maxWidth >= 1000;
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: _pageBackground,
          drawer: showSidebar
              ? null
              : Drawer(
                  backgroundColor: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  child: SafeArea(
                    child: _DashboardSidebar(
                      adminEmail: _adminEmail,
                      onOpenStudents: () {
                        Navigator.of(context).pop();
                        _openStudents();
                      },
                      onOpenBusSchedules: () {
                        Navigator.of(context).pop();
                        _openBusSchedules();
                      },
                      onOpenBuses: () {
                        Navigator.of(context).pop();
                        _openBuses();
                      },
                      onOpenTickets: () {
                        Navigator.of(context).pop();
                        _openTickets();
                      },
                      isDrawer: true,
                      onClose: () => Navigator.of(context).pop(),
                      onSignOut: () {
                        Navigator.of(context).pop();
                        _signOut();
                      },
                    ),
                  ),
                ),
          body: Row(
            children: [
              if (showSidebar)
                _DashboardSidebar(
                  adminEmail: _adminEmail,
                  onOpenStudents: _openStudents,
                  onOpenBusSchedules: _openBusSchedules,
                  onOpenBuses: _openBuses,
                  onOpenTickets: _openTickets,
                ),
              Expanded(
                child: Column(
                  children: [
                    _DashboardTopBar(
                      adminEmail: _adminEmail,
                      onSignOut: _signOut,
                      showMenuButton: !showSidebar,
                      onOpenSidebar: () =>
                          _scaffoldKey.currentState?.openDrawer(),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          showSidebar ? 24 : 16,
                          showSidebar ? 28 : 20,
                          showSidebar ? 24 : 16,
                          36,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1420),
                            child: _DashboardContent(
                              adminEmail: _adminEmail,
                              metrics: _metrics,
                              onRefresh: _refresh,
                              onOpenStudents: _openStudents,
                              onOpenBusSchedules: _openBusSchedules,
                              onOpenBuses: _openBuses,
                              onOpenTickets: _openTickets,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BusMetrics {
  const _BusMetrics({
    required this.students,
    required this.activeBuses,
    required this.totalTickets,
    required this.validTickets,
  });

  final int? students;
  final int? activeBuses;
  final int? totalTickets;
  final int? validTickets;
}

class _DashboardSidebar extends StatelessWidget {
  const _DashboardSidebar({
    required this.adminEmail,
    required this.onOpenStudents,
    required this.onOpenBusSchedules,
    required this.onOpenBuses,
    required this.onOpenTickets,
    this.isDrawer = false,
    this.onClose,
    this.onSignOut,
  });

  final String adminEmail;
  final VoidCallback onOpenStudents;
  final VoidCallback onOpenBusSchedules;
  final VoidCallback onOpenBuses;
  final VoidCallback onOpenTickets;
  final bool isDrawer;
  final VoidCallback? onClose;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: isDrawer ? null : 238,
      decoration: BoxDecoration(
        color: Colors.white,
        border: isDrawer ? null : const Border(right: BorderSide(color: _line)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: constraints.hasBoundedHeight
                  ? BoxConstraints(minHeight: constraints.maxHeight)
                  : const BoxConstraints(),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _green,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.directions_bus_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 11),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SARTHI',
                              style: TextStyle(
                                color: _ink,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'BUS ADMIN',
                              style: TextStyle(
                                color: _muted,
                                fontSize: 9,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        if (isDrawer && onClose != null) ...[
                          const Spacer(),
                          IconButton(
                            tooltip: 'Close menu',
                            icon: const Icon(
                              Icons.close,
                              color: _muted,
                              size: 20,
                            ),
                            onPressed: onClose,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 28),
                    const Padding(
                      padding: EdgeInsets.only(left: 12, bottom: 10),
                      child: Text(
                        'WORKSPACE',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 10,
                          letterSpacing: 1.3,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _SidebarItem(
                      icon: Icons.grid_view_rounded,
                      label: 'Overview',
                      selected: true,
                      onTap: isDrawer ? onClose : null,
                    ),
                    _SidebarItem(
                      icon: Icons.people_outline,
                      label: 'Students',
                      onTap: onOpenStudents,
                    ),
                    _SidebarItem(
                      icon: Icons.calendar_month_outlined,
                      label: 'Bus Schedules',
                      onTap: () {
                        if (isDrawer && onClose != null) onClose!();
                        onOpenBusSchedules();
                      },
                    ),
                    _SidebarItem(
                      icon: Icons.directions_bus_outlined,
                      label: 'Active Buses',
                      onTap: onOpenBuses,
                    ),
                    _SidebarItem(
                      icon: Icons.receipt_long_outlined,
                      label: 'Tickets & Bookings',
                      onTap: onOpenTickets,
                    ),
                    const _SidebarItem(
                      icon: Icons.badge_outlined,
                      label: 'Drivers',
                      unavailable: true,
                    ),
                    const Spacer(),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7FAF8),
                        border: Border.all(color: _line),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'OPERATING AREA',
                            style: TextStyle(
                              color: _muted,
                              fontSize: 9,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 7),
                          Text(
                            'IIT Ropar Campus',
                            style: TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Bus schedules & ticket bookings',
                            style: TextStyle(color: _muted, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: _line),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _AdminAvatar(email: adminEmail, size: 36),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            adminEmail,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        if (onSignOut != null)
                          IconButton(
                            tooltip: 'Sign out',
                            icon: const Icon(
                              Icons.logout,
                              color: _muted,
                              size: 18,
                            ),
                            onPressed: onSignOut,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    this.selected = false,
    this.unavailable = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool unavailable;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? _green : (unavailable ? _muted : _ink);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? _mint : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (unavailable)
                  const Text(
                    'Soon',
                    style: TextStyle(color: _muted, fontSize: 9),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardTopBar extends StatelessWidget {
  const _DashboardTopBar({
    required this.adminEmail,
    required this.onSignOut,
    this.showMenuButton = false,
    this.onOpenSidebar,
  });

  final String adminEmail;
  final VoidCallback onSignOut;
  final bool showMenuButton;
  final VoidCallback? onOpenSidebar;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: EdgeInsets.symmetric(horizontal: showMenuButton ? 12 : 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _line)),
      ),
      child: Row(
        children: [
          if (showMenuButton) ...[
            IconButton(
              tooltip: 'Open navigation menu',
              icon: const Icon(Icons.menu, color: _ink),
              onPressed: onOpenSidebar,
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (MediaQuery.sizeOf(context).width >= 380)
                  const Text('Bus Admin  /  ', style: TextStyle(color: _muted)),
                const Text(
                  'Overview',
                  style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const Spacer(),
          if (MediaQuery.sizeOf(context).width >= 620) ...[
            _AdminAvatar(email: adminEmail, size: 34),
            const SizedBox(width: 9),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: Text(
                adminEmail,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _ink, fontSize: 12),
              ),
            ),
            const SizedBox(width: 12),
          ],
          IconButton(
            tooltip: 'Sign out',
            onPressed: onSignOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.adminEmail,
    required this.metrics,
    required this.onRefresh,
    required this.onOpenStudents,
    required this.onOpenBusSchedules,
    required this.onOpenBuses,
    required this.onOpenTickets,
  });

  final String adminEmail;
  final Future<_BusMetrics> metrics;
  final VoidCallback onRefresh;
  final VoidCallback onOpenStudents;
  final VoidCallback onOpenBusSchedules;
  final VoidCallback onOpenBuses;
  final VoidCallback onOpenTickets;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'BUS TRANSIT OPERATIONS',
                    style: TextStyle(
                      color: _green,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Bus admin dashboard',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Welcome, $adminEmail. Manage bus schedules, active routes, and student tickets.',
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Refresh summary',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 23),
        FutureBuilder<_BusMetrics>(
          future: metrics,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const _MetricsLoading();
            }
            final data = snapshot.data;
            return _MetricsGrid(
              values: [
                _MetricValue(
                  label: 'Student accounts',
                  value: data?.students,
                  hint: 'users with student role',
                  icon: Icons.people_outline,
                ),
                _MetricValue(
                  label: 'Active bus records',
                  value: data?.activeBuses,
                  hint: 'buses marked active',
                  icon: Icons.directions_bus_outlined,
                  tint: const Color(0xFFEDF4FF),
                  iconColor: const Color(0xFF3266BB),
                ),
                _MetricValue(
                  label: 'Total booked tickets',
                  value: data?.totalTickets,
                  hint: 'all records in tickets collection',
                  icon: Icons.receipt_long_outlined,
                  tint: const Color(0xFFFFF5DF),
                  iconColor: const Color(0xFFA96508),
                ),
                _MetricValue(
                  label: 'Valid unused tickets',
                  value: data?.validTickets,
                  hint: 'tickets with isUsed == false',
                  icon: Icons.confirmation_number_outlined,
                  tint: const Color(0xFFF2EDFF),
                  iconColor: const Color(0xFF7C57BD),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        const _OperationsPanels(),
        const SizedBox(height: 22),
        _ManagementSection(
          onOpenStudents: onOpenStudents,
          onOpenBusSchedules: onOpenBusSchedules,
          onOpenBuses: onOpenBuses,
          onOpenTickets: onOpenTickets,
        ),
      ],
    );
  }
}

class _MetricValue {
  const _MetricValue({
    required this.label,
    required this.value,
    required this.hint,
    required this.icon,
    this.tint = _mint,
    this.iconColor = _green,
  });

  final String label;
  final int? value;
  final String hint;
  final IconData icon;
  final Color tint;
  final Color iconColor;
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.values});

  final List<_MetricValue> values;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050
            ? 4
            : constraints.maxWidth >= 560
            ? 2
            : 1;
        const gap = 13.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: values
              .map(
                (value) => SizedBox(
                  width: width,
                  child: _MetricCard(value: value),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.value});

  final _MetricValue value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 142),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B203B2B),
            blurRadius: 22,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  value.label,
                  style: const TextStyle(
                    color: _muted,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
              Container(
                width: 35,
                height: 35,
                decoration: BoxDecoration(
                  color: value.tint,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(value.icon, color: value.iconColor, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value.value?.toString() ?? 'Unavailable',
            style: TextStyle(
              color: value.value == null ? _muted : _ink,
              fontSize: value.value == null ? 17 : 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value.value == null ? 'Could not load this count' : value.hint,
            style: const TextStyle(color: _muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _MetricsLoading extends StatelessWidget {
  const _MetricsLoading();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 142,
      child: Center(child: CircularProgressIndicator(color: _green)),
    );
  }
}

class _OperationsPanels extends StatelessWidget {
  const _OperationsPanels();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const tickets = _RecentTicketsPanel();
        const buses = _ActiveBusesPanel();
        if (constraints.maxWidth < 850) {
          return const Column(
            children: [tickets, SizedBox(height: 14), buses],
          );
        }
        return const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: tickets),
            SizedBox(width: 15),
            Expanded(flex: 2, child: buses),
          ],
        );
      },
    );
  }
}

class _DashboardPanel extends StatelessWidget {
  const _DashboardPanel({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08203B2B),
            blurRadius: 22,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(19, 17, 19, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _line),
          child,
        ],
      ),
    );
  }
}

class _RecentTicketsPanel extends StatelessWidget {
  const _RecentTicketsPanel();

  @override
  Widget build(BuildContext context) {
    final tickets = FirebaseFirestore.instance
        .collection('tickets')
        .orderBy('bookedAt', descending: true)
        .limit(5)
        .snapshots();

    return _DashboardPanel(
      title: 'Recent bus bookings',
      subtitle: 'Latest student tickets from the tickets collection',
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: tickets,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _PanelMessage(
              icon: Icons.info_outline,
              message: 'Recent bus bookings are unavailable.',
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _PanelLoading();
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const _PanelMessage(
              icon: Icons.inbox_outlined,
              message: 'No bus bookings found.',
            );
          }
          return Column(
            children: docs.map((doc) {
              final data = doc.data();
              final busData = data['bus'] is Map<String, dynamic>
                  ? data['bus'] as Map<String, dynamic>
                  : const <String, dynamic>{};
              final route =
                  (data['busRoute'] ?? busData['route'] ?? 'Campus Bus')
                      .toString();
              final name = (data['userName'] ?? 'Student').toString();
              final isUsed = data['isUsed'] == true;
              final status = data['isUsed'] is bool
                  ? (isUsed ? 'Used' : 'Valid')
                  : (data['status']?.toString() ?? 'Unknown');
              return ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 18),
                leading: const CircleAvatar(
                  radius: 17,
                  backgroundColor: _mint,
                  child: Icon(
                    Icons.confirmation_number_outlined,
                    color: _green,
                    size: 17,
                  ),
                ),
                title: Text(
                  route,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
                subtitle: Text(
                  '$name · ${_formatTimestamp(data['bookedAt'])}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
                trailing: _StatusTag(label: status, good: !isUsed),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class _ActiveBusesPanel extends StatelessWidget {
  const _ActiveBusesPanel();

  @override
  Widget build(BuildContext context) {
    final buses = FirebaseFirestore.instance
        .collection('buses')
        .limit(5)
        .snapshots();

    return _DashboardPanel(
      title: 'Bus fleet records',
      subtitle: 'Published trips and live bus records in Firestore',
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: buses,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _PanelMessage(
              icon: Icons.directions_bus_outlined,
              message: 'Bus records are unavailable.',
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _PanelLoading();
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const _PanelMessage(
              icon: Icons.directions_bus_outlined,
              message: 'No bus records found.',
            );
          }
          return Column(
            children: docs.map((doc) {
              final data = doc.data();
              final route = (data['route'] ?? doc.id).toString();
              final departure = (data['departureTime'] ?? 'TBD').toString();
              final available = data['availableSeats'];
              final total = data['totalSeats'];
              final seats = available is num && total is num
                  ? '${available.toInt()}/${total.toInt()} seats'
                  : 'Seats N/A';
              final isActive = data['isActive'] == true;
              return ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 18),
                leading: const CircleAvatar(
                  radius: 17,
                  backgroundColor: _mint,
                  child: Icon(
                    Icons.directions_bus_outlined,
                    color: _green,
                    size: 17,
                  ),
                ),
                title: Text(
                  route,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
                subtitle: Text(
                  '$departure · $seats',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 9),
                ),
                trailing: _StatusTag(
                  label: isActive ? 'Active' : 'Inactive',
                  good: isActive,
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class _PanelLoading extends StatelessWidget {
  const _PanelLoading();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 120,
    child: Center(
      child: CircularProgressIndicator(color: _green, strokeWidth: 2),
    ),
  );
}

class _PanelMessage extends StatelessWidget {
  const _PanelMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 120,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _muted, size: 21),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
          ],
        ),
      ),
    ),
  );
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.label, this.good = false});

  final String label;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final color = good ? _green : const Color(0xFFA96508);
    final background = good ? _mint : const Color(0xFFFFF5DF);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ManagementSection extends StatelessWidget {
  const _ManagementSection({
    required this.onOpenStudents,
    required this.onOpenBusSchedules,
    required this.onOpenBuses,
    required this.onOpenTickets,
  });

  final VoidCallback onOpenStudents;
  final VoidCallback onOpenBusSchedules;
  final VoidCallback onOpenBuses;
  final VoidCallback onOpenTickets;

  @override
  Widget build(BuildContext context) {
    final items = [
      _ManagementItem(
        title: 'Students',
        subtitle: 'View registered student profiles',
        icon: Icons.people_outline,
        available: true,
        onTap: onOpenStudents,
      ),
      _ManagementItem(
        title: 'Bus Schedules',
        subtitle: 'Set and manage daily routes & timetables',
        icon: Icons.calendar_month_outlined,
        available: true,
        onTap: onOpenBusSchedules,
      ),
      _ManagementItem(
        title: 'Active Buses',
        subtitle: 'View live bus routes and seat availability',
        icon: Icons.directions_bus_outlined,
        available: true,
        onTap: onOpenBuses,
      ),
      _ManagementItem(
        title: 'Tickets & Bookings',
        subtitle: 'View booked bus tickets and usage status',
        icon: Icons.receipt_long_outlined,
        available: true,
        onTap: onOpenTickets,
      ),
      const _ManagementItem(
        title: 'Drivers',
        subtitle: 'Driver management is not available yet',
        icon: Icons.badge_outlined,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Management',
          style: TextStyle(
            color: _ink,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Open a bus admin module or see what is planned.',
          style: TextStyle(color: _muted, fontSize: 11),
        ),
        const SizedBox(height: 13),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1050
                ? 3
                : constraints.maxWidth >= 650
                ? 2
                : 1;
            const gap = 12.0;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: items
                  .map(
                    (item) => SizedBox(
                      width: width,
                      child: _ManagementCard(item: item),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _ManagementItem {
  const _ManagementItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.available = false,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool available;
  final VoidCallback? onTap;
}

class _ManagementCard extends StatelessWidget {
  const _ManagementCard({required this.item});

  final _ManagementItem item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 116),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            border: Border.all(color: _line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: item.available ? _mint : const Color(0xFFF3F5F4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  item.icon,
                  color: item.available ? _green : _muted,
                  size: 18,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.subtitle,
                      style: const TextStyle(color: _muted, fontSize: 10),
                    ),
                    if (!item.available) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Not available yet',
                        style: TextStyle(
                          color: _muted,
                          fontWeight: FontWeight.w700,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (item.available)
                const Icon(Icons.arrow_forward, color: _green, size: 17),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminAvatar extends StatelessWidget {
  const _AdminAvatar({required this.email, required this.size});

  final String email;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = email.isNotEmpty ? email[0].toUpperCase() : 'A';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: _mint, shape: BoxShape.circle),
      child: Text(
        initial,
        style: const TextStyle(
          color: _green,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }
}

String _formatTimestamp(Object? value) {
  DateTime? date;
  if (value is Timestamp) {
    date = value.toDate();
  } else if (value is String) {
    date = DateTime.tryParse(value);
  }
  if (date == null) return 'timestamp unavailable';

  final local = date.toLocal();
  final now = DateTime.now();
  final difference = now.difference(local);
  if (difference.inMinutes < 1) return 'just now';
  if (difference.inHours < 1) return '${difference.inMinutes}m ago';
  if (difference.inHours < 24) return '${difference.inHours}h ago';
  return '${local.day}/${local.month}/${local.year}';
}
