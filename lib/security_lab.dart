import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';

import 'local_data_protection.dart';

const _labRed = Color(0xffc62828);
const _labInk = Color(0xff171719);
const _labMuted = Color(0xff77777d);

class PasswordHasher {
  static final Pbkdf2 _pbkdf2 = Pbkdf2.hmacSha256(
    iterations: 120000,
    bits: 256,
  );

  static List<int> randomBytes(int length) =>
      List<int>.generate(length, (_) => Random.secure().nextInt(256));

  static String newRecoveryCode() {
    final bytes = randomBytes(20);
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 16)}-${hex.substring(16, 24)}-${hex.substring(24, 32)}-${hex.substring(32)}'
        .toUpperCase();
  }

  static Future<Map<String, String>> hash(String password) async {
    final salt = randomBytes(16);
    final derived = await _pbkdf2.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    return {
      'salt': base64Encode(salt),
      'hash': base64Encode(await derived.extractBytes()),
    };
  }

  static Future<bool> verify(
    String password,
    String salt,
    String expectedHash,
  ) async {
    try {
      final derived = await _pbkdf2.deriveKeyFromPassword(
        password: password,
        nonce: base64Decode(salt),
      );
      final actual = await derived.extractBytes();
      final expected = base64Decode(expectedHash);
      if (actual.length != expected.length) return false;
      var difference = 0;
      for (var i = 0; i < actual.length; i++) {
        difference |= actual[i] ^ expected[i];
      }
      return difference == 0;
    } catch (_) {
      return false;
    }
  }
}

class SecurityLabState extends ChangeNotifier {
  static const roles = ['Admin', 'Doctor', 'Nurse', 'Security Auditor'];
  static const permissions = <String, String>{
    'dashboard.view': 'View operations dashboard',
    'patient.read.basic': 'View basic patient details',
    'patient.create': 'Create patient records',
    'patient.update.clinical': 'Edit diagnoses and treatment',
    'patient.delete': 'Delete patient records',
    'patient.vitals.update': 'Update vitals and nursing notes',
    'room.view': 'View room occupancy',
    'room.update': 'Occupy or vacate rooms',
    'diagnostics.view': 'View diagnostic records',
    'diagnostics.create': 'Add diagnostic results',
    'staff.manage': 'Create and manage staff accounts',
    'data.export': 'Export patient and room spreadsheets',
    'billing.manage': 'View billing records and record payments',
    'account.profile.update': 'Update own account details',
    'account.password.change': 'Change own password',
    'account.recovery.rotate': 'Replace own recovery number',
    'data.backup.manage': 'Manage local data backups and history',
    'security.access': 'Review access-control evidence',
    'security.soc': 'Review SOC events and incidents',
    'security.vulnerability': 'Review and patch lab findings',
    'security.backup': 'Manage demo backup and recovery',
  };

  static final Map<String, Set<String>> _defaults = {
    'Admin': permissions.keys.toSet(),
    'Doctor': {
      'dashboard.view',
      'patient.read.basic',
      'patient.create',
      'patient.update.clinical',
      'room.view',
      'room.update',
      'diagnostics.create',
      'diagnostics.view',
      'account.profile.update',
      'account.password.change',
      'account.recovery.rotate',
    },
    'Nurse': {
      'dashboard.view',
      'patient.read.basic',
      'patient.vitals.update',
      'room.view',
      'room.update',
      'diagnostics.view',
      'account.profile.update',
      'account.password.change',
      'account.recovery.rotate',
    },
    'Security Auditor': {
      'dashboard.view',
      'room.view',
      'security.access',
      'security.soc',
      'security.vulnerability',
      'security.backup',
      'account.profile.update',
      'account.password.change',
      'account.recovery.rotate',
    },
  };

  final Map<String, Set<String>> policy = {
    for (final entry in _defaults.entries)
      entry.key: Set<String>.from(entry.value),
  };
  final Map<String, Set<String>> revoked = {
    for (final role in roles) role: <String>{},
  };
  final List<Map<String, dynamic>> accessEvents = [];
  final List<Map<String, dynamic>> socEvents = [];
  final List<Map<String, dynamic>> incidents = [];
  final List<Map<String, dynamic>> findings = [
    {
      'id': 'LAB-VULN-01',
      'asset': 'Demo patient portal',
      'finding': 'Unsupported demo web component',
      'score': 9.1,
      'severity': 'Critical',
      'status': 'Open',
      'treatment': 'Upgrade the demo component and validate in test.',
    },
    {
      'id': 'LAB-VULN-02',
      'asset': 'Demo records workstation',
      'finding': 'Weak local configuration',
      'score': 7.4,
      'severity': 'High',
      'status': 'Open',
      'treatment': 'Apply the approved baseline configuration.',
    },
    {
      'id': 'LAB-VULN-03',
      'asset': 'Demo backup service',
      'finding': 'Missing restore verification',
      'score': 5.2,
      'severity': 'Medium',
      'status': 'Open',
      'treatment': 'Run and record a controlled restore exercise.',
    },
  ];
  List<Map<String, dynamic>> demoRecords = [
    {'id': 'DEMO-PT-01', 'label': 'Synthetic record A', 'value': 'Baseline'},
    {'id': 'DEMO-PT-02', 'label': 'Synthetic record B', 'value': 'Baseline'},
  ];
  List<Map<String, dynamic>> snapshots = [];
  int? lastRtoMs;
  int? lastRpoSeconds;
  bool lost = false;
  String? lossAt;
  String? storageWarning;
  late final Future<void> ready;
  SecurityLabState() {
    ready = _load();
  }

  File get _file => File(
    '${Directory.current.path}${Platform.pathSeparator}security_lab_demo.json',
  );
  File get dataFile => _file;

  Future<void> _load() async {
    try {
      if (!await _file.exists()) {
        await LocalDataProtection.restoreNewestValid(_file);
      }
      if (await _file.exists()) {
        Map<String, dynamic>? data;
        try {
          data = jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
        } catch (_) {
          final restored = await LocalDataProtection.restoreNewestValid(_file);
          if (!restored) {
            storageWarning = 'The security lab data file is damaged and no valid backup was found. It was left untouched.';
          } else {
            data =
                jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
            storageWarning = 'Security lab data was recovered from a backup.';
          }
        }
        if (data == null) {
          notifyListeners();
          return;
        }
        accessEvents.addAll(_maps(data['accessEvents']));
        socEvents.addAll(_maps(data['socEvents']));
        incidents.addAll(_maps(data['incidents']));
        snapshots = _maps(data['snapshots']);
        if (data['demoRecords'] is List)
          demoRecords = _maps(data['demoRecords']);
        if (data['revoked'] is Map) {
          for (final role in roles) {
            revoked[role] = Set<String>.from(data['revoked'][role] ?? []);
          }
        }
        if (data['findings'] is List) {
          final saved = _maps(data['findings']);
          for (final item in saved) {
            final i = findings.indexWhere((x) => x['id'] == item['id']);
            if (i >= 0) findings[i] = item;
          }
        }
        lastRtoMs = data['lastRtoMs'];
        lastRpoSeconds = data['lastRpoSeconds'];
        lost = data['lost'] == true;
        lossAt = data['lossAt'];
        final savedPolicy = data['policy'];
        if (savedPolicy is Map) {
          for (final role in roles) {
            final values = savedPolicy[role];
            if (values is List) {
              // Keep existing grants and add newly introduced default permissions.
              policy[role] = {
                ...Set<String>.from(values),
                ...(_defaults[role] ?? <String>{}),
              };
            }
          }
        }
      }
    } catch (_) {
      storageWarning = 'Security lab data could not be loaded. The original file was left untouched.';
    }
    notifyListeners();
  }

  Future<void> reloadFromDisk() async {
    accessEvents.clear();
    socEvents.clear();
    incidents.clear();
    snapshots = [];
    findings
      ..clear()
      ..addAll(_defaultFindings());
    demoRecords = [
      {'id': 'DEMO-PT-01', 'label': 'Synthetic record A', 'value': 'Baseline'},
      {'id': 'DEMO-PT-02', 'label': 'Synthetic record B', 'value': 'Baseline'},
    ];
    lastRtoMs = null;
    lastRpoSeconds = null;
    lost = false;
    lossAt = null;
    storageWarning = null;
    for (final role in roles) {
      policy[role] = Set<String>.from(_defaults[role] ?? {});
      revoked[role] = <String>{};
    }
    await _load();
  }

  List<Map<String, dynamic>> _defaultFindings() => [
    {
      'id': 'LAB-VULN-01',
      'asset': 'Demo patient portal',
      'finding': 'Unsupported demo web component',
      'score': 9.1,
      'severity': 'Critical',
      'status': 'Open',
      'treatment': 'Upgrade the demo component and validate in test.',
    },
    {
      'id': 'LAB-VULN-02',
      'asset': 'Demo records workstation',
      'finding': 'Weak local configuration',
      'score': 7.4,
      'severity': 'High',
      'status': 'Open',
      'treatment': 'Apply the approved baseline configuration.',
    },
    {
      'id': 'LAB-VULN-03',
      'asset': 'Demo backup service',
      'finding': 'Missing restore verification',
      'score': 5.2,
      'severity': 'Medium',
      'status': 'Open',
      'treatment': 'Run and record a controlled restore exercise.',
    },
  ];

  List<Map<String, dynamic>> _maps(dynamic value) => (value as List? ?? [])
      .map((item) => Map<String, dynamic>.from(item as Map))
      .toList();

  Future<void> save() async {
    if (storageWarning != null &&
        storageWarning!.contains('damaged') &&
        await _file.exists()) {
      return;
    }
    await LocalDataProtection.writeJson(
      _file,
      jsonEncode({
        'policy': {for (final e in policy.entries) e.key: e.value.toList()},
        'revoked': {for (final e in revoked.entries) e.key: e.value.toList()},
        'accessEvents': accessEvents,
        'socEvents': socEvents,
        'incidents': incidents,
        'findings': findings,
        'demoRecords': demoRecords,
        'snapshots': snapshots,
        'lastRtoMs': lastRtoMs,
        'lastRpoSeconds': lastRpoSeconds,
        'lost': lost,
        'lossAt': lossAt,
      }),
      relatedFiles: [
        File(
          '${Directory.current.path}${Platform.pathSeparator}hospital_data.json',
        ),
      ],
    );
    storageWarning = null;
    notifyListeners();
  }

  bool hasPermission(String role, String permission) =>
      policy[role]?.contains(permission) == true &&
      revoked[role]?.contains(permission) != true;

  bool authorize(String role, String actor, String permission, String action) {
    final allowed = role != 'Anonymous' && hasPermission(role, permission);
    accessEvents.insert(0, {
      'time': DateTime.now().toIso8601String(),
      'role': role,
      'actor': actor,
      'permission': permission,
      'action': action,
      'result': allowed ? 'ALLOWED' : 'DENIED',
    });
    if (accessEvents.length > 500) accessEvents.removeLast();
    unawaited(
      save().catchError((Object error) {
        storageWarning = 'Could not save the security event: $error';
        notifyListeners();
      }),
    );
    return allowed;
  }

  void recordAuthentication(String actor, bool success) {
    accessEvents.insert(0, {
      'time': DateTime.now().toIso8601String(),
      'role': success ? 'Authenticated' : 'Anonymous',
      'actor': actor,
      'permission': 'account.signin',
      'action': success ? 'Successful sign-in' : 'Failed sign-in',
      'result': success ? 'ALLOWED' : 'DENIED',
    });
    if (accessEvents.length > 500) accessEvents.removeLast();
    unawaited(
      save().catchError((Object error) {
        storageWarning = 'Could not save the sign-in event: $error';
        notifyListeners();
      }),
    );
  }

  Future<void> revoke(String role, String permission) async {
    if (role == 'Admin') return;
    revoked[role]!.add(permission);
    await save();
  }

  Future<void> restorePolicy() async {
    for (final entry in _defaults.entries) {
      policy[entry.key] = Set<String>.from(entry.value);
      revoked[entry.key] = <String>{};
    }
    await save();
  }

  Future<void> runSocDemo() async {
    final now = DateTime.now();
    var offHoursAt = DateTime(now.year, now.month, now.day, 2, 15);
    if (offHoursAt.isAfter(now)) {
      offHoursAt = DateTime(now.year, now.month, now.day - 1, 2, 15);
    }
    socEvents
      ..clear()
      ..addAll([
        for (var i = 0; i < 8; i++)
          {
            'time': now.subtract(Duration(minutes: i + 1)).toIso8601String(),
            'type': 'AUTH_FAILURE',
            'source': 'LAB-WS-04',
            'account': 'demo.user',
            'detail': 'Synthetic failed sign-in',
          },
        {
          'time': offHoursAt.toIso8601String(),
          'type': 'PRIVILEGE_CHANGE',
          'source': 'LAB-WS-02',
          'account': 'demo.clinician',
          'eventHour': 2,
          'detail': 'Synthetic off-hours role change',
        },
        {
          'time': now.toIso8601String(),
          'type': 'ACCESS_DENIED',
          'source': 'LAB-WS-04',
          'account': 'demo.user',
          'detail': 'Synthetic denied access to restricted records',
        },
        {
          'time': now.toIso8601String(),
          'type': 'NETWORK_ANOMALY',
          'source': 'LAB-WS-04',
          'account': 'demo.user',
          'destination': 'LAB-NET-01:4444',
          'detail': 'Synthetic connection to an unusual test port',
        },
      ]);
    incidents.clear();
    final failures = socEvents
        .where((e) => e['type'] == 'AUTH_FAILURE')
        .toList();
    if (failures.length >= 5) {
      incidents.add({
        'id': 'INC-LAB-001',
        'severity': 'High',
        'title': 'Repeated authentication failures',
        'evidence':
            '${failures.length} synthetic failures from ${failures.first['source']} for ${failures.first['account']}',
        'status': 'Open',
      });
    }
    final offHours = socEvents
        .where(
          (e) =>
              e['type'] == 'PRIVILEGE_CHANGE' &&
              ((e['eventHour'] as int) < 6 || (e['eventHour'] as int) >= 22),
        )
        .toList();
    if (offHours.isNotEmpty) {
      incidents.add({
        'id': 'INC-LAB-002',
        'severity': 'Medium',
        'title': 'Off-hours privilege change',
        'evidence':
            'Synthetic role change at ${offHours.first['eventHour']}:00 from ${offHours.first['source']}',
        'status': 'Open',
      });
    }
    final denied = socEvents
        .where((e) => e['type'] == 'ACCESS_DENIED')
        .toList();
    if (denied.isNotEmpty &&
        failures.any((e) => e['account'] == denied.first['account'])) {
      incidents.add({
        'id': 'INC-LAB-003',
        'severity': 'Medium',
        'title': 'Failed sign-ins correlated with denied access',
        'evidence':
            '${denied.first['account']} had repeated failures and a restricted access attempt',
        'status': 'Open',
      });
    }
    final network = socEvents
        .where(
          (e) =>
              e['type'] == 'NETWORK_ANOMALY' &&
              e['destination'] == 'LAB-NET-01:4444',
        )
        .toList();
    if (network.isNotEmpty) {
      incidents.add({
        'id': 'INC-LAB-004',
        'severity': 'Medium',
        'title': 'Unusual synthetic network destination',
        'evidence':
            '${network.first['source']} connected to ${network.first['destination']}',
        'status': 'Open',
      });
    }
    await save();
  }

  Future<void> applyPatch(String id) async {
    final item = findings.firstWhere((x) => x['id'] == id);
    if (item['status'] == 'Open') {
      item['status'] = 'Remediated (simulated)';
      item['patchedAt'] = DateTime.now().toIso8601String();
      item['before'] = 'Open';
      item['after'] = 'Remediated (simulated)';
      await save();
    }
  }

  Future<void> takeSnapshot() async {
    snapshots.insert(0, {
      'id': 'SNAP-${DateTime.now().millisecondsSinceEpoch}',
      'createdAt': DateTime.now().toIso8601String(),
      'records': demoRecords.map((x) => Map<String, dynamic>.from(x)).toList(),
    });
    await save();
  }

  Future<void> addDemoChange() async {
    demoRecords.add({
      'id': 'DEMO-PT-${(demoRecords.length + 1).toString().padLeft(2, '0')}',
      'label': 'Synthetic record added after snapshot',
      'value': 'Post-backup change',
    });
    await save();
  }

  Future<void> simulateLoss() async {
    demoRecords.clear();
    lost = true;
    lossAt = DateTime.now().toIso8601String();
    await save();
  }

  Future<void> restoreLatest() async {
    if (snapshots.isEmpty) return;
    final clock = Stopwatch()..start();
    final onDisk =
        jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
    final diskSnapshots = _maps(onDisk['snapshots']);
    if (diskSnapshots.isEmpty) return;
    final snapshot = diskSnapshots.first;
    demoRecords = _maps(snapshot['records']);
    lost = false;
    final created =
        DateTime.tryParse(snapshot['createdAt'] ?? '') ?? DateTime.now();
    await save();
    clock.stop();
    lastRtoMs = clock.elapsedMilliseconds;
    final incidentAt = DateTime.tryParse(lossAt ?? '') ?? DateTime.now();
    lastRpoSeconds = incidentAt.difference(created).inSeconds;
    lossAt = null;
    await save();
  }

  Future<void> exportEvidence() async {
    await File(
      '${Directory.current.path}${Platform.pathSeparator}security_demo_evidence.json',
    ).writeAsString(
      jsonEncode({
        'generatedAt': DateTime.now().toIso8601String(),
        'accessControl': accessEvents,
        'socEvents': socEvents,
        'incidents': incidents,
        'vulnerabilityFindings': findings,
        'backupSnapshots': snapshots,
        'lastRtoMs': lastRtoMs,
        'lastRpoSeconds': lastRpoSeconds,
      }),
      flush: true,
    );
  }
}

class SecurityLabPage extends StatelessWidget {
  final SecurityLabState state;
  final bool Function(String permission, String action) authorize;
  const SecurityLabPage({
    super.key,
    required this.state,
    required this.authorize,
  });
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 4,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Security Lab',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      color: _labInk,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Controlled exercises using fictional records only',
                    style: TextStyle(color: _labMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                if (!authorize(
                  'security.access',
                  'Export security demonstration evidence',
                )) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Evidence export denied and recorded.'),
                    ),
                  );
                  return;
                }
                await state.exportEvidence();
                if (context.mounted)
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'security_demo_evidence.json saved beside the app.',
                      ),
                    ),
                  );
              },
              icon: const Icon(Icons.download_outlined),
              label: const Text('Export evidence'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const TabBar(
          isScrollable: true,
          labelColor: _labRed,
          tabs: [
            Tab(text: 'Access control'),
            Tab(text: 'SOC logs'),
            Tab(text: 'Vulnerability & patch'),
            Tab(text: 'Backup & recovery'),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              AccessControlLab(state: state, authorize: authorize),
              SocLab(state: state, authorize: authorize),
              VulnerabilityLab(state: state, authorize: authorize),
              BackupRecoveryLab(state: state, authorize: authorize),
            ],
          ),
        ),
      ],
    ),
  );
}

class AccessControlLab extends StatefulWidget {
  final SecurityLabState state;
  final bool Function(String permission, String action) authorize;
  const AccessControlLab({
    super.key,
    required this.state,
    required this.authorize,
  });
  @override
  State<AccessControlLab> createState() => _AccessControlLabState();
}

class _AccessControlLabState extends State<AccessControlLab> {
  String role = 'Doctor';
  String permission = 'patient.create';
  void run(String r, String p, String action) =>
      widget.state.authorize(r, 'lab.demo', p, action);
  bool allowed(BuildContext context, String action) {
    final result = widget.authorize('security.access', action);
    if (!result)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Security access denied and recorded.')),
      );
    return result;
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.state,
    builder: (context, _) => ListView(
      padding: const EdgeInsets.only(top: 14),
      children: [
        _labCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Permission matrix',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'The scripted demo resets the policy, then leaves Doctor patient creation revoked. Select Reset policy afterward to restore the baseline.',
                style: TextStyle(fontSize: 12, color: _labMuted),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: [
                    const DataColumn(label: Text('Permission')),
                    for (final r in SecurityLabState.roles)
                      DataColumn(label: Text(r)),
                  ],
                  rows: SecurityLabState.permissions.entries
                      .map(
                        (entry) => DataRow(
                          cells: [
                            DataCell(
                              SizedBox(width: 220, child: Text(entry.value)),
                            ),
                            for (final r in SecurityLabState.roles)
                              DataCell(
                                Icon(
                                  widget.state.hasPermission(r, entry.key)
                                      ? Icons.check_circle
                                      : Icons.remove_circle_outline,
                                  color:
                                      widget.state.hasPermission(r, entry.key)
                                      ? Colors.green
                                      : _labMuted,
                                  size: 18,
                                ),
                              ),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  DropdownButton<String>(
                    value: role,
                    items: SecurityLabState.roles
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: (v) => setState(() => role = v ?? role),
                  ),
                  DropdownButton<String>(
                    value: permission,
                    items: SecurityLabState.permissions.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(
                              e.value,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setState(() => permission = v ?? permission),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (allowed(context, 'Run access check'))
                        run(role, permission, 'Manual permission check');
                    },
                    child: const Text('Check access'),
                  ),
                  OutlinedButton(
                    onPressed: role == 'Admin'
                        ? null
                        : () async {
                            if (!allowed(context, 'Revoke $role permission'))
                              return;
                            await widget.state.revoke(role, permission);
                            run(
                              role,
                              permission,
                              'Check after permission revocation',
                            );
                          },
                    child: const Text('Revoke selected'),
                  ),
                  TextButton(
                    onPressed: () {
                      if (allowed(context, 'Reset demo policy'))
                        widget.state.restorePolicy();
                    },
                    child: const Text('Reset policy'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  if (!allowed(
                    context,
                    'Run allow / deny / revoke demonstration',
                  ))
                    return;
                  await widget.state.restorePolicy();
                  run('Doctor', 'patient.create', 'Demo 1: expected allowed');
                  run('Nurse', 'patient.delete', 'Demo 2: expected denied');
                  await widget.state.revoke('Doctor', 'patient.create');
                  run(
                    'Doctor',
                    'patient.create',
                    'Demo 3: expected denied after revoke',
                  );
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Run allow / deny / revoke demonstration'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _labCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Access decisions (newest first)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (widget.state.accessEvents.isEmpty)
                const Text(
                  'Run a permission check to create evidence.',
                  style: TextStyle(color: _labMuted),
                ),
              for (final e in widget.state.accessEvents.take(20))
                _eventRow(
                  '${e['result']} · ${e['role']} · ${e['permission']}',
                  '${e['action']} · ${e['time']}',
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class SocLab extends StatelessWidget {
  final SecurityLabState state;
  final bool Function(String permission, String action) authorize;
  const SocLab({super.key, required this.state, required this.authorize});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: state,
    builder: (context, _) => ListView(
      padding: const EdgeInsets.only(top: 14),
      children: [
        _labCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Synthetic SOC exercise',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 6),
              const Text(
                'Creates fictional authentication and privilege events, then correlates them into sample alerts and incident tickets.',
                style: TextStyle(color: _labMuted),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  if (authorize(
                    'security.soc',
                    'Generate synthetic SOC events',
                  ))
                    state.runSocDemo();
                  else
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('SOC access denied and recorded.'),
                      ),
                    );
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Generate events and run detections'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _labCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Events · ${state.socEvents.length}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              for (final e in state.socEvents.take(12))
                _eventRow(
                  '${e['type']} · ${e['account']}',
                  '${e['source']} · ${e['detail']}',
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _labCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Incident tickets · ${state.incidents.length}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              for (final i in state.incidents)
                _eventRow(
                  '${i['id']} · ${i['severity']} · ${i['title']}',
                  '${i['status']} — ${i['evidence']}',
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class VulnerabilityLab extends StatelessWidget {
  final SecurityLabState state;
  final bool Function(String permission, String action) authorize;
  const VulnerabilityLab({
    super.key,
    required this.state,
    required this.authorize,
  });
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: state,
    builder: (context, _) => ListView(
      padding: const EdgeInsets.only(top: 14),
      children: [
        const Text(
          'Fictional findings only · no devices are scanned or changed.',
          style: TextStyle(color: _labMuted),
        ),
        const SizedBox(height: 10),
        for (final f in state.findings)
          _labCard(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${f['id']} · ${f['finding']}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Chip(label: Text('${f['severity']} · ${f['score']}')),
                  ],
                ),
                Text(
                  'Test asset: ${f['asset']}',
                  style: const TextStyle(color: _labMuted),
                ),
                Text('Treatment: ${f['treatment']}'),
                Text('Status: ${f['status']}'),
                if (f['before'] != null)
                  Text('Before: ${f['before']}  →  After: ${f['after']}'),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: f['status'] == 'Open'
                        ? () {
                            if (authorize(
                              'security.vulnerability',
                              'Apply simulated patch ${f['id']}',
                            ))
                              state.applyPatch(f['id']);
                            else
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Vulnerability lab access denied and recorded.',
                                  ),
                                ),
                              );
                          }
                        : null,
                    child: const Text(
                      'Apply simulated patch',
                      style: TextStyle(color: _labRed),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class BackupRecoveryLab extends StatelessWidget {
  final SecurityLabState state;
  final bool Function(String permission, String action) authorize;
  const BackupRecoveryLab({
    super.key,
    required this.state,
    required this.authorize,
  });
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: state,
    builder: (context, _) => ListView(
      padding: const EdgeInsets.only(top: 14),
      children: [
        _labCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Isolated recovery dataset',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 5),
              const Text(
                'This exercise changes only synthetic records in security_lab_demo.json. Patient and room data are not touched.',
                style: TextStyle(color: _labMuted),
              ),
              const SizedBox(height: 10),
              Text(
                'Current demo records: ${state.demoRecords.length} · ${state.lost ? 'Loss simulated' : 'Available'}',
              ),
              for (final r in state.demoRecords)
                Text('${r['id']} · ${r['label']} · ${r['value']}'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonal(
                    onPressed: () {
                      if (authorize('security.backup', 'Create lab snapshot'))
                        state.takeSnapshot();
                      else
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Backup lab access denied and recorded.',
                            ),
                          ),
                        );
                    },
                    child: const Text('Take snapshot'),
                  ),
                  OutlinedButton(
                    onPressed: state.snapshots.isEmpty
                        ? null
                        : () {
                            if (authorize(
                              'security.backup',
                              'Add synthetic post-backup change',
                            ))
                              state.addDemoChange();
                          },
                    child: const Text('Add post-backup demo change'),
                  ),
                  OutlinedButton(
                    onPressed: state.snapshots.isEmpty
                        ? null
                        : () {
                            if (authorize(
                              'security.backup',
                              'Simulate lab-only data loss',
                            ))
                              state.simulateLoss();
                          },
                    child: const Text('Simulate loss in lab data'),
                  ),
                  FilledButton(
                    onPressed: state.snapshots.isEmpty || !state.lost
                        ? null
                        : () {
                            if (authorize(
                              'security.backup',
                              'Restore lab snapshot',
                            ))
                              state.restoreLatest();
                          },
                    child: const Text('Restore latest snapshot'),
                  ),
                ],
              ),
              if (state.lastRtoMs != null)
                Text(
                  'Last measured RTO: ${state.lastRtoMs} ms · RPO window: ${state.lastRpoSeconds} sec',
                ),
              const SizedBox(height: 8),
              Text('Saved snapshots: ${state.snapshots.length}'),
              for (final snap in state.snapshots.take(5))
                Text(
                  '${snap['id']} · ${snap['createdAt']} · ${(snap['records'] as List).length} records',
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _labCard(Widget child) => Container(
  margin: const EdgeInsets.only(bottom: 8),
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(11),
    border: Border.all(color: const Color(0xffe9e9e9)),
  ),
  child: child,
);
Widget _eventRow(String title, String detail) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 6),
  child: Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              detail,
              style: const TextStyle(fontSize: 11, color: _labMuted),
            ),
          ],
        ),
      ),
    ],
  ),
);
