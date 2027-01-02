import 'package:flutter/material.dart';

import '../core/app_models.dart';
import '../core/app_theme.dart';
import 'service_icon_badge.dart';

class FeaturedServiceCards extends StatelessWidget {
  const FeaturedServiceCards({
    super.key,
    required this.onNurse,
    required this.onBookTest,
  });

  final VoidCallback onNurse;
  final VoidCallback onBookTest;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 430;
        final gap = compact ? 10.0 : 16.0;
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _NurseFeatureCard(onTap: onNurse, compact: compact),
              ),
              SizedBox(width: gap),
              Expanded(
                child: _BloodTestFeatureCard(
                  onBook: onBookTest,
                  compact: compact,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NurseFeatureCard extends StatelessWidget {
  const _NurseFeatureCard({required this.onTap, required this.compact});

  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final pad = compact ? 14.0 : 20.0;
    final iconSize = compact ? 48.0 : 54.0;
    final titleSize = compact ? 17.0 : 22.0;
    final bodySize = compact ? 11.5 : 14.0;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: EdgeInsets.all(pad),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFEDF2F1)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ServiceIconBadge(
                type: ServiceType.nurses,
                size: iconSize,
                radius: 18,
              ),
              SizedBox(height: compact ? 14 : 18),
              Text(
                'Nurses (Aya)',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: titleSize,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Trusted home care & assistance.',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.mutedNavy,
                  fontSize: bodySize,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _BloodTestFeatureCard extends StatelessWidget {
  const _BloodTestFeatureCard({required this.onBook, required this.compact});

  final VoidCallback onBook;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final pad = compact ? 14.0 : 20.0;
    final iconBox = compact ? 48.0 : 54.0;
    final titleSize = compact ? 17.0 : 22.0;
    final bodySize = compact ? 11.5 : 14.0;
    return Container(
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF3E3), Color(0xFFFFFAF4)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFAD8B0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF5941F).withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(' ', style: TextStyle(fontSize: compact ? 1 : 1)),
                ),
              ),
              ServiceIconBadge(
                type: ServiceType.tests,
                size: iconBox,
                radius: 16,
              ),
            ],
          ),
          SizedBox(height: compact ? 10 : 12),
          Text(
            'Medical Tests',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: titleSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Book blood tests, scans and health packages with trusted reports.',
            maxLines: compact ? 4 : 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.mutedNavy,
              fontSize: bodySize,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: compact ? 12 : 16),
          Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('book-test-cta'),
              onTap: onBook,
              borderRadius: BorderRadius.circular(28),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 12 : 18,
                  vertical: compact ? 10 : 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: const Color(0xFFF28A2E),
                    width: 1.8,
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Book Test',
                        style: TextStyle(
                          color: const Color(0xFFF28A2E),
                          fontSize: compact ? 13 : 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: const Color(0xFFF28A2E),
                        size: compact ? 18 : 20,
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
