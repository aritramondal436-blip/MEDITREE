import 'package:flutter/material.dart';

import '../core/app_models.dart';
import '../core/app_state.dart';
import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../widgets/gradient_button.dart';
import 'booking_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  int _segment = 0;

  void _openBooking({Appointment? appointment}) {
    final isTest = appointment?.service == ServiceType.tests;
    final lab = isTest && appointment!.location.trim().isNotEmpty
        ? appointment.location.trim()
        : null;
    Navigator.of(context).push(
      premiumRoute(
        BookingScreen(
          serviceType: appointment?.service ?? ServiceType.doctors,
          title: appointment?.title ?? 'General Consultation',
          subtitle:
              appointment?.subtitle ??
              'Choose a doctor and time that works for you',
          price: appointment?.price ?? 'Rs. 399',
          actionLabel: 'Confirm booking',
          location: isTest ? null : appointment?.location,
          labOptions: lab != null ? [lab] : const [],
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    try {
      await AppScope.of(context).loadAppointments();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _cancel(Appointment appointment) async {
    final state = AppScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Cancel appointment?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        content: Text(
          '${appointment.title} on ${fullDate(appointment.date)} at ${appointment.time} will be cancelled.',
          style: const TextStyle(fontSize: 12, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await state.cancelAppointment(appointment.id);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Appointment cancelled.')));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final upcoming = state.upcomingAppointments;
    final history = state.appointments
        .where(
          (appointment) => appointment.status != AppointmentStatus.upcoming,
        )
        .toList();
    final items = _segment == 0 ? upcoming : history;

    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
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
                          'My Appointments',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Track and manage all your bookings',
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
                          Icons.calendar_month_rounded,
                          color: AppColors.royal,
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
                          onPressed: state.isLoading ? null : () => _refresh(),
                          icon: state.isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.refresh_rounded,
                                  color: AppColors.royal,
                                  size: 20,
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _AppointmentsHero(
                upcoming: upcoming.length,
                completed: history
                    .where(
                      (appointment) =>
                          appointment.status == AppointmentStatus.completed,
                    )
                    .length,
                total: state.appointments.length,
              ),
              const SizedBox(height: 22),
              _SegmentToggle(
                selected: _segment,
                onChanged: (index) => setState(() => _segment = index),
                upcomingCount: upcoming.length,
                historyCount: history.length,
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                _EmptyAppointments(
                  isUpcoming: _segment == 0,
                  onBook: () => _openBooking(),
                )
              else
                ...items.map(
                  (appointment) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _AppointmentCard(
                      appointment: appointment,
                      onCancel: () => _cancel(appointment),
                      onBookAgain: () => _openBooking(appointment: appointment),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppointmentsHero extends StatelessWidget {
  const _AppointmentsHero({
    required this.upcoming,
    required this.completed,
    required this.total,
  });

  final int upcoming;
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.royalDark, AppColors.royal, Color(0xFF2563EB)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.royal.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: -36,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Your care, organised',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$total total',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _HeroStat(value: '$upcoming', label: 'Upcoming'),
                  _DividerLine(),
                  _HeroStat(value: '$completed', label: 'Completed'),
                  _DividerLine(),
                  _HeroStat(value: '24x7', label: 'Support'),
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
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DividerLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      color: Colors.white.withValues(alpha: 0.16),
    );
  }
}

class _SegmentToggle extends StatelessWidget {
  const _SegmentToggle({
    required this.selected,
    required this.onChanged,
    required this.upcomingCount,
    required this.historyCount,
  });

  final int selected;
  final ValueChanged<int> onChanged;
  final int upcomingCount;
  final int historyCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          _SegmentItem(
            label: 'Upcoming',
            count: upcomingCount,
            selected: selected == 0,
            onTap: () => onChanged(0),
          ),
          _SegmentItem(
            label: 'History',
            count: historyCount,
            selected: selected == 1,
            onTap: () => onChanged(1),
          ),
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.royal : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.2)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({
    required this.appointment,
    required this.onCancel,
    required this.onBookAgain,
  });

  final Appointment appointment;
  final VoidCallback onCancel;
  final VoidCallback onBookAgain;

  @override
  Widget build(BuildContext context) {
    final colors = _serviceColors(appointment.service);
    final upcoming = appointment.status == AppointmentStatus.upcoming;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 54,
                decoration: BoxDecoration(
                  color: colors.first.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      shortMonth(appointment.date).toUpperCase(),
                      style: TextStyle(
                        color: colors.first.withValues(alpha: 0.75),
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      dayNumber(appointment.date),
                      style: TextStyle(
                        color: colors.first,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            appointment.title,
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
                        _StatusChip(status: appointment.status),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      appointment.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 11,
                          color: AppColors.subtle,
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            '${appointment.time}  |  ${fullDate(appointment.date)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.subtle,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 12, color: colors.first),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  appointment.visitType != null &&
                          appointment.visitType!.trim().isNotEmpty
                      ? '${appointment.location} • ${appointment.visitType}'
                      : appointment.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                appointment.price,
                style: TextStyle(
                  color: colors.first,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            children: [
              if (upcoming) ...[
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: OutlinedButton(
                      onPressed: onCancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: BorderSide(
                          color: AppColors.danger.withValues(alpha: 0.3),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontSize: 10.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: FilledButton(
                      onPressed: onBookAgain,
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.first,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Reschedule',
                        style: TextStyle(fontSize: 10.5),
                      ),
                    ),
                  ),
                ),
              ] else
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: FilledButton(
                      onPressed: onBookAgain,
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.first.withValues(alpha: 0.1),
                        foregroundColor: colors.first,
                        elevation: 0,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Book again',
                        style: TextStyle(fontSize: 10.5),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final AppointmentStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      AppointmentStatus.upcoming => AppColors.royal,
      AppointmentStatus.completed => AppColors.success,
      AppointmentStatus.cancelled => AppColors.danger,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: color,
          fontSize: 7.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _EmptyAppointments extends StatelessWidget {
  const _EmptyAppointments({required this.isUpcoming, required this.onBook});

  final bool isUpcoming;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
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
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: AppColors.softBlue,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_available_rounded,
              color: AppColors.royal,
              size: 34,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isUpcoming
                ? 'No upcoming appointments'
                : 'No past appointments yet',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isUpcoming
                ? 'Book a doctor, test or home care service to get started.'
                : 'Your completed and cancelled visits will appear here.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10.5,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (isUpcoming) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: 190,
              child: GradientButton(
                label: 'Book appointment',
                icon: Icons.add_rounded,
                height: 46,
                onPressed: onBook,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

List<Color> _serviceColors(ServiceType type) {
  switch (type) {
    case ServiceType.ambulance:
      return const [Color(0xFF2563EB), Color(0xFF60A5FA)];
    case ServiceType.doctors:
      return const [Color(0xFF4F46E5), Color(0xFF818CF8)];
    case ServiceType.hospitals:
      return const [Color(0xFF0EA5E9), Color(0xFF38BDF8)];
    case ServiceType.pharmacy:
      return const [Color(0xFF14B8A6), Color(0xFF5EEAD4)];
    case ServiceType.nurses:
      return const [Color(0xFF8B5CF6), Color(0xFFC4B5FD)];
    case ServiceType.tests:
      return const [Color(0xFFFF8A00), Color(0xFFFFB13B)];
  }
}
