import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../services/app_state.dart';
import '../services/otp_service.dart';

enum _OwnerAuthMode { login, register, forgotPassword }

class OwnerLoginPage extends StatefulWidget {
  const OwnerLoginPage({super.key});

  @override
  State<OwnerLoginPage> createState() => _OwnerLoginPageState();
}

class _OwnerLoginPageState extends State<OwnerLoginPage> {
  _OwnerAuthMode _mode = _OwnerAuthMode.login;

  // Login
  final _loginPhoneCtrl = TextEditingController();
  final _loginPassCtrl = TextEditingController();
  String? _error;
  bool _loading = false;

  // Register (0 = details, 1 = OTP, 2 = create password)
  int _regStep = 0;
  final _regNameCtrl = TextEditingController();
  final _regPhoneCtrl = TextEditingController();
  final _regOtpCtrl = TextEditingController();
  final _regPassCtrl = TextEditingController();
  final _regConfirmPassCtrl = TextEditingController();
  OtpSendResult? _regOtpResult;

  // Forgot Password
  final _fpPhoneCtrl = TextEditingController();
  final _fpOtpCtrl = TextEditingController();
  final _fpNewPassCtrl = TextEditingController();
  bool _fpOtpSent = false;
  bool _fpOtpVerified = false;
  OtpSendResult? _fpOtpResult;

  // 20-second OTP countdown timer
  Timer? _timer;
  int _secondsLeft = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _loginPhoneCtrl.dispose();
    _loginPassCtrl.dispose();
    _regNameCtrl.dispose();
    _regPhoneCtrl.dispose();
    _regOtpCtrl.dispose();
    _regPassCtrl.dispose();
    _regConfirmPassCtrl.dispose();
    _fpPhoneCtrl.dispose();
    _fpOtpCtrl.dispose();
    _fpNewPassCtrl.dispose();
    super.dispose();
  }

  void _start20SecTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 20);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _handleLogin() async {
    final phone = _loginPhoneCtrl.text.trim();
    if (phone.length != 10) {
      setState(() => _error = 'Enter valid 10-digit mobile number.');
      return;
    }
    setState(() {
      _error = null;
      _loading = true;
    });
    final ok = await context.read<AppState>().loginAdmin(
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

  Future<void> _sendRegOtp() async {
    final name = _regNameCtrl.text.trim();
    final phone = _regPhoneCtrl.text.trim();
    if (name.isEmpty || phone.length != 10) {
      setState(() => _error = 'Enter Owner Name and 10-digit mobile number.');
      return;
    }
    setState(() {
      _error = null;
      _loading = true;
    });
    final res = await OtpService.sendOtp(phone);
    if (!mounted) return;
    _start20SecTimer();
    setState(() {
      _regOtpResult = res;
      _regStep = 1;
      _loading = false;
    });
  }

  Future<void> _verifyRegOtp() async {
    if (_regOtpResult == null) return;
    if (_secondsLeft == 0) {
      setState(() => _error = 'OTP expired (20s). Please tap Resend OTP.');
      return;
    }
    final ok = await OtpService.verifyOtp(
      sent: _regOtpResult!,
      enteredCode: _regOtpCtrl.text,
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => _error = 'Invalid OTP code.');
      return;
    }
    _timer?.cancel();
    setState(() {
      _error = null;
      _regStep = 2;
    });
  }

  Future<void> _completeAdminRegister() async {
    final p1 = _regPassCtrl.text.trim();
    final p2 = _regConfirmPassCtrl.text.trim();
    if (p1.length < 4) {
      setState(() => _error = 'Password must be at least 4 characters.');
      return;
    }
    if (p1 != p2) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }
    setState(() => _loading = true);
    final ok = await context.read<AppState>().registerAdmin(
          name: _regNameCtrl.text,
          phone: _regPhoneCtrl.text,
          password: p1,
        );
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _error = 'Mobile number already registered as Owner.';
        _loading = false;
      });
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Owner Login')),
      body: Center(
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
                    SegmentedButton<_OwnerAuthMode>(
                      segments: const [
                        ButtonSegment(
                          value: _OwnerAuthMode.login,
                          label: Text('Login'),
                          icon: Icon(Icons.login),
                        ),
                        ButtonSegment(
                          value: _OwnerAuthMode.register,
                          label: Text('New Owner'),
                          icon: Icon(Icons.person_add),
                        ),
                      ],
                      selected: {
                        _mode == _OwnerAuthMode.forgotPassword
                            ? _OwnerAuthMode.login
                            : _mode
                      },
                      onSelectionChanged: (s) => setState(() {
                        _mode = s.first;
                        _regStep = 0;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 20),
                    if (_mode == _OwnerAuthMode.login) _buildLoginForm(),
                    if (_mode == _OwnerAuthMode.register) _buildRegisterFlow(),
                    if (_mode == _OwnerAuthMode.forgotPassword)
                      _buildForgotPasswordFlow(state),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    return Column(
      children: [
        TextField(
          controller: _loginPhoneCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          decoration: const InputDecoration(
            labelText: 'Owner Mobile Number *',
            prefixText: '+91 ',
            prefixStyle:
                TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary),
            prefixIcon: Icon(Icons.phone_android),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _loginPassCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Password *',
            prefixIcon: Icon(Icons.lock_outline),
          ),
          onSubmitted: (_) => _handleLogin(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => setState(() {
              _mode = _OwnerAuthMode.forgotPassword;
              _fpOtpSent = false;
              _fpOtpVerified = false;
              _error = null;
            }),
            child: const Text('Forgot Password?'),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(_error!,
                style: const TextStyle(color: AppTheme.danger, fontSize: 13)),
          ),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _loading ? null : _handleLogin,
            child: const Text('Login'),
          ),
        ),
      ],
    );
  }

  Widget _buildRegisterFlow() {
    if (_regStep == 1) {
      return Column(
        children: [
          Text('Verify Owner Mobile: +91 ${_regPhoneCtrl.text.trim()}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (_regOtpResult != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.accentLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _regOtpResult!.statusMessage,
                style: const TextStyle(fontSize: 12, color: AppTheme.primary),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            _secondsLeft > 0
                ? 'OTP expires in $_secondsLeft s'
                : 'OTP expired — tap Resend OTP',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: _secondsLeft > 0 ? AppTheme.accent : AppTheme.danger,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _regOtpCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Enter 6-digit OTP'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!,
                style: const TextStyle(color: AppTheme.danger, fontSize: 12)),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _verifyRegOtp,
              child: const Text('Verify OTP & Continue'),
            ),
          ),
          TextButton(
            onPressed: _secondsLeft == 0 ? _sendRegOtp : null,
            child: Text(_secondsLeft == 0
                ? 'Resend OTP'
                : 'Resend OTP (${_secondsLeft}s)'),
          ),
        ],
      );
    }

    if (_regStep == 2) {
      return Column(
        children: [
          const Text('Create Owner Password',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          TextField(
            controller: _regPassCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Create Password *'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _regConfirmPassCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Confirm Password *'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!,
                style: const TextStyle(color: AppTheme.danger, fontSize: 12)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : _completeAdminRegister,
              child: const Text('Create Owner Account'),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        TextField(
          controller: _regNameCtrl,
          decoration: const InputDecoration(labelText: 'Owner Name *'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regPhoneCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          decoration: const InputDecoration(
            labelText: 'Owner Mobile Number *',
            prefixText: '+91 ',
            prefixStyle:
                TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary),
            prefixIcon: Icon(Icons.phone_android),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!,
              style: const TextStyle(color: AppTheme.danger, fontSize: 12)),
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _loading ? null : _sendRegOtp,
            child: const Text('Send OTP & Verify Mobile'),
          ),
        ),
      ],
    );
  }

  Widget _buildForgotPasswordFlow(AppState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Reset Owner Password via OTP',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        TextField(
          controller: _fpPhoneCtrl,
          keyboardType: TextInputType.number,
          enabled: !_fpOtpVerified,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          decoration: const InputDecoration(
            labelText: 'Registered Owner Mobile *',
            prefixText: '+91 ',
            prefixStyle:
                TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary),
          ),
        ),
        const SizedBox(height: 12),
        if (!_fpOtpSent)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                final phone = _fpPhoneCtrl.text.trim();
                if (!state.admins.any((a) => a['phone'] == phone)) {
                  setState(() => _error = 'Owner mobile number not found.');
                  return;
                }
                final res = await OtpService.sendOtp(phone);
                if (!mounted) return;
                _start20SecTimer();
                setState(() {
                  _error = null;
                  _fpOtpResult = res;
                  _fpOtpSent = true;
                });
              },
              child: const Text('Send OTP'),
            ),
          ),
        if (_fpOtpSent && !_fpOtpVerified) ...[
          if (_fpOtpResult != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppTheme.accentLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(_fpOtpResult!.statusMessage,
                  style: const TextStyle(fontSize: 12)),
            ),
          Text(
            _secondsLeft > 0
                ? 'OTP expires in $_secondsLeft s'
                : 'OTP expired — tap Resend OTP',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: _secondsLeft > 0 ? AppTheme.accent : AppTheme.danger,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _fpOtpCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Enter 6-digit OTP'),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                if (_secondsLeft == 0) {
                  setState(() => _error = 'OTP expired. Tap Resend OTP.');
                  return;
                }
                final ok = await OtpService.verifyOtp(
                  sent: _fpOtpResult!,
                  enteredCode: _fpOtpCtrl.text,
                );
                if (!mounted) return;
                if (!ok) {
                  setState(() => _error = 'Invalid OTP.');
                  return;
                }
                _timer?.cancel();
                setState(() {
                  _error = null;
                  _fpOtpVerified = true;
                });
              },
              child: const Text('Verify OTP'),
            ),
          ),
          TextButton(
            onPressed: _secondsLeft == 0
                ? () async {
                    final res =
                        await OtpService.sendOtp(_fpPhoneCtrl.text.trim());
                    if (!mounted) return;
                    _start20SecTimer();
                    setState(() => _fpOtpResult = res);
                  }
                : null,
            child: Text(_secondsLeft == 0
                ? 'Resend OTP'
                : 'Resend OTP (${_secondsLeft}s)'),
          ),
        ],
        if (_fpOtpVerified) ...[
          TextField(
            controller: _fpNewPassCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Create New Password'),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                if (_fpNewPassCtrl.text.trim().length < 4) {
                  setState(
                      () => _error = 'Password must be at least 4 characters.');
                  return;
                }
                await state.resetAdminPassword(
                  phone: _fpPhoneCtrl.text.trim(),
                  newPassword: _fpNewPassCtrl.text.trim(),
                );
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Owner password updated! Please login.')),
                );
                setState(() => _mode = _OwnerAuthMode.login);
              },
              child: const Text('Save New Password'),
            ),
          ),
        ],
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!,
                style: const TextStyle(color: AppTheme.danger, fontSize: 12)),
          ),
        TextButton(
          onPressed: () => setState(() => _mode = _OwnerAuthMode.login),
          child: const Text('Back to Login'),
        ),
      ],
    );
  }
}
