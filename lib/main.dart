import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:my_first_app/security_lab.dart';
import 'package:my_first_app/local_data_protection.dart';

void main() => runApp(const HospitalApp());

const red = Color(0xffc62828);
const ink = Color(0xff171719);
const muted = Color(0xff77777d);

class HospitalApp extends StatelessWidget {
  const HospitalApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Careline Hospital',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xfff7f7f7),
      colorScheme: ColorScheme.fromSeed(seedColor: red),
      fontFamily: 'Arial',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
      ),
    ),
    home: const Gate(),
  );
}

class HospitalStore extends ChangeNotifier {
  final SecurityLabState securityLab = SecurityLabState();
  late final Future<void> ready;
  bool loaded = false;
  String? _recoveryHash;
  String? _recoverySalt;
  String? recoveryCodeToShow;
  String? personalRecoveryNumberToShow;
  String? recoveryNumberToShow;
  Map<String, dynamic>? user;
  List<Map<String, dynamic>> staff = [];
  List<Map<String, dynamic>> patients = [];
  List<Map<String, dynamic>> rooms = [];
  List<Map<String, dynamic>> diagnostics = [];
  List<Map<String, dynamic>> billing = [];
  Map<String, int> roomDailyRates = {
    'Patient Room': 250000,
    'Emergency Room': 400000,
  };
  List<Map<String, dynamic>> changeHistory = [];
  int _nextPatientNumber = 1001;
  Map<String, Map<String, Map<String, dynamic>>> _lastSavedRecords = {};
  Future<void> _dataWriteQueue = Future<void>.value();
  String? storageError;
  int page = 0;
  void selectPage(int next, String label) {
    final permission = switch (label) {
      'Overview' => 'dashboard.view',
      'Rooms' => 'room.view',
      'Patients' => 'patient.read.basic',
      'Diagnostics' => 'diagnostics.view',
      'Staff' => 'staff.manage',
      'Security Lab' => 'security.access',
      'Backups & history' => 'data.backup.manage',
      'Billing' => 'billing.manage',
      _ => null,
    };
    if (permission != null && !authorize(permission, 'Open $label page'))
      return;
    page = next;
    notifyListeners();
  }

  HospitalStore() {
    _seedRooms();
    ready = Future.wait([_load(), securityLab.ready]).then((_) {});
  }
  String get role => user?['role'] ?? 'Nurse';
  bool get needsAdminSetup =>
      !staff.any((account) => account['role'] == 'Admin');
  bool get admin => role == 'Admin';
  bool get doctor => role == 'Doctor';
  bool get clinical => admin || doctor;
  bool authorize(String permission, String action) => securityLab.authorize(
    user == null ? 'Anonymous' : role,
    user?['id']?.toString() ?? 'anonymous',
    permission,
    action,
  );
  void _seedRooms() {
    final categories = {
      'Patient Room': 20,
      'Emergency Room': 10,
      'Operating Room': 6,
      'Diagnostic Room': 6,
      'Support & Admin': 2,
      'Security': 1,
    };
    categories.forEach((type, count) {
      for (var n = 0; n < count; n++)
        rooms.add({
          'id':
              '${type.startsWith('Patient')
                  ? 'P'
                  : type.startsWith('Emergency')
                  ? 'E'
                  : type.startsWith('Operating')
                  ? 'O'
                  : type.startsWith('Diagnostic')
                  ? 'D'
                  : type.startsWith('Support')
                  ? 'S'
                  : 'G'}-${(n + 1).toString().padLeft(2, '0')}',
          'type': type,
          'occupied': false,
          'occupantType': 'patient',
          'patient': '',
          'patientId': '',
          'workerName': '',
          'workerId': '',
          'workerRole': '',
          'staff': '',
          'reason': '',
        });
    });
  }

  File get _file => File(
    '${Directory.current.path}${Platform.pathSeparator}hospital_data.json',
  );
  File get dataFile => _file;

  Future<void> _load({bool recoveredFromBackup = false}) async {
    var restoredDuringLoad = recoveredFromBackup;
    if (!await _file.exists()) {
      restoredDuringLoad = await LocalDataProtection.restoreNewestValid(_file);
    }
    try {
      if (await _file.exists()) {
        final d =
            jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
        staff = (d['staff'] as List? ?? [])
            .map((x) => Map<String, dynamic>.from(x))
            .toList();
        _recoveryHash = d['recoveryHash'];
        _recoverySalt = d['recoverySalt'];
        patients = (d['patients'] as List? ?? [])
            .map((x) => Map<String, dynamic>.from(x))
            .toList();
        var highestPatientNumber = 1000;
        for (final patient in patients) {
          final id = patient['id']?.toString() ?? '';
          if (id.startsWith('PT-')) {
            final number = int.tryParse(id.substring(3));
            if (number != null && number > highestPatientNumber) {
              highestPatientNumber = number;
            }
          }
        }
        final savedNextPatientNumber = d['nextPatientNumber'];
        _nextPatientNumber =
            savedNextPatientNumber is int &&
                savedNextPatientNumber > highestPatientNumber
            ? savedNextPatientNumber
            : highestPatientNumber + 1;
        diagnostics = (d['diagnostics'] as List? ?? [])
            .map((x) => Map<String, dynamic>.from(x))
            .toList();
        billing = (d['billing'] as List? ?? [])
            .map((x) => Map<String, dynamic>.from(x))
            .toList();
        final savedRates = d['roomDailyRates'];
        if (savedRates is Map) {
          for (final entry in savedRates.entries) {
            final rate = entry.value;
            if (rate is int && rate >= 0) {
              roomDailyRates[entry.key.toString()] = rate;
            }
          }
        }
        changeHistory = (d['changeHistory'] as List? ?? [])
            .map((x) => Map<String, dynamic>.from(x))
            .toList();
        final saved = (d['rooms'] as List? ?? []).map(
          (x) => Map<String, dynamic>.from(x),
        );
        for (final r in saved) {
          final idx = rooms.indexWhere((x) => x['id'] == r['id']);
          if (idx >= 0) rooms[idx] = r;
        }
      }
    } catch (error) {
      final recovered = await LocalDataProtection.restoreNewestValid(_file);
      if (recovered) {
        staff.clear();
        patients.clear();
        diagnostics.clear();
        billing.clear();
        changeHistory.clear();
        rooms.clear();
        _recoveryHash = null;
        _recoverySalt = null;
        _seedRooms();
        await _load(recoveredFromBackup: true);
        return;
      }
      storageError =
          'The hospital data file could not be read, and no valid backup was found. The original file was left untouched. Details: $error';
      loaded = true;
      notifyListeners();
      return;
    }
    for (final account in staff) {
      if (account['email'] is String) {
        account['email'] = (account['email'] as String).trim().toLowerCase();
      }
      final legacyPassword = account.remove('password');
      if (legacyPassword is String && legacyPassword.isNotEmpty) {
        final credential = await PasswordHasher.hash(legacyPassword);
        account['passwordSalt'] = credential['salt'];
        account['passwordHash'] = credential['hash'];
      }
    }
    if (staff.any((x) => x['role'] == 'Admin') && _recoveryHash == null) {
      final code = PasswordHasher.newRecoveryCode();
      final credential = await PasswordHasher.hash(code);
      _recoverySalt = credential['salt'];
      _recoveryHash = credential['hash'];
      recoveryCodeToShow = code;
    }
    _lastSavedRecords = _captureRecords();
    loaded = true;
    if (restoredDuringLoad) {
      changeHistory.insert(0, {
        'time': DateTime.now().toIso8601String(),
        'actor': 'System',
        'role': 'System',
        'entity': 'System data',
        'recordId': 'hospital_data.json',
        'action': 'Recovered from backup',
        'before': null,
        'after': null,
      });
    }
    try {
      await _writeData(trackChanges: false);
    } catch (error) {
      storageError = 'Could not safely save hospital data: $error';
    }
    notifyListeners();
  }

  Future<void> _resetAndReload() async {
    final signedInId = user?['id']?.toString();
    user = null;
    loaded = false;
    storageError = null;
    staff.clear();
    patients.clear();
    diagnostics.clear();
    billing.clear();
    changeHistory.clear();
    rooms.clear();
    _recoveryHash = null;
    _recoverySalt = null;
    _seedRooms();
    await _load();
    await securityLab.reloadFromDisk();
    user = staff.where((x) => x['id']?.toString() == signedInId).firstOrNull;
    notifyListeners();
  }

  Future<void> save() async {
    await _writeData();
    notifyListeners();
  }

  Future<bool> createManualBackup() async {
    if (user == null ||
        !authorize('data.backup.manage', 'Create full data backup')) {
      return false;
    }
    await LocalDataProtection.createManualBackup([_file, securityLab.dataFile]);
    return true;
  }

  Future<String?> setExternalBackupPath(String path) async {
    if (user == null ||
        !authorize('data.backup.manage', 'Configure external backup folder')) {
      return 'Admin permission is required.';
    }
    try {
      await LocalDataProtection.setExternalBackupPath(path);
      return null;
    } catch (error) {
      return 'Could not use that folder: $error';
    }
  }

  Future<String?> restoreBackup(BackupSnapshot snapshot) async {
    if (user == null ||
        !authorize('data.backup.manage', 'Restore hospital data backup')) {
      return 'Admin permission is required.';
    }
    final actorName = user?['name']?.toString() ?? 'Admin';
    final actorId = user?['id']?.toString() ?? 'unknown';
    try {
      await LocalDataProtection.restoreBackupSet(snapshot.directory, [
        _file,
        securityLab.dataFile,
      ]);
      await _resetAndReload();
      changeHistory.insert(0, {
        'time': DateTime.now().toIso8601String(),
        'actor': actorName,
        'actorId': actorId,
        'role': 'Admin',
        'entity': 'System data',
        'recordId': snapshot.directory.path,
        'action': 'Restored backup',
        'before': null,
        'after': null,
      });
      await _writeData(trackChanges: false);
      notifyListeners();
      return null;
    } catch (error) {
      return 'Restore failed: $error';
    }
  }

  Future<void> _writeData({bool trackChanges = true}) {
    final operation = _dataWriteQueue.then(
      (_) => _writeDataNow(trackChanges: trackChanges),
    );
    _dataWriteQueue = operation.catchError((_) {});
    return operation;
  }

  Future<void> _writeDataNow({required bool trackChanges}) async {
    final newHistory = trackChanges ? _findChanges() : <Map<String, dynamic>>[];
    final previousHistory = List<Map<String, dynamic>>.from(changeHistory);
    if (newHistory.isNotEmpty) {
      changeHistory.insertAll(0, newHistory);
      if (changeHistory.length > 1000) {
        changeHistory.removeRange(1000, changeHistory.length);
      }
    }
    final contents = jsonEncode({
      'staff': staff,
      'patients': patients,
      'nextPatientNumber': _nextPatientNumber,
      'rooms': rooms,
      'diagnostics': diagnostics,
      'billing': billing,
      'roomDailyRates': roomDailyRates,
      'changeHistory': changeHistory,
      'recoveryHash': _recoveryHash,
      'recoverySalt': _recoverySalt,
    });
    try {
      await LocalDataProtection.writeJson(
        _file,
        contents,
        relatedFiles: [securityLab.dataFile],
      );
      _lastSavedRecords = _captureRecords();
    } catch (_) {
      changeHistory = previousHistory;
      storageError = 'Could not safely save hospital data. Further changes are paused until storage is checked.';
      notifyListeners();
      rethrow;
    }
  }

  Map<String, Map<String, Map<String, dynamic>>> _captureRecords() {
    final groups = <String, List<Map<String, dynamic>>>{
      'staff': staff,
      'patients': patients,
      'rooms': rooms,
      'diagnostics': diagnostics,
      'billing': billing,
    };
    return {
      for (final group in groups.entries)
        group.key: {
          for (var i = 0; i < group.value.length; i++)
            _historyRecordId(group.key, group.value[i], i):
                Map<String, dynamic>.from(group.value[i]),
        },
    };
  }

  String _historyRecordId(
    String type,
    Map<String, dynamic> record,
    int index,
  ) =>
      record['id']?.toString() ??
      (type == 'billing'
          ? record['patientId']?.toString() ?? 'billing-row-$index'
          : type == 'diagnostics'
          ? 'legacy-${record['patientId']}-${record['date']}-${record['test']}-$index'
          : 'row-$index');

  Map<String, dynamic> _safeHistoryRecord(Map<String, dynamic>? record) {
    if (record == null) return {};
    final safe = Map<String, dynamic>.from(record);
    safe.removeWhere((key, _) {
      final lower = key.toLowerCase();
      return key.startsWith('_') ||
          lower.contains('password') ||
          lower.contains('recovery') ||
          lower.contains('salt') ||
          lower.contains('hash');
    });
    return safe;
  }

  List<Map<String, dynamic>> _findChanges() {
    final current = _captureRecords();
    final changes = <Map<String, dynamic>>[];
    for (final type in current.keys) {
      final oldRecords = _lastSavedRecords[type] ?? {};
      final newRecords = current[type] ?? {};
      final ids = {...oldRecords.keys, ...newRecords.keys};
      for (final id in ids) {
        final before = oldRecords[id];
        final after = newRecords[id];
        final beforeSafe = _safeHistoryRecord(before);
        final afterSafe = _safeHistoryRecord(after);
        if (jsonEncode(beforeSafe) == jsonEncode(afterSafe)) continue;
        changes.add({
          'time': DateTime.now().toIso8601String(),
          'actor': user?['name']?.toString() ?? 'System',
          'actorId': user?['id']?.toString() ?? 'system',
          'role': role,
          'entity': type,
          'recordId': id,
          'action': before == null
              ? 'Created'
              : after == null
              ? 'Deleted'
              : 'Updated',
          'before': before == null ? null : beforeSafe,
          'after': after == null ? null : afterSafe,
        });
      }
    }
    return changes;
  }

  Future<String> registerFirstAdmin(
    String name,
    String email,
    String password,
  ) async {
    if (!needsAdminSetup)
      return 'An Admin account already exists. Sign in or ask an Admin to add your account.';
    final problem = _validateAccount(name, email, password);
    if (problem != null) return problem;
    final recoveryCode = PasswordHasher.newRecoveryCode();
    final recovery = await PasswordHasher.hash(recoveryCode);
    _recoverySalt = recovery['salt'];
    _recoveryHash = recovery['hash'];
    final u = await _newAccount(name, email, password, 'Admin');
    personalRecoveryNumberToShow = u.remove('_recoveryNumberOnce');
    staff.add(u);
    user = u;
    await _writeData();
    recoveryCodeToShow = recoveryCode;
    return '';
  }

  void completeAuthentication() => notifyListeners();

  Future<Map<String, dynamic>> _newAccount(
    String name,
    String email,
    String password,
    String role,
  ) async {
    final credential = await PasswordHasher.hash(password);
    final recoveryNumber = _newPersonalRecoveryNumber();
    final recoveryCredential = await PasswordHasher.hash(recoveryNumber);
    var id = '';
    do {
      id = (10000000 + Random.secure().nextInt(90000000)).toString();
    } while (staff.any((x) => x['id'] == id));
    return {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'role': role,
      'id': id,
      'passwordSalt': credential['salt'],
      'passwordHash': credential['hash'],
      'personalRecoverySalt': recoveryCredential['salt'],
      'personalRecoveryHash': recoveryCredential['hash'],
      '_recoveryNumberOnce': recoveryNumber,
    };
  }

  String? _validateAccount(String name, String email, String password) {
    if (name.trim().isEmpty) return 'Enter the staff member’s name.';
    if (!email.contains('@')) return 'Enter a valid email address.';
    if (staff.any((x) => x['email'] == email.trim().toLowerCase()))
      return 'Email already registered.';
    if (password.length < 10)
      return 'Use a password with at least 10 characters.';
    return null;
  }

  Future<String> createStaff(
    String name,
    String email,
    String password,
    String role,
  ) async {
    if (user == null ||
        !authorize('staff.manage', 'Create $role staff account'))
      return 'Only an authorized Admin can create staff accounts.';
    if (!SecurityLabState.roles.contains(role)) return 'Select a valid role.';
    final problem = _validateAccount(name, email, password);
    if (problem != null) return problem;
    final account = await _newAccount(name, email, password, role);
    recoveryNumberToShow = account.remove('_recoveryNumberOnce');
    staff.add(account);
    await save();
    return '';
  }

  Future<List<Map<String, String>>> createDemoAccounts() async {
    if (user == null ||
        !authorize('staff.manage', 'Create synthetic role accounts'))
      return [];
    final created = <Map<String, String>>[];
    for (final role in ['Doctor', 'Nurse', 'Security Auditor']) {
      final email =
          'demo.${role.toLowerCase().replaceAll(' ', '.')}@careline.invalid';
      if (staff.any((x) => x['email'] == email)) continue;
      final password = PasswordHasher.newRecoveryCode();
      final account = await _newAccount('Demo $role', email, password, role);
      final recoveryNumber = account.remove('_recoveryNumberOnce') as String;
      staff.add(account);
      created.add({
        'name': account['name']!,
        'email': email,
        'role': role,
        'staffId': account['id']!,
        'password': password,
        'recoveryNumber': recoveryNumber,
      });
    }
    await save();
    return created;
  }

  Future<String> login(String login, String password) async {
    final normalized = login.trim().toLowerCase();
    final found = staff.where(
      (x) =>
          (x['email']?.toString().toLowerCase() == normalized ||
          x['id'] == login.trim()),
    );
    if (found.isEmpty) {
      securityLab.recordAuthentication(normalized, false);
      return 'Check your staff ID/email and password';
    }
    final account = found.first;
    final ok = await PasswordHasher.verify(
      password,
      account['passwordSalt'] ?? '',
      account['passwordHash'] ?? '',
    );
    if (!ok) {
      securityLab.recordAuthentication(normalized, false);
      return 'Check your staff ID/email and password';
    }
    if (account['personalRecoverySalt'] == null ||
        account['personalRecoveryHash'] == null) {
      final number = _newPersonalRecoveryNumber();
      final recovery = await PasswordHasher.hash(number);
      account['personalRecoverySalt'] = recovery['salt'];
      account['personalRecoveryHash'] = recovery['hash'];
      personalRecoveryNumberToShow = number;
      await _writeData();
    }
    user = account;
    securityLab.recordAuthentication(account['id'], true);
    return '';
  }

  String? takeRecoveryCode() {
    final code = recoveryCodeToShow;
    recoveryCodeToShow = null;
    return code;
  }

  String? takePersonalRecoveryNumber() {
    final value = personalRecoveryNumberToShow;
    personalRecoveryNumberToShow = null;
    return value;
  }

  String? takeStaffRecoveryNumber() {
    final value = recoveryNumberToShow;
    recoveryNumberToShow = null;
    return value;
  }

  String _newPersonalRecoveryNumber() =>
      (10000000 + Random.secure().nextInt(90000000)).toString();

  Future<String?> issuePersonalRecoveryNumber(String staffId) async {
    if (user == null ||
        !authorize('staff.manage', 'Issue staff recovery number'))
      return null;
    final account = staff.where((x) => x['id'] == staffId).firstOrNull;
    if (account == null) return null;
    final number = _newPersonalRecoveryNumber();
    final credential = await PasswordHasher.hash(number);
    account['personalRecoverySalt'] = credential['salt'];
    account['personalRecoveryHash'] = credential['hash'];
    await save();
    return number;
  }

  Future<String?> adminResetStaffPassword(
    String staffId,
    String recoveryNumber,
    String newPassword,
  ) async {
    if (user == null || !authorize('staff.manage', 'Reset staff password')) {
      return 'Only an Admin can reset staff passwords.';
    }
    if (staffId == user?['id']) {
      return 'Ask another Admin to reset your account, or use the Admin recovery option.';
    }
    if (newPassword.length < 10)
      return 'Use a password with at least 10 characters.';
    final account = staff.where((x) => x['id'] == staffId).firstOrNull;
    if (account == null) return 'Staff account not found.';
    final salt = account['personalRecoverySalt'];
    final hash = account['personalRecoveryHash'];
    if (salt is! String || hash is! String) {
      return 'Issue this staff member a personal recovery number first.';
    }
    final valid = await PasswordHasher.verify(
      recoveryNumber.trim(),
      salt,
      hash,
    );
    if (!valid) return 'Personal recovery number not accepted.';
    final credential = await PasswordHasher.hash(newPassword);
    account['passwordSalt'] = credential['salt'];
    account['passwordHash'] = credential['hash'];
    await save();
    return null;
  }

  Future<String> resetAdminPassword(
    String email,
    String recoveryCode,
    String newPassword,
  ) async {
    if (newPassword.length < 10)
      return 'Use a password with at least 10 characters.';
    if (_recoveryHash == null || _recoverySalt == null)
      return 'No recovery code is configured.';
    final ok = await PasswordHasher.verify(
      recoveryCode.trim(),
      _recoverySalt!,
      _recoveryHash!,
    );
    if (!ok) return 'Recovery code not accepted.';
    final identifier = email.trim().toLowerCase();
    final account = staff
        .where(
          (x) =>
              (x['email']?.toString().toLowerCase() == identifier ||
                  x['id'] == email.trim()) &&
              x['role'] == 'Admin',
        )
        .firstOrNull;
    if (account == null)
      return 'No Admin account matches that email or Staff ID.';
    final credential = await PasswordHasher.hash(newPassword);
    account['passwordSalt'] = credential['salt'];
    account['passwordHash'] = credential['hash'];
    await save();
    return '';
  }

  Future<String?> regenerateRecoveryCode() async {
    if (user == null ||
        !authorize('staff.manage', 'Regenerate admin recovery code'))
      return null;
    final code = PasswordHasher.newRecoveryCode();
    final credential = await PasswordHasher.hash(code);
    _recoverySalt = credential['salt'];
    _recoveryHash = credential['hash'];
    await save();
    return code;
  }

  Future<String?> deleteStaff(String id) async {
    if (user == null || !authorize('staff.manage', 'Delete staff account'))
      return 'Admin permission is required.';
    if (id == user?['id'])
      return 'You cannot remove the account currently signed in.';
    final target = staff.where((x) => x['id'] == id).firstOrNull;
    if (target == null) return 'Staff account not found.';
    if (target['role'] == 'Admin' &&
        staff.where((x) => x['role'] == 'Admin').length <= 1)
      return 'The last Admin account cannot be removed.';
    staff.remove(target);
    await save();
    return null;
  }

  Future<String?> changeStaffRole(String id, String nextRole) async {
    if (user == null ||
        !authorize('staff.manage', 'Change staff role to $nextRole'))
      return 'Admin permission is required.';
    if (!SecurityLabState.roles.contains(nextRole))
      return 'Select a valid role.';
    final target = staff.where((x) => x['id'] == id).firstOrNull;
    if (target == null) return 'Staff account not found.';
    if (target['role'] == 'Admin' &&
        nextRole != 'Admin' &&
        staff.where((x) => x['role'] == 'Admin').length <= 1)
      return 'The last Admin account cannot be demoted. Add another Admin first.';
    target['role'] = nextRole;
    await save();
    return null;
  }

  void logout() {
    user = null;
    notifyListeners();
  }

  Future<bool> patientSave(Map<String, dynamic> p) async {
    final permission = p['id'] == null || p['id'] == ''
        ? 'patient.create'
        : 'patient.update.clinical';
    if (!authorize(permission, 'Save patient record')) return false;
    if (p['id'] == null || p['id'] == '') {
      while (patients.any((x) => x['id'] == 'PT-$_nextPatientNumber')) {
        _nextPatientNumber++;
      }
      p['id'] = 'PT-$_nextPatientNumber';
      _nextPatientNumber++;
    }
    final i = patients.indexWhere((x) => x['id'] == p['id']);
    if (i < 0)
      patients.add(p);
    else
      patients[i] = p;
    await save();
    return true;
  }

  Future<void> deletePatient(String id) async {
    if (!authorize('patient.delete', 'Delete patient $id')) return;
    patients.removeWhere((x) => x['id'] == id);
    await save();
  }

  Future<bool> setRoom(
    Map<String, dynamic> room, {
    String occupantType = 'patient',
    String? patient,
    String? patientId,
    String? workerName,
    String? workerId,
    String? workerRole,
    String? staffName,
    String? reason,
  }) async {
    if (!authorize('room.update', 'Update room ${room['id']}')) return false;
    final wasOccupied = room['occupied'] == true;
    final oldPatientId = room['patientId']?.toString() ?? '';
    final oldOccupantType = room['occupantType']?.toString() ?? 'patient';
    if (wasOccupied && oldOccupantType == 'patient' && _isBillableRoom(room)) {
      _closePatientStay(oldPatientId, room['id']?.toString() ?? '');
    }
    if (!wasOccupied && occupantType == 'patient' && _isBillableRoom(room)) {
      final patientKey = patientId?.trim() ?? '';
      final hasActiveStay = billing.any(
        (record) =>
            record['patientId']?.toString() == patientKey &&
            (record['stays'] as List? ?? []).any(
              (stay) => stay is Map && stay['endAt'] == null,
            ),
      );
      if (patientKey.isNotEmpty && hasActiveStay) return false;
    }
    room['occupied'] = !room['occupied'];
    room['occupantType'] = room['occupied'] ? occupantType : 'patient';
    room['patient'] = room['occupied'] ? patient : '';
    room['patientId'] = room['occupied'] ? patientId : '';
    room['workerName'] = room['occupied'] ? workerName : '';
    room['workerId'] = room['occupied'] ? workerId : '';
    room['workerRole'] = room['occupied'] ? workerRole : '';
    room['staff'] = room['occupied'] ? staffName : '';
    room['reason'] = room['occupied'] ? reason : '';
    if (room['occupied'] == true &&
        occupantType == 'patient' &&
        _isBillableRoom(room)) {
      _openPatientStay(patient?.trim() ?? '', patientId?.trim() ?? '', room);
    }
    await save();
    return true;
  }

  bool _isBillableRoom(Map<String, dynamic> room) =>
      room['type'] == 'Patient Room' || room['type'] == 'Emergency Room';

  Map<String, dynamic>? _billingRecord(String patientId) => billing
      .where((record) => record['patientId']?.toString() == patientId)
      .firstOrNull;

  void _openPatientStay(
    String patientName,
    String patientId,
    Map<String, dynamic> room,
  ) {
    if (patientId.isEmpty) return;
    var record = _billingRecord(patientId);
    if (record == null) {
      record = {
        'patientId': patientId,
        'patientName': patientName,
        'stays': <Map<String, dynamic>>[],
        'payments': <Map<String, dynamic>>[],
      };
      billing.insert(0, record);
    } else {
      record['patientName'] = patientName;
    }
    final stays = (record['stays'] as List? ?? []).cast<Map<String, dynamic>>();
    stays.add({
      'roomId': room['id'],
      'roomType': room['type'],
      'startAt': DateTime.now().toIso8601String(),
      'endAt': null,
      'dailyRateCents': roomDailyRates[room['type']] ?? 0,
    });
    record['stays'] = stays;
  }

  void _closePatientStay(String patientId, String roomId) {
    final record = _billingRecord(patientId);
    if (record == null) return;
    final stays = (record['stays'] as List? ?? []).cast<Map<String, dynamic>>();
    final active = stays
        .where((stay) => stay['roomId'] == roomId && stay['endAt'] == null)
        .firstOrNull;
    if (active != null) active['endAt'] = DateTime.now().toIso8601String();
  }

  int billableDays(Map<String, dynamic> stay, {DateTime? at}) {
    final start = DateTime.tryParse(stay['startAt']?.toString() ?? '');
    if (start == null) return 0;
    final finish =
        DateTime.tryParse(stay['endAt']?.toString() ?? '') ??
        at ??
        DateTime.now();
    final startDay = DateTime(start.year, start.month, start.day);
    final finishDay = DateTime(finish.year, finish.month, finish.day);
    return finishDay.difference(startDay).inDays.clamp(1, 1000000);
  }

  int accruedCents(Map<String, dynamic> record) =>
      (record['stays'] as List? ?? []).whereType<Map>().fold<int>(
        0,
        (total, stay) =>
            total +
            billableDays(Map<String, dynamic>.from(stay)) *
                ((stay['dailyRateCents'] as num?)?.toInt() ?? 0),
      );

  int paidCents(Map<String, dynamic> record) =>
      (record['payments'] as List? ?? []).whereType<Map>().fold<int>(
        0,
        (total, payment) =>
            total + ((payment['amountCents'] as num?)?.toInt() ?? 0),
      );

  Future<bool> recordPayment(
    String patientId,
    int amountCents,
    String method,
    String reference,
  ) async {
    if (!authorize('billing.manage', 'Record patient payment')) return false;
    final record = _billingRecord(patientId);
    if (record == null || amountCents <= 0) return false;
    (record['payments'] as List).insert(0, {
      'id': 'PAY-${DateTime.now().microsecondsSinceEpoch}',
      'date': DateTime.now().toIso8601String(),
      'amountCents': amountCents,
      'method': method,
      'reference': reference,
      'recordedBy': user?['name'] ?? '',
    });
    await save();
    return true;
  }

  Future<bool> updateDailyRates(Map<String, int> rates) async {
    if (!authorize('billing.manage', 'Update room billing rates')) return false;
    roomDailyRates = {...roomDailyRates, ...rates};
    await save();
    return true;
  }

  Future<bool> exportBillingCsv() async {
    if (!authorize('billing.manage', 'Export patient billing sheet')) {
      return false;
    }
    String cell(Object? value) =>
        '"${(value ?? '').toString().replaceAll('"', '""')}"';
    final rows = <List<Object?>>[
      [
        'Patient ID',
        'Patient Name',
        'Entry Type',
        'Date',
        'Room',
        'Days',
        'Daily Rate PHP',
        'Accrued PHP',
        'Paid PHP',
        'Balance PHP',
        'Method',
        'Reference',
        'Recorded By',
      ],
    ];
    for (final record in billing) {
      final stays = (record['stays'] as List? ?? []).whereType<Map>();
      final payments = (record['payments'] as List? ?? []).whereType<Map>();
      for (final stay in stays) {
        final rate = ((stay['dailyRateCents'] as num?)?.toInt() ?? 0);
        final days = billableDays(Map<String, dynamic>.from(stay));
        rows.add([
          record['patientId'],
          record['patientName'],
          'Room stay',
          '${stay['startAt']} → ${stay['endAt'] ?? 'Active'}',
          stay['roomId'],
          days,
          (rate / 100).toStringAsFixed(2),
          ((rate * days) / 100).toStringAsFixed(2),
          '',
          '',
          '',
          '',
          '',
        ]);
      }
      for (final payment in payments) {
        rows.add([
          record['patientId'],
          record['patientName'],
          'Payment',
          payment['date'],
          '',
          '',
          '',
          '',
          (((payment['amountCents'] as num?)?.toInt() ?? 0) / 100)
              .toStringAsFixed(2),
          ((accruedCents(record) - paidCents(record)) / 100).toStringAsFixed(2),
          payment['method'],
          payment['reference'],
          payment['recordedBy'],
        ]);
      }
    }
    final csv = rows.map((row) => row.map(cell).join(',')).join('\n');
    await File('${Directory.current.path}${Platform.pathSeparator}billing.csv')
        .writeAsString(csv, flush: true);
    return true;
  }

  Future<bool> addDiagnostic(Map<String, dynamic> d) async {
    if (!authorize('diagnostics.create', 'Add diagnostic result')) return false;
    d['id'] = 'DX-${DateTime.now().microsecondsSinceEpoch}';
    d['date'] = DateTime.now().toIso8601String().substring(0, 10);
    diagnostics.insert(0, d);
    await save();
    return true;
  }

  Future<bool> exportCsv() async {
    if (!authorize('data.export', 'Export patient and room CSV')) return false;
    final root = Directory.current.path;
    await File('$root/patients.csv').writeAsString(
      'Patient ID,Name,Age,Sex,Diagnosis,Medication,Status\n' +
          patients
              .map(
                (p) =>
                    [
                          p['id'],
                          p['name'],
                          p['age'],
                          p['sex'],
                          p['diagnosis'],
                          p['medication'],
                          p['status'],
                        ]
                        .map(
                          (v) =>
                              '"${(v ?? '').toString().replaceAll('"', '""')}"',
                        )
                        .join(','),
              )
              .join('\n'),
    );
    await File('$root/rooms.csv').writeAsString(
      'Room,Type,Status,Occupant type,Patient,Patient ID,Worker,Worker ID,Worker role,Assigned by,Reason\n' +
          rooms
              .map(
                (r) =>
                    [
                          r['id'],
                          r['type'],
                          r['occupied'] ? 'Occupied' : 'Available',
                          r['occupantType'] ?? 'patient',
                          r['patient'],
                          r['patientId'],
                          r['workerName'],
                          r['workerId'],
                          r['workerRole'],
                          r['staff'],
                          r['reason'],
                        ]
                        .map(
                          (v) =>
                              '"${(v ?? '').toString().replaceAll('"', '""')}"',
                        )
                        .join(','),
              )
              .join('\n'),
    );
    return true;
  }

  Future<bool> updateNursing(String id, String vitals, String notes) async {
    if (!authorize('patient.vitals.update', 'Update vitals and nursing notes'))
      return false;
    final patient = patients.where((p) => p['id'] == id).firstOrNull;
    if (patient == null) return false;
    patient['vitals'] = vitals;
    patient['notes'] = notes;
    await save();
    return true;
  }

  Future<String?> updateMyAccount(String name, String email) async {
    if (user == null ||
        !authorize('account.profile.update', 'Update own account details')) {
      return 'Account update permission denied.';
    }
    final normalizedEmail = email.trim().toLowerCase();
    final accountName = name.trim();
    if (accountName.isEmpty) return 'Enter your name.';
    if (!normalizedEmail.contains('@')) return 'Enter a valid email address.';
    if (staff.any(
      (x) =>
          x['id'] != user?['id'] &&
          x['email']?.toString().toLowerCase() == normalizedEmail,
    )) {
      return 'That email belongs to another staff account.';
    }
    user!['name'] = accountName;
    user!['email'] = normalizedEmail;
    await save();
    return null;
  }

  Future<String?> changeMyPassword(
    String currentPassword,
    String nextPassword,
  ) async {
    if (user == null ||
        !authorize('account.password.change', 'Change own password')) {
      return 'Password change permission denied.';
    }
    if (nextPassword.length < 10)
      return 'Use a password with at least 10 characters.';
    final account = user!;
    final valid = await PasswordHasher.verify(
      currentPassword,
      account['passwordSalt'] ?? '',
      account['passwordHash'] ?? '',
    );
    if (!valid) return 'Current password is not correct.';
    final credential = await PasswordHasher.hash(nextPassword);
    account['passwordSalt'] = credential['salt'];
    account['passwordHash'] = credential['hash'];
    await save();
    return null;
  }

  Future<String?> rotateMyRecoveryNumber(String currentPassword) async {
    if (user == null ||
        !authorize('account.recovery.rotate', 'Replace own recovery number')) {
      return null;
    }
    final account = user!;
    final valid = await PasswordHasher.verify(
      currentPassword,
      account['passwordSalt'] ?? '',
      account['passwordHash'] ?? '',
    );
    if (!valid) return null;
    final number = _newPersonalRecoveryNumber();
    final credential = await PasswordHasher.hash(number);
    account['personalRecoverySalt'] = credential['salt'];
    account['personalRecoveryHash'] = credential['hash'];
    await save();
    return number;
  }
}

class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  final s = HospitalStore();
  @override
  Widget build(BuildContext c) => AnimatedBuilder(
    animation: s,
    builder: (c, _) => !s.loaded
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : s.storageError != null
        ? StorageRecoveryNotice(message: s.storageError!)
        : s.user == null
        ? Auth(store: s)
        : Shell(store: s),
  );
}

class StorageRecoveryNotice extends StatelessWidget {
  final String message;
  const StorageRecoveryNotice({super.key, required this.message});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber_rounded, color: red, size: 42),
              const SizedBox(height: 14),
              const Text(
                'Hospital data needs recovery',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(
                'The app paused further changes to protect saved data. Check the file and backups under ${LocalDataProtection.localBackupRoot.path}, and check available disk space before reopening.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class Auth extends StatefulWidget {
  final HospitalStore store;
  const Auth({super.key, required this.store});
  @override
  State<Auth> createState() => _AuthState();
}

class _AuthState extends State<Auth> {
  late bool register;
  final name = TextEditingController(),
      email = TextEditingController(),
      pass = TextEditingController();
  String? error;
  @override
  void initState() {
    super.initState();
    register = widget.store.needsAdminSetup;
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> _submit(BuildContext context) async {
    final result = register
        ? await widget.store.registerFirstAdmin(
            name.text,
            email.text,
            pass.text,
          )
        : await widget.store.login(email.text, pass.text);
    if (result.isEmpty) {
      final recoveryCode = widget.store.takeRecoveryCode();
      final personalNumber = widget.store.takePersonalRecoveryNumber();
      if ((recoveryCode != null || personalNumber != null) && context.mounted) {
        await _showRecoveryCode(context, recoveryCode, personalNumber);
      }
      widget.store.completeAuthentication();
      return;
    }
    if (!mounted) return;
    setState(() => error = result.isEmpty ? null : result);
  }

  Future<void> _showRecoveryCode(
    BuildContext context,
    String? emergencyCode,
    String? personalNumber,
  ) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Save your recovery details'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'These details are shown once. Keep them private and separate from this PC.',
              ),
              if (personalNumber != null) ...[
                const SizedBox(height: 14),
                const Text(
                  'Personal recovery number: give this to an Admin if you need a password reset.',
                ),
                SelectableText(
                  personalNumber,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
              if (emergencyCode != null) ...[
                const SizedBox(height: 14),
                const Text(
                  'Admin emergency recovery code: use only if no Admin can sign in.',
                ),
                SelectableText(
                  emergencyCode,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('I saved it'),
          ),
        ],
      ),
    ),
  );

  Future<void> _forgotPassword(BuildContext context) async {
    final accountEmail = TextEditingController(text: email.text.trim());
    final recovery = TextEditingController();
    final nextPassword = TextEditingController();
    String? message;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Reset Admin password'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: accountEmail,
                  decoration: decoration('Admin email or 8-digit Staff ID'),
                ),
                TextField(
                  controller: recovery,
                  decoration: decoration('Recovery code'),
                ),
                TextField(
                  controller: nextPassword,
                  obscureText: true,
                  decoration: decoration('New password (10+ characters)'),
                ),
                if (message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(message!, style: const TextStyle(color: red)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final result = await widget.store.resetAdminPassword(
                  accountEmail.text,
                  recovery.text,
                  nextPassword.text,
                );
                if (result.isEmpty) {
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  if (context.mounted)
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Password reset. Sign in with the new password.',
                        ),
                      ),
                    );
                } else if (dialogContext.mounted)
                  setDialogState(() => message = result);
              },
              child: const Text('Reset password'),
            ),
          ],
        ),
      ),
    );
    accountEmail.dispose();
    recovery.dispose();
    nextPassword.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Card(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xffe8e8e8)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.local_hospital_outlined, color: red, size: 34),
                const SizedBox(height: 20),
                Text(
                  register ? 'Set up Careline Admin' : 'Welcome back',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'CARELINE  /  HOSPITAL OPERATIONS',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.3,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 24),
                if (register) ...[
                  field(name, 'Full name'),
                  const SizedBox(height: 12),
                ],
                if (register)
                  const Text(
                    'Create the first Admin account. Admins add all other staff accounts.',
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                if (register) const SizedBox(height: 12),
                field(email, register ? 'Admin email' : 'Staff ID or email'),
                const SizedBox(height: 12),
                field(
                  pass,
                  register ? 'Password (10+ characters)' : 'Password',
                  secret: true,
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(error!, style: const TextStyle(color: red)),
                  ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => _submit(c),
                  style: FilledButton.styleFrom(
                    backgroundColor: red,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: Text(register ? 'Create Admin account' : 'Sign in'),
                ),
                if (!register)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Need a staff account? Contact a Careline Admin.',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ),
                if (!register)
                  TextButton(
                    onPressed: () => _forgotPassword(c),
                    child: const Text('Forgot Admin password?'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  Widget field(
    TextEditingController ctrl,
    String label, {
    bool secret = false,
  }) => TextField(
    controller: ctrl,
    obscureText: secret,
    decoration: decoration(label),
  );
}

Future<void> _showAccountSettingsDialog(
  BuildContext context,
  HospitalStore store,
) async {
  final name = TextEditingController(text: store.user?['name']);
  final email = TextEditingController(text: store.user?['email']);
  final currentPassword = TextEditingController();
  final nextPassword = TextEditingController();
  String? message;
  bool messageIsError = false;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Account settings'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Staff ID: ${store.user?['id']} · ${store.role}',
                  style: const TextStyle(color: muted),
                ),
                const SizedBox(height: 12),
                TextField(controller: name, decoration: decoration('Name')),
                TextField(controller: email, decoration: decoration('Email')),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final error = await store.updateMyAccount(
                      name.text,
                      email.text,
                    );
                    if (dialogContext.mounted)
                      setDialogState(() {
                        message = error ?? 'Name and email updated.';
                        messageIsError = error != null;
                      });
                  },
                  child: const Text('Save profile'),
                ),
                const Divider(height: 28),
                const Text(
                  'Change password',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                TextField(
                  controller: currentPassword,
                  obscureText: true,
                  decoration: decoration('Current password'),
                ),
                TextField(
                  controller: nextPassword,
                  obscureText: true,
                  decoration: decoration('New password (10+ characters)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final error = await store.changeMyPassword(
                      currentPassword.text,
                      nextPassword.text,
                    );
                    if (dialogContext.mounted)
                      setDialogState(() {
                        message = error ?? 'Password changed.';
                        messageIsError = error != null;
                      });
                    if (error == null) {
                      currentPassword.clear();
                      nextPassword.clear();
                    }
                  },
                  child: const Text('Change password'),
                ),
                const Divider(height: 28),
                const Text(
                  'Recovery number',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const Text(
                  'Regenerate it if you no longer have your number. Your old number will stop working.',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
                TextButton(
                  onPressed: () async {
                    final number = await store.rotateMyRecoveryNumber(
                      currentPassword.text,
                    );
                    if (number == null) {
                      if (dialogContext.mounted)
                        setDialogState(() {
                          message = 'Enter your correct current password to regenerate your recovery number.';
                          messageIsError = true;
                        });
                      return;
                    }
                    currentPassword.clear();
                    if (dialogContext.mounted)
                      await showDialog<void>(
                        context: dialogContext,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Save your new recovery number'),
                          content: SelectableText(
                            '$number\n\nThis number is shown once. Give it privately to your Admin if you need a password reset.',
                          ),
                          actions: [
                            FilledButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Saved'),
                            ),
                          ],
                        ),
                      );
                  },
                  child: const Text('Regenerate recovery number'),
                ),
                if (message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      message!,
                      style: TextStyle(
                        color: messageIsError ? red : Colors.green,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    ),
  );
  name.dispose();
  email.dispose();
  currentPassword.dispose();
  nextPassword.dispose();
}

InputDecoration decoration(String label) => InputDecoration(
  labelText: label,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(9),
    borderSide: const BorderSide(color: Color(0xffdedede)),
  ),
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
);

class Shell extends StatelessWidget {
  final HospitalStore store;
  const Shell({super.key, required this.store});
  @override
  Widget build(BuildContext c) {
    final canReadPatients = store.securityLab.hasPermission(
      store.role,
      'patient.read.basic',
    );
    final canOpenSecurityLab = store.securityLab.hasPermission(
      store.role,
      'security.access',
    );
    final canReadDiagnostics =
        store.securityLab.hasPermission(store.role, 'diagnostics.view') &&
        canReadPatients;
    final labels = [
      'Overview',
      'Rooms',
      if (canReadPatients) 'Patients',
      if (canReadDiagnostics) 'Diagnostics',
      if (store.admin) 'Staff',
      if (canOpenSecurityLab) 'Security Lab',
      if (store.admin) 'Backups & history',
      if (store.admin) 'Billing',
    ];
    final icons = [
      Icons.grid_view,
      Icons.meeting_room_outlined,
      if (canReadPatients) Icons.people_outline,
      if (canReadDiagnostics) Icons.biotech_outlined,
      if (store.admin) Icons.badge_outlined,
      if (canOpenSecurityLab) Icons.security_outlined,
      if (store.admin) Icons.backup_outlined,
      if (store.admin) Icons.receipt_long_outlined,
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < 760;
        return Scaffold(
          body: Row(
            children: [
              if (!narrow)
                Container(
                  width: 220,
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(22, 28, 16, 34),
                        child: Row(
                          children: [
                            Icon(Icons.local_hospital, color: red),
                            SizedBox(width: 10),
                            Text(
                              'CARELINE',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (var i = 0; i < labels.length; i++)
                        nav(i, labels[i], icons[i], context),
                      const Spacer(),
                      userCard(),
                    ],
                  ),
                ),
              Expanded(
                child: Column(
                  children: [
                    Container(
                      color: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: narrow ? 16 : 30,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          if (narrow)
                            const Icon(Icons.local_hospital, color: red)
                          else
                            const Spacer(),
                          if (narrow) const SizedBox(width: 8),
                          if (narrow)
                            const Text(
                              'CARELINE',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            )
                          else
                            const SizedBox.shrink(),
                          if (narrow) const Spacer(),
                          Text(
                            '${store.user?['name']}  ·  ${store.role}  ·  ${store.user?['id']}',
                            style: const TextStyle(fontSize: 12, color: muted),
                          ),
                          const SizedBox(width: 12),
                          IconButton(
                            tooltip: 'Account settings',
                            onPressed: () =>
                                _showAccountSettingsDialog(context, store),
                            icon: const Icon(
                              Icons.manage_accounts_outlined,
                              size: 20,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Sign out',
                            onPressed: store.logout,
                            icon: const Icon(Icons.logout, size: 20),
                          ),
                        ],
                      ),
                    ),
                    if (narrow)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (var i = 0; i < labels.length; i++)
                              TextButton(
                                onPressed: () => store.selectPage(i, labels[i]),
                                child: Text(labels[i]),
                              ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: AnimatedBuilder(
                        animation: Listenable.merge([store, store.securityLab]),
                        builder: (c, _) => Padding(
                          padding: EdgeInsets.all(narrow ? 16 : 30),
                          child: _page(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget nav(int i, String label, IconData icon, BuildContext c) => ListTile(
    selected: store.page == i,
    selectedColor: red,
    leading: Icon(icon, size: 20),
    title: Text(label, style: const TextStyle(fontSize: 14)),
    onTap: () => store.selectPage(i, label),
  );
  Widget userCard() => Padding(
    padding: const EdgeInsets.all(18),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xfff7f7f7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            store.user?['name'] ?? '',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(
            '${store.role}  /  ${store.user?['id']}',
            style: const TextStyle(fontSize: 11, color: muted),
          ),
        ],
      ),
    ),
  );
  Widget _page(BuildContext c) {
    final pages = [
      Overview(store: store),
      RoomsPage(store: store),
      if (store.securityLab.hasPermission(store.role, 'patient.read.basic'))
        PatientsPage(store: store),
      if (store.securityLab.hasPermission(store.role, 'diagnostics.view'))
        DiagnosticsPage(store: store),
      if (store.admin) StaffPage(store: store),
      if (store.securityLab.hasPermission(store.role, 'security.access'))
        SecurityLabPage(state: store.securityLab, authorize: store.authorize),
      if (store.admin) DataProtectionPage(store: store),
      if (store.admin) BillingPage(store: store),
    ];
    return pages[store.page.clamp(0, pages.length - 1)];
  }
}

class BillingPage extends StatefulWidget {
  final HospitalStore store;
  const BillingPage({super.key, required this.store});

  @override
  State<BillingPage> createState() => _BillingPageState();
}

class _BillingPageState extends State<BillingPage> {
  late final TextEditingController patientRate;
  late final TextEditingController emergencyRate;

  @override
  void initState() {
    super.initState();
    patientRate = TextEditingController(
      text: _fromCents(widget.store.roomDailyRates['Patient Room'] ?? 0),
    );
    emergencyRate = TextEditingController(
      text: _fromCents(widget.store.roomDailyRates['Emergency Room'] ?? 0),
    );
  }

  @override
  void dispose() {
    patientRate.dispose();
    emergencyRate.dispose();
    super.dispose();
  }

  String _fromCents(int cents) => (cents / 100).toStringAsFixed(2);
  String _money(int cents) => '₱${_fromCents(cents)}';

  int? _toCents(String value) {
    final amount = double.tryParse(value.trim().replaceAll(',', ''));
    if (amount == null || amount < 0) return null;
    return (amount * 100).round();
  }

  Future<void> _saveRates() async {
    final regular = _toCents(patientRate.text);
    final emergency = _toCents(emergencyRate.text);
    if (regular == null || emergency == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid non-negative peso rates.')),
      );
      return;
    }
    final saved = await widget.store.updateDailyRates({
      'Patient Room': regular,
      'Emergency Room': emergency,
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved ? 'Rates saved for future stays.' : 'Rate update denied.',
          ),
        ),
      );
    }
  }

  Future<void> _recordPayment(Map<String, dynamic> record) async {
    final amount = TextEditingController();
    final reference = TextEditingController();
    var method = 'Cash';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, refresh) => AlertDialog(
          title: Text('Record payment · ${record['patientId']}'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Current balance: ${_money(widget.store.accruedCents(record) - widget.store.paidCents(record))}',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: decoration('Amount in PHP'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: decoration('Payment method'),
                  items:
                      const [
                            'Cash',
                            'Card',
                            'Bank transfer',
                            'Insurance',
                            'Other',
                          ]
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                  onChanged: (value) => refresh(() => method = value ?? 'Cash'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reference,
                  decoration: decoration('Receipt / reference (optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save payment'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      final cents = _toCents(amount.text);
      if (cents == null || cents == 0) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Enter a payment amount greater than zero.'),
            ),
          );
        }
      } else {
        await widget.store.recordPayment(
          record['patientId'].toString(),
          cents,
          method,
          reference.text.trim(),
        );
      }
    }
    amount.dispose();
    reference.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final rows = store.billing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading(
          'Patient billing',
          'Room stay charges, payments, and outstanding balances',
          actions: [
            OutlinedButton.icon(
              onPressed: () async {
                final saved = await store.exportBillingCsv();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        saved
                            ? 'billing.csv exported beside the app.'
                            : 'Billing export denied and recorded.',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.download_outlined),
              label: const Text('Export billing sheet'),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: box(),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 180,
                child: TextField(
                  controller: patientRate,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: decoration('Patient room · PHP/day'),
                ),
              ),
              SizedBox(
                width: 180,
                child: TextField(
                  controller: emergencyRate,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: decoration('Emergency · PHP/day'),
                ),
              ),
              FilledButton(
                onPressed: _saveRates,
                child: const Text('Save rates'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Rates apply to new patient stays. A stay is billed by calendar day, with a one-day minimum. Vacating a billable room closes the stay.',
          style: TextStyle(color: muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: rows.isEmpty
              ? empty(
                  'No billable stays yet. Assign a patient with a Patient ID to a patient or emergency room.',
                )
              : ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final record = rows[index];
                    final accrued = store.accruedCents(record);
                    final paid = store.paidCents(record);
                    final stays = (record['stays'] as List? ?? [])
                        .whereType<Map>()
                        .toList();
                    final payments = (record['payments'] as List? ?? [])
                        .whereType<Map>()
                        .toList();
                    final active = stays.any((stay) => stay['endAt'] == null);
                    return Container(
                      decoration: box(),
                      child: ExpansionTile(
                        title: Text(
                          '${record['patientName']} · ${record['patientId']}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${active ? 'Admitted' : 'Discharged'} · Accrued ${_money(accrued)} · Paid ${_money(paid)} · Balance ${_money(accrued - paid)}',
                        ),
                        trailing: IconButton(
                          tooltip: 'Record payment',
                          onPressed: () => _recordPayment(record),
                          icon: const Icon(Icons.add_card_outlined, color: red),
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          14,
                        ),
                        children: [
                          for (final stay in stays)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${stay['roomId']} · ${stay['roomType']} · ${store.billableDays(Map<String, dynamic>.from(stay))} day(s)',
                              ),
                              subtitle: Text(
                                '${stay['startAt']}${stay['endAt'] == null ? ' · active' : ' → ${stay['endAt']}'} · ${_money((stay['dailyRateCents'] as num?)?.toInt() ?? 0)}/day',
                              ),
                            ),
                          if (payments.isNotEmpty) const Divider(),
                          for (final payment in payments)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.payments_outlined),
                              title: Text(
                                '${_money((payment['amountCents'] as num?)?.toInt() ?? 0)} · ${payment['method']}',
                              ),
                              subtitle: Text(
                                '${payment['date']} · ${payment['recordedBy']}${(payment['reference']?.toString() ?? '').isEmpty ? '' : ' · Ref ${payment['reference']}'}',
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class DataProtectionPage extends StatefulWidget {
  final HospitalStore store;
  const DataProtectionPage({super.key, required this.store});

  @override
  State<DataProtectionPage> createState() => _DataProtectionPageState();
}

class _DataProtectionPageState extends State<DataProtectionPage> {
  final externalPath = TextEditingController();
  List<BackupSnapshot> snapshots = [];
  bool busy = false;
  String? pageError;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    externalPath.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final path = await LocalDataProtection.externalBackupPath();
    final entries = await LocalDataProtection.listBackupSets();
    if (!mounted) return;
    setState(() {
      externalPath.text = path ?? '';
      snapshots = entries;
    });
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveExternalPath() async {
    setState(() => busy = true);
    final error = await widget.store.setExternalBackupPath(externalPath.text);
    if (!mounted) return;
    setState(() {
      busy = false;
      pageError = error;
    });
    if (error == null) {
      _notify(
        externalPath.text.trim().isEmpty
            ? 'External backup location cleared.'
            : 'External backup location saved.',
      );
    }
  }

  Future<void> _createBackup() async {
    setState(() => busy = true);
    try {
      final created = await widget.store.createManualBackup();
      await _refresh();
      if (mounted) {
        _notify(
          created
              ? (LocalDataProtection.lastWarning ??
                    'Backup created. Keep a copy outside this PC for disaster recovery.')
              : 'Backup permission denied and recorded.',
        );
      }
    } catch (error) {
      if (mounted) setState(() => pageError = error.toString());
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _restore(BackupSnapshot snapshot) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore this backup?'),
        content: Text(
          'This replaces the current hospital and security lab files with the saved version from ${snapshot.createdAt.toLocal()}. The current files will first be backed up.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    setState(() => busy = true);
    final error = await widget.store.restoreBackup(snapshot);
    if (!mounted) return;
    setState(() {
      busy = false;
      pageError = error;
    });
    if (error == null && widget.store.user != null) {
      _notify('Backup restored.');
      await _refresh();
    }
  }

  Future<void> _showHistoryDetails(Map<String, dynamic> event) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${event['action']} · ${event['entity']}'),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: SelectableText(
              'Record: ${event['recordId']}\n'
              'Actor: ${event['actor']} (${event['role']})\n'
              'Time: ${event['time']}\n\n'
              'Before:\n${const JsonEncoder.withIndent('  ').convert(event['before'])}\n\n'
              'After:\n${const JsonEncoder.withIndent('  ').convert(event['after'])}',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      heading(
        'Backups & history',
        'Automatic local snapshots, optional external copies, and record change history',
      ),
      if (pageError != null ||
          widget.store.securityLab.storageWarning != null ||
          LocalDataProtection.lastWarning != null)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xfffff3e0),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            pageError ??
                widget.store.securityLab.storageWarning ??
                LocalDataProtection.lastWarning!,
            style: const TextStyle(color: ink),
          ),
        ),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: box(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Off-device backup location',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: externalPath,
              decoration: decoration(
                r'Folder path, for example E:\CarelineBackups or an approved synced folder',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'The app keeps up to 50 rolling snapshots locally and mirrors them to this folder when configured. Use an external drive or approved cloud-synced folder; a second folder on the same disk does not protect against PC loss.',
              style: TextStyle(fontSize: 12, color: muted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: busy ? null : _saveExternalPath,
                  child: const Text('Save location'),
                ),
                FilledButton.icon(
                  onPressed: busy ? null : _createBackup,
                  icon: const Icon(Icons.backup_outlined),
                  label: const Text('Create backup now'),
                ),
                TextButton.icon(
                  onPressed: busy ? null : _refresh,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Local backups: ${LocalDataProtection.localBackupRoot.path}',
              style: const TextStyle(fontSize: 11, color: muted),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      sectionTitle('Available snapshots'),
      const SizedBox(height: 8),
      if (snapshots.isEmpty)
        const Text('No backups yet. Create one to start a restore point.')
      else
        for (final snapshot in snapshots)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: box(),
            child: Row(
              children: [
                const Icon(Icons.history, color: red),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        snapshot.createdAt.toLocal().toString(),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        snapshot.external ? 'External copy' : 'This PC',
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : () => _restore(snapshot),
                  child: const Text('Restore'),
                ),
              ],
            ),
          ),
      const SizedBox(height: 20),
      sectionTitle('Recent record changes'),
      const SizedBox(height: 8),
      if (widget.store.changeHistory.isEmpty)
        const Text('No record changes have been logged yet.')
      else
        for (final event in widget.store.changeHistory.take(50))
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            title: Text(
              '${event['action']} ${event['entity']} · ${event['recordId']}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${event['time']} · ${event['actor']} (${event['role']})',
            ),
            trailing: IconButton(
              tooltip: 'View change details',
              onPressed: () => _showHistoryDetails(event),
              icon: const Icon(Icons.visibility_outlined),
            ),
          ),
      const SizedBox(height: 10),
      const Text(
        'Backups and history are local files. Back up to a separate device or approved off-site location and test restoring it. This prototype is for synthetic data only.',
        style: TextStyle(fontSize: 12, color: muted),
      ),
    ],
  );
}

class Overview extends StatelessWidget {
  final HospitalStore store;
  const Overview({super.key, required this.store});
  @override
  Widget build(BuildContext c) {
    final occupied = store.rooms.where((x) => x['occupied'] == true).length;
    final active = store.patients
        .where((x) => x['status'] == 'Admitted')
        .length;
    return ListView(
      children: [
        heading(
          'Hospital overview',
          'Live snapshot of care and operations',
          actions: [
            if (store.securityLab.hasPermission(store.role, 'data.export'))
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await store.exportCsv();
                  if (c.mounted)
                    ScaffoldMessenger.of(c).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'CSV sheets saved beside the app: patients.csv and rooms.csv'
                              : 'Export permission denied and recorded.',
                        ),
                      ),
                    );
                },
                icon: const Icon(Icons.download_outlined),
                label: const Text('Export sheets'),
              ),
          ],
        ),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            if (store.securityLab.hasPermission(
              store.role,
              'patient.read.basic',
            ))
              metric(
                'Patients',
                store.patients.length.toString(),
                Icons.people_outline,
              ),
            metric(
              'Rooms occupied',
              '$occupied / 45',
              Icons.meeting_room_outlined,
            ),
            if (store.securityLab.hasPermission(
              store.role,
              'patient.read.basic',
            ))
              metric(
                'Admitted',
                active.toString(),
                Icons.monitor_heart_outlined,
              ),
            if (store.securityLab.hasPermission(store.role, 'diagnostics.view'))
              metric(
                'Diagnostics',
                store.diagnostics.length.toString(),
                Icons.biotech_outlined,
              ),
          ],
        ),
        const SizedBox(height: 26),
        sectionTitle('Room occupancy by type'),
        const SizedBox(height: 10),
        for (final type in [
          'Patient Room',
          'Emergency Room',
          'Operating Room',
          'Diagnostic Room',
          'Support & Admin',
          'Security',
        ])
          occupancyBar(type),
        const SizedBox(height: 26),
        if (store.securityLab.hasPermission(
          store.role,
          'patient.read.basic',
        )) ...[
          sectionTitle('Recent patients'),
          const SizedBox(height: 10),
          if (store.patients.isEmpty) empty('No patient records yet'),
          for (final p in store.patients.take(5)) patientRow(p),
        ],
      ],
    );
  }

  Widget metric(String label, String value, IconData icon) => Container(
    width: 210,
    padding: const EdgeInsets.all(18),
    decoration: box(),
    child: Row(
      children: [
        Icon(icon, color: red),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 21),
            ),
            Text(label, style: const TextStyle(color: muted, fontSize: 12)),
          ],
        ),
      ],
    ),
  );
  Widget occupancyBar(String type) {
    final rooms = store.rooms.where((x) => x['type'] == type).toList();
    final count = rooms.where((x) => x['occupied'] == true).length;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(14),
      decoration: box(),
      child: Row(
        children: [
          Expanded(
            child: Text(
              type,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          SizedBox(
            width: 150,
            child: LinearProgressIndicator(
              value: rooms.isEmpty ? 0 : count / rooms.length,
              color: red,
              backgroundColor: const Color(0xffeeeeee),
              minHeight: 6,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            '$count / ${rooms.length}',
            style: const TextStyle(fontSize: 12, color: muted),
          ),
        ],
      ),
    );
  }
}

class RoomsPage extends StatefulWidget {
  final HospitalStore store;
  const RoomsPage({super.key, required this.store});
  @override
  State<RoomsPage> createState() => _RoomsPageState();
}

class _RoomsPageState extends State<RoomsPage> {
  String filter = 'All';
  @override
  Widget build(BuildContext c) {
    final types = [
      'All',
      'Patient Room',
      'Emergency Room',
      'Operating Room',
      'Diagnostic Room',
      'Support & Admin',
      'Security',
    ];
    final visible = widget.store.rooms
        .where((x) => filter == 'All' || x['type'] == filter)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading(
          'Room management',
          '45 rooms · occupancy updates are saved locally',
        ),
        Wrap(
          spacing: 6,
          children: types
              .map(
                (t) => ChoiceChip(
                  label: Text(t),
                  selected: filter == t,
                  onSelected: (_) => setState(() => filter = t),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: GridView.builder(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 230,
              mainAxisExtent: 146,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: visible.length,
            itemBuilder: (c, i) {
              final r = visible[i], occupied = r['occupied'] == true;
              return Container(
                padding: const EdgeInsets.all(15),
                decoration: box(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            r['id'],
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: occupied ? red : Colors.green,
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          occupied ? 'Occupied' : 'Available',
                          style: TextStyle(
                            fontSize: 11,
                            color: occupied ? red : Colors.green,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      r['type'],
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                    const Spacer(),
                    if (occupied)
                      Text(
                        (r['occupantType']?.toString() ?? 'patient') == 'worker'
                            ? 'Worker: ${r['workerName']} · ${r['workerRole']} · ${r['workerId']}'
                            : widget.store.securityLab.hasPermission(
                                widget.store.role,
                                'patient.read.basic',
                              )
                            ? 'Patient: ${r['patient']} · ${r['patientId']}'
                            : 'Patient details restricted',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11),
                      ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () async {
                          final updated = occupied
                              ? await widget.store.setRoom(r)
                              : await _occupy(c, r);
                          if (updated == false && c.mounted) {
                            ScaffoldMessenger.of(c).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Room update denied and recorded.',
                                ),
                              ),
                            );
                          }
                        },
                        child: Text(
                          occupied ? 'Vacate' : 'Occupy',
                          style: const TextStyle(color: red),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<bool?> _occupy(BuildContext c, Map<String, dynamic> r) async {
    final patientName = TextEditingController();
    final patientId = TextEditingController();
    final reason = TextEditingController();
    var occupantType = 'patient';
    var selectedPatientId = '';
    final workers = widget.store.staff;
    final patients = widget.store.patients;
    String? workerId = workers.isEmpty ? null : workers.first['id']?.toString();
    final ok = await showDialog<bool>(
      context: c,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Occupy ${r['id']}'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: occupantType,
                    decoration: decoration('Assign this room to'),
                    items: const [
                      DropdownMenuItem(
                        value: 'patient',
                        child: Text('Patient'),
                      ),
                      DropdownMenuItem(
                        value: 'worker',
                        child: Text('Staff worker'),
                      ),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => occupantType = value ?? 'patient'),
                  ),
                  const SizedBox(height: 10),
                  if (occupantType == 'patient') ...[
                    if (patients.isNotEmpty)
                      DropdownButtonFormField<String>(
                        initialValue: selectedPatientId,
                        decoration: decoration('Select a registered patient'),
                        items: [
                          const DropdownMenuItem<String>(
                            value: '',
                            child: Text('Enter patient details manually'),
                          ),
                          ...patients.map(
                            (patient) => DropdownMenuItem<String>(
                              value: patient['id']?.toString() ?? '',
                              child: Text(
                                '${patient['name']} · ${patient['id']}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            selectedPatientId = value ?? '';
                            final patient = patients
                                .where(
                                  (x) =>
                                      x['id']?.toString() == selectedPatientId,
                                )
                                .firstOrNull;
                            patientName.text =
                                patient?['name']?.toString() ?? '';
                            patientId.text = selectedPatientId;
                          });
                        },
                      ),
                    if (patients.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Text(
                          'No patient records yet. Enter the details below or add a patient in Patient Records.',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      ),
                    TextField(
                      controller: patientName,
                      decoration: decoration('Patient name'),
                      onChanged: (_) => setDialogState(() {}),
                    ),
                    TextField(
                      controller: patientId,
                      decoration: decoration(
                        'Patient ID (select an existing ID or type one)',
                      ),
                    ),
                    if (r['type'] == 'Patient Room' ||
                        r['type'] == 'Emergency Room')
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            'A patient ID is required to track room charges.',
                            style: TextStyle(fontSize: 11, color: muted),
                          ),
                        ),
                      ),
                  ] else if (workers.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'Add a staff account before assigning a room to a worker.',
                      ),
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: workerId,
                      decoration: decoration('Select staff worker'),
                      items: workers
                          .map(
                            (worker) => DropdownMenuItem<String>(
                              value: worker['id'].toString(),
                              child: Text(
                                '${worker['name']} · ${worker['role']} (${worker['id']})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => workerId = value),
                    ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: reason,
                    decoration: decoration(
                      occupantType == 'patient'
                          ? 'Reason for occupancy'
                          : 'Work purpose / reason',
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: occupantType == 'patient'
                  ? (patientName.text.trim().isEmpty ||
                            ((r['type'] == 'Patient Room' ||
                                    r['type'] == 'Emergency Room') &&
                                patientId.text.trim().isEmpty)
                        ? null
                        : () => Navigator.pop(ctx, true))
                  : (workerId == null ? null : () => Navigator.pop(ctx, true)),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );

    var updated = false;
    if (ok == true) {
      if (occupantType == 'patient' && patientName.text.trim().isNotEmpty) {
        updated = await widget.store.setRoom(
          r,
          occupantType: 'patient',
          patient: patientName.text.trim(),
          patientId: patientId.text.trim(),
          staffName: widget.store.user?['name'] ?? '',
          reason: reason.text.trim(),
        );
      } else if (occupantType == 'worker' && workerId != null) {
        final worker = workers
            .where((x) => x['id'].toString() == workerId)
            .firstOrNull;
        if (worker != null) {
          updated = await widget.store.setRoom(
            r,
            occupantType: 'worker',
            workerName: worker['name']?.toString() ?? '',
            workerId: worker['id']?.toString() ?? '',
            workerRole: worker['role']?.toString() ?? '',
            staffName: widget.store.user?['name'] ?? '',
            reason: reason.text.trim(),
          );
        }
      }
    }
    patientName.dispose();
    patientId.dispose();
    reason.dispose();
    return ok == true ? updated : null;
  }
}

class PatientsPage extends StatelessWidget {
  final HospitalStore store;
  const PatientsPage({super.key, required this.store});
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      heading(
        'Patient records',
        'Central patient register',
        actions: [
          if (store.clinical)
            FilledButton.icon(
              onPressed: () => patientDialog(c, store),
              icon: const Icon(Icons.add),
              label: const Text('Add patient'),
            ),
        ],
      ),
      if (store.patients.isEmpty)
        Expanded(
          child: empty('No patient records yet. Add a patient to get started.'),
        )
      else
        Expanded(
          child: ListView(
            children: [
              for (final p in store.patients)
                patientRow(
                  p,
                  actions: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (store.clinical)
                        IconButton(
                          onPressed: () => patientDialog(c, store, p),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      if (!store.clinical)
                        TextButton(
                          onPressed: () => nursingNoteDialog(c, store, p),
                          child: const Text(
                            'Vitals / notes',
                            style: TextStyle(color: red),
                          ),
                        ),
                      if (store.admin)
                        IconButton(
                          onPressed: () => store.deletePatient(p['id']),
                          icon: const Icon(Icons.delete_outline, color: red),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
    ],
  );
}

Future<void> patientDialog(
  BuildContext c,
  HospitalStore s, [
  Map<String, dynamic>? current,
]) async {
  final name = TextEditingController(text: current?['name']);
  final age = TextEditingController(text: current?['age']);
  final sex = TextEditingController(text: current?['sex']);
  final diag = TextEditingController(text: current?['diagnosis']);
  final med = TextEditingController(text: current?['medication']);
  final plan = TextEditingController(text: current?['plan']);
  String status = current?['status'] ?? 'Admitted';
  final savedPatientId = await showDialog<String>(
    context: c,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(current == null ? 'New patient' : 'Edit patient'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: name,
                  decoration: decoration('Patient name'),
                ),
                if (current == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 6, bottom: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'A unique Patient ID (PT-####) will be generated when you save.',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                    ),
                  ),
                TextField(controller: age, decoration: decoration('Age')),
                TextField(controller: sex, decoration: decoration('Sex')),
                if (s.clinical) ...[
                  TextField(
                    controller: diag,
                    decoration: decoration('Diagnosis'),
                  ),
                  TextField(
                    controller: med,
                    decoration: decoration('Medication'),
                  ),
                  TextField(
                    controller: plan,
                    decoration: decoration('Treatment plan'),
                    maxLines: 2,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: decoration('Status'),
                    items: ['Admitted', 'Outpatient', 'Discharged']
                        .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                        .toList(),
                    onChanged: (x) => set(() => status = x ?? status),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (name.text.trim().isEmpty) return;
              final record = <String, dynamic>{
                'id': current?['id'] ?? '',
                'name': name.text.trim(),
                'age': age.text.trim(),
                'sex': sex.text.trim(),
                'diagnosis': s.clinical
                    ? diag.text
                    : current?['diagnosis'] ?? '',
                'medication': s.clinical
                    ? med.text
                    : current?['medication'] ?? '',
                'plan': s.clinical ? plan.text : current?['plan'] ?? '',
                'status': s.clinical
                    ? status
                    : current?['status'] ?? 'Admitted',
                'vitals': current?['vitals'] ?? '',
                'notes': current?['notes'] ?? '',
              };
              final saved = await s.patientSave(record);
              if (!saved) {
                if (c.mounted)
                  ScaffoldMessenger.of(c).showSnackBar(
                    const SnackBar(
                      content: Text('Patient update denied and recorded.'),
                    ),
                  );
                return;
              }
              if (ctx.mounted) Navigator.pop(ctx, record['id']?.toString());
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  if (current == null && savedPatientId != null && c.mounted) {
    ScaffoldMessenger.of(c).showSnackBar(
      SnackBar(
        content: Text(
          'Patient saved. Generated ID: $savedPatientId. Use it for room assignment and diagnostics.',
        ),
      ),
    );
  }
}

Future<void> nursingNoteDialog(
  BuildContext c,
  HospitalStore s,
  Map<String, dynamic> patient,
) async {
  final vitals = TextEditingController(text: patient['vitals']),
      notes = TextEditingController(text: patient['notes']);
  await showDialog(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text('Nursing update · ${patient['id']}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: vitals, decoration: decoration('Vitals')),
          TextField(
            controller: notes,
            decoration: decoration('Nursing notes'),
            maxLines: 3,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final saved = await s.updateNursing(
              patient['id'],
              vitals.text,
              notes.text,
            );
            if (!saved) {
              if (c.mounted)
                ScaffoldMessenger.of(c).showSnackBar(
                  const SnackBar(
                    content: Text('Nursing update denied and recorded.'),
                  ),
                );
              return;
            }
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

class DiagnosticsPage extends StatefulWidget {
  final HospitalStore store;
  const DiagnosticsPage({super.key, required this.store});
  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage> {
  final id = TextEditingController();
  @override
  void dispose() {
    id.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading(
          'Diagnostic center',
          'Find patient records and add diagnostic results',
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: box(),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: id,
                  onSubmitted: (_) => setState(() {}),
                  decoration: decoration('Search by Patient ID (e.g. PT-1001)'),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () => setState(() {}),
                child: const Text('Search'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: AnimatedBuilder(
            animation: widget.store,
            builder: (c, _) => ListView(
              children: [
                for (final p in widget.store.patients.where(
                  (p) =>
                      id.text.isEmpty ||
                      p['id'].toString().toLowerCase().contains(
                        id.text.toLowerCase(),
                      ),
                ))
                  patientRow(
                    p,
                    subtitle:
                        '${p['diagnosis'] ?? 'No diagnosis'}  ·  ${p['status']}',
                    actions: widget.store.clinical
                        ? TextButton(
                            onPressed: () =>
                                diagnosticDialog(c, widget.store, p),
                            child: const Text(
                              'Add result',
                              style: TextStyle(color: red),
                            ),
                          )
                        : null,
                  ),
                for (final d in widget.store.diagnostics)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: box(),
                    child: Text(
                      '${d['date']}  ·  ${d['patientId']}  ·  ${d['test']}  —  ${d['result']}',
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> diagnosticDialog(
  BuildContext c,
  HospitalStore s,
  Map<String, dynamic> patient,
) async {
  final test = TextEditingController(), result = TextEditingController();
  await showDialog(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text('Diagnostic · ${patient['id']}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: test,
            decoration: decoration('Test / procedure'),
          ),
          TextField(
            controller: result,
            decoration: decoration('Result'),
            maxLines: 3,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final saved = await s.addDiagnostic({
              'patientId': patient['id'],
              'patient': patient['name'],
              'test': test.text,
              'result': result.text,
              'staff': s.user?['name'],
            });
            if (!saved) {
              if (c.mounted)
                ScaffoldMessenger.of(c).showSnackBar(
                  const SnackBar(
                    content: Text('Diagnostic update denied and recorded.'),
                  ),
                );
              return;
            }
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('Save result'),
        ),
      ],
    ),
  );
}

class StaffPage extends StatelessWidget {
  final HospitalStore store;
  const StaffPage({super.key, required this.store});
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      heading(
        'Staff accounts',
        'Admin-controlled accounts with recovery safeguards',
        actions: [
          OutlinedButton.icon(
            onPressed: () => _createStaffDialog(c, store),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add account'),
          ),
        ],
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: () async {
              final accounts = await store.createDemoAccounts();
              if (!c.mounted) return;
              if (accounts.isEmpty) {
                ScaffoldMessenger.of(c).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Demo accounts already exist or account creation was denied.',
                    ),
                  ),
                );
              } else {
                await showDialog<void>(
                  context: c,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Synthetic demo accounts created'),
                    content: SizedBox(
                      width: 480,
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Copy these one-time passwords to your class demo notes. Passwords are stored as salted hashes and cannot be shown again.',
                            ),
                            const SizedBox(height: 12),
                            for (final a in accounts)
                              SelectableText(
                                '${a['name']} · ${a['role']}\nEmail: ${a['email']}\nStaff ID: ${a['staffId']}\nPassword: ${a['password']}\nPersonal recovery number: ${a['recoveryNumber']}\n',
                              ),
                          ],
                        ),
                      ),
                    ),
                    actions: [
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                );
              }
            },
            child: const Text('Create missing demo role accounts'),
          ),
          OutlinedButton(
            onPressed: () async {
              final code = await store.regenerateRecoveryCode();
              if (!c.mounted) return;
              if (code == null) {
                ScaffoldMessenger.of(c).showSnackBar(
                  const SnackBar(content: Text('Admin permission required.')),
                );
                return;
              }
              await showDialog<void>(
                context: c,
                builder: (ctx) => AlertDialog(
                  title: const Text('New recovery code'),
                  content: SelectableText(
                    '$code\n\nThis replaces the previous recovery code. Save it privately.',
                  ),
                  actions: [
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Saved'),
                    ),
                  ],
                ),
              );
            },
            child: const Text('Rotate recovery code'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Expanded(
        child: ListView(
          children: [
            for (final u in store.staff)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(16),
                decoration: box(),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color(0xffffeeee),
                      child: Icon(Icons.person_outline, color: red),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            u['name'],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${u['email']}  ·  ${u['id']}',
                            style: const TextStyle(fontSize: 12, color: muted),
                          ),
                        ],
                      ),
                    ),
                    DropdownButton<String>(
                      value: u['role'],
                      items: SecurityLabState.roles
                          .map(
                            (r) => DropdownMenuItem(value: r, child: Text(r)),
                          )
                          .toList(),
                      onChanged: u['id'] == store.user?['id']
                          ? null
                          : (next) async {
                              if (next == null || next == u['role']) return;
                              final error = await store.changeStaffRole(
                                u['id'],
                                next,
                              );
                              if (error != null && c.mounted)
                                ScaffoldMessenger.of(
                                  c,
                                ).showSnackBar(SnackBar(content: Text(error)));
                            },
                    ),
                    IconButton(
                      tooltip: 'Issue personal recovery number',
                      onPressed: () async {
                        final number = await store.issuePersonalRecoveryNumber(
                          u['id'],
                        );
                        if (!c.mounted) return;
                        if (number == null) {
                          ScaffoldMessenger.of(c).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Admin permission required or account not found.',
                              ),
                            ),
                          );
                          return;
                        }
                        await showDialog<void>(
                          context: c,
                          builder: (ctx) => AlertDialog(
                            title: Text('Recovery number · ${u['name']}'),
                            content: SelectableText(
                              '$number\n\nGive this number privately to the staff member. It is shown once.',
                            ),
                            actions: [
                              FilledButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Done'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(Icons.key_outlined),
                    ),
                    if (u['id'] != store.user?['id'])
                      IconButton(
                        tooltip: 'Reset this account password',
                        onPressed: () => _adminResetPasswordDialog(c, store, u),
                        icon: const Icon(Icons.lock_reset_outlined),
                      ),
                    if (u['id'] != store.user?['id'])
                      IconButton(
                        onPressed: () async {
                          final error = await store.deleteStaff(u['id']);
                          if (error != null && c.mounted)
                            ScaffoldMessenger.of(c)
                                .showSnackBar(SnackBar(content: Text(error)));
                        },
                        icon: const Icon(Icons.delete_outline, color: red),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

Future<void> _adminResetPasswordDialog(
  BuildContext context,
  HospitalStore store,
  Map<String, dynamic> account,
) async {
  final recovery = TextEditingController();
  final password = TextEditingController();
  String? error;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text('Reset password · ${account['name']}'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Ask the staff member for their personal recovery number (${account['id']}).',
              ),
              const SizedBox(height: 10),
              TextField(
                controller: recovery,
                decoration: decoration('Personal recovery number'),
              ),
              TextField(
                controller: password,
                obscureText: true,
                decoration: decoration('New password (10+ characters)'),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error!, style: const TextStyle(color: red)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final result = await store.adminResetStaffPassword(
                account['id'],
                recovery.text,
                password.text,
              );
              if (result == null) {
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted)
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Password reset. Give the new password to the staff member privately.',
                      ),
                    ),
                  );
              } else if (dialogContext.mounted) {
                setDialogState(() => error = result);
              }
            },
            child: const Text('Reset password'),
          ),
        ],
      ),
    ),
  );
  recovery.dispose();
  password.dispose();
}

Future<void> _createStaffDialog(
  BuildContext context,
  HospitalStore store,
) async {
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController();
  String role = 'Doctor';
  String? error;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Add staff account'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: decoration('Full name')),
              TextField(
                controller: email,
                decoration: decoration('Work email'),
              ),
              TextField(
                controller: password,
                obscureText: true,
                decoration: decoration('Temporary password (10+ characters)'),
              ),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: decoration('Role'),
                items: SecurityLabState.roles
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) => setDialogState(() => role = v ?? role),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error!, style: const TextStyle(color: red)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final result = await store.createStaff(
                name.text,
                email.text,
                password.text,
                role,
              );
              if (result.isEmpty) {
                final recoveryNumber = store.takeStaffRecoveryNumber();
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (recoveryNumber != null && context.mounted) {
                  await showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Save this staff recovery number'),
                      content: SelectableText(
                        '$recoveryNumber\n\nGive it privately to the staff member. It is shown once.',
                      ),
                      actions: [
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Done'),
                        ),
                      ],
                    ),
                  );
                }
              } else if (dialogContext.mounted)
                setDialogState(() => error = result);
            },
            child: const Text('Create account'),
          ),
        ],
      ),
    ),
  );
  name.dispose();
  email.dispose();
  password.dispose();
}

Widget heading(String title, String sub, {List<Widget> actions = const []}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(sub, style: const TextStyle(fontSize: 13, color: muted)),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
Widget sectionTitle(String text) => Text(
  text,
  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
);
Widget patientRow(
  Map<String, dynamic> p, {
  String? subtitle,
  Widget? actions,
}) => Container(
  margin: const EdgeInsets.only(bottom: 8),
  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
  decoration: box(),
  child: Row(
    children: [
      const CircleAvatar(
        radius: 18,
        backgroundColor: Color(0xffffeeee),
        child: Icon(Icons.person_outline, color: red, size: 19),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${p['name']}  ·  ${p['id']}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              subtitle ??
                  '${p['age'] ?? '—'} years  ·  ${p['sex'] ?? '—'}  ·  ${p['status'] ?? 'Admitted'}',
              style: const TextStyle(fontSize: 12, color: muted),
            ),
          ],
        ),
      ),
      if (actions != null) actions,
    ],
  ),
);
Widget empty(String text) => Center(
  child: Text(text, style: const TextStyle(color: muted)),
);
BoxDecoration box() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(11),
  border: Border.all(color: const Color(0xffe9e9e9)),
);
