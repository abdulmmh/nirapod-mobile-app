import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/utils/api_client.dart';
import '../../../providers/portal_provider.dart';
import '../../../providers/taxpayer_provider.dart';

class VatFilingScreen extends StatefulWidget {
  const VatFilingScreen({super.key, required this.registration});
  final bool registration;
  @override
  State<VatFilingScreen> createState() => _VatFilingScreenState();
}

class _VatFilingScreenState extends State<VatFilingScreen> {
  final form = GlobalKey<FormState>();
  final amounts = <String, double>{};
  List<Map<String, dynamic>> zones = [], circles = [];
  int? business, zone, circle, bin;
  String category = 'Standard', period = 'Monthly';
  int month = DateTime.now().month, year = DateTime.now().year;
  bool sending = false;
  String? error;

  @override
  void initState() {
    super.initState();
    if (widget.registration) loadAreas();
  }

  Future<void> loadAreas([int? parent]) async {
    try {
      final path = parent == null
          ? '/master/tax-zones'
          : '/master/tax-zones/$parent/tax-circles';
      final response = await apiClient.get(path);
      if (!mounted || (parent != null && zone != parent)) return;
      final rows = (response.data as List).cast<Map<String, dynamic>>();
      setState(() {
        if (parent == null) {
          zones = rows;
        } else {
          circles = rows;
        }
      });
    } catch (_) {
      if (mounted && (parent == null || parent == zone))
        setState(
          () => error = 'Could not load tax areas. Check your connection.',
        );
    }
  }

  Widget pick<T>(
    String label,
    T? value,
    Map<T, String> options,
    ValueChanged<T?> change, {
    bool required = true,
  }) {
    return DropdownButtonFormField<T>(
      key: ValueKey('$label-${options.keys.join(",")}'),
      value: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: options.entries
          .map((e) => DropdownMenuItem<T>(value: e.key, child: Text(e.value)))
          .toList(),
      onChanged: sending ? null : change,
      validator: (v) => required && v == null ? 'Select $label' : null,
    );
  }

  Future<void> save() async {
    if (sending || !form.currentState!.validate()) return;
    form.currentState!.save();
    final taxpayer = context.read<TaxpayerProvider>().taxpayer;
    if (taxpayer == null) {
      setState(() => error = 'Load your profile before filing.');
      return;
    }
    setState(() {
      sending = true;
      error = null;
    });
    final payload = widget.registration
        ? {
            'taxpayerId': taxpayer.id,
            if (business != null && business != 0) 'businessId': business,
            'vatZoneId': zone,
            'vatCircleId': circle,
            'vatCategory': category,
            'returnPeriod': period,
          }
        : {
            'vatRegistrationId': bin,
            'periodMonth': DateFormat.MMMM('en').format(DateTime(year, month)),
            'periodYear': year.toString(),
            'returnPeriod': period,
            ...amounts,
          };
    try {
      await apiClient.post(
        widget.registration
            ? ApiEndpoints.vatRegistrations
            : ApiEndpoints.vatReturns,
        data: payload,
      );
      if (!mounted) return;
      await context.read<PortalProvider>().loadAllData(taxpayer.id);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final data = e is DioException ? e.response?.data : null;
      setState(() {
        sending = false;
        error = data is Map && data['message'] is String
            ? data['message']
            : 'Could not confirm the request. Check your records before retrying.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final portal = context.watch<PortalProvider>();
    final currentYear = DateTime.now().year;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.registration ? 'Apply for VAT registration' : 'New VAT return',
        ),
      ),
      body: SafeArea(
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.registration) ...[
                pick<int>(
                  'Business',
                  business,
                  {
                    0: 'No separate business',
                    for (final b in portal.businesses) b.id: b.name,
                  },
                  (v) => setState(() => business = v),
                  required: false,
                ),
                pick<int>(
                  'VAT zone',
                  zone,
                  {for (final z in zones) z['id'] as int: z['name'] as String},
                  (v) {
                    setState(() {
                      zone = v;
                      circle = null;
                      circles = [];
                    });
                    if (v != null) loadAreas(v);
                  },
                ),
                pick<int>('VAT circle', circle, {
                  for (final c in circles) c['id'] as int: c['name'] as String,
                }, (v) => setState(() => circle = v)),
                pick<String>('VAT category', category, {
                  for (final c in [
                    'Standard',
                    'Zero Rated',
                    'Exempt',
                    'Special',
                  ])
                    c: c,
                }, (v) => setState(() => category = v!)),
              ] else ...[
                pick<int>('Active BIN', bin, {
                  for (final r in portal.vatRegistrations.where(
                    (r) => r.status == 'Active',
                  ))
                    r.id: '${r.binNo} · ${r.businessName}',
                }, (v) => setState(() => bin = v)),
                pick<int>('Month', month, {
                  for (var m = 1; m <= 12; m++)
                    m: DateFormat.MMMM('en').format(DateTime(year, m)),
                }, (v) => setState(() => month = v!)),
                pick<int>('Year', year, {
                  for (var y = currentYear; y > currentYear - 10; y--) y: '$y',
                }, (v) => setState(() => year = v!)),
                for (final e in const {
                  'taxableSupplies': 'Taxable supplies',
                  'exemptSupplies': 'Exempt supplies',
                  'zeroRatedSupplies': 'Zero-rated supplies',
                  'inputTax': 'Input tax',
                  'taxPaid': 'Tax paid',
                }.entries)
                  TextFormField(
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: '${e.value} (BDT)',
                      hintText: '0',
                    ),
                    validator: (s) {
                      final n = double.tryParse(
                        (s ?? '').trim().isEmpty ? '0' : s!.trim(),
                      );
                      return n == null || !n.isFinite || n < 0
                          ? 'Enter zero or a positive amount'
                          : null;
                    },
                    onSaved: (s) =>
                        amounts[e.key] = double.tryParse(s?.trim() ?? '') ?? 0,
                  ),
              ],
              pick<String>('Return period', period, const {
                'Monthly': 'Monthly',
                'Quarterly': 'Quarterly',
              }, (v) => setState(() => period = v!)),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: sending ? null : save,
                child: Text(
                  widget.registration
                      ? 'Apply for registration'
                      : 'Save VAT draft',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
