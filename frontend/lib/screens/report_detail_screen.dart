import 'package:flutter/material.dart';

import '../core/app_models.dart';
import '../core/app_state.dart';
import '../core/app_theme.dart';
import '../widgets/app_chip.dart';
import '../widgets/gradient_button.dart';

class ReportDetailScreen extends StatelessWidget {
  const ReportDetailScreen({super.key, required this.report});

  final MedicalReport report;

  void _download(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Preparing secure PDF for ${report.title}...')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).user;
    final ready = report.isReady;
    final color = ready ? AppColors.teal : AppColors.warning;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        title: const Text('Report details'),
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Secure report link copied to clipboard.'),
                ),
              );
            },
            icon: const Icon(Icons.ios_share_rounded, size: 20),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  color.withValues(alpha: 0.14),
                  color.withValues(alpha: 0.05),
                  Colors.white,
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: color.withValues(alpha: 0.15)),
              boxShadow: AppShadows.card,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        Icons.description_rounded,
                        color: color,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            report.title,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.35,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${report.lab} - ${report.date}',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppChip(
                      label: report.status,
                      color: color,
                      icon: ready
                          ? Icons.check_circle_rounded
                          : Icons.hourglass_top_rounded,
                      dense: true,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _PatientField(label: 'PATIENT', value: user.name),
                      _PatientField(label: 'AGE / SEX', value: '29 / Male'),
                      _PatientField(label: 'BLOOD', value: user.bloodGroup),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _DetailLabel(title: 'Summary'),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.softBlue,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.insights_rounded,
                    color: AppColors.royal,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    report.summary,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _DetailLabel(title: ready ? 'Test results' : 'Processing'),
          const SizedBox(height: 9),
          if (report.parameters.isEmpty)
            _ProcessingCard(report: report)
          else
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppShadows.card,
              ),
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(15, 13, 15, 10),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: Text('PARAMETER', style: _tableHeaderStyle),
                        ),
                        Expanded(
                          flex: 4,
                          child: Text(
                            'RESULT',
                            textAlign: TextAlign.right,
                            style: _tableHeaderStyle,
                          ),
                        ),
                        Expanded(
                          flex: 5,
                          child: Text(
                            'REF. RANGE',
                            textAlign: TextAlign.right,
                            style: _tableHeaderStyle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  ...List.generate(report.parameters.length, (index) {
                    final parameter = report.parameters[index];
                    return Column(
                      children: [
                        _ParameterRow(parameter: parameter),
                        if (index != report.parameters.length - 1)
                          const Divider(indent: 15, endIndent: 15),
                      ],
                    );
                  }),
                ],
              ),
            ),
          const SizedBox(height: 22),
          const _DetailLabel(title: "Doctor's note"),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.medical_services_rounded,
                    color: AppColors.success,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dr. Ananya Sharma',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Values look stable overall. Please continue your current medication and repeat the vitamin panel after 8 weeks.',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 10,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          GradientButton(
            label: ready ? 'Download report' : 'Notify me when ready',
            icon: ready
                ? Icons.download_rounded
                : Icons.notifications_active_rounded,
            onPressed: () => _download(context),
          ),
          const SizedBox(height: 10),
          const Center(
            child: Text(
              'This is a digitally generated report.',
              style: TextStyle(
                color: AppColors.subtle,
                fontSize: 8.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _tableHeaderStyle = TextStyle(
  color: AppColors.subtle,
  fontSize: 7.5,
  fontWeight: FontWeight.w800,
  letterSpacing: 0.5,
);

class _DetailLabel extends StatelessWidget {
  const _DetailLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.ink,
        fontSize: 14,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
    );
  }
}

class _PatientField extends StatelessWidget {
  const _PatientField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.subtle,
              fontSize: 6.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ParameterRow extends StatelessWidget {
  const _ParameterRow({required this.parameter});

  final ReportParameter parameter;

  @override
  Widget build(BuildContext context) {
    final color = switch (parameter.flag) {
      ReportFlag.normal => AppColors.ink,
      ReportFlag.high => AppColors.danger,
      ReportFlag.low => AppColors.warning,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(
              parameter.name,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    parameter.value,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (parameter.flag != ReportFlag.normal) ...[
                  const SizedBox(width: 3),
                  Icon(
                    parameter.flag == ReportFlag.high
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    color: color,
                    size: 11,
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            flex: 5,
            child: Text(
              parameter.reference,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 8.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProcessingCard extends StatelessWidget {
  const _ProcessingCard({required this.report});

  final MedicalReport report;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.hourglass_top_rounded,
              color: AppColors.warning,
              size: 27,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Your report is being processed',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'You will get a notification as soon as the results are verified by our lab.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          const SizedBox(
            width: 150,
            child: LinearProgressIndicator(
              minHeight: 5,
              borderRadius: BorderRadius.all(Radius.circular(10)),
              backgroundColor: AppColors.softBlue,
            ),
          ),
        ],
      ),
    );
  }
}
