import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/api_endpoints.dart';

class VerifyClearanceScreen extends StatefulWidget {
  const VerifyClearanceScreen({super.key});

  @override
  State<VerifyClearanceScreen> createState() => _VerifyClearanceScreenState();
}

class _VerifyClearanceScreenState extends State<VerifyClearanceScreen> {
  final number = TextEditingController();
  final client = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  bool loading = false;
  String? result;

  @override
  void dispose() {
    number.dispose();
    client.close(force: true);
    super.dispose();
  }

  Future<void> verify() async {
    if (loading || number.text.trim().isEmpty) return;
    setState(() {
      loading = true;
      result = null;
    });
    String message;
    try {
      final response = await client.get(
        '${ApiEndpoints.baseUrl}/tax-clearances/public/verify',
        queryParameters: {'certNo': number.text.trim()},
      );
      final data = response.data;
      if (data is! Map || data['valid'] is! bool) {
        throw const FormatException();
      }
      message = data['valid'] == false
          ? 'No matching clearance certificate found.'
          : 'Certificate: ${data['certificateNo']}\nTaxpayer: ${data['taxpayerName']}\n'
                'Assessment year: ${data['assessmentYear']}\nStatus: ${data['status']}\n'
                'Issued: ${data['issuedDate']}\nValid until: ${data['validUntil']}';
    } catch (_) {
      message = 'Could not verify the certificate. Please try again.';
    }
    if (mounted)
      setState(() {
        result = message;
        loading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify tax clearance')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: number,
            readOnly: loading,
            decoration: const InputDecoration(labelText: 'Certificate number'),
            onChanged: (_) => setState(() => result = null),
            onSubmitted: (_) => verify(),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: loading || number.text.trim().isEmpty ? null : verify,
            child: Text(loading ? 'Checking…' : 'Verify certificate'),
          ),
          if (result != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Semantics(
                liveRegion: true,
                child: SelectableText(result!),
              ),
            ),
        ],
      ),
    );
  }
}
