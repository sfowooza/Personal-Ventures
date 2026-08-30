import 'dart:convert';

/// Metadata describing a single backup file on disk.
///
/// Every backup (sqlite or json, manual or automatic) produces one
/// [BackupManifest] that is stored in the backup registry JSON file.
class BackupManifest {
  /// UUID identifier for this backup entry.
  final String id;

  /// Backup format: `'sqlite'` or `'json'`.
  final String backupType;

  /// Absolute path to the backup file on disk.
  final String filePath;

  /// When the backup was created.
  final DateTime createdAt;

  /// App version (from package_info_plus) at backup time.
  final String appVersion;

  /// Drift schema version at backup time.
  final int schemaVersion;

  /// Size of the backup file in bytes.
  final int fileSize;

  /// SHA-256 checksum of the backup file contents.
  final String checksum;

  /// Row counts per table at backup time (e.g. `{'income': 42, ...}`).
  final Map<String, int> recordCounts;

  /// Where the backup lives:
  /// `'app_private'`, `'documents'`, `'downloads'`, or `'custom'`.
  final String location;

  /// User-chosen custom path (only set when [location] is `'custom'`).
  final String? customPath;

  /// Whether this backup was created automatically (scheduler / version change).
  final bool isAutoBackup;

  /// Optional user note attached to the backup.
  final String? notes;

  const BackupManifest({
    required this.id,
    required this.backupType,
    required this.filePath,
    required this.createdAt,
    required this.appVersion,
    required this.schemaVersion,
    required this.fileSize,
    required this.checksum,
    required this.recordCounts,
    required this.location,
    this.customPath,
    required this.isAutoBackup,
    this.notes,
  });

  /// Serialise to a JSON map for persistence in the registry file.
  Map<String, dynamic> toJson() => {
        'id': id,
        'backupType': backupType,
        'filePath': filePath,
        'createdAt': createdAt.toIso8601String(),
        'appVersion': appVersion,
        'schemaVersion': schemaVersion,
        'fileSize': fileSize,
        'checksum': checksum,
        'recordCounts': recordCounts,
        'location': location,
        'customPath': customPath,
        'isAutoBackup': isAutoBackup,
        'notes': notes,
      };

  /// Deserialise from a JSON map (registry file or detected file metadata).
  factory BackupManifest.fromJson(Map<String, dynamic> json) {
    final rawCounts = json['recordCounts'];
    final Map<String, int> counts = {};
    if (rawCounts is Map) {
      rawCounts.forEach((key, value) {
        counts[key.toString()] = value is int ? value : int.tryParse(value.toString()) ?? 0;
      });
    }

    return BackupManifest(
      id: json['id'] as String,
      backupType: json['backupType'] as String,
      filePath: json['filePath'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      appVersion: json['appVersion'] as String,
      schemaVersion: json['schemaVersion'] is int
          ? json['schemaVersion'] as int
          : int.tryParse(json['schemaVersion'].toString()) ?? 0,
      fileSize: json['fileSize'] is int
          ? json['fileSize'] as int
          : int.tryParse(json['fileSize'].toString()) ?? 0,
      checksum: json['checksum'] as String,
      recordCounts: counts,
      location: json['location'] as String? ?? 'app_private',
      customPath: json['customPath'] as String?,
      isAutoBackup: json['isAutoBackup'] == true,
      notes: json['notes'] as String?,
    );
  }

  /// Convenience for pretty-printing / debugging.
  @override
  String toString() => jsonEncode(toJson());

  /// Copy with helper for merging detected entries with registry entries.
  BackupManifest copyWith({
    String? id,
    String? backupType,
    String? filePath,
    DateTime? createdAt,
    String? appVersion,
    int? schemaVersion,
    int? fileSize,
    String? checksum,
    Map<String, int>? recordCounts,
    String? location,
    String? customPath,
    bool? isAutoBackup,
    String? notes,
  }) {
    return BackupManifest(
      id: id ?? this.id,
      backupType: backupType ?? this.backupType,
      filePath: filePath ?? this.filePath,
      createdAt: createdAt ?? this.createdAt,
      appVersion: appVersion ?? this.appVersion,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      fileSize: fileSize ?? this.fileSize,
      checksum: checksum ?? this.checksum,
      recordCounts: recordCounts ?? this.recordCounts,
      location: location ?? this.location,
      customPath: customPath ?? this.customPath,
      isAutoBackup: isAutoBackup ?? this.isAutoBackup,
      notes: notes ?? this.notes,
    );
  }
}
