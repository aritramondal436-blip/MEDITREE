import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_models.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/formatters.dart';

class AmbulanceRequestsScreen extends StatelessWidget {
  const AmbulanceRequestsScreen({super.key});

  Future<void> _call(String number) async {
    final uri = Uri(scheme: 'tel', path: number.replaceAll(' ', ''));
    await launchUrl(uri);
  }

  Future<void> _shareLocation(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  AmbulanceRequestStatus? _nextStatus(AmbulanceRequestStatus status) {
    const flow = [
      AmbulanceRequestStatus.requested,
      AmbulanceRequestStatus.assigned,
      AmbulanceRequestStatus.enRoute,
      AmbulanceRequestStatus.arrived,
      AmbulanceRequestStatus.completed,
    ];
    final index = flow.indexOf(status);
    if (index == -1 || index >= flow.length - 1) return null;
    return flow[index + 1];
  }

  Future<void> _cancel(
    BuildContext context,
    AppState state,
    AmbulanceRequest request,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel ambulance request?'),
        content: Text('Request ${request.id} will be cancelled.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep request'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Cancel request'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      state.updateAmbulanceRequestStatus(
        request.id,
        AmbulanceRequestStatus.cancelled,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final requests = state.ambulanceRequests;

    return Scaffold(
      appBar: AppBar(title: const Text('Ambulance requests')),
      body: requests.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.airport_shuttle_rounded,
                      color: AppColors.subtle,
                      size: 46,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No ambulance requests yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Your live request status will appear here after you request help.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              itemCount: requests.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return OutlinedButton.icon(
                    onPressed: () => _call('108'),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: const Text('Call emergency services (108)'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  );
                }
                final request = requests[index - 1];
                final next = _nextStatus(request.status);
                return Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: AppShadows.card,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              request.id,
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          _StatusChip(status: request.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _DetailRow(
                        icon: Icons.place_outlined,
                        label: 'Pickup',
                        value: request.pickupAddress,
                      ),
                      const SizedBox(height: 6),
                      _DetailRow(
                        icon: Icons.local_hospital_outlined,
                        label: 'Destination',
                        value: request.destinationAddress,
                      ),
                      const SizedBox(height: 6),
                      _DetailRow(
                        icon: Icons.schedule_rounded,
                        label: 'Requested',
                        value:
                            '${fullDate(request.createdAt)} • ${TimeOfDay.fromDateTime(request.createdAt).format(context)}',
                      ),
                      const SizedBox(height: 6),
                      _DetailRow(
                        icon: Icons.person_outline_rounded,
                        label: 'Patient',
                        value: '${request.patientName} • ${request.phone}',
                      ),
                      if (request.locationUrl != null) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: () => _shareLocation(request.locationUrl!),
                            icon: const Icon(Icons.map_outlined, size: 15),
                            label: const Text('Share GPS location'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _RequestTracker(status: request.status),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _call(request.contactNumber),
                              icon: const Icon(Icons.call_rounded, size: 15),
                              label: const Text('Call desk'),
                            ),
                          ),
                          if (next != null) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                onPressed: () => state
                                    .updateAmbulanceRequestStatus(request.id, next),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.royal,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                child: Text(
                                  'Advance: ${next.label}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (request.status != AmbulanceRequestStatus.completed &&
                          request.status != AmbulanceRequestStatus.cancelled) ...[
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => _cancel(context, state, request),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.danger,
                            ),
                            child: const Text('Cancel request'),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.royal, size: 15),
        const SizedBox(width: 8),
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final AmbulanceRequestStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      AmbulanceRequestStatus.requested => const Color(0xFFF59E0B),
      AmbulanceRequestStatus.assigned => AppColors.royal,
      AmbulanceRequestStatus.enRoute => AppColors.danger,
      AmbulanceRequestStatus.arrived => AppColors.success,
      AmbulanceRequestStatus.completed => AppColors.success,
      AmbulanceRequestStatus.cancelled => AppColors.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: color, fontSize: 9.5, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _RequestTracker extends StatelessWidget {
  const _RequestTracker({required this.status});

  final AmbulanceRequestStatus status;

  @override
  Widget build(BuildContext context) {
    if (status == AmbulanceRequestStatus.cancelled) {
      return const Text(
        'This request was cancelled.',
        style: TextStyle(
          color: AppColors.danger,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      );
    }
    const steps = [
      AmbulanceRequestStatus.requested,
      AmbulanceRequestStatus.assigned,
      AmbulanceRequestStatus.enRoute,
      AmbulanceRequestStatus.arrived,
      AmbulanceRequestStatus.completed,
    ];
    final current = steps.indexOf(status);
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: i <= current ? AppColors.royal : AppColors.border,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    i < current ? Icons.check_rounded : Icons.circle,
                    color: Colors.white,
                    size: i < current ? 11 : 5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  steps[i].label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    color: i <= current ? AppColors.ink : AppColors.subtle,
                    fontSize: 7,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (i != steps.length - 1)
            Container(
              width: 10,
              height: 2,
              color: i < current ? AppColors.royal : AppColors.border,
            ),
        ],
      ],
    );
  }
}
