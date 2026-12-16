enum UserRole {
  student,
  admin;

  static UserRole fromString(String value) {
    return value == 'admin' ? UserRole.admin : UserRole.student;
  }
}

enum TripDirection {
  aller,
  retour;

  static TripDirection fromString(String value) {
    return value == 'retour' ? TripDirection.retour : TripDirection.aller;
  }
}

enum LineStatus {
  active,
  inactive;

  static LineStatus fromString(String value) {
    return value == 'inactive' ? LineStatus.inactive : LineStatus.active;
  }
}

enum ComplaintStatus {
  aTraiter('a_traiter', 'À traiter'),
  enCours('en_cours', 'En cours'),
  resolue('resolue', 'Résolue');

  const ComplaintStatus(this.code, this.label);
  final String code;
  final String label;

  static ComplaintStatus fromString(String value) {
    switch (value) {
      case 'en_cours':
        return ComplaintStatus.enCours;
      case 'resolue':
        return ComplaintStatus.resolue;
      default:
        return ComplaintStatus.aTraiter;
    }
  }
}

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.studentNumber = '',
    this.selectedZoneId = 'zone_azhar',
    this.selectedStopId = 'stop_tanwir',
    this.tripsCount = 0,
    this.notifyAt17 = false,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String studentNumber;
  final String selectedZoneId;
  final String selectedStopId;
  final int tripsCount;
  final bool notifyAt17;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'MT';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    UserRole? role,
    String? studentNumber,
    String? selectedZoneId,
    String? selectedStopId,
    int? tripsCount,
    bool? notifyAt17,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      studentNumber: studentNumber ?? this.studentNumber,
      selectedZoneId: selectedZoneId ?? this.selectedZoneId,
      selectedStopId: selectedStopId ?? this.selectedStopId,
      tripsCount: tripsCount ?? this.tripsCount,
      notifyAt17: notifyAt17 ?? this.notifyAt17,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role.name,
        'studentNumber': studentNumber,
        'selectedZoneId': selectedZoneId,
        'selectedStopId': selectedStopId,
        'tripsCount': tripsCount,
        'notifyAt17': notifyAt17,
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        role: UserRole.fromString(json['role'] as String? ?? 'student'),
        studentNumber: json['studentNumber'] as String? ?? '',
        selectedZoneId: json['selectedZoneId'] as String? ?? 'zone_azhar',
        selectedStopId: json['selectedStopId'] as String? ?? 'stop_tanwir',
        tripsCount: (json['tripsCount'] as num?)?.toInt() ?? 0,
        notifyAt17: json['notifyAt17'] as bool? ?? false,
      );
}

class ZoneModel {
  const ZoneModel({
    required this.id,
    required this.name,
    required this.colorHex,
  });

  final String id;
  final String name;
  final String colorHex;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorHex': colorHex,
      };

  factory ZoneModel.fromJson(Map<String, dynamic> json) => ZoneModel(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        colorHex: json['colorHex'] as String? ?? '#1E3A8A',
      );
}

class BusLineModel {
  const BusLineModel({
    required this.id,
    required this.number,
    required this.zoneId,
    required this.zoneName,
    required this.departurePoint,
    required this.destination,
    required this.departureTime,
    required this.returnDepartureTime,
    required this.status,
  });

  final String id;
  final String number;
  final String zoneId;
  final String zoneName;
  final String departurePoint;
  final String destination;
  final String departureTime;
  final String returnDepartureTime;
  final LineStatus status;

  BusLineModel copyWith({
    String? id,
    String? number,
    String? zoneId,
    String? zoneName,
    String? departurePoint,
    String? destination,
    String? departureTime,
    String? returnDepartureTime,
    LineStatus? status,
  }) {
    return BusLineModel(
      id: id ?? this.id,
      number: number ?? this.number,
      zoneId: zoneId ?? this.zoneId,
      zoneName: zoneName ?? this.zoneName,
      departurePoint: departurePoint ?? this.departurePoint,
      destination: destination ?? this.destination,
      departureTime: departureTime ?? this.departureTime,
      returnDepartureTime: returnDepartureTime ?? this.returnDepartureTime,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'zoneId': zoneId,
        'zoneName': zoneName,
        'departurePoint': departurePoint,
        'destination': destination,
        'departureTime': departureTime,
        'returnDepartureTime': returnDepartureTime,
        'status': status.name,
      };

  factory BusLineModel.fromJson(Map<String, dynamic> json) => BusLineModel(
        id: json['id'] as String? ?? '',
        number: json['number'] as String? ?? '',
        zoneId: json['zoneId'] as String? ?? '',
        zoneName: json['zoneName'] as String? ?? '',
        departurePoint: json['departurePoint'] as String? ?? '',
        destination: json['destination'] as String? ?? 'Mundiapolis',
        departureTime: json['departureTime'] as String? ?? '07:30',
        returnDepartureTime: json['returnDepartureTime'] as String? ?? '17:15',
        status: LineStatus.fromString(json['status'] as String? ?? 'active'),
      );
}

class StopModel {
  const StopModel({
    required this.id,
    required this.name,
    required this.zoneId,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String name;
  final String zoneId;
  final double latitude;
  final double longitude;

  StopModel copyWith({
    String? id,
    String? name,
    String? zoneId,
    double? latitude,
    double? longitude,
  }) {
    return StopModel(
      id: id ?? this.id,
      name: name ?? this.name,
      zoneId: zoneId ?? this.zoneId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'zoneId': zoneId,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory StopModel.fromJson(Map<String, dynamic> json) => StopModel(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        zoneId: json['zoneId'] as String? ?? '',
        latitude: (json['latitude'] as num?)?.toDouble() ?? 33.5731,
        longitude: (json['longitude'] as num?)?.toDouble() ?? -7.5898,
      );
}

class PassageModel {
  const PassageModel({
    required this.id,
    required this.lineId,
    required this.stopId,
    required this.stopName,
    required this.order,
    required this.time,
    required this.returnTime,
    this.isShared = false,
  });

  final String id;
  final String lineId;
  final String stopId;
  final String stopName;
  final int order;
  final String time;
  final String returnTime;
  final bool isShared;

  PassageModel copyWith({
    String? id,
    String? lineId,
    String? stopId,
    String? stopName,
    int? order,
    String? time,
    String? returnTime,
    bool? isShared,
  }) {
    return PassageModel(
      id: id ?? this.id,
      lineId: lineId ?? this.lineId,
      stopId: stopId ?? this.stopId,
      stopName: stopName ?? this.stopName,
      order: order ?? this.order,
      time: time ?? this.time,
      returnTime: returnTime ?? this.returnTime,
      isShared: isShared ?? this.isShared,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'lineId': lineId,
        'stopId': stopId,
        'stopName': stopName,
        'order': order,
        'time': time,
        'returnTime': returnTime,
        'isShared': isShared,
      };

  factory PassageModel.fromJson(Map<String, dynamic> json) => PassageModel(
        id: json['id'] as String? ?? '',
        lineId: json['lineId'] as String? ?? '',
        stopId: json['stopId'] as String? ?? '',
        stopName: json['stopName'] as String? ?? '',
        order: (json['order'] as num?)?.toInt() ?? 1,
        time: json['time'] as String? ?? '07:40',
        returnTime: json['returnTime'] as String? ?? '17:30',
        isShared: json['isShared'] as bool? ?? false,
      );
}

class BusTrackingModel {
  const BusTrackingModel({
    required this.id,
    required this.lineId,
    required this.lineNumber,
    required this.latitude,
    required this.longitude,
    required this.nextStopId,
    required this.nextStopName,
    required this.nextStopTime,
    required this.remainingMinutes,
    required this.distanceKm,
    required this.trafficStatus,
    required this.isGpsActive,
    required this.progressRatio,
    required this.updatedAt,
  });

  final String id;
  final String lineId;
  final String lineNumber;
  final double latitude;
  final double longitude;
  final String nextStopId;
  final String nextStopName;
  final String nextStopTime;
  final int remainingMinutes;
  final double distanceKm;
  final String trafficStatus;
  final bool isGpsActive;
  final double progressRatio;
  final DateTime updatedAt;

  BusTrackingModel copyWith({
    String? id,
    String? lineId,
    String? lineNumber,
    double? latitude,
    double? longitude,
    String? nextStopId,
    String? nextStopName,
    String? nextStopTime,
    int? remainingMinutes,
    double? distanceKm,
    String? trafficStatus,
    bool? isGpsActive,
    double? progressRatio,
    DateTime? updatedAt,
  }) {
    return BusTrackingModel(
      id: id ?? this.id,
      lineId: lineId ?? this.lineId,
      lineNumber: lineNumber ?? this.lineNumber,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      nextStopId: nextStopId ?? this.nextStopId,
      nextStopName: nextStopName ?? this.nextStopName,
      nextStopTime: nextStopTime ?? this.nextStopTime,
      remainingMinutes: remainingMinutes ?? this.remainingMinutes,
      distanceKm: distanceKm ?? this.distanceKm,
      trafficStatus: trafficStatus ?? this.trafficStatus,
      isGpsActive: isGpsActive ?? this.isGpsActive,
      progressRatio: progressRatio ?? this.progressRatio,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'lineId': lineId,
        'lineNumber': lineNumber,
        'latitude': latitude,
        'longitude': longitude,
        'nextStopId': nextStopId,
        'nextStopName': nextStopName,
        'nextStopTime': nextStopTime,
        'remainingMinutes': remainingMinutes,
        'distanceKm': distanceKm,
        'trafficStatus': trafficStatus,
        'isGpsActive': isGpsActive,
        'progressRatio': progressRatio,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory BusTrackingModel.fromJson(Map<String, dynamic> json) =>
      BusTrackingModel(
        id: json['id'] as String? ?? '',
        lineId: json['lineId'] as String? ?? '',
        lineNumber: json['lineNumber'] as String? ?? '',
        latitude: (json['latitude'] as num?)?.toDouble() ?? 33.58,
        longitude: (json['longitude'] as num?)?.toDouble() ?? -7.54,
        nextStopId: json['nextStopId'] as String? ?? '',
        nextStopName: json['nextStopName'] as String? ?? '',
        nextStopTime: json['nextStopTime'] as String? ?? '07:47',
        remainingMinutes: (json['remainingMinutes'] as num?)?.toInt() ?? 6,
        distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 2.4,
        trafficStatus: json['trafficStatus'] as String? ?? 'Trafic fluide',
        isGpsActive: json['isGpsActive'] as bool? ?? true,
        progressRatio: (json['progressRatio'] as num?)?.toDouble() ?? 0.45,
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now().toUtc(),
      );
}

class ComplaintModel {
  const ComplaintModel({
    required this.id,
    required this.trackingCode,
    required this.authorId,
    required this.authorName,
    required this.authorEmail,
    required this.lineId,
    required this.lineNumber,
    required this.type,
    required this.description,
    required this.status,
    required this.createdAt,
    this.photoName,
    this.adminResponse = '',
    this.updatedAt,
  });

  final String id;
  final String trackingCode;
  final String authorId;
  final String authorName;
  final String authorEmail;
  final String lineId;
  final String lineNumber;
  final String type;
  final String description;
  final ComplaintStatus status;
  final DateTime createdAt;
  final String? photoName;
  final String adminResponse;
  final DateTime? updatedAt;

  ComplaintModel copyWith({
    String? id,
    String? trackingCode,
    String? authorId,
    String? authorName,
    String? authorEmail,
    String? lineId,
    String? lineNumber,
    String? type,
    String? description,
    ComplaintStatus? status,
    DateTime? createdAt,
    String? photoName,
    String? adminResponse,
    DateTime? updatedAt,
  }) {
    return ComplaintModel(
      id: id ?? this.id,
      trackingCode: trackingCode ?? this.trackingCode,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorEmail: authorEmail ?? this.authorEmail,
      lineId: lineId ?? this.lineId,
      lineNumber: lineNumber ?? this.lineNumber,
      type: type ?? this.type,
      description: description ?? this.description,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      photoName: photoName ?? this.photoName,
      adminResponse: adminResponse ?? this.adminResponse,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'trackingCode': trackingCode,
        'authorId': authorId,
        'authorName': authorName,
        'authorEmail': authorEmail,
        'lineId': lineId,
        'lineNumber': lineNumber,
        'type': type,
        'description': description,
        'status': status.code,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'photoName': photoName,
        'adminResponse': adminResponse,
        'updatedAt': updatedAt?.toUtc().toIso8601String(),
      };

  factory ComplaintModel.fromJson(Map<String, dynamic> json) => ComplaintModel(
        id: json['id'] as String? ?? '',
        trackingCode: json['trackingCode'] as String? ?? 'REC-2026-001',
        authorId: json['authorId'] as String? ?? '',
        authorName: json['authorName'] as String? ?? '',
        authorEmail: json['authorEmail'] as String? ?? '',
        lineId: json['lineId'] as String? ?? '',
        lineNumber: json['lineNumber'] as String? ?? '',
        type: json['type'] as String? ?? 'Retard de transport',
        description: json['description'] as String? ?? '',
        status: ComplaintStatus.fromString(json['status'] as String? ?? ''),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now().toUtc(),
        photoName: json['photoName'] as String?,
        adminResponse: json['adminResponse'] as String? ?? '',
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
      );
}

class AppNotificationModel {
  const AppNotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String title;
  final String body;
  final String type;
  final bool isRead;
  final DateTime createdAt;

  AppNotificationModel copyWith({
    bool? isRead,
  }) {
    return AppNotificationModel(
      id: id,
      userId: userId,
      title: title,
      body: body,
      type: type,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'title': title,
        'body': body,
        'type': type,
        'isRead': isRead,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) =>
      AppNotificationModel(
        id: json['id'] as String? ?? '',
        userId: json['userId'] as String? ?? 'all',
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        type: json['type'] as String? ?? 'info',
        isRead: json['isRead'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now().toUtc(),
      );
}

class AuditLogModel {
  const AuditLogModel({
    required this.id,
    required this.actorEmail,
    required this.action,
    required this.target,
    required this.timestamp,
  });

  final String id;
  final String actorEmail;
  final String action;
  final String target;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'id': id,
        'actorEmail': actorEmail,
        'action': action,
        'target': target,
        'timestamp': timestamp.toUtc().toIso8601String(),
      };

  factory AuditLogModel.fromJson(Map<String, dynamic> json) => AuditLogModel(
        id: json['id'] as String? ?? '',
        actorEmail: json['actorEmail'] as String? ?? '',
        action: json['action'] as String? ?? '',
        target: json['target'] as String? ?? '',
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now().toUtc(),
      );
}
