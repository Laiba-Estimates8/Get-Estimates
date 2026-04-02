import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:office_suite/firebase_options.dart';

/// Pre-defined demo accounts. Employee ID is the login credential.
/// Password for all: 12345678
const String _kDemoPassword = '12345678';

const List<Map<String, dynamic>> _kDemoUsers = [
  // ── Super Admin (1) ──
  {
    'employeeId': 'SA202602210001',
    'name': 'Ahmed Raza',
    'role': 'SuperAdmin',
    'phone': '+92 300 111 0001',
    'baseSalary': 250000,
  },
  // ── Admin / Operations Manager (1) ──
  {
    'employeeId': 'ADM202602210001',
    'name': 'Bilal Hussain',
    'role': 'OperationsManager',
    'phone': '+92 300 111 0002',
    'baseSalary': 200000,
  },
  // ── MA&G (3) ──
  {
    'employeeId': 'MAG202602210001',
    'name': 'Fatima Noor',
    'role': 'MAG',
    'phone': '+92 301 222 0001',
    'baseSalary': 150000,
  },
  {
    'employeeId': 'MAG202602210002',
    'name': 'Hassan Tariq',
    'role': 'MAG',
    'phone': '+92 301 222 0002',
    'baseSalary': 145000,
  },
  {
    'employeeId': 'MAG202602210003',
    'name': 'Sana Malik',
    'role': 'MAG',
    'phone': '+92 301 222 0003',
    'baseSalary': 140000,
  },
  // ── Sales Manager (3) ──
  {
    'employeeId': 'SM202602210001',
    'name': 'Usman Ali',
    'role': 'SalesManager',
    'phone': '+92 302 333 0001',
    'baseSalary': 160000,
  },
  {
    'employeeId': 'SM202602210002',
    'name': 'Ayesha Khan',
    'role': 'SalesManager',
    'phone': '+92 302 333 0002',
    'baseSalary': 155000,
  },
  {
    'employeeId': 'SM202602210003',
    'name': 'Rizwan Akbar',
    'role': 'SalesManager',
    'phone': '+92 302 333 0003',
    'baseSalary': 150000,
  },
  // ── Field Sales Executive (3) ──
  {
    'employeeId': 'FSE202602210001',
    'name': 'Kamran Shahid',
    'role': 'FSE',
    'phone': '+92 303 444 0001',
    'baseSalary': 80000,
  },
  {
    'employeeId': 'FSE202602210002',
    'name': 'Nadia Perveen',
    'role': 'FSE',
    'phone': '+92 303 444 0002',
    'baseSalary': 80000,
  },
  {
    'employeeId': 'FSE202602210003',
    'name': 'Zubair Iqbal',
    'role': 'FSE',
    'phone': '+92 303 444 0003',
    'baseSalary': 80000,
  },
  // ── Quality Control (3) ──
  {
    'employeeId': 'QC202602210001',
    'name': 'Mehreen Asif',
    'role': 'QC',
    'phone': '+92 304 555 0001',
    'baseSalary': 100000,
  },
  {
    'employeeId': 'QC202602210002',
    'name': 'Tariq Mehmood',
    'role': 'QC',
    'phone': '+92 304 555 0002',
    'baseSalary': 95000,
  },
  {
    'employeeId': 'QC202602210003',
    'name': 'Rabia Aslam',
    'role': 'QC',
    'phone': '+92 304 555 0003',
    'baseSalary': 90000,
  },
  // ── Vetting Officer (3) ──
  {
    'employeeId': 'VET202602210001',
    'name': 'Imran Javed',
    'role': 'VettingOfficer',
    'phone': '+92 305 666 0001',
    'baseSalary': 95000,
  },
  {
    'employeeId': 'VET202602210002',
    'name': 'Hira Batool',
    'role': 'VettingOfficer',
    'phone': '+92 305 666 0002',
    'baseSalary': 90000,
  },
  {
    'employeeId': 'VET202602210003',
    'name': 'Waqas Ahmed',
    'role': 'VettingOfficer',
    'phone': '+92 305 666 0003',
    'baseSalary': 88000,
  },
  // ── Customer Experience (3) ──
  {
    'employeeId': 'CX202602210001',
    'name': 'Amina Bibi',
    'role': 'CX',
    'phone': '+92 306 777 0001',
    'baseSalary': 85000,
  },
  {
    'employeeId': 'CX202602210002',
    'name': 'Shahzad Qureshi',
    'role': 'CX',
    'phone': '+92 306 777 0002',
    'baseSalary': 82000,
  },
  {
    'employeeId': 'CX202602210003',
    'name': 'Kiran Fatima',
    'role': 'CX',
    'phone': '+92 306 777 0003',
    'baseSalary': 80000,
  },
  // ── Human Resources (3) ──
  {
    'employeeId': 'HR202602210001',
    'name': 'Asad Mehmood',
    'role': 'HR',
    'phone': '+92 307 888 0001',
    'baseSalary': 120000,
  },
  {
    'employeeId': 'HR202602210002',
    'name': 'Saira Nawaz',
    'role': 'HR',
    'phone': '+92 307 888 0002',
    'baseSalary': 115000,
  },
  {
    'employeeId': 'HR202602210003',
    'name': 'Faisal Rashid',
    'role': 'HR',
    'phone': '+92 307 888 0003',
    'baseSalary': 110000,
  },
  // ── Finance & Accounts (1) ──
  {
    'employeeId': 'FA202602210001',
    'name': 'Zara Khalid',
    'role': 'FinanceAccounts',
    'phone': '+92 308 999 0001',
    'baseSalary': 130000,
  },
];

/// Derives the internal Firebase Auth email from an Employee ID.
String _toEmail(String employeeId) => '${employeeId.toLowerCase()}@crm.pk';

class SeedService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Seed ALL demo data (Firestore collections + Firebase Auth demo users).
  Future<void> seedAll() async {
    await Future.wait([
      seedDemoUsers(),
      _seedLeads(),
      _seedTasks(),
      _seedVendors(),
      _seedVettingRequests(),
      _seedReports(),
      _seedTickets(),
      _seedAttendance(),
      _seedPayroll(),
    ]);
  }

  /// Removes non-user business data collections.
  ///
  /// This is intentionally destructive for operational/demo records but keeps
  /// all user accounts and user profiles untouched.
  Future<void> clearDummyDataKeepUsers() async {
    await _deleteCollection('leads');
    await _deleteCollection('tasks');
    await _deleteCollection('vetting_requests');
    await _deleteCollection('reports');
    await _deleteCollection('tickets');
    await _deleteCollection('attendance');
    await _deleteCollection('payroll');
    await _deleteCollection('finance_transactions');
    await _deleteCollection('vetting_forms');
    await _deleteCollection('chat_threads');
    await _deleteCollection('hr_threads');
    await _deleteFabricatorsWithProjects();
  }

  /// Seeds realistic business dummy data for the last 6 months.
  ///
  /// Keeps existing users and replaces only non-user operational data.
  Future<void> seedBusinessDummyDataLastSixMonths() async {
    await clearDummyDataKeepUsers();

    final usersSnap =
        await _db.collection('users').where('isActive', isEqualTo: true).get();
    final users = usersSnap.docs.isNotEmpty
        ? usersSnap.docs
        : (await _db.collection('users').get()).docs;
    if (users.isEmpty) {
      throw Exception('No users found. Create users first, then seed data.');
    }

    final fseUsers =
        users.where((d) => _normRole(d.data()['role']) == 'fse').toList();
    final salesUsers = users.where((d) {
      final r = _normRole(d.data()['role']);
      return r == 'salesmanager' || r == 'mag';
    }).toList();
    final vetUsers = users
        .where((d) => _normRole(d.data()['role']) == 'vettingofficer')
        .toList();
    final creatorPool = salesUsers.isNotEmpty ? salesUsers : users;

    final months = _lastSixMonths();
    final leadRows = await _seedLeadsSixMonths(
      months: months,
      fseUsers: fseUsers,
      creatorPool: creatorPool,
    );
    await _seedTasksAndVettingSixMonths(
      leadRows: leadRows,
      fseUsers: fseUsers,
      vetUsers: vetUsers,
    );
    await _seedVendorsAndProjectsSixMonths(months: months);
    await _seedAttendanceSixMonths(
        months: months, users: users.take(10).toList());
    await _seedPayrollSixMonths(months: months, users: users.take(12).toList());
    await _seedFinanceTransactionsSixMonths(
      months: months,
      users: users,
      salesUsers: salesUsers,
      fseUsers: fseUsers,
    );
  }

  // ─────────────────────────── DEMO AUTH USERS ───────────────────────────

  /// Creates Firebase Auth accounts + Firestore profiles for all demo users.
  /// Uses a secondary FirebaseApp so the currently signed-in admin is NOT
  /// disturbed. Skips users that already exist (idempotent).
  Future<Map<String, int>> seedDemoUsers() async {
    int created = 0;
    int skipped = 0;

    FirebaseApp? secondaryApp;
    try {
      secondaryApp = await Firebase.initializeApp(
        name: 'seed_${DateTime.now().millisecondsSinceEpoch}',
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

      for (final u in _kDemoUsers) {
        final employeeId = u['employeeId'] as String;
        final email = _toEmail(employeeId);

        final existing = await _db
            .collection('users')
            .where('employeeId', isEqualTo: employeeId)
            .limit(1)
            .get();
        if (existing.docs.isNotEmpty) {
          skipped++;
          continue;
        }

        try {
          final cred = await secondaryAuth.createUserWithEmailAndPassword(
            email: email,
            password: _kDemoPassword,
          );
          final uid = cred.user!.uid;

          await _db.collection('users').doc(uid).set({
            'uid': uid,
            'name': u['name'],
            'role': u['role'],
            'employeeId': employeeId,
            'email': email,
            'phone': u['phone'],
            'baseSalary': u['baseSalary'],
            'isActive': true,
            'createdAt': FieldValue.serverTimestamp(),
          });

          await secondaryAuth.signOut();
          created++;
        } on FirebaseAuthException catch (e) {
          if (e.code == 'email-already-in-use') {
            skipped++;
          } else {
            rethrow;
          }
        }
      }
    } finally {
      await secondaryApp?.delete();
    }

    return {'created': created, 'skipped': skipped};
  }

  // ───────────────────────── LEADS ─────────────────────────
  // Idempotent upsert: deterministic lead IDs so tasks/vetting can link reliably.
  Future<void> _seedLeads() async {
    final col = _db.collection('leads');
    final now = Timestamp.now();

    final leads = <Map<String, dynamic>>[
      {
        'id': 'seed_lead_gulberg_001',
        'customerName': 'Muhammad Umar',
        'phone': '+92 321 100 0001',
        'address': 'Plot 12-A, Block C, Gulberg III, Lahore',
        'plotNo': '12-A',
        'block': 'C',
        'sector': '',
        'area': 'Gulberg III',
        'schemeName': 'Gulberg',
        'latitude': 31.5204,
        'longitude': 74.3487,
        'status': 'New',
        'assignedTo': null
      },
      {
        'id': 'seed_lead_gulberg_002',
        'customerName': 'Saima Zafar',
        'phone': '+92 321 100 0002',
        'address': 'Plot 7, Block B, Liberty, Gulberg III, Lahore',
        'plotNo': '7',
        'block': 'B',
        'sector': '',
        'area': 'Liberty Market',
        'schemeName': 'Gulberg',
        'latitude': 31.5150,
        'longitude': 74.3430,
        'status': 'Assigned',
        'assignedTo': 'FSE202602210001'
      },
      {
        'id': 'seed_lead_gulberg_003',
        'customerName': 'Naveed Anjum',
        'phone': '+92 321 100 0003',
        'address': 'Plot 34, Block A, Gulberg II, Lahore',
        'plotNo': '34',
        'block': 'A',
        'sector': '',
        'area': 'Gulberg II',
        'schemeName': 'Gulberg',
        'latitude': 31.5230,
        'longitude': 74.3410,
        'status': 'Interested',
        'assignedTo': 'FSE202602210001'
      },
      {
        'id': 'seed_lead_dha_001',
        'customerName': 'Aisha Siddiqui',
        'phone': '+92 322 200 0001',
        'address': 'Plot 15-Y, Block D, Phase 3, DHA, Lahore',
        'plotNo': '15-Y',
        'block': 'D',
        'sector': 'Phase 3',
        'area': 'DHA',
        'schemeName': 'DHA Lahore',
        'latitude': 31.4780,
        'longitude': 74.3730,
        'status': 'Vetting',
        'assignedTo': 'FSE202602210001'
      },
      {
        'id': 'seed_lead_dha_002',
        'customerName': 'Farhan Saeed',
        'phone': '+92 322 200 0002',
        'address': 'Plot 112, Commercial, Phase 5, DHA, Lahore',
        'plotNo': '112',
        'block': 'Commercial',
        'sector': 'Phase 5',
        'area': 'DHA',
        'schemeName': 'DHA Lahore',
        'latitude': 31.4690,
        'longitude': 74.3830,
        'status': 'BidSent',
        'assignedTo': 'FSE202602210001'
      },
      {
        'id': 'seed_lead_johar_001',
        'customerName': 'Adnan Rauf',
        'phone': '+92 323 300 0001',
        'address': 'Plot 55, Block G1, Johar Town, Lahore',
        'plotNo': '55',
        'block': 'G1',
        'sector': '',
        'area': 'Johar Town',
        'schemeName': 'Johar Town',
        'latitude': 31.4704,
        'longitude': 74.2700,
        'status': 'New',
        'assignedTo': null
      },
      {
        'id': 'seed_lead_johar_002',
        'customerName': 'Zainab Noor',
        'phone': '+92 323 300 0002',
        'address': 'Plot 23, Block E, Iqbal Town, Lahore',
        'plotNo': '23',
        'block': 'E',
        'sector': '',
        'area': 'Iqbal Town',
        'schemeName': 'Iqbal Town',
        'latitude': 31.4800,
        'longitude': 74.2900,
        'status': 'Assigned',
        'assignedTo': 'FSE202602210002'
      },
      {
        'id': 'seed_lead_model_001',
        'customerName': 'Kashif Javed',
        'phone': '+92 324 400 0001',
        'address': 'Plot 101, Block H, Model Town, Lahore',
        'plotNo': '101',
        'block': 'H',
        'sector': '',
        'area': 'Model Town',
        'schemeName': 'Model Town',
        'latitude': 31.4940,
        'longitude': 74.3150,
        'status': 'BidSent',
        'assignedTo': 'FSE202602210002'
      },
      {
        'id': 'seed_lead_sabzazar_001',
        'customerName': 'Huma Sheikh',
        'phone': '+92 323 300 0004',
        'address': 'Plot 9, Block A, Sabzazar, Lahore',
        'plotNo': '9',
        'block': 'A',
        'sector': '',
        'area': 'Sabzazar',
        'schemeName': 'Sabzazar Scheme',
        'latitude': 31.4900,
        'longitude': 74.2800,
        'status': 'Vetting',
        'assignedTo': 'FSE202602210002'
      },
      {
        'id': 'seed_lead_bahria_001',
        'customerName': 'Owais Ghani',
        'phone': '+92 325 500 0001',
        'address': 'Plot 45, Sector C, Bahria Town, Lahore',
        'plotNo': '45',
        'block': '',
        'sector': 'C',
        'area': 'Bahria Town',
        'schemeName': 'Bahria Town',
        'latitude': 31.3650,
        'longitude': 74.1750,
        'status': 'New',
        'assignedTo': null
      },
      {
        'id': 'seed_lead_bahria_002',
        'customerName': 'Sobia Anwar',
        'phone': '+92 325 500 0002',
        'address': 'Block BB, Bahria Orchard, Lahore',
        'plotNo': '',
        'block': 'BB',
        'sector': '',
        'area': 'Bahria Orchard',
        'schemeName': 'Bahria Orchard',
        'latitude': 31.3730,
        'longitude': 74.1820,
        'status': 'Assigned',
        'assignedTo': 'FSE202602210003'
      },
      {
        'id': 'seed_lead_anarkali_001',
        'customerName': 'Bushra Yasin',
        'phone': '+92 326 600 0001',
        'address': 'Anarkali Bazaar, Old Lahore',
        'plotNo': '',
        'block': '',
        'sector': '',
        'area': 'Anarkali',
        'schemeName': 'Walled City',
        'latitude': 31.5560,
        'longitude': 74.3250,
        'status': 'Vetting',
        'assignedTo': 'FSE202602210003'
      },
      {
        'id': 'seed_lead_mall_001',
        'customerName': 'Iqra Naz',
        'phone': '+92 326 600 0003',
        'address': 'Plot 12, Mall Road, Lahore',
        'plotNo': '12',
        'block': '',
        'sector': '',
        'area': 'Mall Road',
        'schemeName': 'Mall Road',
        'latitude': 31.5510,
        'longitude': 74.3420,
        'status': 'Rejected',
        'assignedTo': 'FSE202602210003'
      },
    ];

    for (final lead in leads) {
      final leadId = lead['id'] as String;
      final payload = {
        ...lead..remove('id'),
        'applyDate': now,
        'createdBy':
            lead['assignedTo'] != null ? 'SM202602210001' : 'MAG202602210001',
        'createdAt': now,
      };
      await col.doc(leadId).set(payload, SetOptions(merge: true));
    }
  }

  // ───────────────────────── TASKS ─────────────────────────
  // Idempotent upsert with deterministic task IDs.
  Future<void> _seedTasks() async {
    final col = _db.collection('tasks');
    final now = Timestamp.now();

    final tasks = <Map<String, dynamic>>[
      {
        'id': 'seed_task_001',
        'leadId': 'seed_lead_gulberg_001',
        'assignedTo': 'FSE202602210001',
        'taskType': 'SiteVisit',
        'status': 'Completed',
        'geoVerified': true,
        'attachmentUrl': null
      },
      {
        'id': 'seed_task_002',
        'leadId': 'seed_lead_gulberg_002',
        'assignedTo': 'FSE202602210001',
        'taskType': 'FollowUp',
        'status': 'In Progress',
        'geoVerified': true,
        'attachmentUrl': null
      },
      {
        'id': 'seed_task_003',
        'leadId': 'seed_lead_dha_001',
        'assignedTo': 'FSE202602210001',
        'taskType': 'Vetting',
        'status': 'Pending',
        'geoVerified': false,
        'attachmentUrl': null
      },
      {
        'id': 'seed_task_004',
        'leadId': 'seed_lead_dha_002',
        'assignedTo': 'FSE202602210001',
        'taskType': 'Fabricator KYC',
        'status': 'Completed',
        'geoVerified': true,
        'attachmentUrl': null
      },
      {
        'id': 'seed_task_005',
        'leadId': 'seed_lead_johar_001',
        'assignedTo': 'FSE202602210002',
        'taskType': 'SiteVisit',
        'status': 'In Progress',
        'geoVerified': false,
        'attachmentUrl': null
      },
      {
        'id': 'seed_task_006',
        'leadId': 'seed_lead_johar_002',
        'assignedTo': 'FSE202602210002',
        'taskType': 'FollowUp',
        'status': 'Completed',
        'geoVerified': true,
        'attachmentUrl': null
      },
      {
        'id': 'seed_task_007',
        'leadId': 'seed_lead_model_001',
        'assignedTo': 'FSE202602210002',
        'taskType': 'Vetting',
        'status': 'Pending',
        'geoVerified': false,
        'attachmentUrl': null
      },
      {
        'id': 'seed_task_008',
        'leadId': 'seed_lead_sabzazar_001',
        'assignedTo': 'FSE202602210002',
        'taskType': 'SiteVisit',
        'status': 'Completed',
        'geoVerified': true,
        'attachmentUrl': null
      },
      {
        'id': 'seed_task_009',
        'leadId': 'seed_lead_bahria_001',
        'assignedTo': 'FSE202602210003',
        'taskType': 'SiteVisit',
        'status': 'Pending',
        'geoVerified': false,
        'attachmentUrl': null
      },
      {
        'id': 'seed_task_010',
        'leadId': 'seed_lead_bahria_002',
        'assignedTo': 'FSE202602210003',
        'taskType': 'Fabricator KYC',
        'status': 'In Progress',
        'geoVerified': false,
        'attachmentUrl': null
      },
      {
        'id': 'seed_task_011',
        'leadId': 'seed_lead_anarkali_001',
        'assignedTo': 'FSE202602210003',
        'taskType': 'Vetting',
        'status': 'Completed',
        'geoVerified': true,
        'attachmentUrl': null
      },
      {
        'id': 'seed_task_012',
        'leadId': 'seed_lead_mall_001',
        'assignedTo': 'FSE202602210003',
        'taskType': 'FollowUp',
        'status': 'Completed',
        'geoVerified': true,
        'attachmentUrl': null
      },
    ];

    for (final task in tasks) {
      final taskId = task['id'] as String;
      final payload = {...task..remove('id'), 'createdAt': now};
      await col.doc(taskId).set(payload, SetOptions(merge: true));
    }
  }

  // ───────────────────────── FABRICATORS ─────────────────────────
  Future<void> _seedVendors() async {
    final col = _db.collection('fabricators');
    if ((await col.limit(1).get()).docs.isNotEmpty) return;

    final fabricators = [
      {
        'businessName': 'Pak Glass Industries',
        'ownerName': 'Muhammad Asif',
        'phone': '+92 321 111 0001',
        'email': 'info@pakglass.pk',
        'whatsapp': '+92 321 111 0001',
        'businessAddress': 'Plot 45, Sundar Industrial Estate, Lahore',
        'agreedSharePercent': 12.5,
        'kycStatus': 'Approved',
      },
      {
        'businessName': 'Lahore Aluminium Works',
        'ownerName': 'Tariq Mahmood',
        'phone': '+92 322 222 0002',
        'email': 'sales@lahorealu.pk',
        'whatsapp': '+92 322 222 0002',
        'businessAddress': 'Shop 12, Hall Road, Lahore',
        'agreedSharePercent': 15.0,
        'kycStatus': 'Approved',
      },
      {
        'businessName': 'SafeGuard Fencing Lahore',
        'ownerName': 'Kashif Raza',
        'phone': '+92 323 333 0003',
        'email': 'info@safeguard.pk',
        'whatsapp': null,
        'businessAddress': 'Ferozpur Road, Lahore',
        'agreedSharePercent': null,
        'kycStatus': 'Pending',
      },
      {
        'businessName': 'Premier Windows PK',
        'ownerName': 'Imran Shah',
        'phone': '+92 324 444 0004',
        'email': 'orders@premierwin.pk',
        'whatsapp': '+92 324 444 0004',
        'businessAddress': 'Main Gulberg, Lahore',
        'agreedSharePercent': null,
        'kycStatus': 'Pending',
      },
      {
        'businessName': 'Shaheen Steel & Fabrication',
        'ownerName': 'Shaheen Butt',
        'phone': '+92 325 555 0005',
        'email': 'shaheen@steelfab.pk',
        'whatsapp': null,
        'businessAddress': 'Kot Lakhpat Industrial Area, Lahore',
        'agreedSharePercent': 10.0,
        'kycStatus': 'Rejected',
      },
      {
        'businessName': 'Punjab Iron Works',
        'ownerName': 'Arshad Hussain',
        'phone': '+92 326 666 0006',
        'email': 'info@punjabironwk.pk',
        'whatsapp': '+92 326 666 0006',
        'businessAddress': 'Sanda Road, Lahore',
        'agreedSharePercent': 18.0,
        'kycStatus': 'Approved',
      },
    ];

    for (final f in fabricators) {
      final ref = await col.add({
        ...f,
        'legalDocumentUrls': <String>[],
        'verifiedAt': f['kycStatus'] == 'Approved' ? Timestamp.now() : null,
        'notes': null,
        'createdAt': Timestamp.now(),
        'updatedAt': Timestamp.now(),
      });
      // Seed a couple of sample projects for approved fabricators
      if (f['kycStatus'] == 'Approved') {
        await ref.collection('projects').add({
          'fabricatorId': ref.id,
          'projectTitle': 'Aluminium Windows - DHA Phase 5',
          'clientName': 'Ahmed Khan',
          'status': 'Completed',
          'amount': 185000.0,
          'bidId': null,
          'createdAt': Timestamp.now(),
          'updatedAt': Timestamp.now(),
        });
        await ref.collection('projects').add({
          'fabricatorId': ref.id,
          'projectTitle': 'Boundary Grill - Gulberg III',
          'clientName': 'Sara Bilal',
          'status': 'Active',
          'amount': 95000.0,
          'bidId': null,
          'createdAt': Timestamp.now(),
          'updatedAt': Timestamp.now(),
        });
      }
    }
  }

  // ───────────────────────── VETTING REQUESTS ─────────────────────────
  // Idempotent upsert linked to seeded leads/tasks.
  Future<void> _seedVettingRequests() async {
    final col = _db.collection('vetting_requests');
    final now = Timestamp.now();

    final requests = <Map<String, dynamic>>[
      {
        'id': 'seed_vetting_001',
        'leadId': 'seed_lead_dha_001',
        'taskId': 'seed_task_003',
        'status': 'Pending',
        'assignedTo': null,
        'assignedToEmail': null
      },
      {
        'id': 'seed_vetting_002',
        'leadId': 'seed_lead_sabzazar_001',
        'taskId': 'seed_task_008',
        'status': 'In Progress',
        'assignedTo': 'VET202602210001',
        'assignedToEmail': _toEmail('VET202602210001')
      },
      {
        'id': 'seed_vetting_003',
        'leadId': 'seed_lead_anarkali_001',
        'taskId': 'seed_task_011',
        'status': 'In Progress',
        'assignedTo': 'VET202602210002',
        'assignedToEmail': _toEmail('VET202602210002')
      },
      {
        'id': 'seed_vetting_004',
        'leadId': 'seed_lead_model_001',
        'taskId': 'seed_task_007',
        'status': 'Completed',
        'assignedTo': 'VET202602210001',
        'assignedToEmail': _toEmail('VET202602210001')
      },
      {
        'id': 'seed_vetting_005',
        'leadId': 'seed_lead_bahria_002',
        'taskId': 'seed_task_010',
        'status': 'Completed',
        'assignedTo': 'VET202602210003',
        'assignedToEmail': _toEmail('VET202602210003')
      },
      {
        'id': 'seed_vetting_006',
        'leadId': 'seed_lead_gulberg_002',
        'taskId': 'seed_task_002',
        'status': 'Pending',
        'assignedTo': null,
        'assignedToEmail': null
      },
    ];

    for (final request in requests) {
      final requestId = request['id'] as String;
      final payload = {
        ...request..remove('id'),
        'createdBy': 'SM202602210001',
        'createdAt': now,
        'completedAt': request['status'] == 'Completed' ? now : null,
      };
      await col.doc(requestId).set(payload, SetOptions(merge: true));
    }
  }

  // ───────────────────────── REPORTS ─────────────────────────
  Future<void> _seedReports() async {
    final col = _db.collection('reports');
    if ((await col.limit(1).get()).docs.isNotEmpty) return;

    await col.add({
      'vettingRequestId': 'vetting_model_001',
      'measurements': {
        'windowWidth': '1.3m',
        'windowHeight': '1.0m',
        'doorWidth': '0.9m',
        'doorHeight': '2.1m',
        'wallThickness': '0.25m',
      },
      'notes':
          'Structure is sound. Existing frames in Model Town property need full replacement. '
              'Recommend aluminium sliding windows with tinted glass for sun protection.',
      'pdfUrl': null,
      'createdBy': _toEmail('VET202602210001'),
      'createdAt': Timestamp.now(),
    });

    await col.add({
      'vettingRequestId': 'vetting_bahria_001',
      'measurements': {
        'windowWidth': '1.5m',
        'windowHeight': '1.2m',
        'doorWidth': '1.0m',
        'doorHeight': '2.2m',
        'wallThickness': '0.23m',
      },
      'notes':
          'New construction in Bahria Orchard. Custom fabrication required for oversized window frames.',
      'pdfUrl': null,
      'createdBy': _toEmail('VET202602210003'),
      'createdAt': Timestamp.now(),
    });
  }

  // ───────────────────────── TICKETS ─────────────────────────
  Future<void> _seedTickets() async {
    final col = _db.collection('tickets');
    if ((await col.limit(1).get()).docs.isNotEmpty) return;

    final now = Timestamp.now();
    final cxEmail = _toEmail('CX202602210001');
    final tickets = [
      {
        'customerId': 'cust_001',
        'subject': 'Estimate for DHA Phase 5 property',
        'status': 'Open',
        'bidId': 'bid_001',
        'assignedTo': cxEmail,
        'messages': [
          {
            'sender': 'customer',
            'text':
                'Hello, I received an estimate but it seems high. Can we negotiate?',
            'time': now
          },
          {
            'sender': 'cx',
            'text':
                'Hi! Sure, let me pull up your file. Could you share your reference number?',
            'time': now
          },
        ],
      },
      {
        'customerId': 'cust_002',
        'subject': 'Gate installation query – Bahria Town',
        'status': 'In Progress',
        'bidId': 'bid_002',
        'assignedTo': _toEmail('CX202602210002'),
        'messages': [
          {
            'sender': 'customer',
            'text': 'What is the estimated delivery time for the custom gate?',
            'time': now
          },
          {
            'sender': 'cx',
            'text':
                'We usually deliver within 2-3 weeks. Let me confirm with fabrication team.',
            'time': now
          },
        ],
      },
      {
        'customerId': 'cust_003',
        'subject': 'Follow-up on window measurement – Model Town',
        'status': 'Resolved',
        'bidId': null,
        'assignedTo': cxEmail,
        'messages': [
          {
            'sender': 'customer',
            'text': 'Has the measurement report been finalized?',
            'time': now
          },
          {
            'sender': 'cx',
            'text':
                'Yes! The vetting officer has completed it. I will send the PDF shortly.',
            'time': now
          },
        ],
      },
      {
        'customerId': 'cust_004',
        'subject': 'Complaint about delayed installation – Gulberg',
        'status': 'Open',
        'bidId': 'bid_004',
        'assignedTo': _toEmail('CX202602210003'),
        'messages': [
          {
            'sender': 'customer',
            'text':
                'It has been 10 days since the promised date. When will installation happen?',
            'time': now
          },
        ],
      },
    ];
    for (final t in tickets) {
      await col.add({...t, 'createdAt': now, 'updatedAt': now});
    }
  }

  // ───────────────────────── ATTENDANCE ─────────────────────────
  Future<void> _seedAttendance() async {
    final col = _db.collection('attendance');
    if ((await col.limit(1).get()).docs.isNotEmpty) return;

    const statuses = [
      'Present',
      'Present',
      'Present',
      'Absent',
      'Present',
      'OnDuty',
      'Leave',
      'Present',
      'Present',
      'Absent',
    ];

    // FSE users get Lahore coordinates; others don't
    final users = [
      {'id': 'FSE202602210001', 'lat': 31.5204, 'lng': 74.3487}, // Gulberg
      {'id': 'FSE202602210002', 'lat': 31.4704, 'lng': 74.2700}, // Johar Town
      {'id': 'FSE202602210003', 'lat': 31.3650, 'lng': 74.1750}, // Bahria Town
      {'id': 'SM202602210001', 'lat': null, 'lng': null},
      {'id': 'HR202602210001', 'lat': null, 'lng': null},
      {'id': 'MAG202602210001', 'lat': null, 'lng': null},
      {'id': 'QC202602210001', 'lat': null, 'lng': null},
      {'id': 'VET202602210001', 'lat': null, 'lng': null},
    ];
    final now = DateTime.now();

    for (final user in users) {
      final uid = user['id'] as String;
      final baseLat = user['lat'] as double?;
      final baseLng = user['lng'] as double?;

      for (int i = 0; i < 10; i++) {
        final day = DateTime(now.year, now.month, now.day - (9 - i));
        final status = statuses[i % statuses.length];
        final noTime = status == 'Absent' || status == 'Leave';
        final checkIn =
            noTime ? null : day.copyWith(hour: 8, minute: (i * 5) % 30);
        final checkOut =
            noTime ? null : day.copyWith(hour: 17, minute: (i * 3) % 30);

        await col.add({
          'userId': uid,
          'checkIn': checkIn != null
              ? Timestamp.fromDate(checkIn)
              : Timestamp.fromDate(day.copyWith(hour: 0)),
          'checkOut': checkOut != null ? Timestamp.fromDate(checkOut) : null,
          'latitude': noTime ? null : baseLat,
          'longitude': noTime ? null : baseLng,
          'status': status,
        });
      }
    }
  }

  // ───────────────────────── PAYROLL ─────────────────────────
  Future<void> _seedPayroll() async {
    final col = _db.collection('payroll');
    if ((await col.limit(1).get()).docs.isNotEmpty) return;

    final now = DateTime.now();
    final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    final entries = [
      {
        'userId': 'FSE202602210001',
        'name': 'Kamran Shahid',
        'baseSalary': 80000,
        'deductions': 4000,
        'bonus': 2000,
        'netSalary': 78000
      },
      {
        'userId': 'FSE202602210002',
        'name': 'Nadia Perveen',
        'baseSalary': 80000,
        'deductions': 2000,
        'bonus': 2000,
        'netSalary': 80000
      },
      {
        'userId': 'FSE202602210003',
        'name': 'Zubair Iqbal',
        'baseSalary': 80000,
        'deductions': 1000,
        'bonus': 3000,
        'netSalary': 82000
      },
      {
        'userId': 'VET202602210001',
        'name': 'Imran Javed',
        'baseSalary': 95000,
        'deductions': 1000,
        'bonus': 1500,
        'netSalary': 95500
      },
      {
        'userId': 'SM202602210001',
        'name': 'Usman Ali',
        'baseSalary': 160000,
        'deductions': 2000,
        'bonus': 5000,
        'netSalary': 163000
      },
    ];
    for (final e in entries) {
      await col.add({...e, 'month': month, 'createdAt': Timestamp.now()});
    }
  }

  List<DateTime> _lastSixMonths() {
    final now = DateTime.now();
    return List.generate(6, (i) {
      final d = DateTime(now.year, now.month - (5 - i), 1);
      return DateTime(d.year, d.month, 1);
    });
  }

  String _normRole(dynamic role) =>
      (role as String? ?? '').trim().toLowerCase().replaceAll(' ', '');

  DateTime _monthDate(DateTime month, int day, {int hour = 11}) {
    final now = DateTime.now();
    final lastDay = DateTime(month.year, month.month + 1, 0).day;
    var safeDay = day.clamp(1, lastDay);
    if (month.year == now.year && month.month == now.month) {
      safeDay = safeDay.clamp(1, now.day);
    }
    return DateTime(month.year, month.month, safeDay, hour, (day * 7) % 60);
  }

  String _userName(Map<String, dynamic> data, String fallback) {
    final full = (data['fullName'] as String?)?.trim() ?? '';
    final name = (data['name'] as String?)?.trim() ?? '';
    if (full.isNotEmpty) return full;
    if (name.isNotEmpty) return name;
    return fallback;
  }

  Future<List<Map<String, dynamic>>> _seedLeadsSixMonths({
    required List<DateTime> months,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> fseUsers,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> creatorPool,
  }) async {
    final col = _db.collection('leads');
    final schemeSeeds = <Map<String, dynamic>>[
      {
        'scheme': 'DHA Lahore',
        'area': 'DHA',
        'block': 'Phase 5',
        'lat': 31.4690,
        'lng': 74.3830
      },
      {
        'scheme': 'Gulberg',
        'area': 'Gulberg',
        'block': 'B',
        'lat': 31.5150,
        'lng': 74.3430
      },
      {
        'scheme': 'Johar Town',
        'area': 'Johar Town',
        'block': 'G1',
        'lat': 31.4704,
        'lng': 74.2700
      },
      {
        'scheme': 'Bahria Town',
        'area': 'Bahria Town',
        'block': 'C',
        'lat': 31.3650,
        'lng': 74.1750
      },
      {
        'scheme': 'Model Town',
        'area': 'Model Town',
        'block': 'H',
        'lat': 31.4940,
        'lng': 74.3150
      },
      {
        'scheme': 'Iqbal Town',
        'area': 'Iqbal Town',
        'block': 'E',
        'lat': 31.4800,
        'lng': 74.2900
      },
    ];
    const statuses = [
      'New',
      'Assigned',
      'In Progress',
      'Visit Complete',
      'Quotation Sent',
      'Order Generated',
      'Junk Lead',
    ];
    const leadSources = [
      'Social media',
      'Personal Relation',
      'Field Sales Executive',
      'Refferal'
    ];

    final rows = <Map<String, dynamic>>[];
    for (var m = 0; m < months.length; m++) {
      final month = months[m];
      final yyyymm = '${month.year}${month.month.toString().padLeft(2, '0')}';
      for (var i = 0; i < 12; i++) {
        final leadId =
            'seed6_lead_${yyyymm}_${(i + 1).toString().padLeft(2, '0')}';
        final seed = schemeSeeds[(m + i) % schemeSeeds.length];
        final assignedUid = (fseUsers.isNotEmpty && i % 4 != 0)
            ? fseUsers[(m + i) % fseUsers.length].id
            : null;
        final createdBy = creatorPool[(m + i) % creatorPool.length].id;
        final createdAt = _monthDate(month, 2 + (i * 2) % 25);
        final status =
            assignedUid == null ? 'New' : statuses[(m + i) % statuses.length];

        await col.doc(leadId).set({
          'customerName':
              'Customer ${yyyymm.substring(2)}-${(i + 1).toString().padLeft(2, '0')}',
          'phone':
              '+92 321 ${yyyymm.substring(2)}${(100 + i).toString().padLeft(3, '0')}',
          'address':
              'Plot ${10 + i}, Block ${seed['block']}, ${seed['area']}, Lahore',
          'plotNo': '${10 + i}',
          'block': seed['block'],
          'sector': '',
          'area': seed['area'],
          'schemeName': seed['scheme'],
          'latitude': (seed['lat'] as double) + (i * 0.0007),
          'longitude': (seed['lng'] as double) + (i * 0.0005),
          'status': status,
          'assignedTo': assignedUid,
          'createdBy': createdBy,
          'leadSource': leadSources[(m + i) % leadSources.length],
          'applyDate': Timestamp.fromDate(createdAt),
          'createdAt': Timestamp.fromDate(createdAt),
        }, SetOptions(merge: true));

        rows.add({
          'leadId': leadId,
          'assignedTo': assignedUid,
          'status': status,
          'createdAt': createdAt,
        });
      }
    }
    return rows;
  }

  Future<void> _seedTasksAndVettingSixMonths({
    required List<Map<String, dynamic>> leadRows,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> fseUsers,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> vetUsers,
  }) async {
    final tasksCol = _db.collection('tasks');
    final vettingCol = _db.collection('vetting_requests');
    final reportsCol = _db.collection('reports');
    const types = ['SiteVisit', 'FollowUp', 'Vetting', 'Fabricator KYC'];

    for (var i = 0; i < leadRows.length; i++) {
      final row = leadRows[i];
      final assignedTo = row['assignedTo'] as String?;
      if (assignedTo == null || assignedTo.isEmpty) continue;

      final leadStatus = row['status'] as String? ?? 'New';
      final taskStatus =
          (leadStatus == 'Order Generated' || leadStatus == 'Visit Complete')
              ? 'Completed'
              : (leadStatus == 'In Progress' || leadStatus == 'Quotation Sent')
                  ? 'In Progress'
                  : 'Pending';
      final taskType = types[i % types.length];
      final taskId = 'seed6_task_${(i + 1).toString().padLeft(4, '0')}';
      final createdAt =
          (row['createdAt'] as DateTime).add(const Duration(days: 1));

      await tasksCol.doc(taskId).set({
        'leadId': row['leadId'],
        'assignedTo': assignedTo,
        'taskType': taskType,
        'status': taskStatus,
        'geoVerified': taskStatus != 'Pending',
        'attachmentUrl': null,
        'createdAt': Timestamp.fromDate(createdAt),
      }, SetOptions(merge: true));

      if (taskType == 'Vetting') {
        final requestId = 'seed6_vetting_${(i + 1).toString().padLeft(4, '0')}';
        final assignedVet =
            vetUsers.isNotEmpty ? vetUsers[i % vetUsers.length].id : null;
        await vettingCol.doc(requestId).set({
          'leadId': row['leadId'],
          'taskId': taskId,
          'status': taskStatus == 'Completed' ? 'Completed' : 'In Progress',
          'assignedTo': assignedVet,
          'assignedToEmail': null,
          'createdBy': assignedTo,
          'createdAt': Timestamp.fromDate(createdAt),
          'completedAt': taskStatus == 'Completed'
              ? Timestamp.fromDate(createdAt.add(const Duration(days: 2)))
              : null,
        }, SetOptions(merge: true));

        if (taskStatus == 'Completed') {
          await reportsCol
              .doc('seed6_report_${(i + 1).toString().padLeft(4, '0')}')
              .set({
            'vettingRequestId': requestId,
            'measurements': {
              'windowWidth': '${1.2 + (i % 3) * 0.1}m',
              'windowHeight': '1.1m',
              'doorWidth': '0.9m',
              'doorHeight': '2.1m',
              'wallThickness': '0.24m',
            },
            'notes':
                'Dummy 6-month report generated for analytics and widget coverage.',
            'pdfUrl': null,
            'createdBy': assignedVet ?? assignedTo,
            'createdAt':
                Timestamp.fromDate(createdAt.add(const Duration(days: 3))),
          }, SetOptions(merge: true));
        }
      }
    }
  }

  Future<void> _seedVendorsAndProjectsSixMonths({
    required List<DateTime> months,
  }) async {
    final col = _db.collection('fabricators');
    final vendors = <Map<String, dynamic>>[
      {
        'id': 'seed6_fabricator_01',
        'businessName': 'Pak Glass Industries',
        'ownerName': 'Muhammad Asif',
        'phone': '+92 321 111 0001',
        'email': 'info@pakglass.pk',
        'kycStatus': 'Approved',
        'share': 12.5
      },
      {
        'id': 'seed6_fabricator_02',
        'businessName': 'Lahore Aluminium Works',
        'ownerName': 'Tariq Mahmood',
        'phone': '+92 322 222 0002',
        'email': 'sales@lahorealu.pk',
        'kycStatus': 'Approved',
        'share': 15.0
      },
      {
        'id': 'seed6_fabricator_03',
        'businessName': 'SafeGuard Fencing Lahore',
        'ownerName': 'Kashif Raza',
        'phone': '+92 323 333 0003',
        'email': 'info@safeguard.pk',
        'kycStatus': 'Pending',
        'share': null
      },
      {
        'id': 'seed6_fabricator_04',
        'businessName': 'Premier Windows PK',
        'ownerName': 'Imran Shah',
        'phone': '+92 324 444 0004',
        'email': 'orders@premierwin.pk',
        'kycStatus': 'Approved',
        'share': 11.0
      },
      {
        'id': 'seed6_fabricator_05',
        'businessName': 'Punjab Iron Works',
        'ownerName': 'Arshad Hussain',
        'phone': '+92 326 666 0006',
        'email': 'info@punjabironwk.pk',
        'kycStatus': 'Approved',
        'share': 18.0
      },
    ];

    for (var i = 0; i < vendors.length; i++) {
      final v = vendors[i];
      final ref = col.doc(v['id'] as String);
      await ref.set({
        'businessName': v['businessName'],
        'ownerName': v['ownerName'],
        'phone': v['phone'],
        'email': v['email'],
        'whatsapp': v['phone'],
        'businessAddress': 'Industrial Area Lahore',
        'agreedSharePercent': v['share'],
        'kycStatus': v['kycStatus'],
        'legalDocumentUrls': <String>[],
        'verifiedAt': v['kycStatus'] == 'Approved' ? Timestamp.now() : null,
        'notes': null,
        'createdAt': Timestamp.now(),
        'updatedAt': Timestamp.now(),
      }, SetOptions(merge: true));

      if (v['kycStatus'] != 'Approved') continue;
      for (var m = 0; m < months.length; m++) {
        final month = months[m];
        final dt = _monthDate(month, 7 + ((i + m) % 18));
        await ref
            .collection('projects')
            .doc(
                'seed6_project_${month.year}${month.month.toString().padLeft(2, '0')}')
            .set({
          'fabricatorId': ref.id,
          'projectTitle':
              'Project ${i + 1} - ${month.month.toString().padLeft(2, '0')}/${month.year}',
          'clientName': 'Client ${i + m + 1}',
          'status': m >= months.length - 2 ? 'Active' : 'Completed',
          'amount': 140000.0 + ((i * 18000) + (m * 12000)),
          'bidId': null,
          'createdAt': Timestamp.fromDate(dt),
          'updatedAt': Timestamp.fromDate(dt),
        }, SetOptions(merge: true));
      }
    }
  }

  Future<void> _seedAttendanceSixMonths({
    required List<DateTime> months,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> users,
  }) async {
    final col = _db.collection('attendance');
    const statuses = [
      'Present',
      'Present',
      'Present',
      'Absent',
      'OnDuty',
      'Leave'
    ];
    for (var u = 0; u < users.length; u++) {
      final uid = users[u].id;
      for (var m = 0; m < months.length; m++) {
        final month = months[m];
        for (var d = 0; d < 6; d++) {
          final day = _monthDate(month, 2 + d * 4, hour: 8);
          final status = statuses[(u + m + d) % statuses.length];
          final noTime = status == 'Absent' || status == 'Leave';
          await col.add({
            'userId': uid,
            'checkIn': Timestamp.fromDate(
                noTime ? DateTime(day.year, day.month, day.day) : day),
            'checkOut': noTime
                ? null
                : Timestamp.fromDate(
                    day.add(const Duration(hours: 8, minutes: 20))),
            'latitude': null,
            'longitude': null,
            'status': status,
          });
        }
      }
    }
  }

  Future<void> _seedPayrollSixMonths({
    required List<DateTime> months,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> users,
  }) async {
    final col = _db.collection('payroll');
    for (var m = 0; m < months.length; m++) {
      final month = months[m];
      final monthKey =
          '${month.year}-${month.month.toString().padLeft(2, '0')}';
      for (var i = 0; i < users.length; i++) {
        final doc = users[i];
        final data = doc.data();
        final role = _normRole(data['role']);
        final base = (data['baseSalary'] as num?)?.toDouble() ??
            (role == 'salesmanager'
                ? 150000
                : role == 'fse'
                    ? 80000
                    : role == 'vettingofficer'
                        ? 95000
                        : 90000);
        final deductions = base * (0.02 + ((i + m) % 4) * 0.004);
        final bonus = base * (0.01 + ((i + m) % 3) * 0.003);
        final net = base - deductions + bonus;
        await col
            .doc(
                'seed6_payroll_${month.year}${month.month.toString().padLeft(2, '0')}_${doc.id}')
            .set({
          'userId': doc.id,
          'name': _userName(data, doc.id),
          'month': monthKey,
          'baseSalary': base,
          'deductions': deductions,
          'bonus': bonus,
          'netSalary': net,
          'createdAt': Timestamp.fromDate(_monthDate(month, 25, hour: 15)),
        }, SetOptions(merge: true));
      }
    }
  }

  Future<void> _seedFinanceTransactionsSixMonths({
    required List<DateTime> months,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> users,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> salesUsers,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> fseUsers,
  }) async {
    final col = _db.collection('finance_transactions');
    final projectNames = [
      'DHA Phase 5 Windows',
      'Gulberg Main Gate',
      'Bahria Fence Package',
      'Model Town Renovation',
      'Johar Town Aluminium Works',
      'Iqbal Town Security Grill',
    ];

    String txnId(DateTime d, int seq) {
      final date =
          '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
      return 'TXN-$date-${(1000 + seq).toString()}';
    }

    var seq = 1;
    for (var m = 0; m < months.length; m++) {
      final month = months[m];
      final yyyymm = '${month.year}${month.month.toString().padLeft(2, '0')}';
      final currentMonth = month.year == DateTime.now().year &&
          month.month == DateTime.now().month;
      final recentDay = currentMonth ? DateTime.now().day.clamp(2, 28) : 26;

      Future<void> addTx({
        required String docId,
        required String type,
        required String category,
        required String concern,
        required double amount,
        required DateTime createdAt,
        String remarks = '',
      }) async {
        final creator = users[(m + seq) % users.length];
        final creatorData = creator.data();
        await col.doc(docId).set({
          'transactionId': txnId(createdAt, seq),
          'type': type,
          'category': category,
          'concernName': concern,
          'amount': amount,
          'remarks': remarks,
          'createdAt': Timestamp.fromDate(createdAt),
          'createdBy': creator.id,
          'createdByName': _userName(creatorData, creator.id),
        }, SetOptions(merge: true));
        seq++;
      }

      for (var i = 0; i < 4; i++) {
        final dt = _monthDate(month, i == 3 ? recentDay : 4 + i * 6);
        await addTx(
          docId: 'seed6_fin_in_project_${yyyymm}_${i + 1}',
          type: 'incoming',
          category: 'Project Share',
          concern: projectNames[(m + i) % projectNames.length],
          amount: 190000 + (m * 18000) + (i * 12000),
          createdAt: dt,
          remarks: 'Project share installment',
        );
      }

      await addTx(
        docId: 'seed6_fin_in_vetting_${yyyymm}_01',
        type: 'incoming',
        category: 'Vetting Service',
        concern: 'Site Vetting Batch ${m + 1}',
        amount: 38000 + (m * 4500),
        createdAt: _monthDate(month, 12),
        remarks: 'Vetting service receipts',
      );
      await addTx(
        docId: 'seed6_fin_in_subscription_${yyyymm}_01',
        type: 'incoming',
        category: 'Subscription',
        concern: 'Annual Maintenance Clients',
        amount: 52000 + (m * 2500),
        createdAt: _monthDate(month, currentMonth ? recentDay - 2 : 20),
        remarks: 'Subscription income',
      );

      final salaryBase = 720000 + (m * 28000);
      await addTx(
        docId: 'seed6_fin_out_salary_${yyyymm}_01',
        type: 'outgoing',
        category: 'Salaries',
        concern: 'Monthly Payroll $yyyymm',
        amount: salaryBase.toDouble(),
        createdAt: _monthDate(month, 25),
        remarks: 'Salary disbursement',
      );

      final commissionPeople = [...salesUsers, ...fseUsers];
      final commissionCount =
          commissionPeople.isEmpty ? 2 : commissionPeople.length.clamp(2, 5);
      for (var i = 0; i < commissionCount; i++) {
        final user = commissionPeople.isNotEmpty
            ? commissionPeople[i % commissionPeople.length]
            : users[i % users.length];
        final userData = user.data();
        await addTx(
          docId: 'seed6_fin_out_commission_${yyyymm}_${i + 1}',
          type: 'outgoing',
          category: 'Sales Commission',
          concern: _userName(userData, user.id),
          amount: 18000 + (i * 5000) + (m * 2200),
          createdAt: _monthDate(month, 17 + i),
          remarks: 'Sales performance commission',
        );
      }

      await addTx(
        docId: 'seed6_fin_out_transport_${yyyymm}_01',
        type: 'outgoing',
        category: 'Transport',
        concern: 'Fuel & travel',
        amount: 26000 + (m * 1800),
        createdAt: _monthDate(month, 9),
      );
      await addTx(
        docId: 'seed6_fin_out_accessories_${yyyymm}_01',
        type: 'outgoing',
        category: 'Accessories',
        concern: 'Site accessories',
        amount: 19000 + (m * 1400),
        createdAt: _monthDate(month, 11),
      );
      await addTx(
        docId: 'seed6_fin_out_maintenance_${yyyymm}_01',
        type: 'outgoing',
        category: 'Maintenance',
        concern: 'Equipment maintenance',
        amount: 24000 + (m * 1600),
        createdAt: _monthDate(month, 14),
      );
      await addTx(
        docId: 'seed6_fin_out_rent_${yyyymm}_01',
        type: 'outgoing',
        category: 'Rent',
        concern: 'Office rent',
        amount: 120000,
        createdAt: _monthDate(month, 5),
      );
      await addTx(
        docId: 'seed6_fin_out_equipment_${yyyymm}_01',
        type: 'outgoing',
        category: 'Equipment',
        concern: 'Tools and machinery',
        amount: 33000 + (m * 1200),
        createdAt: _monthDate(month, 19),
      );
      await addTx(
        docId: 'seed6_fin_out_misc_${yyyymm}_01',
        type: 'outgoing',
        category: 'Miscellaneous',
        concern: 'Admin miscellaneous',
        amount: 15000 + (m * 800),
        createdAt: _monthDate(month, 22),
      );
    }
  }

  Future<void> _deleteCollection(String name) async {
    final col = _db.collection(name);
    while (true) {
      final snap = await col.limit(300).get();
      if (snap.docs.isEmpty) break;
      final batch = _db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
  }

  Future<void> _deleteFabricatorsWithProjects() async {
    final fabricators = _db.collection('fabricators');
    while (true) {
      final snap = await fabricators.limit(100).get();
      if (snap.docs.isEmpty) break;
      for (final fab in snap.docs) {
        while (true) {
          final projects =
              await fab.reference.collection('projects').limit(300).get();
          if (projects.docs.isEmpty) break;
          final batch = _db.batch();
          for (final p in projects.docs) {
            batch.delete(p.reference);
          }
          await batch.commit();
        }
      }
      final batch = _db.batch();
      for (final fab in snap.docs) {
        batch.delete(fab.reference);
      }
      await batch.commit();
    }
  }
}
