import 'package:flutter/material.dart';

import '../core/app_models.dart';
import '../core/app_state.dart';
import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/marketplace_models.dart';
import '../state/marketplace_controller.dart';
import '../widgets/section_header.dart';
import '../widgets/service_icon_badge.dart';

enum _HistoryFilter { all, appointments, orders, ambulance, reports }

enum _HistoryKind { appointment, order, ambulance, report }

class _HistoryEntry {
  const _HistoryEntry({
    required this.id,
    required this.kind,
    required this.sortDate,
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.status,
    required this.statusColor,
    required this.icon,
    required this.color,
    this.serviceType,
    this.amount,
  });

  final String id;
  final _HistoryKind kind;
  final DateTime sortDate;
  final String title;
  final String subtitle;
  final String meta;
  final String status;
  final Color statusColor;
  final IconData icon;
  final Color color;
  final ServiceType? serviceType;
  final String? amount;
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;
  bool _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing) return;
    final state = AppScope.of(context);
    final marketplace = MarketplaceScope.maybeOf(context);
    setState(() => _refreshing = true);
    try {
      await state.loadAll();
    } catch (_) {
      // Errors are surfaced through AppState.errorMessage in the shell.
    }
    try {
      await marketplace?.loadMyOrders();
    } catch (_) {
      // Marketplace orders stay at their last known state.
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final marketplace = MarketplaceScope.maybeOf(context);
    final entries = _buildEntries(state, marketplace?.myOrders ?? const []);
    final filtered = switch (_filter) {
      _HistoryFilter.all => entries,
      _HistoryFilter.appointments =>
        entries
            .where((entry) => entry.kind == _HistoryKind.appointment)
            .toList(),
      _HistoryFilter.orders =>
        entries.where((entry) => entry.kind == _HistoryKind.order).toList(),
      _HistoryFilter.ambulance =>
        entries.where((entry) => entry.kind == _HistoryKind.ambulance).toList(),
      _HistoryFilter.reports =>
        entries.where((entry) => entry.kind == _HistoryKind.report).toList(),
    };

    final appointmentCount = entries
        .where((entry) => entry.kind == _HistoryKind.appointment)
        .length;
    final orderCount = entries
        .where((entry) => entry.kind == _HistoryKind.order)
        .length;
    final ambulanceCount = entries
        .where((entry) => entry.kind == _HistoryKind.ambulance)
        .length;
    final reportCount = entries
        .where((entry) => entry.kind == _HistoryKind.report)
        .length;

    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: AppColors.teal,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 116),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My History',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Every appointment, order and request in one place',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: AppShadows.card,
                          ),
                          child: const Icon(
                            Icons.history_rounded,
                            color: AppColors.teal,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: AppShadows.card,
                          ),
                          child: IconButton(
                            onPressed: state.isLoading
                                ? null
                                : () => _refresh(),
                            icon: state.isLoading || _refreshing
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.refresh_rounded,
                                    color: AppColors.teal,
                                    size: 20,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _HistoryHero(
                  total: entries.length,
                  appointments: appointmentCount,
                  orders: orderCount,
                  ambulance: ambulanceCount,
                  reports: reportCount,
                ),
                const SizedBox(height: 22),
                const SectionHeader(
                  title: 'All activity',
                  subtitle: 'Newest first - appointments, orders, ambulance and reports',
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterPill(
                          label: 'All',
                          selected: _filter == _HistoryFilter.all,
                          onTap: () =>
                              setState(() => _filter = _HistoryFilter.all),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterPill(
                          label: 'Appointments',
                          selected: _filter == _HistoryFilter.appointments,
                          onTap: () => setState(
                            () => _filter = _HistoryFilter.appointments,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterPill(
                          label: 'Orders',
                          selected: _filter == _HistoryFilter.orders,
                          activeColor: AppColors.teal,
                          onTap: () =>
                              setState(() => _filter = _HistoryFilter.orders),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterPill(
                          label: 'Ambulance',
                          selected: _filter == _HistoryFilter.ambulance,
                          activeColor: AppColors.danger,
                          onTap: () => setState(
                            () => _filter = _HistoryFilter.ambulance,
                          ),
                        ),
                      ),
                      FilterPill(
                        label: 'Reports',
                        selected: _filter == _HistoryFilter.reports,
                        activeColor: AppColors.teal,
                        onTap: () =>
                            setState(() => _filter = _HistoryFilter.reports),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (filtered.isEmpty)
                  _EmptyHistory(filter: _filter)
                else
                  ...filtered.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _HistoryCard(entry: entry),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

List<_HistoryEntry> _buildEntries(
  AppState state,
  List<OrderItem> marketplaceOrders,
) {
  final entries = <_HistoryEntry>[];

  for (final appointment in state.appointments) {
    final color = _serviceColor(appointment.service);
    entries.add(
      _HistoryEntry(
        id: 'appointment_${appointment.id}',
        kind: _HistoryKind.appointment,
        sortDate: appointment.date,
        title: appointment.title,
        subtitle:
            '${appointment.service.label} appointment - ${appointment.subtitle}',
        meta:
            '${fullDate(appointment.date)} • ${appointment.time}${appointment.location.trim().isEmpty ? '' : ' • ${appointment.location}'}',
        status: appointment.status.label,
        statusColor: switch (appointment.status) {
          AppointmentStatus.upcoming => AppColors.royal,
          AppointmentStatus.completed => AppColors.emerald,
          AppointmentStatus.cancelled => AppColors.danger,
        },
        icon: appointment.service.icon,
        color: color,
        serviceType: appointment.service,
        amount: appointment.price,
      ),
    );
  }

  for (final order in state.medicineOrders) {
    entries.add(
      _HistoryEntry(
        id: 'medicine_order_${order.id}',
        kind: _HistoryKind.order,
        sortDate: order.date,
        title: order.medicineName,
        subtitle:
            'Medicine order - Qty ${order.quantity}${order.id.trim().isEmpty ? '' : ' - #${order.id}'}',
        meta:
            '${_formatDateTime(order.date)}${order.address.trim().isEmpty ? '' : ' • ${order.address}'}',
        status: order.status.label,
        statusColor: switch (order.status) {
          MedicineOrderStatus.delivered => AppColors.emerald,
          MedicineOrderStatus.cancelled => AppColors.danger,
          MedicineOrderStatus.outForDelivery => AppColors.hospitalBlue,
          MedicineOrderStatus.placed => AppColors.warning,
          MedicineOrderStatus.confirmed => AppColors.royal,
          MedicineOrderStatus.packed => AppColors.purple,
        },
        icon: Icons.medication_rounded,
        color: AppColors.pharmacyGreen,
        amount: order.price,
      ),
    );
  }

  for (final order in marketplaceOrders) {
    final status = order.status.trim();
    final normalized = status.toLowerCase();
    final label = order.serviceTitle.trim().isEmpty
        ? order.type
        : order.serviceTitle.trim();
    entries.add(
      _HistoryEntry(
        id: 'marketplace_order_${order.id}',
        kind: _HistoryKind.order,
        sortDate: order.createdAt,
        title: label.isEmpty ? 'Marketplace order' : label,
        subtitle:
            'Marketplace order - ${order.type.isEmpty ? 'service' : order.type}${order.id.trim().isEmpty ? '' : ' - #${order.id}'}',
        meta:
            '${_formatDateTime(order.createdAt)}${order.notes.trim().isEmpty ? '' : ' - ${order.notes.trim()}'}',
        status: _titleCase(status.isEmpty ? 'pending' : status),
        statusColor: switch (normalized) {
          'completed' || 'delivered' => AppColors.emerald,
          'cancelled' || 'rejected' => AppColors.danger,
          'accepted' || 'confirmed' => AppColors.royal,
          'in_progress' || 'in progress' || 'processing' => AppColors.purple,
          _ => AppColors.warning,
        },
        icon: Icons.storefront_rounded,
        color: AppColors.purple,
        amount: order.amount,
      ),
    );
  }

  for (final request in state.ambulanceRequests) {
    entries.add(
      _HistoryEntry(
        id: 'ambulance_${request.id}',
        kind: _HistoryKind.ambulance,
        sortDate: request.createdAt,
        title: 'Ambulance request',
        subtitle:
            'Pickup: ${request.pickupAddress.trim().isEmpty ? 'Not specified' : request.pickupAddress}',
        meta:
            '${_formatDateTime(request.createdAt)}${request.destinationAddress.trim().isEmpty ? '' : ' • Drop: ${request.destinationAddress}'}',
        status: request.status.label,
        statusColor: switch (request.status) {
          AmbulanceRequestStatus.completed => AppColors.emerald,
          AmbulanceRequestStatus.cancelled => AppColors.danger,
          AmbulanceRequestStatus.onTheWay => AppColors.warning,
          AmbulanceRequestStatus.arrived => AppColors.royal,
          AmbulanceRequestStatus.accepted => AppColors.hospitalBlue,
          AmbulanceRequestStatus.requested => AppColors.orange,
        },
        icon: Icons.airport_shuttle_rounded,
        color: AppColors.danger,
      ),
    );
  }

  for (final report in state.reports) {
    entries.add(
      _HistoryEntry(
        id: 'report_${report.id}',
        kind: _HistoryKind.report,
        sortDate: _parseReportDate(report.date) ?? DateTime(1900),
        title: report.title,
        subtitle: '${report.lab} - ${report.category}',
        meta: report.date,
        status: report.status,
        statusColor: report.isReady ? AppColors.emerald : AppColors.warning,
        icon: Icons.description_rounded,
        color: AppColors.teal,
      ),
    );
  }

  entries.sort((a, b) => b.sortDate.compareTo(a.sortDate));
  return entries;
}

Color _serviceColor(ServiceType type) {
  switch (type) {
    case ServiceType.ambulance:
      return AppColors.danger;
    case ServiceType.doctors:
      return AppColors.doctorPurple;
    case ServiceType.hospitals:
      return AppColors.hospitalBlue;
    case ServiceType.pharmacy:
      return AppColors.pharmacyGreen;
    case ServiceType.nurses:
      return AppColors.purple;
    case ServiceType.tests:
      return const Color(0xFFFF8A00);
  }
}

String _titleCase(String value) {
  if (value.isEmpty) return value;
  return value
      .split(RegExp(r'[\s_]+'))
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
      .join(' ');
}

String _formatDateTime(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '${date.day} ${monthShort[date.month - 1]} ${date.year} • $hour:$minute $suffix';
}

DateTime? _parseReportDate(String value) {
  final parts = value.trim().split(RegExp(r'\s+'));
  if (parts.length != 3) return null;
  final day = int.tryParse(parts[0]);
  final month = monthShort.indexOf(parts[1]) + 1;
  final year = int.tryParse(parts[2]);
  if (day == null || month == 0 || year == null) return null;
  return DateTime(year, month, day);
}

class _HistoryHero extends StatelessWidget {
  const _HistoryHero({
    required this.total,
    required this.appointments,
    required this.orders,
    required this.ambulance,
    required this.reports,
  });

  final int total;
  final int appointments;
  final int orders;
  final int ambulance;
  final int reports;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF065F46), Color(0xFF0F9F7A), Color(0xFF34D399)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F9F7A).withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -36,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.history_rounded,
                      color: Colors.white,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your complete care timeline',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$total records saved in one place',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.13),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                        width: 3,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '$total',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _HeroStat(value: '$appointments', label: 'Appointments'),
                  _HeroDivider(),
                  _HeroStat(value: '$orders', label: 'Orders'),
                  _HeroDivider(),
                  _HeroStat(value: '$ambulance', label: 'Ambulance'),
                  _HeroDivider(),
                  _HeroStat(value: '$reports', label: 'Reports'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      color: Colors.white.withValues(alpha: 0.16),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.entry});

  final _HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (entry.serviceType != null)
            ServiceIconBadge(
              type: entry.serviceType!,
              size: 48,
              radius: 15,
              glow: false,
            )
          else
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: entry.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(entry.icon, color: entry.color, size: 22),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        entry.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _HistoryStatusPill(
                      label: entry.status,
                      color: entry.statusColor,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  entry.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.mutedNavy,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.schedule_rounded,
                        size: 11,
                        color: AppColors.subtle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        entry.meta,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.subtle,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
                if (entry.amount != null &&
                    entry.amount!.trim().isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Text(
                    entry.amount!,
                    style: TextStyle(
                      color: entry.color,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryStatusPill extends StatelessWidget {
  const _HistoryStatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 7.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.filter});

  final _HistoryFilter filter;

  @override
  Widget build(BuildContext context) {
    final message = switch (filter) {
      _HistoryFilter.all => 'Book an appointment, order medicines or request an ambulance and it will appear here.',
      _HistoryFilter.appointments =>
        'Your doctor, hospital, nurse and test bookings will appear here.',
      _HistoryFilter.orders =>
        'Your medicine and marketplace orders will appear here.',
      _HistoryFilter.ambulance =>
        'Your ambulance requests and live status will appear here.',
      _HistoryFilter.reports =>
        'Your medical reports will appear here once available.',
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: AppColors.softBlue,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.history_rounded,
              color: AppColors.teal,
              size: 32,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            filter == _HistoryFilter.all
                ? 'No history yet'
                : 'No ${_filterLabel(filter)} yet',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10.5,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

String _filterLabel(_HistoryFilter filter) {
  switch (filter) {
    case _HistoryFilter.all:
      return 'history';
    case _HistoryFilter.appointments:
      return 'appointments';
    case _HistoryFilter.orders:
      return 'orders';
    case _HistoryFilter.ambulance:
      return 'ambulance requests';
    case _HistoryFilter.reports:
      return 'reports';
  }
}
