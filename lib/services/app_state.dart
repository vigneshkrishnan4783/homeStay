import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../core/utils/rent_calculator.dart';
import '../firebase_options.dart';
import '../models/business_model.dart';
import '../models/complaint_model.dart';
import '../models/hostel_expense_model.dart';
import '../models/hostel_model.dart';
import '../models/member_model.dart';
import '../models/payment_model.dart';
import '../models/phone_change_request_model.dart';
import 'notification_service.dart';

enum UserRole { none, admin, member, superAdmin }

class HostelMonthlyProfit {
  final Hostel hostel;
  final String monthKey;
  final int memberCount;
  final double rentCollected;
  final HostelExpense expense;

  const HostelMonthlyProfit({
    required this.hostel,
    required this.monthKey,
    required this.memberCount,
    required this.rentCollected,
    required this.expense,
  });

  double get totalExpenses => expense.totalExpenses;
  double get netProfit => rentCollected - totalExpenses;
}

class AppState extends ChangeNotifier {
  final _uuid = const Uuid();

  // Platform Company Info (shown under Powered by in Owner Upgrade/Support)
  static const String platformCompanyName = 'Z2H Innovations';
  static const String platformSupportEmail = 'support@z2hinnovations.com';
  static const String superAdminSecret = 'Z2H@Super2026';

  bool _firebaseReady = false;
  bool get firebaseReady => _firebaseReady;

  UserRole _role = UserRole.none;
  UserRole get role => _role;

  String? _currentBusinessId;
  String? get currentBusinessId => _currentBusinessId;

  BusinessTenant? get currentBusiness {
    if (_currentBusinessId == null) return null;
    try {
      return _businesses.firstWhere((b) => b.id == _currentBusinessId);
    } catch (_) {
      return null;
    }
  }

  String? _loggedInMemberId;
  Member? get currentMember {
    if (_loggedInMemberId == null) return null;
    try {
      return _members.firstWhere((m) => m.id == _loggedInMemberId);
    } catch (_) {
      return null;
    }
  }

  DateTime? _simulatedDate;
  DateTime get effectiveDate => _simulatedDate ?? DateTime.now();
  bool get isSimulatingDate => _simulatedDate != null;

  void setSimulatedDate(DateTime? date) {
    _simulatedDate = date;
    notifyListeners();
  }

  final List<BusinessTenant> _businesses = [];
  final List<PlatformSupportRequest> _supportRequests = [];
  final List<Map<String, dynamic>> _admins = [];
  final List<Hostel> _hostels = [];
  final List<Member> _members = [];
  final List<RentPayment> _payments = [];
  final List<PhoneChangeRequest> _phoneRequests = [];
  final List<Complaint> _complaints = [];
  final List<HostelExpense> _expenses = [];
  final List<ReminderAlert> _triggeredReminders = [];

  // Super-Admin global getters
  List<BusinessTenant> get allBusinesses => List.unmodifiable(_businesses);
  List<PlatformSupportRequest> get supportRequests =>
      List.unmodifiable(_supportRequests);
  List<Member> get allPlatformMembers => List.unmodifiable(_members);
  double get totalPlatformRevenue => _businesses.fold<double>(
      0, (total, b) => total + b.totalPaidToPlatform);

  // Tenant-scoped getters (isolated per PG Business!)
  List<Hostel> get hostels => List.unmodifiable(
        _currentBusinessId == null
            ? _hostels
            : _hostels
                .where((h) => h.businessId == _currentBusinessId)
                .toList(),
      );

  List<Member> get members => List.unmodifiable(
        _currentBusinessId == null
            ? _members
            : _members
                .where((m) => m.businessId == _currentBusinessId)
                .toList(),
      );

  List<RentPayment> get payments => List.unmodifiable(
        _currentBusinessId == null
            ? _payments
            : _payments
                .where((p) => p.businessId == _currentBusinessId)
                .toList(),
      );

  List<PhoneChangeRequest> get phoneRequests => List.unmodifiable(
        _currentBusinessId == null
            ? _phoneRequests
            : _phoneRequests
                .where((r) => r.businessId == _currentBusinessId)
                .toList(),
      );

  List<Complaint> get complaints => List.unmodifiable(
        _currentBusinessId == null
            ? _complaints
            : _complaints
                .where((c) => c.businessId == _currentBusinessId)
                .toList(),
      );

  List<HostelExpense> get expenses => List.unmodifiable(
        _currentBusinessId == null
            ? _expenses
            : _expenses
                .where((e) => e.businessId == _currentBusinessId)
                .toList(),
      );

  List<ReminderAlert> get triggeredReminders =>
      List.unmodifiable(_triggeredReminders);

  /// Free plan allows up to 15 active members per PG Business.
  bool get canAddMoreMembers {
    final biz = currentBusiness;
    if (biz == null) return true;
    return members.length < biz.memberLimit;
  }

  bool get showAdsForCurrentTenant {
    final biz = currentBusiness;
    if (biz == null) return true;
    return biz.adsEnabled;
  }

  String get activeThemeKey => currentBusiness?.themeKey ?? 'midnightGold';
  String get activeLanguage => currentBusiness?.languageCode ?? 'en';
  String get activeIconKey => currentBusiness?.iconKey ?? 'apartment';

  Future<void> updateBusinessAppearance({
    String? themeKey,
    String? languageCode,
    String? iconKey,
  }) async {
    if (_currentBusinessId == null) return;
    final idx = _businesses.indexWhere((b) => b.id == _currentBusinessId);
    if (idx == -1) return;
    final updated = _businesses[idx].copyWith(
      themeKey: themeKey,
      languageCode: languageCode,
      iconKey: iconKey,
    );
    _businesses[idx] = updated;
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!
            .collection('businesses')
            .doc(updated.id)
            .update({
          'themeKey': updated.themeKey,
          'languageCode': updated.languageCode,
          'iconKey': updated.iconKey,
        });
      } catch (_) {}
    }
    notifyListeners();
  }

  FirebaseFirestore? get _db =>
      _firebaseReady ? FirebaseFirestore.instance : null;

  String _ownerWhatsAppPhone = '';
  String get ownerWhatsAppPhone => _ownerWhatsAppPhone;

  Future<void> setOwnerWhatsAppPhone(String phone) async {
    _ownerWhatsAppPhone = phone.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('owner_whatsapp_phone', _ownerWhatsAppPhone);
    notifyListeners();
  }

  Future<void> restoreSessionImmediately() async {
    await _loadFromLocalCache();
    notifyListeners();
  }

  Future<void> initialize({required bool firebaseInitialized}) async {
    _firebaseReady = firebaseInitialized && DefaultFirebaseOptions.isConfigured;
    await _loadFromLocalCache();
    notifyListeners();
    if (_firebaseReady) {
      await _loadFromFirestore();
      await _saveToLocalCache();
    }
    notifyListeners();
  }

  Future<void> _loadFromFirestore() async {
    final db = _db;
    if (db == null) return;
    try {
      final bSnap = await db
          .collection('businesses')
          .get()
          .timeout(const Duration(seconds: 4));
      _businesses
        ..clear()
        ..addAll(
            bSnap.docs.map((d) => BusinessTenant.fromMap(d.id, d.data())));

      final srSnap = await db
          .collection('support_requests')
          .get()
          .timeout(const Duration(seconds: 4));
      _supportRequests
        ..clear()
        ..addAll(srSnap.docs
            .map((d) => PlatformSupportRequest.fromMap(d.id, d.data())));

      final aSnap = await db
          .collection('admins')
          .get()
          .timeout(const Duration(seconds: 4));
      _admins
        ..clear()
        ..addAll(aSnap.docs.map((d) => {'id': d.id, ...d.data()}));

      final hSnap = await db
          .collection('hostels')
          .get()
          .timeout(const Duration(seconds: 4));
      _hostels
        ..clear()
        ..addAll(hSnap.docs.map((d) => Hostel.fromMap(d.id, d.data())));

      final mSnap = await db
          .collection('members')
          .get()
          .timeout(const Duration(seconds: 4));
      _members
        ..clear()
        ..addAll(mSnap.docs.map((d) => Member.fromMap(d.id, d.data())));

      final pSnap = await db.collection('payments').get();
      _payments
        ..clear()
        ..addAll(pSnap.docs.map((d) => RentPayment.fromMap(d.id, d.data())));

      final rSnap = await db.collection('phone_change_requests').get();
      _phoneRequests
        ..clear()
        ..addAll(
            rSnap.docs.map((d) => PhoneChangeRequest.fromMap(d.id, d.data())));

      final cSnap = await db.collection('complaints').get();
      _complaints.clear();
      for (final doc in cSnap.docs) {
        final msgSnap = await doc.reference
            .collection('messages')
            .orderBy('sentAt')
            .get();
        final msgs = msgSnap.docs
            .map((m) => ComplaintMessage.fromMap(m.id, m.data()))
            .toList();
        _complaints.add(Complaint.fromMap(doc.id, doc.data(), messages: msgs));
      }

      final eSnap = await db.collection('hostel_expenses').get();
      _expenses
        ..clear()
        ..addAll(eSnap.docs.map((d) => HostelExpense.fromMap(d.id, d.data())));
    } catch (e) {
      debugPrint('Firestore load error: $e');
    }
  }

  Future<void> _saveToLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'cache_businesses',
        jsonEncode(_businesses.map((e) => {'id': e.id, ...e.toMap()}).toList()),
      );
      await prefs.setString(
        'cache_support_reqs',
        jsonEncode(
            _supportRequests.map((e) => {'id': e.id, ...e.toMap()}).toList()),
      );
      await prefs.setString('cache_admins', jsonEncode(_admins));
      await prefs.setString(
        'cache_hostels',
        jsonEncode(_hostels.map((e) => {'id': e.id, ...e.toMap()}).toList()),
      );
      await prefs.setString(
        'cache_members',
        jsonEncode(_members.map((e) => {'id': e.id, ...e.toMap()}).toList()),
      );
      await prefs.setString(
        'cache_payments',
        jsonEncode(_payments.map((e) => {'id': e.id, ...e.toMap()}).toList()),
      );
      await prefs.setString(
        'cache_phone_reqs',
        jsonEncode(
            _phoneRequests.map((e) => {'id': e.id, ...e.toMap()}).toList()),
      );
      await prefs.setString(
        'cache_expenses',
        jsonEncode(_expenses.map((e) => {'id': e.id, ...e.toMap()}).toList()),
      );
    } catch (e) {
      debugPrint('Local cache save error: $e');
    }
  }

  Future<void> _loadFromLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bStr = prefs.getString('cache_businesses');
      if (bStr != null && _businesses.isEmpty) {
        final list = jsonDecode(bStr) as List;
        _businesses.addAll(list.map((e) => BusinessTenant.fromMap(
            e['id'] as String, Map<String, dynamic>.from(e))));
      }
      final srStr = prefs.getString('cache_support_reqs');
      if (srStr != null && _supportRequests.isEmpty) {
        final list = jsonDecode(srStr) as List;
        _supportRequests.addAll(list.map((e) => PlatformSupportRequest.fromMap(
            e['id'] as String, Map<String, dynamic>.from(e))));
      }
      final aStr = prefs.getString('cache_admins');
      if (aStr != null && _admins.isEmpty) {
        final list = jsonDecode(aStr) as List;
        _admins.addAll(list.map((e) => Map<String, dynamic>.from(e)));
      }
      final hStr = prefs.getString('cache_hostels');
      if (hStr != null && _hostels.isEmpty) {
        final list = jsonDecode(hStr) as List;
        _hostels.addAll(list.map((e) =>
            Hostel.fromMap(e['id'] as String, Map<String, dynamic>.from(e))));
      }
      final mStr = prefs.getString('cache_members');
      if (mStr != null && _members.isEmpty) {
        final list = jsonDecode(mStr) as List;
        _members.addAll(list.map((e) =>
            Member.fromMap(e['id'] as String, Map<String, dynamic>.from(e))));
      }
      final pStr = prefs.getString('cache_payments');
      if (pStr != null && _payments.isEmpty) {
        final list = jsonDecode(pStr) as List;
        _payments.addAll(list.map((e) => RentPayment.fromMap(
            e['id'] as String, Map<String, dynamic>.from(e))));
      }
      final rStr = prefs.getString('cache_phone_reqs');
      if (rStr != null && _phoneRequests.isEmpty) {
        final list = jsonDecode(rStr) as List;
        _phoneRequests.addAll(list.map((e) => PhoneChangeRequest.fromMap(
            e['id'] as String, Map<String, dynamic>.from(e))));
      }
      final eStr = prefs.getString('cache_expenses');
      if (eStr != null && _expenses.isEmpty) {
        final list = jsonDecode(eStr) as List;
        _expenses.addAll(list.map((e) => HostelExpense.fromMap(
            e['id'] as String, Map<String, dynamic>.from(e))));
      }
      _ownerWhatsAppPhone = prefs.getString('owner_whatsapp_phone') ?? '';

      // Restore login session across browser/app refresh
      final savedRole = prefs.getString('session_role');
      final savedBizId = prefs.getString('session_business_id');
      final savedMemberId = prefs.getString('session_member_id');
      final savedMemberJson = prefs.getString('session_member_json');

      if (savedRole == 'superAdmin') {
        _role = UserRole.superAdmin;
      } else if (savedRole == 'admin') {
        _role = UserRole.admin;
        _currentBusinessId = savedBizId;
      } else if (savedRole == 'member' && savedMemberId != null) {
        if (!_members.any((m) => m.id == savedMemberId) &&
            savedMemberJson != null) {
          final map = Map<String, dynamic>.from(jsonDecode(savedMemberJson));
          _members.add(Member.fromMap(savedMemberId, map));
        }
        try {
          final m = _members.firstWhere((m) => m.id == savedMemberId);
          _role = UserRole.member;
          _loggedInMemberId = savedMemberId;
          _currentBusinessId = m.businessId.isNotEmpty ? m.businessId : savedBizId;
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Local cache load error: $e');
    }
  }

  // ---------------- AUTH & MULTI-TENANT ONBOARDING ----------------

  String _generateJoinCode(String businessName) {
    final clean = businessName.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    final prefix = clean.length >= 3 ? clean.substring(0, 3) : 'PG';
    final num = 1000 + Random().nextInt(9000);
    return '$prefix-$num';
  }

  Future<BusinessTenant?> registerBusinessOwner({
    required String businessName,
    required String ownerName,
    required String phone,
    required String password,
    String? licenseDocUrl,
  }) async {
    final cleanPhone = phone.trim();
    if (_businesses.any((b) => b.ownerPhone == cleanPhone)) {
      return null;
    }
    final biz = BusinessTenant(
      id: _uuid.v4(),
      businessName: businessName.trim(),
      ownerName: ownerName.trim(),
      ownerPhone: cleanPhone,
      ownerPassword: password.trim(),
      joinCode: _generateJoinCode(businessName),
      licenseDocUrl: licenseDocUrl,
      plan: SubscriptionPlan.free,
      createdAt: DateTime.now(),
    );
    _businesses.add(biz);
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!.collection('businesses').doc(biz.id).set(biz.toMap());
      } catch (_) {}
    }

    _role = UserRole.admin;
    _currentBusinessId = biz.id;
    _loggedInMemberId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_role', 'admin');
    await prefs.setString('session_business_id', biz.id);
    await prefs.remove('session_member_id');
    notifyListeners();
    return biz;
  }

  Future<bool> loginBusinessOwner({
    required String phone,
    required String password,
  }) async {
    final cleanPhone = phone.trim();
    try {
      final biz = _businesses.firstWhere(
        (b) => b.ownerPhone == cleanPhone && b.ownerPassword == password.trim(),
      );
      _role = UserRole.admin;
      _currentBusinessId = biz.id;
      _loggedInMemberId = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('session_role', 'admin');
      await prefs.setString('session_business_id', biz.id);
      await prefs.remove('session_member_id');
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  BusinessTenant? findBusinessByJoinCode(String code) {
    final q = code.trim().toUpperCase();
    try {
      return _businesses.firstWhere((b) => b.joinCode.toUpperCase() == q);
    } catch (_) {
      return null;
    }
  }

  Future<bool> loginSuperAdmin(String secret) async {
    if (secret.trim() != superAdminSecret) return false;
    _role = UserRole.superAdmin;
    _currentBusinessId = null;
    _loggedInMemberId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_role', 'superAdmin');
    notifyListeners();
    return true;
  }

  Future<void> updateAdminPasswordInDb(String newPassword) async {
    final trimmed = newPassword.trim();
    if (trimmed.isEmpty) return;
    if (_currentBusinessId != null) {
      final idx = _businesses.indexWhere((b) => b.id == _currentBusinessId);
      if (idx != -1) {
        _businesses[idx] = _businesses[idx].copyWith(ownerPassword: trimmed);
        await _saveToLocalCache();
        if (_db != null) {
          try {
            await _db!
                .collection('businesses')
                .doc(_currentBusinessId)
                .update({'ownerPassword': trimmed});
          } catch (_) {}
        }
      }
    }
    notifyListeners();
  }

  Future<Member?> loginAsMember(String phoneOrUniqueId,
      {String? password, String? joinCode}) async {
    final query = phoneOrUniqueId.trim().toLowerCase();
    try {
      final match = _members.firstWhere((m) {
        final idMatch = m.phone.toLowerCase() == query ||
            m.uniqueId.toLowerCase() == query;
        if (!idMatch) return false;
        if (joinCode != null && joinCode.trim().isNotEmpty) {
          final biz = findBusinessByJoinCode(joinCode);
          if (biz == null || m.businessId != biz.id) return false;
        }
        return true;
      });

      if (password != null &&
          match.password.isNotEmpty &&
          match.password != password) {
        return null;
      }
      if (_firebaseReady) {
        try {
          if (FirebaseAuth.instance.currentUser == null) {
            await FirebaseAuth.instance.signInAnonymously();
          }
        } catch (_) {}
      }
      _role = UserRole.member;
      _loggedInMemberId = match.id;
      _currentBusinessId = match.businessId;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('session_role', 'member');
      await prefs.setString('session_member_id', match.id);
      await prefs.setString('session_business_id', match.businessId);
      await prefs.setString(
        'session_member_json',
        jsonEncode({'id': match.id, ...match.toMap()}),
      );
      notifyListeners();
      return match;
    } catch (_) {
      return null;
    }
  }

  Future<void> logout() async {
    _role = UserRole.none;
    _currentBusinessId = null;
    _loggedInMemberId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('session_role');
    await prefs.remove('session_business_id');
    await prefs.remove('session_member_id');
    await prefs.remove('session_member_json');
    notifyListeners();
  }

  // ---------------- PLATFORM SUBSCRIPTIONS & SUPPORT ----------------

  Future<void> submitSupportRequest({
    required String requestedPlan,
    required String message,
  }) async {
    final biz = currentBusiness;
    if (biz == null) return;
    final req = PlatformSupportRequest(
      id: _uuid.v4(),
      businessId: biz.id,
      businessName: biz.businessName,
      ownerName: biz.ownerName,
      ownerPhone: biz.ownerPhone,
      requestedPlan: requestedPlan,
      message: message.trim(),
      createdAt: DateTime.now(),
    );
    _supportRequests.insert(0, req);
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!
            .collection('support_requests')
            .doc(req.id)
            .set(req.toMap());
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> updateBusinessPlan({
    required String businessId,
    required SubscriptionPlan plan,
    required double amountPaid,
  }) async {
    final idx = _businesses.indexWhere((b) => b.id == businessId);
    if (idx == -1) return;
    final b = _businesses[idx];
    final days = plan == SubscriptionPlan.proAdFreeSixMonth ? 180 : 30;
    final updated = b.copyWith(
      plan: plan,
      totalPaidToPlatform: b.totalPaidToPlatform + amountPaid,
      subscriptionExpiresAt: DateTime.now().add(Duration(days: days)),
    );
    _businesses[idx] = updated;
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!
            .collection('businesses')
            .doc(businessId)
            .set(updated.toMap());
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> resolveSupportRequest(String requestId) async {
    final idx = _supportRequests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final old = _supportRequests[idx];
    final updated = PlatformSupportRequest(
      id: old.id,
      businessId: old.businessId,
      businessName: old.businessName,
      ownerName: old.ownerName,
      ownerPhone: old.ownerPhone,
      requestedPlan: old.requestedPlan,
      message: old.message,
      status: 'approved',
      createdAt: old.createdAt,
    );
    _supportRequests[idx] = updated;
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!
            .collection('support_requests')
            .doc(requestId)
            .update({'status': 'approved'});
      } catch (_) {}
    }
    notifyListeners();
  }

  // ---------------- HOSTELS ----------------

  Future<void> addHostel(Hostel hostel) async {
    final scoped = Hostel(
      id: hostel.id,
      businessId: hostel.businessId.isNotEmpty
          ? hostel.businessId
          : (_currentBusinessId ?? ''),
      name: hostel.name,
      location: hostel.location,
      totalRooms: hostel.totalRooms,
      defaultMonthlyRent: hostel.defaultMonthlyRent,
      createdAt: hostel.createdAt,
    );
    _hostels.add(scoped);
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!.collection('hostels').doc(scoped.id).set(scoped.toMap());
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> updateHostel(Hostel updated) async {
    final idx = _hostels.indexWhere((h) => h.id == updated.id);
    if (idx == -1) return;
    _hostels[idx] = updated;
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!
            .collection('hostels')
            .doc(updated.id)
            .set(updated.toMap());
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> deleteHostel(String hostelId) async {
    _hostels.removeWhere((h) => h.id == hostelId);
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!.collection('hostels').doc(hostelId).delete();
      } catch (_) {}
    }
    notifyListeners();
  }

  // ---------------- MEMBERS & KYC ----------------

  String generateUniqueId(String hostelName) {
    final clean = hostelName.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    final prefix = clean.length >= 3 ? clean.substring(0, 3) : 'PG';
    final num = (members.length + 1).toString().padLeft(3, '0');
    return '$prefix-$num';
  }

  Future<void> addMember(Member member) async {
    final scoped = Member(
      id: member.id,
      businessId: member.businessId.isNotEmpty
          ? member.businessId
          : (_currentBusinessId ?? ''),
      uniqueId: member.uniqueId,
      name: member.name,
      phone: member.phone,
      password: member.password,
      address: member.address,
      stayReason: member.stayReason,
      hostelId: member.hostelId,
      hostelName: member.hostelName,
      roomNumber: member.roomNumber,
      joinDate: member.joinDate,
      monthlyRent: member.monthlyRent,
      photoUrl: member.photoUrl,
      idProofType: member.idProofType,
      idProofNumber: member.idProofNumber,
      idProofFrontUrl: member.idProofFrontUrl,
      idProofBackUrl: member.idProofBackUrl,
      aadhaarNumber: member.aadhaarNumber,
      aadhaarDocUrl: member.aadhaarDocUrl,
      panNumber: member.panNumber,
      panDocUrl: member.panDocUrl,
      fcmToken: member.fcmToken,
      authUid: member.authUid,
      isActive: member.isActive,
      isVerifiedByAdmin: member.isVerifiedByAdmin,
      delayReason: member.delayReason,
      delayUpdatedAt: member.delayUpdatedAt,
      manualPendingMonths: member.manualPendingMonths,
      manualPendingAmount: member.manualPendingAmount,
    );
    _members.add(scoped);
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!.collection('members').doc(scoped.id).set(scoped.toMap());
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> adminUpdateMember(Member updated) async {
    final idx = _members.indexWhere((m) => m.id == updated.id);
    if (idx != -1) {
      _members[idx] = updated;
      await _saveToLocalCache();
      if (_db != null) {
        try {
          await _db!
              .collection('members')
              .doc(updated.id)
              .set(updated.toMap());
        } catch (_) {}
      }
      notifyListeners();
    }
  }

  Future<void> adminDeleteMember(String memberId) async {
    _members.removeWhere((m) => m.id == memberId);
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!.collection('members').doc(memberId).delete();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> memberUpdateProfile({
    required String memberId,
    required String address,
    String? photoUrl,
  }) async {
    final idx = _members.indexWhere((m) => m.id == memberId);
    if (idx == -1) return;
    final updated = _members[idx].copyWith(
      address: address,
      photoUrl: photoUrl ?? _members[idx].photoUrl,
    );
    _members[idx] = updated;
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!.collection('members').doc(memberId).update({
          'address': address,
          if (photoUrl != null) 'photoUrl': photoUrl,
          'updatedAt': DateTime.now().toIso8601String(),
        });
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> saveMemberFcmToken(String memberId, String token) async {
    final idx = _members.indexWhere((m) => m.id == memberId);
    if (idx == -1) return;
    _members[idx] = _members[idx].copyWith(fcmToken: token);
    if (_db != null) {
      try {
        await _db!
            .collection('members')
            .doc(memberId)
            .update({'fcmToken': token});
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> verifyMemberByAdmin(String memberId) async {
    final idx = _members.indexWhere((m) => m.id == memberId);
    if (idx == -1) return;
    _members[idx] = _members[idx].copyWith(isVerifiedByAdmin: true);
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!
            .collection('members')
            .doc(memberId)
            .update({'isVerifiedByAdmin': true});
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> submitDelayReason({
    required String memberId,
    required String reason,
  }) async {
    final idx = _members.indexWhere((m) => m.id == memberId);
    if (idx == -1) return;
    final now = DateTime.now();
    _members[idx] = _members[idx].copyWith(
      delayReason: reason.trim(),
      delayUpdatedAt: now,
    );
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!.collection('members').doc(memberId).update({
          'delayReason': reason.trim(),
          'delayUpdatedAt': now.toIso8601String(),
        });
      } catch (_) {}
    }
    notifyListeners();
  }

  // ---------------- PHONE CHANGE REQUESTS ----------------

  Future<void> requestPhoneChange({
    required Member member,
    required String newPhone,
    required String reason,
  }) async {
    final req = PhoneChangeRequest(
      id: _uuid.v4(),
      businessId: member.businessId,
      memberId: member.id,
      memberName: member.name,
      uniqueId: member.uniqueId,
      oldPhone: member.phone,
      newPhone: newPhone.trim(),
      reason: reason.trim(),
      status: RequestStatus.pending,
      requestedAt: DateTime.now(),
    );
    _phoneRequests.insert(0, req);
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!
            .collection('phone_change_requests')
            .doc(req.id)
            .set(req.toMap());
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> reviewPhoneChangeRequest({
    required String requestId,
    required bool approve,
  }) async {
    final rIdx = _phoneRequests.indexWhere((r) => r.id == requestId);
    if (rIdx == -1) return;
    final req = _phoneRequests[rIdx];
    final updatedReq = req.copyWith(
      status: approve ? RequestStatus.approved : RequestStatus.rejected,
      reviewedAt: DateTime.now(),
    );
    _phoneRequests[rIdx] = updatedReq;

    if (approve) {
      final mIdx = _members.indexWhere((m) => m.id == req.memberId);
      if (mIdx != -1) {
        _members[mIdx] = _members[mIdx].copyWith(phone: req.newPhone);
        if (_db != null) {
          try {
            await _db!
                .collection('members')
                .doc(req.memberId)
                .update({'phone': req.newPhone});
          } catch (_) {}
        }
      }
    }
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!
            .collection('phone_change_requests')
            .doc(requestId)
            .update(updatedReq.toMap());
      } catch (_) {}
    }
    notifyListeners();
  }

  // ---------------- PAYMENTS & RENT STATS ----------------

  List<RentPayment> paymentsForMember(String memberId) {
    return _payments.where((p) => p.memberId == memberId).toList();
  }

  RentStatusSummary rentSummaryFor(Member member) {
    return RentCalculator.evaluate(
      member: member,
      memberPayments: paymentsForMember(member.id),
      referenceDate: effectiveDate,
    );
  }

  Future<void> recordPayment({
    required Member member,
    required int cycleIndex,
    required String gateway,
    required String transactionId,
    String status = 'paid',
  }) async {
    final payment = RentPayment(
      id: _uuid.v4(),
      businessId: member.businessId,
      memberId: member.id,
      memberName: member.name,
      hostelId: member.hostelId,
      amount: member.monthlyRent,
      cycleIndex: cycleIndex,
      cycleLabel: RentCalculator.cycleLabelFor(member.joinDate, cycleIndex),
      paidAt: DateTime.now(),
      gateway: gateway,
      transactionId: transactionId,
      status: status,
    );
    _payments.insert(0, payment);
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!.collection('payments').doc(payment.id).set(payment.toMap());
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> clearPaymentByAdmin(String paymentId) async {
    final idx = _payments.indexWhere((p) => p.id == paymentId);
    if (idx == -1) return;
    final p = _payments[idx];
    _payments[idx] = RentPayment(
      id: p.id,
      businessId: p.businessId,
      memberId: p.memberId,
      memberName: p.memberName,
      hostelId: p.hostelId,
      amount: p.amount,
      cycleIndex: p.cycleIndex,
      cycleLabel: p.cycleLabel,
      paidAt: p.paidAt,
      gateway: p.gateway,
      transactionId: p.transactionId,
      status: 'paid',
    );
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!
            .collection('payments')
            .doc(paymentId)
            .update({'status': 'paid'});
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> deletePayment(String paymentId) async {
    _payments.removeWhere((p) => p.id == paymentId);
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!.collection('payments').doc(paymentId).delete();
      } catch (_) {}
    }
    notifyListeners();
  }

  // ---------------- COMPLAINTS ----------------

  Future<void> createComplaint({
    required Member member,
    required String category,
    required String title,
    required String initialMessage,
  }) async {
    final now = DateTime.now();
    final msg = ComplaintMessage(
      id: _uuid.v4(),
      senderRole: 'member',
      senderName: member.name,
      text: initialMessage,
      sentAt: now,
    );
    final complaint = Complaint(
      id: _uuid.v4(),
      businessId: member.businessId,
      memberId: member.id,
      memberName: member.name,
      hostelId: member.hostelId,
      hostelName: member.hostelName,
      roomNumber: member.roomNumber,
      category: category,
      title: title,
      status: ComplaintStatus.open,
      createdAt: now,
      updatedAt: now,
      messages: [msg],
    );
    _complaints.insert(0, complaint);
    if (_db != null) {
      try {
        final ref = _db!.collection('complaints').doc(complaint.id);
        await ref.set(complaint.toMap());
        await ref.collection('messages').doc(msg.id).set(msg.toMap());
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> sendComplaintReply({
    required String complaintId,
    required String senderRole,
    required String senderName,
    required String text,
  }) async {
    final idx = _complaints.indexWhere((c) => c.id == complaintId);
    if (idx == -1 || text.trim().isEmpty) return;

    final now = DateTime.now();
    final msg = ComplaintMessage(
      id: _uuid.v4(),
      senderRole: senderRole,
      senderName: senderName,
      text: text.trim(),
      sentAt: now,
    );
    final existing = _complaints[idx];
    final nextStatus =
        senderRole == 'admin' && existing.status == ComplaintStatus.open
            ? ComplaintStatus.inProgress
            : existing.status;

    _complaints[idx] = existing.copyWith(
      status: nextStatus,
      updatedAt: now,
      messages: [...existing.messages, msg],
    );

    if (_db != null) {
      try {
        final ref = _db!.collection('complaints').doc(complaintId);
        await ref.update({
          'status': nextStatus.name,
          'updatedAt': now.toIso8601String(),
        });
        await ref.collection('messages').doc(msg.id).set(msg.toMap());
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> updateComplaintStatus(
      String complaintId, ComplaintStatus status) async {
    final idx = _complaints.indexWhere((c) => c.id == complaintId);
    if (idx == -1) return;
    final now = DateTime.now();
    _complaints[idx] = _complaints[idx].copyWith(status: status, updatedAt: now);
    if (_db != null) {
      try {
        await _db!.collection('complaints').doc(complaintId).update({
          'status': status.name,
          'updatedAt': now.toIso8601String(),
        });
      } catch (_) {}
    }
    notifyListeners();
  }

  // ---------------- EXPENSES & PROFIT ----------------

  HostelExpense expenseFor(String hostelId, String monthKey) {
    try {
      return _expenses.firstWhere(
        (e) => e.hostelId == hostelId && e.monthKey == monthKey,
      );
    } catch (_) {
      return HostelExpense(
        id: '${hostelId}_$monthKey',
        businessId: _currentBusinessId ?? '',
        hostelId: hostelId,
        monthKey: monthKey,
        updatedAt: DateTime.now(),
      );
    }
  }

  Future<void> saveHostelExpense(HostelExpense expense) async {
    final idx = _expenses.indexWhere(
      (e) => e.hostelId == expense.hostelId && e.monthKey == expense.monthKey,
    );
    if (idx != -1) {
      _expenses[idx] = expense;
    } else {
      _expenses.add(expense);
    }
    await _saveToLocalCache();
    if (_db != null) {
      try {
        await _db!
            .collection('hostel_expenses')
            .doc(expense.id)
            .set(expense.toMap());
      } catch (_) {}
    }
    notifyListeners();
  }

  HostelMonthlyProfit monthlyProfitFor(Hostel hostel, String monthKey) {
    final memberCount = members
        .where((m) => m.hostelId == hostel.id && m.isActive)
        .length;
    final rentCollected = payments
        .where((p) =>
            p.hostelId == hostel.id &&
            '${p.paidAt.year}-${p.paidAt.month.toString().padLeft(2, '0')}' ==
                monthKey)
        .fold<double>(0, (total, p) => total + p.amount);
    final exp = expenseFor(hostel.id, monthKey);
    return HostelMonthlyProfit(
      hostel: hostel,
      monthKey: monthKey,
      memberCount: memberCount,
      rentCollected: rentCollected,
      expense: exp,
    );
  }

  // ---------------- REMINDERS ----------------

  List<ReminderAlert> runDueReminderCheck() {
    final alerts = NotificationService.instance.evaluateDueReminders(
      members: members,
      allPayments: payments,
      referenceDate: effectiveDate,
    );
    _triggeredReminders
      ..clear()
      ..addAll(alerts);
    notifyListeners();
    return alerts;
  }
}
