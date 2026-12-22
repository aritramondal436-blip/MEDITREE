import 'package:flutter/material.dart';

import '../core/app_models.dart';
import '../core/app_state.dart';
import '../core/app_theme.dart';

class PharmacyOrderScreen extends StatefulWidget {
  const PharmacyOrderScreen({super.key, required this.entry});

  final CatalogEntry entry;

  @override
  State<PharmacyOrderScreen> createState() => _PharmacyOrderScreenState();
}

class _PharmacyOrderScreenState extends State<PharmacyOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _notes = TextEditingController();
  final _rxController = TextEditingController();
  int _qty = 1;
  bool _prefilled = false;
  String? _prescriptionName;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefilled) return;
    final user = AppScope.of(context).user;
    _name.text = user.name;
    _phone.text = user.phone;
    _address.text = user.address;
    _prefilled = true;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _notes.dispose();
    _rxController.dispose();
    super.dispose();
  }

  Future<void> _pickPrescription() async {
    final controller = TextEditingController(text: _prescriptionName ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Prescription reference'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Prescription file name / ID',
            hintText: 'e.g. RX_Ananya_2026.jpg',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Attach')),
        ],
      ),
    );
    if (value == null || value.isEmpty) return;
    setState(() => _prescriptionName = value);
  }

  void _placeOrder() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (widget.entry.requiresPrescription && (_prescriptionName == null || _prescriptionName!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Prescription is required for this medicine.')));
      return;
    }
    if (!widget.entry.inStock) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This item is currently out of stock.')));
      return;
    }
    final order = MedicineOrder(
      id: 'MED-${DateTime.now().millisecondsSinceEpoch}',
      medicineName: widget.entry.title,
      price: widget.entry.price,
      quantity: _qty,
      customerName: _name.text.trim(),
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      date: DateTime.now(),
      status: MedicineOrderStatus.placed,
      prescriptionName: _prescriptionName,
      requiresPrescription: widget.entry.requiresPrescription,
      notes: _notes.text.trim(),
    );
    AppScope.of(context).placeMedicineOrder(order);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Order placed'),
        content: Text('${order.medicineName} (x$_qty) has been placed.\nOrder ID: ${order.id}'),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const PharmacyOrdersScreen()));
            },
            child: const Text('Track order'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    return Scaffold(
      appBar: AppBar(title: const Text('Place medicine order')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: AppShadows.card),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.title, style: const TextStyle(color: AppColors.ink, fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(e.medicineInfo ?? e.subtitle, style: const TextStyle(color: AppColors.mutedNavy, fontSize: 12, height: 1.4)),
                const SizedBox(height: 8),
                Row(children: [
                  Text(e.price, style: const TextStyle(color: AppColors.emerald, fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 10),
                  Text(e.inStock ? 'In stock' : 'Out of stock', style: TextStyle(color: e.inStock ? AppColors.emerald : AppColors.danger, fontSize: 11.5, fontWeight: FontWeight.w700)),
                ]),
                if (e.requiresPrescription) ...[
                  const SizedBox(height: 8),
                  const Text('Prescription required for this medicine.', style: TextStyle(color: AppColors.danger, fontSize: 11.5, fontWeight: FontWeight.w700)),
                ],
              ]),
            ),
            const SizedBox(height: 16),
            Row(children: [
              const Text('Quantity', style: TextStyle(color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w700)),
              const Spacer(),
              IconButton(onPressed: _qty > 1 ? () => setState(() => _qty--) : null, icon: const Icon(Icons.remove_circle_outline)),
              Text('$_qty', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              IconButton(onPressed: () => setState(() => _qty++), icon: const Icon(Icons.add_circle_outline)),
            ]),
            const SizedBox(height: 8),
            TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Full name'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null),
            const SizedBox(height: 12),
            TextFormField(controller: _phone, decoration: const InputDecoration(labelText: 'Phone number'), validator: (v) => (v == null || v.trim().length < 10) ? 'Enter valid phone' : null),
            const SizedBox(height: 12),
            TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Delivery address'), maxLines: 2, validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null),
            const SizedBox(height: 12),
            TextFormField(controller: _notes, decoration: const InputDecoration(labelText: 'Notes (optional)'), maxLines: 2),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _pickPrescription,
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(_prescriptionName == null ? 'Upload prescription (if required)' : 'Prescription: $_prescriptionName'),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.aquaMist, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
              child: const Text(
                'Medicine sales follow applicable prescription and pharmacy regulations. Prescription medicines are dispensed only against a valid prescription.',
                style: TextStyle(color: AppColors.mutedNavy, fontSize: 11, height: 1.4, fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: e.inStock ? _placeOrder : null,
              style: FilledButton.styleFrom(backgroundColor: AppColors.emerald, padding: const EdgeInsets.symmetric(vertical: 14)),
              child: Text(e.inStock ? 'Place order' : 'Out of stock'),
            ),
          ],
        ),
      ),
    );
  }
}

class PharmacyOrdersScreen extends StatelessWidget {
  const PharmacyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = AppScope.of(context).medicineOrders;
    return Scaffold(
      appBar: AppBar(title: const Text('Medicine orders')),
      body: orders.isEmpty
          ? const Center(child: Text('No medicine orders yet.', style: TextStyle(color: AppColors.muted)))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final o = orders[index];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: AppShadows.card),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(o.medicineName, style: const TextStyle(color: AppColors.ink, fontSize: 13.5, fontWeight: FontWeight.w800))),
                      _StatusChip(status: o.status),
                    ]),
                    const SizedBox(height: 4),
                    Text('Qty: ${o.quantity} • ${o.price} • ${o.id}', style: const TextStyle(color: AppColors.mutedNavy, fontSize: 11)),
                    const SizedBox(height: 4),
                    Text(o.address, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 10.5)),
                    if (o.prescriptionName != null) ...[
                      const SizedBox(height: 4),
                      Text('Prescription: ${o.prescriptionName}', style: const TextStyle(color: AppColors.emerald, fontSize: 10.5, fontWeight: FontWeight.w600)),
                    ],
                    const SizedBox(height: 10),
                    _OrderTracker(status: o.status),
                    if (o.status != MedicineOrderStatus.delivered && o.status != MedicineOrderStatus.cancelled)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            final next = switch (o.status) {
                              MedicineOrderStatus.placed => MedicineOrderStatus.confirmed,
                              MedicineOrderStatus.confirmed => MedicineOrderStatus.packed,
                              MedicineOrderStatus.packed => MedicineOrderStatus.outForDelivery,
                              MedicineOrderStatus.outForDelivery => MedicineOrderStatus.delivered,
                              _ => o.status,
                            };
                            AppScope.of(context).updateMedicineOrderStatus(o.id, next);
                          },
                          child: const Text('Advance status (demo)'),
                        ),
                      ),
                  ]),
                );
              },
            ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final MedicineOrderStatus status;
  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      MedicineOrderStatus.delivered => AppColors.emerald,
      MedicineOrderStatus.cancelled => AppColors.danger,
      MedicineOrderStatus.outForDelivery => AppColors.hospitalBlue,
      _ => AppColors.warning,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(status.label, style: TextStyle(color: color, fontSize: 9.5, fontWeight: FontWeight.w700)),
    );
  }
}

class _OrderTracker extends StatelessWidget {
  const _OrderTracker({required this.status});
  final MedicineOrderStatus status;
  @override
  Widget build(BuildContext context) {
    const steps = [
      MedicineOrderStatus.placed,
      MedicineOrderStatus.confirmed,
      MedicineOrderStatus.packed,
      MedicineOrderStatus.outForDelivery,
      MedicineOrderStatus.delivered,
    ];
    final current = steps.indexOf(status);
    return Row(children: [
      for (var i = 0; i < steps.length; i++) ...[
        Expanded(
          child: Column(children: [
            Container(height: 4, decoration: BoxDecoration(color: i <= current ? AppColors.emerald : AppColors.border, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 4),
            Text(steps[i].label, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(color: i <= current ? AppColors.ink : AppColors.subtle, fontSize: 7.5, fontWeight: FontWeight.w600)),
          ]),
        ),
        if (i != steps.length - 1) const SizedBox(width: 4),
      ],
    ]);
  }
}
