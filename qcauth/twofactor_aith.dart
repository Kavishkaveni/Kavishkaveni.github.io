import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_saver/file_saver.dart';

import '../services/api_file.dart';

class TwoFactorPage extends StatefulWidget {
  const TwoFactorPage({super.key});

  @override
  State<TwoFactorPage> createState() => _TwoFactorPageState();
}

class _TwoFactorPageState extends State<TwoFactorPage> {
  bool loading = true;
  bool verifying = false;

  bool isEnabled = false;

  String? secret;
  String? qrBase64;

  final TextEditingController otpCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  // ================= LOAD STATUS =================
  Future<void> _loadStatus() async {
    try {
      final res = await QcAuthAdminApi.getTwoFactorStatus();

      setState(() {
        isEnabled = res['is_enabled'] == true;
        loading = false;
      });
    } catch (e) {
      loading = false;
      _snack('Failed to load two-factor status');
    }
  }

  // ================= SETUP =================
  Future<void> _setupTwoFactor() async {
    try {
      final res = await QcAuthAdminApi.setupTwoFactor();

      setState(() {
        secret = res['secret'];
        qrBase64 = res['qr_code'];
      });

      _showSetupDialog();
    } catch (e) {
      _snack('Failed to setup two-factor authentication');
    }
  }

  // ================= VERIFY =================
  Future<void> _verifyOtp() async {
    if (otpCtrl.text.length != 6) {
      _snack('Enter valid 6-digit code');
      return;
    }

    setState(() => verifying = true);

    try {
      await QcAuthAdminApi.verifyTwoFactor(
        otp: otpCtrl.text.trim(),
      );

      if (!mounted) return;

      _snack('Two-factor authentication enabled');

      Navigator.pop(context);
      Navigator.pop(context);
    } catch (_) {
      _snack('Invalid verification code');
    } finally {
      setState(() => verifying = false);
    }
  }

  // ================= SAVE QR =================
  Future<void> _saveQrToGallery() async {
  try {
    final Uint8List bytes = base64Decode(qrBase64!);

    await FileSaver.instance.saveFile(
      name: "qc_auth_qr_${DateTime.now().millisecondsSinceEpoch}",
      bytes: bytes,
      ext: "png",
      mimeType: MimeType.png,
    );

    _snack("QR code saved successfully");
  } catch (e) {
    _snack("Failed to save QR code");
  }
}
  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Two-Factor Authentication',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Two-Factor Authentication',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Add an extra security layer to your account.',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 24),
                        isEnabled
                            ? _enabledState()
                            : _enableButton(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _enabledState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.verified, color: Colors.green),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Two-factor authentication is currently enabled',
                style: GoogleFonts.poppins(
                  color: Colors.green,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _disableTwoFactor,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Disable Two-Factor Authentication',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _disableTwoFactor() async {
    try {
      setState(() => loading = true);

      await QcAuthAdminApi.disableTwoFactor();

      setState(() {
        isEnabled = false;
        secret = null;
        qrBase64 = null;
        loading = false;
      });

      _snack('Two-factor authentication disabled');
    } catch (e) {
      setState(() => loading = false);
      _snack('Failed to disable two-factor authentication');
    }
  }

  Widget _enableButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _setupTwoFactor,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1E7F6D),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          'Enable Two-Factor Authentication',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  // ================= SETUP DIALOG =================
  void _showSetupDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Enable Two-Factor Authentication'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              const Text(
                'Long press the QR code to save it on your phone.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              if (qrBase64 != null)
                GestureDetector(
                  onLongPress: _saveQrToGallery,
                  child: Image.memory(
                    base64Decode(qrBase64!),
                    width: 180,
                  ),
                ),

              const SizedBox(height: 20),

              TextField(
                controller: otpCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'Enter 6-digit code',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              otpCtrl.clear();
              Navigator.pop(context);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: verifying ? null : _verifyOtp,
            child: Text(verifying ? 'Verifying...' : 'Verify & Enable'),
          ),
        ],
      ),
    );
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }
}
