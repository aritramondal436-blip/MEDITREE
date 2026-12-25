import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_models.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/formatters.dart';

class AmbulanceRequestsScreen extends StatefulWidget {
  const AmbulanceRequestsScreen({super.key});

  @override
  State<AmbulanceRequestsScreen> createState() =>
      _AmbulanceRequestsScreenState();
}

class _AmbulanceRequestsScreenState extends State<AmbulanceRequestsScreen> {
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AppScope.of(context).loadAmbulanceRequests();
    } catch (error) {
      if (mounted) {
        _error = error.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _call(String number) async {
    final uri = Uri(scheme: 'tel', path: number.replaceAll(' ', ''));
    await launchUrl(uri);
  }

  Future<void> _shareLocation(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> _cancel(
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
    if (confirmed != true || !mounted) return;
    try {
      await state.cancelAmbulanceRequest(request.id);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final requests = state.ambulanceRequests;

    return Scaffold(
      appBar: AppBar(title: const Text('Ambulance requests')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: requests.isEmpty
                      ? ListView(
                          children: [
                            SizedBox(
                              height: MediaQuery.sizeOf(context).height * 0.65,
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 32,
                                  ),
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
                              ),
                            ),
                          ],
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
                                label: const Text(
                                  'Call emergency services (108)',
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                  side: const BorderSide(
                                    color: AppColors.danger,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              );
                            }
                            final request = requests[index - 1];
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
                                    value:
                                        '${request.patientName} • ${request.phone}',
                                  ),
                                  if (request.locationUrl != null) ...[
                                    const SizedBox(height: 8),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: OutlinedButton.icon(
                                        onPressed: () => _shareLocation(
                                          request.locationUrl!,
                                        ),
                                        icon: const Icon(
                                          Icons.map_outlined,
                                          size: 15,
                                        ),
                                        label: const Text('Share GPS location'),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  _StatusNote(status: request.status),
                                  if (request.status ==
                                      AmbulanceRequestStatus.requested) ...[
                                    const SizedBox(height: 4),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: () =>
                                            _cancel(state, request),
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
      AmbulanceRequestStatus.cancelled => AppColors.muted,
      _ => AppColors.royal,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _StatusNote extends StatelessWidget {
  const _StatusNote({required this.status});

  final AmbulanceRequestStatus status;

  @override
  Widget build(BuildContext context) {
    final cancelled = status == AmbulanceRequestStatus.cancelled;
    return Text(
      cancelled
          ? 'This request was cancelled.'
          : 'Request received. The dispatch team will contact you shortly.',
      style: TextStyle(
        color: cancelled ? AppColors.danger : AppColors.muted,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
