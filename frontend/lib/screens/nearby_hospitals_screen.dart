import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/nearby_care_map.dart';

class NearbyHospitalsScreen extends StatelessWidget {
  const NearbyHospitalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Nearby Hospitals'),
      ),
      body: const SafeArea(
        child: SingleChildScrollView(
          physics: BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: NearbyCareMapSection(
            initiallyExpanded: true,
            showViewAllButton: false,
            title: 'Hospitals near you',
            subtitle: 'Real-time hospital locations based on your GPS',
          ),
        ),
      ),
    );
  }
}
