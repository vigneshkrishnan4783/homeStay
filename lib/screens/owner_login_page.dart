import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../services/app_state.dart';

class OwnerLoginPage extends StatefulWidget {
  const OwnerLoginPage({super.key});

  @override
  State<OwnerLoginPage> createState() => _OwnerLoginPageState();
}

class _OwnerLoginPageState extends State<OwnerLoginPage> {
  bool _isRegister = false;

  // Login
  final _loginPhoneCtrl = TextEditingController();
  final _loginPassCtrl = TextEditingController();

  // Register Business
  final _bizNameCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  final _regPhoneCtrl = TextEditingController();
  final _regPassCtrl = TextEditingController();
  String? _licenseDocDataUrl;

  bool _obscure = true;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _loginPhoneCtrl.dispose();
    _loginPassCtrl.dispose();
    _bizNameCtrl.dispose();
    _ownerNameCtrl.dispose();
    _regPhoneCtrl.dispose();
    _regPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickOptionalLicense() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      imageQuality: 60,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _licenseDocDataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    });
  }

  Future<void> _handleLogin() async {
    final phone = _loginPhoneCtrl.text.trim();
    if (phone.length != 10) {
      setState(() => _error = 'Enter 10-digit owner mobile number.');
      return;
    }
    setState(() {
      _error = null;
      _loading = true;
    });
    final ok = await context.read<AppState>().loginBusinessOwner(
          phone: phone,
          password: _loginPassCtrl.text,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      setState(() {
        _error = 'Invalid mobile number or password.';
        _loading = false;
      });
    }
  }

  Future<void> _handleRegister() async {
    if (_bizNameCtrl.text.trim().isEmpty ||
        _ownerNameCtrl.text.trim().isEmpty ||
        _regPhoneCtrl.text.trim().length != 10 ||
        _regPassCtrl.text.trim().length < 4) {
      setState(() => _error =
          'Enter Business Name, Owner Name, 10-digit Mobile & Password (min 4 chars).');
      return;
    }
    setState(() {
      _error = null;
      _loading = true;
    });

    final biz = await context.read<AppState>().registerBusinessOwner(
          businessName: _bizNameCtrl.text,
          ownerName: _ownerNameCtrl.text,
          phone: _regPhoneCtrl.text,
          password: _regPassCtrl.text,
          licenseDocUrl: _licenseDocDataUrl,
        );
    if (!mounted) return;
    if (biz == null) {
      setState(() {
        _error = 'Mobile number already registered.';
        _loading = false;
      });
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text(
                    'Owner Portal',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SegmentedButton<bool>(
                              segments: const [
                                ButtonSegment(
                                  value: false,
                                  label: Text('Owner Login'),
                                  icon: Icon(Icons.login),
                                ),
                                ButtonSegment(
                                  value: true,
                                  label: Text('Create Business'),
                                  icon: Icon(Icons.add_business),
                                ),
                              ],
                              selected: {_isRegister},
                              onSelectionChanged: (s) => setState(() {
                                _isRegister = s.first;
                                _error = null;
                              }),
                            ),
                            const SizedBox(height: 20),
                            if (!_isRegister) ...[
                              TextField(
                                controller: _loginPhoneCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(10),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Owner Mobile Number',
                                  prefixText: '+91 ',
                                  prefixIcon: Icon(Icons.phone_android),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _loginPassCtrl,
                                obscureText: _obscure,
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    icon: Icon(_obscure
                                        ? Icons.visibility_off
                                        : Icons.visibility),
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                  ),
                                ),
                                onSubmitted: (_) => _handleLogin(),
                              ),
                            ] else ...[
                              TextField(
                                controller: _bizNameCtrl,
                                decoration: const InputDecoration(
                                  labelText:
                                      'Business / PG Name * (e.g. Nakshatra PG)',
                                  prefixIcon: Icon(Icons.business),
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _ownerNameCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Owner Full Name *',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _regPhoneCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(10),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Mobile Number *',
                                  prefixText: '+91 ',
                                  prefixIcon: Icon(Icons.phone_android),
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _regPassCtrl,
                                obscureText: _obscure,
                                decoration: const InputDecoration(
                                  labelText: 'Create Password *',
                                  prefixIcon: Icon(Icons.lock_outline),
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _pickOptionalLicense,
                                icon: Icon(
                                  _licenseDocDataUrl != null
                                      ? Icons.check_circle
                                      : Icons.upload_file,
                                  color: _licenseDocDataUrl != null
                                      ? AppTheme.success
                                      : AppTheme.primary,
                                ),
                                label: Text(
                                  _licenseDocDataUrl != null
                                      ? 'Business License Uploaded ✓'
                                      : 'Upload Business License (Optional)',
                                ),
                              ),
                            ],
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Text(_error!,
                                  style: const TextStyle(
                                      color: AppTheme.danger, fontSize: 13)),
                            ],
                            const SizedBox(height: 18),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _loading
                                    ? null
                                    : (_isRegister
                                        ? _handleRegister
                                        : _handleLogin),
                                child: Text(_isRegister
                                    ? 'Start Free (Up to 15 Members)'
                                    : 'Login'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
