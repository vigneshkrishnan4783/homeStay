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

class MemberLoginPage extends StatefulWidget {
  const MemberLoginPage({super.key});

  @override
  State<MemberLoginPage> createState() => _MemberLoginPageState();
}

class _MemberLoginPageState extends State<MemberLoginPage> {
  bool _isNewMember = false;

  // Login controllers
  final _loginJoinCodeCtrl = TextEditingController();
  final _loginPhoneCtrl = TextEditingController();
  final _loginPassCtrl = TextEditingController();
  String? _loginError;
  bool _loading = false;

  // Registration controllers
  final _regFormKey = GlobalKey<FormState>();
  final _regJoinCodeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _stayReasonCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  Hostel? _selectedHostel;
  String _idProofType = 'Aadhaar Card';
  String? _profilePhotoDataUrl;
  String? _idFrontDataUrl;
  String? _idBackDataUrl;

  @override
  void dispose() {
    _loginJoinCodeCtrl.dispose();
    _loginPhoneCtrl.dispose();
    _loginPassCtrl.dispose();
    _regJoinCodeCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _stayReasonCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<String?> _pickImageAsDataUrl() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 480,
      imageQuality: 55,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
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
          joinCode: _loginJoinCodeCtrl.text,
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

  Future<void> _handleRegisterAndLogin() async {
    if (!_regFormKey.currentState!.validate()) return;
    if (_selectedHostel == null) {
      _showError('PG / Hostel selection is mandatory.');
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

    setState(() => _loading = true);
    final state = context.read<AppState>();
    final uid = state.generateUniqueId(_selectedHostel!.name);
    final password = _passCtrl.text.trim();

    final newMember = Member(
      id: const Uuid().v4(),
      businessId: _selectedHostel!.businessId,
      uniqueId: uid,
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      password: password,
      address: _addressCtrl.text.trim(),
      stayReason: _stayReasonCtrl.text.trim(),
      hostelId: _selectedHostel!.id,
      hostelName: _selectedHostel!.name,
      roomNumber: '-',
      joinDate: DateTime.now(),
      monthlyRent: 0, // Assigned by Admin after registration
      photoUrl: _profilePhotoDataUrl,
      idProofType: _idProofType,
      idProofFrontUrl: _idFrontDataUrl,
      idProofBackUrl: _idBackDataUrl,
      isVerifiedByAdmin: false,
    );

    await state.addMember(newMember);
    await state.loginAsMember(newMember.phone, password: password);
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
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: false,
                          label: Text('Existing Member'),
                          icon: Icon(Icons.login),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text('New Member'),
                          icon: Icon(Icons.person_add),
                        ),
                      ],
                      selected: {_isNewMember},
                      onSelectionChanged: (s) => setState(() {
                        _isNewMember = s.first;
                        _loginError = null;
                      }),
                    ),
                    const SizedBox(height: 20),
                    if (!_isNewMember)
                      _buildLoginForm()
                    else
                      _buildRegisterForm(state),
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
          controller: _loginJoinCodeCtrl,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'PG Join Code (Optional, e.g. NAK-4821)',
            prefixIcon: Icon(Icons.qr_code),
          ),
        ),
        const SizedBox(height: 12),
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
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Forgot Password?'),
                  content: const Text(
                    'Please contact the PG Owner to view or reset your password from the Owner Dashboard.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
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

  Widget _buildRegisterForm(AppState state) {
    final matchedBiz = _regJoinCodeCtrl.text.trim().isEmpty
        ? (state.allBusinesses.isNotEmpty ? state.allBusinesses.first : null)
        : state.findBusinessByJoinCode(_regJoinCodeCtrl.text);

    final availableHostels = matchedBiz == null
        ? state.hostels
        : state.hostels
            .where((h) => h.businessId == matchedBiz.id)
            .toList();

    if (_selectedHostel != null &&
        !availableHostels.any((h) => h.id == _selectedHostel!.id)) {
      _selectedHostel = availableHostels.isNotEmpty ? availableHostels.first : null;
    } else if (_selectedHostel == null && availableHostels.isNotEmpty) {
      _selectedHostel = availableHostels.first;
    }

    return Form(
      key: _regFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _regJoinCodeCtrl,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'PG Join Code * (Ask your PG Owner)',
              hintText: 'e.g. NAK-4821',
              prefixIcon: const Icon(Icons.vpn_key_outlined),
              helperText: matchedBiz != null
                  ? 'PG Business: ${matchedBiz.businessName}'
                  : 'Enter the Join Code shared by your PG Owner',
            ),
          ),
          const SizedBox(height: 14),
          if (availableHostels.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'No PG / Hostels found for this Join Code yet.',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            )
          else ...[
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
                const InputDecoration(labelText: 'Select PG / Hostel *'),
            items: availableHostels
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
                ? '10-digit mobile number is mandatory'
                : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _passCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Create Password *',
              prefixIcon: Icon(Icons.lock_outline),
            ),
            validator: (v) => (v == null || v.trim().length < 4)
                ? 'Password (min 4 chars) is mandatory'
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
              onPressed: _loading ? null : _handleRegisterAndLogin,
              child: const Text('Register & Login'),
            ),
          ),
          ],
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
