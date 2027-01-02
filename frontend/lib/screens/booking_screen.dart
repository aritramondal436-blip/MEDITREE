import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_data.dart';
import '../core/app_models.dart';
import '../core/app_state.dart';
import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../services/api_service.dart';
import '../widgets/app_chip.dart';
import '../widgets/gradient_button.dart';
import '../widgets/service_icon_badge.dart';
import '../widgets/nearby_care_map.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    required this.serviceType,
    required this.title,
    required this.subtitle,
    required this.price,
    this.actionLabel = 'Confirm booking',
    this.location,
    this.availableSlots,
    this.initialTime,
    this.serviceRequirementOptions = const [],
    this.initialRequirement,
    this.labOptions = const [],
    this.homeCollectionAvailable = true,
    this.providerName = 'MEDTREE Healthcare Center',
    this.mapQuery = '',
  });

  final ServiceType serviceType;
  final String title;
  final String subtitle;
  final String price;
  final String actionLabel;
  final String? location;
  final List<String>? availableSlots;
  final String? initialTime;
  final List<String> serviceRequirementOptions;
  final String? initialRequirement;
  final List<String> labOptions;
  final bool homeCollectionAvailable;
  final String providerName;
  final String mapQuery;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  int _selectedDate = 1;
  int _selectedTime = 1;
  int _selectedMode = 0;
  int _selectedRequirement = 0;
  int _selectedLab = 0;
  bool _prefilled = false;
  bool _isSubmitting = false;

  List<String> get _timeSlots =>
      (widget.availableSlots != null && widget.availableSlots!.isNotEmpty)
      ? widget.availableSlots!
      : bookingTimeSlots;

  List<String> get _modes {
    switch (widget.serviceType) {
      case ServiceType.ambulance:
        return const ['Emergency now', 'Schedule later'];
      case ServiceType.tests:
        return widget.homeCollectionAvailable
            ? const ['Home Sample Collection', 'Visit Centre']
            : const ['Visit Centre'];
      case ServiceType.pharmacy:
        return const ['Home delivery', 'Store pickup'];
      case ServiceType.nurses:
        return const ['Full day', 'Night shift'];
      case ServiceType.doctors:
      case ServiceType.hospitals:
        return const ['In-clinic', 'Home visit'];
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefilled) return;
    final user = AppScope.of(context).user;
    _nameController.text = user.name;
    _phoneController.text = user.phone;
    _addressController.text = widget.location ?? user.address;
    if (widget.initialTime != null) {
      final idx = _timeSlots.indexOf(widget.initialTime!);
      if (idx >= 0) _selectedTime = idx;
    } else if (_selectedTime >= _timeSlots.length) {
      _selectedTime = 0;
    }
    if (widget.initialRequirement != null) {
      final r = widget.serviceRequirementOptions.indexOf(
        widget.initialRequirement!,
      );
      if (r >= 0) _selectedRequirement = r;
    }
    _prefilled = true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) =>
      (value == null || value.trim().isEmpty)
      ? 'Please enter the patient name'
      : null;

  String? _validatePhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) return 'Enter a valid phone number';
    return null;
  }

  String? _validateAddress(String? value) =>
      (value == null || value.trim().isEmpty)
      ? 'Please enter an address'
      : null;

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmBooking() async {
    if (_isSubmitting) return;

    final validationError =
        _validateName(_nameController.text) ??
        _validatePhone(_phoneController.text) ??
        _validateAddress(_addressController.text);
    if (validationError != null) {
      _formKey.currentState?.validate();
      _showError(validationError);
      return;
    }

    final isTest = widget.serviceType == ServiceType.tests;
    if (_selectedDate < 0 || _selectedDate > 6) {
      _showError('Please select a date');
      return;
    }
    if (_selectedTime < 0 || _selectedTime >= _timeSlots.length) {
      _showError('Please select a time slot');
      return;
    }
    final selectedLab = widget.labOptions.isNotEmpty
        ? widget.labOptions[_selectedLab.clamp(0, widget.labOptions.length - 1)]
        : null;
    final selectedMode = _modes.isNotEmpty
        ? _modes[_selectedMode.clamp(0, _modes.length - 1)]
        : null;
    if (isTest && (selectedLab == null || selectedLab.trim().isEmpty)) {
      _showError('Please select a laboratory');
      return;
    }
    if (isTest && (selectedMode == null || selectedMode.trim().isEmpty)) {
      _showError('Please select a visit type');
      return;
    }

    final state = AppScope.of(context);
    final now = DateTime.now();
    final date = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(Duration(days: _selectedDate));
    final time = _timeSlots[_selectedTime];
    final requirement = widget.serviceRequirementOptions.isNotEmpty
        ? widget.serviceRequirementOptions[_selectedRequirement]
        : null;
    final notes = _notesController.text.trim();
    final Appointment appointment;
    if (isTest) {
      appointment = Appointment(
        id: 'APT-${DateTime.now().millisecondsSinceEpoch}',
        service: widget.serviceType,
        title: widget.title,
        subtitle: widget.subtitle.trim().isEmpty ? '' : widget.subtitle.trim(),
        date: date,
        time: time,
        location: selectedLab!,
        visitType: selectedMode!,
        price: widget.price,
      );
    } else {
      final locationParts = <String>[
        ?selectedMode,
        ?selectedLab == null ? null : 'Lab: $selectedLab',
        _addressController.text.trim(),
        ?requirement == null ? null : 'Need: $requirement',
        if (notes.isNotEmpty) 'Notes: $notes',
      ];
      appointment = Appointment(
        id: 'APT-${DateTime.now().millisecondsSinceEpoch}',
        service: widget.serviceType,
        title: widget.title,
        subtitle: () {
          final parts = <String>[widget.subtitle, ?requirement, ?selectedLab];
          return parts.join(' • ');
        }(),
        date: date,
        time: time,
        location: locationParts.where((e) => e.trim().isNotEmpty).join(' - '),
        price: widget.price,
      );
    }
    setState(() => _isSubmitting = true);
    final Appointment created;
    try {
      created = await state.addAppointment(appointment);
    } catch (error) {
      if (!mounted) return;
      _showError(
        error is ApiException
            ? error.message
            : error.toString().replaceFirst('Exception: ', ''),
      );
      return;
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
    if (!mounted) return;

    if (isTest) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Booking confirmed: ${widget.title} on ${shortWeekday(date)}, '
            '${date.day} ${shortMonth(date)} at $time.',
          ),
        ),
      );
      Navigator.of(context).pop();
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF22C55E), Color(0xFF4ADE80)],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.success.withValues(alpha: 0.3),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Booking confirmed',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '${widget.title} is booked for ${shortWeekday(date)}, '
                '${date.day} ${shortMonth(date)} at ${_timeSlots[_selectedTime]}.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Booking ID  ${created.id}',
                  style: const TextStyle(
                    color: AppColors.royalDark,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              GradientButton(
                label: 'Done',
                height: 48,
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = serviceGradient(widget.serviceType);
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        title: const Text('Booking details'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 18),
            child: Icon(Icons.lock_rounded, color: AppColors.success, size: 17),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _BookingSummary(
              title: widget.title,
              subtitle: widget.subtitle,
              price: widget.price,
              serviceType: widget.serviceType,
              colors: colors,
            ),
            const SizedBox(height: 24),
            const _SectionLabel(title: 'Select date'),
            const SizedBox(height: 10),
            SizedBox(
              height: 74,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: 7,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final date = now.add(Duration(days: index));
                  final selected = index == _selectedDate;
                  return _DatePill(
                    date: date,
                    selected: selected,
                    onTap: () => setState(() => _selectedDate = index),
                  );
                },
              ),
            ),
            const SizedBox(height: 22),
            const _SectionLabel(title: 'Available time slots'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: List.generate(_timeSlots.length, (index) {
                final selected = index == _selectedTime;
                return _ChoicePill(
                  label: _timeSlots[index],
                  selected: selected,
                  onTap: () => setState(() => _selectedTime = index),
                  width: 96,
                );
              }),
            ),
            if (widget.labOptions.isNotEmpty) ...[
              const SizedBox(height: 22),
              const _SectionLabel(title: 'Select laboratory'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: List.generate(widget.labOptions.length, (index) {
                  return _ChoicePill(
                    label: widget.labOptions[index],
                    selected: index == _selectedLab,
                    onTap: () => setState(() => _selectedLab = index),
                  );
                }),
              ),
            ],
            const SizedBox(height: 22),
            const _SectionLabel(title: 'Visit type'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: List.generate(_modes.length, (index) {
                final lockedCentreVisit =
                    widget.serviceType == ServiceType.tests &&
                    !widget.homeCollectionAvailable;
                return _ChoicePill(
                  label: _modes[index],
                  selected: index == _selectedMode,
                  onTap: lockedCentreVisit
                      ? () {}
                      : () => setState(() => _selectedMode = index),
                );
              }),
            ),
            if (widget.serviceType == ServiceType.tests &&
                !widget.homeCollectionAvailable) ...[
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Home sample collection is not available for this test. Please visit the centre.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => openGoogleMaps(
                    widget.mapQuery.isNotEmpty
                        ? widget.mapQuery
                        : widget.providerName,
                    context: context,
                  ),
                  icon: const Icon(Icons.directions_outlined, size: 18),
                  label: const Text('Get directions'),
                ),
              ),
            ],
            if (widget.serviceRequirementOptions.isNotEmpty) ...[
              const SizedBox(height: 22),
              const _SectionLabel(title: 'Service requirements'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: List.generate(
                  widget.serviceRequirementOptions.length,
                  (index) {
                    return _ChoicePill(
                      label: widget.serviceRequirementOptions[index],
                      selected: index == _selectedRequirement,
                      onTap: () => setState(() => _selectedRequirement = index),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 24),
            const _SectionLabel(title: 'Patient details'),
            const SizedBox(height: 10),
            _InputField(
              controller: _nameController,
              label: 'Full name',
              icon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
              validator: _validateName,
            ),
            const SizedBox(height: 12),
            _InputField(
              controller: _phoneController,
              label: 'Phone number',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
              ],
              validator: _validatePhone,
            ),
            const SizedBox(height: 12),
            _InputField(
              controller: _addressController,
              label: widget.serviceType == ServiceType.ambulance
                  ? 'Pickup address'
                  : widget.serviceType == ServiceType.pharmacy
                  ? 'Delivery address'
                  : 'Address',
              icon: Icons.location_on_outlined,
              maxLines: 2,
              textInputAction: TextInputAction.next,
              validator: _validateAddress,
            ),
            const SizedBox(height: 12),
            _InputField(
              controller: _notesController,
              label: 'Notes for the care team (optional)',
              icon: Icons.edit_note_rounded,
              maxLines: 3,
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.softBlue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_user_rounded,
                    color: AppColors.royal,
                    size: 18,
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Your details are encrypted and shared only with your assigned care provider.',
                      style: TextStyle(
                        color: AppColors.royalDark,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.06),
              blurRadius: 24,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: GradientButton(
              label: _isSubmitting ? 'Confirming...' : widget.actionLabel,
              icon: Icons.check_circle_rounded,
              loading: _isSubmitting,
              onPressed: _isSubmitting ? null : () => _confirmBooking(),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookingSummary extends StatelessWidget {
  const _BookingSummary({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.serviceType,
    required this.colors,
  });

  final String title;
  final String subtitle;
  final String price;
  final ServiceType serviceType;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.first.withValues(alpha: 0.12),
            colors.last.withValues(alpha: 0.05),
            Colors.white,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.first.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: [
          ServiceIconBadge(type: serviceType, size: 56, radius: 18),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 7),
                AppChip(
                  label: price,
                  color: colors.first,
                  icon: Icons.payments_outlined,
                  dense: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});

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

class _DatePill extends StatelessWidget {
  const _DatePill({
    required this.date,
    required this.selected,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 56,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.royal, Color(0xFF2563EB)],
                )
              : null,
          color: selected ? null : Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: selected ? Colors.transparent : AppColors.border,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.royal.withValues(alpha: 0.26),
                    blurRadius: 14,
                    offset: const Offset(0, 7),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              shortWeekday(date).toUpperCase(),
              style: TextStyle(
                color: selected
                    ? Colors.white.withValues(alpha: 0.72)
                    : AppColors.subtle,
                fontSize: 8,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${date.day}',
              style: TextStyle(
                color: selected ? Colors.white : AppColors.ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            Text(
              shortMonth(date),
              style: TextStyle(
                color: selected
                    ? Colors.white.withValues(alpha: 0.78)
                    : AppColors.muted,
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.width,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.royal : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.royal : AppColors.border,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.royal.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.muted,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  const _InputField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.validator,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final String? Function(String?)? validator;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: maxLines,
      validator: validator,
      inputFormatters: inputFormatters,
      style: const TextStyle(
        color: AppColors.ink,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 19, color: AppColors.muted),
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }
}
