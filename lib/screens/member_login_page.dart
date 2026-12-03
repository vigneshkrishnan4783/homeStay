import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../core/theme/app_theme.dart';
import '../models/hostel_model.dart';
import '../models/member_model.dart';
import '../services/app_state.dart';
import '../services/otp_service.dart';
import '../services/whatsapp_service.dart';

enum _MemberAuthMode { login, register, forgotPassword }

class MemberLoginPage extends StatefulWidget {
  const MemberLoginPage({super.key});

  @override
  State<MemberLoginPage> createState() => _MemberLoginPageState();
}

class _MemberLoginPageState extends State<MemberLoginPage> {
  _MemberAuthMode _mode = _MemberAuthMode.login;

  // Login controllers
  final _loginPhoneCtrl = TextEditingController();
  final _loginPassCtrl = TextEditingController();
  String? _loginError;
  bool _loading = false;

  // Registration Step: 0 = Details & KYC, 1 = OTP Verify, 2 = Create Password
  int _regStep = 0;
  final _regFormKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _stayReasonCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  Hostel? _selectedHostel;
  String _idProofType = 'Aadhaar Card';
  String? _profilePhotoDataUrl;
  String? _idFrontDataUrl;
  String? _idBackDataUrl;
  OtpSendResult? _regOtpResult;

  // Forgot password state
  final _fpPhoneCtrl = TextEditingController();
  final _fpOtpCtrl = TextEditingController();
  final _fpNewPassCtrl = TextEditingController();
  bool _fpOtpSent = false;
  bool _fpOtpVerified = false;
  OtpSendResult? _fpOtpResult;

  // 20-second OTP countdown timer
  Timer? _otpTimer;
  int _secondsLeft = 0;

  @override
  void dispose() {
    _otpTimer?.cancel();
    _loginPhoneCtrl.dispose();
    _loginPassCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _stayReasonCtrl.dispose();
    _otpCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    _fpPhoneCtrl.dispose();
    _fpOtpCtrl.dispose();
    _fpNewPassCtrl.dispose();
    super.dispose();
  }

  Future<String?> _pickImageAsDataUrl() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,
      imageQuality: 75,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }

  void _start20SecTimer() {
    _otpTimer?.cancel();
    setState(() => _secondsLeft = 20);
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (t) {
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

  Future<void> _sendRegOtp() async {
    setState(() => _loading = true);
    final res = await OtpService.sendOtp(_phoneCtrl.text.trim());
    if (!mounted) return;
    _start20SecTimer();
    setState(() {
      _regOtpResult = res;
      _regStep = 1;
      _loading = false;
    });
  }

  Future<void> _handleLogin() async {
    final phone = _loginPhoneCtrl.text.trim();
    if (phone.length != 10) {
      setState(() => _loginError = 'Enter valid 10-digit mobile number.');
      return;
    }
    setState(() {
      _loginError = null;
      _loading = true;
    });
    final member = await context.read<AppState>().loginAsMember(
          phone,
          password: _loginPassCtrl.text,
        );
    if (!mounted) return;
    if (member == null) {
      setState(() {
        _loginError = 'Invalid mobile number or password.';
        _loading = false;
      });
    } else {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _proceedRegStep1ToOtp() async {
    if (!_regFormKey.currentState!.validate()) return;
    if (_selectedHostel == null) {
      _showError('Homestay selection is mandatory.');
      return;
    }
    if (_profilePhotoDataUrl == null) {
      _showError('Profile Photo is mandatory.');
      return;
    }
    if (_idFrontDataUrl == null || _idBackDataUrl == null) {
      _showError('Both Front and Back photos of $_idProofType are mandatory.');
      return;
    }
    await _sendRegOtp();
  }

  Future<void> _verifyRegOtp() async {
    if (_regOtpResult == null) return;
    if (_secondsLeft == 0) {
      _showError('OTP expired (20s). Please tap Resend OTP.');
      return;
    }
    final ok = await OtpService.verifyOtp(
      sent: _regOtpResult!,
      enteredCode: _otpCtrl.text,
    );
    if (!mounted) return;
    if (!ok) {
      _showError('Invalid OTP. Please enter the 6-digit code.');
      return;
    }
    _otpTimer?.cancel();
    setState(() => _regStep = 2);
  }

  Future<void> _completeRegistration() async {
    final p1 = _newPassCtrl.text.trim();
    final p2 = _confirmPassCtrl.text.trim();
    if (p1.length < 4) {
      _showError('Password must be at least 4 characters.');
      return;
    }
    if (p1 != p2) {
      _showError('Passwords do not match.');
      return;
    }

    setState(() => _loading = true);
    final state = context.read<AppState>();
    final uid = state.generateUniqueId(_selectedHostel!.name);

    final newMember = Member(
      id: const Uuid().v4(),
      uniqueId: uid,
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      password: p1,
      address: _addressCtrl.text.trim(),
      stayReason: _stayReasonCtrl.text.trim(),
      hostelId: _selectedHostel!.id,
      hostelName: _selectedHostel!.name,
      roomNumber: '-',
      joinDate: DateTime.now(),
      monthlyRent: _selectedHostel!.defaultMonthlyRent,
      photoUrl: _profilePhotoDataUrl,
      idProofType: _idProofType,
      idProofFrontUrl: _idFrontDataUrl,
      idProofBackUrl: _idBackDataUrl,
      isVerifiedByAdmin: false,
    );

    await state.addMember(newMember);
    await state.loginAsMember(newMember.phone, password: p1);
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: AppTheme.danger, content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (_selectedHostel == null && state.hostels.isNotEmpty) {
      _selectedHostel = state.hostels.first;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Member Login')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SegmentedButton<_MemberAuthMode>(
                      segments: const [
                        ButtonSegment(
                          value: _MemberAuthMode.login,
                          label: Text('Existing Member'),
                          icon: Icon(Icons.login),
                        ),
                        ButtonSegment(
                          value: _MemberAuthMode.register,
                          label: Text('New Member'),
                          icon: Icon(Icons.person_add),
                        ),
                      ],
                      selected: {
                        _mode == _MemberAuthMode.forgotPassword
                            ? _MemberAuthMode.login
                            : _mode
                      },
                      onSelectionChanged: (s) => setState(() {
                        _mode = s.first;
                        _regStep = 0;
                        _loginError = null;
                      }),
                    ),
                    const SizedBox(height: 20),
                    if (_mode == _MemberAuthMode.login) _buildLoginForm(),
                    if (_mode == _MemberAuthMode.forgotPassword)
                      _buildForgotPasswordForm(state),
                    if (_mode == _MemberAuthMode.register)
                      _buildRegistrationFlow(state),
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
            labelText: 'Mobile Number *',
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
              _mode = _MemberAuthMode.forgotPassword;
              _fpOtpSent = false;
              _fpOtpVerified = false;
            }),
            child: const Text('Forgot Password?'),
          ),
        ),
        if (_loginError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(_loginError!,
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

  Widget _buildForgotPasswordForm(AppState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Reset Password via Mobile OTP',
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
            labelText: 'Registered Mobile Number *',
            prefixText: '+91 ',
            prefixStyle:
                TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary),
            prefixIcon: Icon(Icons.phone_android),
          ),
        ),
        const SizedBox(height: 12),
        if (!_fpOtpSent)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                final phone = _fpPhoneCtrl.text.trim();
                if (phone.length != 10) {
                  _showError('Enter 10-digit mobile number.');
                  return;
                }
                final exists = state.members.any((m) => m.phone == phone);
                if (!exists) {
                  _showError('Mobile number not registered.');
                  return;
                }
                final res = await OtpService.sendOtp(phone);
                if (!mounted) return;
                _start20SecTimer();
                setState(() {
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
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                if (_secondsLeft == 0) {
                  _showError('OTP expired. Tap Resend OTP.');
                  return;
                }
                final ok = await OtpService.verifyOtp(
                  sent: _fpOtpResult!,
                  enteredCode: _fpOtpCtrl.text,
                );
                if (!mounted) return;
                if (!ok) {
                  _showError('Invalid OTP');
                  return;
                }
                _otpTimer?.cancel();
                setState(() => _fpOtpVerified = true);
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
                  _showError('Password must be at least 4 characters.');
                  return;
                }
                await state.resetMemberPassword(
                  phone: _fpPhoneCtrl.text.trim(),
                  newPassword: _fpNewPassCtrl.text.trim(),
                );
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Password updated! Please login.')),
                );
                setState(() => _mode = _MemberAuthMode.login);
              },
              child: const Text('Save New Password'),
            ),
          ),
        ],
        TextButton(
          onPressed: () => setState(() => _mode = _MemberAuthMode.login),
          child: const Text('Back to Login'),
        ),
      ],
    );
  }

  Widget _buildRegistrationFlow(AppState state) {
    if (state.hostels.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'No homestays available yet. Owner must create a homestay first.',
          textAlign: TextAlign.center,
        ),
      );
    }

    if (_regStep == 1) {
      return Column(
        children: [
          const Icon(Icons.sms_outlined, size: 42, color: AppTheme.accent),
          const SizedBox(height: 10),
          Text('Verify Mobile: +91 ${_phoneCtrl.text.trim()}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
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
          const SizedBox(height: 10),
          Text(
            _secondsLeft > 0
                ? 'OTP expires in $_secondsLeft s'
                : 'OTP expired — tap Resend OTP',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: _secondsLeft > 0 ? AppTheme.accent : AppTheme.danger,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _otpCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Enter 6-digit OTP'),
          ),
          const SizedBox(height: 16),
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
          if (_regOtpResult?.fallbackCode != null)
            TextButton.icon(
              onPressed: () => WhatsAppService.openWhatsApp(
                phone: _phoneCtrl.text.trim(),
                message:
                    'Nakshatra Homestay OTP: ${_regOtpResult!.fallbackCode}',
              ),
              icon: const Icon(Icons.chat, size: 16),
              label: const Text('Open OTP in WhatsApp'),
            ),
        ],
      );
    }

    if (_regStep == 2) {
      return Column(
        children: [
          const Icon(Icons.lock_reset, size: 42, color: AppTheme.success),
          const SizedBox(height: 10),
          const Text('Create Your Password',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          TextField(
            controller: _newPassCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'New Password *'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirmPassCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Confirm Password *'),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : _completeRegistration,
              child: const Text('Create Password & Login'),
            ),
          ),
        ],
      );
    }

    // Step 0: Details + Mandatory KYC Front/Back with live preview
    return Form(
      key: _regFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: GestureDetector(
              onTap: () async {
                final url = await _pickImageAsDataUrl();
                if (url != null) setState(() => _profilePhotoDataUrl = url);
              },
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppTheme.accentLight,
                    backgroundImage: _profilePhotoDataUrl != null
                        ? MemoryImage(
                            base64Decode(_profilePhotoDataUrl!.split(',').last))
                        : null,
                    child: _profilePhotoDataUrl == null
                        ? const Icon(Icons.add_a_photo,
                            size: 26, color: AppTheme.accent)
                        : null,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _profilePhotoDataUrl == null
                        ? 'Upload Profile Photo *'
                        : 'Profile Photo Uploaded ✓',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _profilePhotoDataUrl == null
                          ? AppTheme.danger
                          : AppTheme.success,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<Hostel>(
            value: _selectedHostel,
            decoration:
                const InputDecoration(labelText: 'Select Homestay *'),
            items: state.hostels
                .map((h) => DropdownMenuItem(
                    value: h, child: Text('${h.name} (${h.location})')))
                .toList(),
            onChanged: (h) => setState(() => _selectedHostel = h),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Member Name *'),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Name is mandatory' : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            decoration: const InputDecoration(
              labelText: 'Mobile Number *',
              prefixText: '+91 ',
              prefixStyle: TextStyle(
                  fontWeight: FontWeight.bold, color: AppTheme.primary),
            ),
            validator: (v) => (v == null || v.trim().length != 10)
                ? '10-digit Indian mobile number is mandatory'
                : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _addressCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Home Address *'),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Home address is mandatory'
                : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _stayReasonCtrl,
            decoration: const InputDecoration(
              labelText: 'Reason for Staying *',
              hintText: 'e.g. Working Professional, Student',
              helperText: 'Example: Working Professional or Studying nearby',
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Stay reason is mandatory'
                : null,
          ),
          const SizedBox(height: 14),
          const Text('Mandatory ID Proof (Front & Back Photos) *',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _idProofType,
            decoration: const InputDecoration(labelText: 'ID Proof Type *'),
            items: const [
              DropdownMenuItem(
                  value: 'Aadhaar Card', child: Text('Aadhaar Card')),
              DropdownMenuItem(value: 'PAN Card', child: Text('PAN Card')),
              DropdownMenuItem(
                  value: 'Driving License', child: Text('Driving License')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _idProofType = v);
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _IdUploadBox(
                  label: 'Front Side *',
                  imageDataUrl: _idFrontDataUrl,
                  onTap: () async {
                    final url = await _pickImageAsDataUrl();
                    if (url != null) setState(() => _idFrontDataUrl = url);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _IdUploadBox(
                  label: 'Back Side *',
                  imageDataUrl: _idBackDataUrl,
                  onTap: () async {
                    final url = await _pickImageAsDataUrl();
                    if (url != null) setState(() => _idBackDataUrl = url);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _proceedRegStep1ToOtp,
              child: const Text('Send OTP & Verify Mobile'),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdUploadBox extends StatelessWidget {
  final String label;
  final String? imageDataUrl;
  final VoidCallback onTap;

  const _IdUploadBox({
    required this.label,
    required this.imageDataUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final uploaded = imageDataUrl != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: uploaded
              ? AppTheme.success.withValues(alpha: 0.08)
              : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: uploaded ? AppTheme.success : const Color(0xFFCBD5E1),
          ),
        ),
        child: Column(
          children: [
            if (uploaded && imageDataUrl!.startsWith('data:image'))
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  base64Decode(imageDataUrl!.split(',').last),
                  height: 80,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              )
            else
              const Icon(Icons.upload_file, color: AppTheme.primary),
            const SizedBox(height: 6),
            Text(
              uploaded ? '$label ✓' : 'Upload $label',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: uploaded ? AppTheme.success : AppTheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
