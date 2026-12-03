import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../services/app_state.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isAdminTab = true;
  final _adminPinCtrl = TextEditingController(text: '1234');
  final _memberInputCtrl = TextEditingController();
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _adminPinCtrl.dispose();
    _memberInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    setState(() {
      _error = null;
      _loading = true;
    });
    final state = context.read<AppState>();

    if (_isAdminTab) {
      final ok = await state.loginAsAdmin(_adminPinCtrl.text);
      if (!ok && mounted) {
        setState(() => _error = 'Invalid Admin PIN (Demo PIN: 1234)');
      }
    } else {
      final member = await state.loginAsMember(_memberInputCtrl.text);
      if (member == null && mounted) {
        setState(() => _error =
            'Member not found. Enter registered mobile number or Unique ID (e.g. 9876543210).');
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppTheme.primary,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              elevation: 8,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.accentLight,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.apartment_rounded,
                        size: 40,
                        color: AppTheme.accent,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Nakshatra Homestay',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      state.firebaseReady
                          ? 'Connected to Firebase (homestay-713fb)'
                          : 'Smart Hostel & Rent Management',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: true,
                          label: Text('Owner / Admin'),
                          icon: Icon(Icons.admin_panel_settings_outlined),
                        ),
                        ButtonSegment(
                          value: false,
                          label: Text('Member Login'),
                          icon: Icon(Icons.person_outline),
                        ),
                      ],
                      selected: {_isAdminTab},
                      onSelectionChanged: (val) {
                        setState(() {
                          _isAdminTab = val.first;
                          _error = null;
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    if (_isAdminTab) ...[
                      TextField(
                        controller: _adminPinCtrl,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Admin PIN',
                          hintText: 'Enter Admin PIN (default: 1234)',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        onSubmitted: (_) => _handleLogin(),
                      ),
                    ] else ...[
                      TextField(
                        controller: _memberInputCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Mobile Number or Unique ID',
                          hintText: 'e.g. 9876543210 or NH-KWD-001',
                          prefixIcon: Icon(Icons.phone_android),
                        ),
                        onSubmitted: (_) => _handleLogin(),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: AppTheme.danger,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _handleLogin,
                        child: _loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_isAdminTab
                                ? 'Login as Owner'
                                : 'Login as Member'),
                      ),
                    ),
                    if (state.hostels.isEmpty) ...[
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          await state.seedDemoData();
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Sample Hostels & Members loaded! Member demo phone: 9876543210',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.auto_awesome, size: 18),
                        label: const Text('Load Sample Hostels for Demo'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
