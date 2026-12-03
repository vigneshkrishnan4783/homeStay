import 'dart:convert';
import 'package:flutter/material.dart';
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
  bool _isNewRegistration = false;
  final _loginInputCtrl = TextEditingController();
  String? _loginError;
  bool _loading = false;

  // Registration / Mandatory KYC fields
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _roomCtrl = TextEditingController();
  final _stayReasonCtrl = TextEditingController();
  final _idNumberCtrl = TextEditingController();

  Hostel? _selectedHostel;
  String _idProofType = 'Aadhaar Card';
  String? _profilePhotoDataUrl;
  String? _idFrontDataUrl;
  String? _idBackDataUrl;

  @override
  void dispose() {
    _loginInputCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _roomCtrl.dispose();
    _stayReasonCtrl.dispose();
    _idNumberCtrl.dispose();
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
    final b64 = base64Encode(bytes);
    return 'data:image/jpeg;base64,$b64';
  }

  Future<void> _handleExistingLogin() async {
    setState(() {
      _loginError = null;
      _loading = true;
    });
    final member =
        await context.read<AppState>().loginAsMember(_loginInputCtrl.text);
    if (!mounted) return;
    if (member == null) {
      setState(() {
        _loginError =
            'Mobile number or Unique ID not found. Please register as a New Member.';
        _loading = false;
      });
    } else {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _handleNewMemberCheckIn() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedHostel == null) {
      _showMsg('Please select a homestay location.');
      return;
    }
    if (_profilePhotoDataUrl == null) {
      _showMsg('Profile Photo is mandatory. Please upload your photo.');
      return;
    }
    if (_idFrontDataUrl == null || _idBackDataUrl == null) {
      _showMsg(
          'Both Front and Back photos of your $_idProofType are mandatory.');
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
      address: _addressCtrl.text.trim(),
      stayReason: _stayReasonCtrl.text.trim(),
      hostelId: _selectedHostel!.id,
      hostelName: _selectedHostel!.name,
      roomNumber: _roomCtrl.text.trim(),
      joinDate: DateTime.now(),
      monthlyRent: _selectedHostel!.defaultMonthlyRent,
      photoUrl: _profilePhotoDataUrl,
      idProofType: _idProofType,
      idProofNumber: _idNumberCtrl.text.trim(),
      idProofFrontUrl: _idFrontDataUrl,
      idProofBackUrl: _idBackDataUrl,
      aadhaarNumber:
          _idProofType == 'Aadhaar Card' ? _idNumberCtrl.text.trim() : null,
      panNumber: _idProofType == 'PAN Card' ? _idNumberCtrl.text.trim() : null,
    );

    await state.addMember(newMember);
    await state.loginAsMember(newMember.phone);

    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _showMsg(String msg) {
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
      appBar: AppBar(title: const Text('Member Login & Check-In')),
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
                          label: Text('New Check-In + KYC'),
                          icon: Icon(Icons.person_add),
                        ),
                      ],
                      selected: {_isNewRegistration},
                      onSelectionChanged: (s) =>
                          setState(() => _isNewRegistration = s.first),
                    ),
                    const SizedBox(height: 20),
                    if (!_isNewRegistration) ...[
                      TextField(
                        controller: _loginInputCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Registered Mobile Number or Unique ID',
                          prefixIcon: Icon(Icons.phone_android),
                        ),
                        onSubmitted: (_) => _handleExistingLogin(),
                      ),
                      if (_loginError != null) ...[
                        const SizedBox(height: 10),
                        Text(_loginError!,
                            style: const TextStyle(
                                color: AppTheme.danger, fontSize: 13)),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _handleExistingLogin,
                          child: const Text('Login'),
                        ),
                      ),
                    ] else if (state.hostels.isEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'No hostels added yet. Please ask the Owner to add a homestay first.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ] else ...[
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Mandatory Profile Photo
                            Center(
                              child: GestureDetector(
                                onTap: () async {
                                  final url = await _pickImageAsDataUrl();
                                  if (url != null) {
                                    setState(() => _profilePhotoDataUrl = url);
                                  }
                                },
                                child: Column(
                                  children: [
                                    CircleAvatar(
                                      radius: 38,
                                      backgroundColor: AppTheme.accentLight,
                                      backgroundImage: _profilePhotoDataUrl !=
                                              null
                                          ? MemoryImage(base64Decode(
                                              _profilePhotoDataUrl!
                                                  .split(',')
                                                  .last))
                                          : null,
                                      child: _profilePhotoDataUrl == null
                                          ? const Icon(Icons.add_a_photo,
                                              size: 28, color: AppTheme.accent)
                                          : null,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _profilePhotoDataUrl == null
                                          ? 'Upload Profile Photo * (Mandatory)'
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
                            const SizedBox(height: 16),

                            DropdownButtonFormField<Hostel>(
                              value: _selectedHostel,
                              decoration: const InputDecoration(
                                  labelText: 'Select Homestay *'),
                              items: state.hostels
                                  .map((h) => DropdownMenuItem(
                                      value: h, child: Text(h.name)))
                                  .toList(),
                              onChanged: (h) =>
                                  setState(() => _selectedHostel = h),
                            ),
                            const SizedBox(height: 12),

                            TextFormField(
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Full Name *'),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Name is required'
                                      : null,
                            ),
                            const SizedBox(height: 12),

                            TextFormField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                  labelText: 'Mobile Number *'),
                              validator: (v) =>
                                  (v == null || v.trim().length < 10)
                                      ? 'Valid 10-digit mobile number is mandatory'
                                      : null,
                            ),
                            const SizedBox(height: 12),

                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _roomCtrl,
                                    decoration: const InputDecoration(
                                        labelText: 'Room No *'),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'Required'
                                            : null,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 2,
                                  child: TextFormField(
                                    controller: _addressCtrl,
                                    decoration: const InputDecoration(
                                        labelText: 'Home Address *'),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'Address is required'
                                            : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Mandatory Stay Reason with clear example hint
                            TextFormField(
                              controller: _stayReasonCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Reason for Staying *',
                                hintText:
                                    'e.g. Working Professional (IT/Office), College Student, Exam Prep',
                                helperText:
                                    'Example: Working Professional or Student studying nearby',
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Please enter your reason for staying'
                                      : null,
                            ),
                            const SizedBox(height: 16),

                            const Text(
                              'Mandatory ID Proof (Upload Both Sides) *',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),

                            DropdownButtonFormField<String>(
                              value: _idProofType,
                              decoration: const InputDecoration(
                                  labelText: 'Select ID Proof Type *'),
                              items: const [
                                DropdownMenuItem(
                                    value: 'Aadhaar Card',
                                    child: Text('Aadhaar Card')),
                                DropdownMenuItem(
                                    value: 'PAN Card', child: Text('PAN Card')),
                                DropdownMenuItem(
                                    value: 'Driving License',
                                    child: Text('Driving License')),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _idProofType = v);
                              },
                            ),
                            const SizedBox(height: 10),

                            TextFormField(
                              controller: _idNumberCtrl,
                              decoration: InputDecoration(
                                  labelText: '$_idProofType Number *'),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? '$_idProofType number is mandatory'
                                      : null,
                            ),
                            const SizedBox(height: 12),

                            Row(
                              children: [
                                Expanded(
                                  child: _IdUploadBox(
                                    label: 'Front Side *',
                                    uploaded: _idFrontDataUrl != null,
                                    onTap: () async {
                                      final url = await _pickImageAsDataUrl();
                                      if (url != null) {
                                        setState(() => _idFrontDataUrl = url);
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _IdUploadBox(
                                    label: 'Back Side *',
                                    uploaded: _idBackDataUrl != null,
                                    onTap: () async {
                                      final url = await _pickImageAsDataUrl();
                                      if (url != null) {
                                        setState(() => _idBackDataUrl = url);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed:
                                    _loading ? null : _handleNewMemberCheckIn,
                                child: _loading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white),
                                      )
                                    : const Text('Complete Check-In & Login'),
                              ),
                            ),
                          ],
                        ),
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

class _IdUploadBox extends StatelessWidget {
  final String label;
  final bool uploaded;
  final VoidCallback onTap;

  const _IdUploadBox({
    required this.label,
    required this.uploaded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: uploaded
              ? AppTheme.success.withValues(alpha: 0.1)
              : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: uploaded ? AppTheme.success : const Color(0xFFCBD5E1),
          ),
        ),
        child: Column(
          children: [
            Icon(
              uploaded ? Icons.check_circle : Icons.upload_file,
              color: uploaded ? AppTheme.success : AppTheme.primary,
            ),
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
