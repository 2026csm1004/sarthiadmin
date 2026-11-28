import 'package:flutter/material.dart';

import '../models/cart_location.dart';
import '../models/ride_request.dart';
import '../services/ride_dispatch_service.dart';

const _green = Color(0xFF087F5B);
const _mint = Color(0xFFE7F6EF);
const _ink = Color(0xFF18231F);
const _muted = Color(0xFF7B8983);
const _line = Color(0xFFE7ECE9);
const _danger = Color(0xFFC92A2A);
const _dangerBg = Color(0xFFFFF0EF);

/// Displays a student EV cart ride request with closest unassigned driver
/// auto-selection, manual driver dropdown override, and Approve / Reject actions.
class RideDispatchCard extends StatefulWidget {
  const RideDispatchCard({
    super.key,
    required this.ride,
    required this.carts,
    required this.allRides,
    required this.onApprove,
    required this.onReject,
    this.compact = false,
  });

  final RideRequest ride;
  final List<CartLocation> carts;
  final List<RideRequest> allRides;
  final Future<void> Function(CartLocation driver) onApprove;
  final Future<void> Function() onReject;
  final bool compact;

  @override
  State<RideDispatchCard> createState() => _RideDispatchCardState();
}

class _RideDispatchCardState extends State<RideDispatchCard> {
  String? _manualCartId;
  bool _isSubmitting = false;

  Future<void> _handleApprove(CartLocation driver) async {
    setState(() => _isSubmitting = true);
    try {
      await widget.onApprove(driver);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleReject() async {
    setState(() => _isSubmitting = true);
    try {
      await widget.onReject();
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ride = widget.ride;
    final ranked = RideDispatchHelper.rankDriversForRide(
      ride,
      widget.carts,
      widget.allRides,
    );
    final closestUnassigned = RideDispatchHelper.closestUnassignedDriver(ranked);

    final isPending = ride.status == 'pending';
    final isAccepted = ride.status == 'accepted';
    final canManageDispatch = isPending || isAccepted;

    // Determine effective selected cart ID in dropdown:
    // 1. Admin's manual selection if that cart still exists
    // 2. For pending rides, auto-select closest unassigned driver
    // 3. For accepted rides, select currently assigned driver (or closest unassigned)
    String? effectiveCartId;
    if (_manualCartId != null &&
        ranked.any((c) => c.cart.id == _manualCartId)) {
      effectiveCartId = _manualCartId;
    } else if (isAccepted &&
        ride.assignedCartId != null &&
        ranked.any((c) => c.cart.id == ride.assignedCartId)) {
      effectiveCartId = ride.assignedCartId;
    } else {
      effectiveCartId = closestUnassigned?.cart.id;
    }

    DriverCandidate? selectedCandidate;
    if (effectiveCartId != null) {
      for (final c in ranked) {
        if (c.cart.id == effectiveCartId) {
          selectedCandidate = c;
          break;
        }
      }
    }

    final assignedDisplay =
        (ride.assignedCartName != null && ride.assignedCartName!.isNotEmpty)
            ? ride.assignedCartName!
            : (ride.assignedCartId ?? '');

    return Container(
      padding: EdgeInsets.all(widget.compact ? 14 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: isPending ? const Color(0xFFF3D598) : _line,
          width: isPending ? 1.3 : 1,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06203B2B),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isPending ? const Color(0xFFFFF5DF) : _mint,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.route_outlined,
                  color: isPending ? const Color(0xFFA96508) : _green,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${ride.pickup} → ${ride.drop}',
                      style: TextStyle(
                        color: _ink,
                        fontSize: widget.compact ? 13 : 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${ride.userName}${ride.userEmail.isEmpty ? '' : ' · ${ride.userEmail}'}',
                      style: const TextStyle(color: _muted, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Requested ${_formatDateTime(ride.createdAt)}'
                      '${assignedDisplay.isEmpty ? '' : ' · Assigned: $assignedDisplay'}',
                      style: const TextStyle(color: _muted, fontSize: 10),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _RideStatusBadge(status: ride.status),
            ],
          ),
          if (canManageDispatch) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: _line),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: closestUnassigned != null
                    ? _mint
                    : const Color(0xFFFFF5DF),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                children: [
                  Icon(
                    closestUnassigned != null
                        ? Icons.near_me_rounded
                        : Icons.info_outline,
                    size: 14,
                    color: closestUnassigned != null
                        ? _green
                        : const Color(0xFFA96508),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      closestUnassigned != null
                          ? 'Closest unassigned driver to ${ride.pickup}: ${closestUnassigned.cart.name} (${closestUnassigned.distanceLabel})'
                          : ranked.isEmpty
                              ? 'No drivers found in locations collection'
                              : 'No unassigned online driver found — pick a driver below',
                      style: TextStyle(
                        color: closestUnassigned != null
                            ? _green
                            : const Color(0xFFA96508),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Assign Driver / EV Cart',
                      labelStyle: const TextStyle(fontSize: 11, color: _muted),
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xFFFAFCFA),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _line),
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        isDense: true,
                        value: effectiveCartId,
                        hint: Text(
                          ranked.isEmpty
                              ? 'No drivers available'
                              : 'Select a driver...',
                          style: const TextStyle(fontSize: 12, color: _muted),
                        ),
                        items: ranked.map((candidate) {
                          final isClosest =
                              closestUnassigned?.cart.id == candidate.cart.id;
                          return DropdownMenuItem<String>(
                            value: candidate.cart.id,
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: candidate.isUnassignedAndAvailable
                                        ? _green
                                        : candidate.isAssigned
                                            ? const Color(0xFFA96508)
                                            : _muted,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${candidate.cart.name} · ${candidate.distanceLabel} · ${candidate.availabilityLabel}${isClosest ? ' (Closest)' : ''}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: _ink,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: _isSubmitting
                            ? null
                            : (val) {
                                setState(() => _manualCartId = val);
                              },
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: (_isSubmitting ||
                          selectedCandidate == null ||
                          (isAccepted &&
                              selectedCandidate.cart.id == ride.assignedCartId))
                      ? null
                      : () => _handleApprove(selectedCandidate!.cart),
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          isPending
                              ? Icons.check_circle_outline
                              : Icons.swap_horiz_rounded,
                          size: 16,
                        ),
                  label: Text(
                    isPending ? 'Approve & Assign' : 'Reassign Driver',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _isSubmitting ? null : _handleReject,
                  icon: const Icon(Icons.cancel_outlined, size: 16),
                  label: const Text(
                    'Reject',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _danger,
                    side: const BorderSide(color: Color(0xFFFFD8D8)),
                    backgroundColor: _dangerBg,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RideStatusBadge extends StatelessWidget {
  const _RideStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toLowerCase();
    final Color fg;
    final Color bg;
    switch (normalized) {
      case 'completed':
      case 'accepted':
      case 'arriving':
      case 'in_progress':
        fg = _green;
        bg = _mint;
      case 'rejected':
      case 'cancelled':
        fg = _danger;
        bg = _dangerBg;
      default:
        fg = const Color(0xFFA96508);
        bg = const Color(0xFFFFF5DF);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.isEmpty ? 'Unknown' : status,
        style: TextStyle(
          color: fg,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _formatDateTime(DateTime date) {
  final local = date.toLocal();
  return '${local.day}/${local.month}/${local.year} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}
