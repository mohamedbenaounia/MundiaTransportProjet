import 'package:mundiapolis_shared/mundiapolis_shared.dart';

class BootstrapBundle {
  const BootstrapBundle({
    required this.zones,
    required this.lines,
    required this.stops,
    required this.passages,
    required this.buses,
    required this.notifications,
    required this.complaints,
    required this.studentsCount,
    this.auditLogs = const [],
    this.isFromCache = false,
  });

  final List<ZoneModel> zones;
  final List<BusLineModel> lines;
  final List<StopModel> stops;
  final List<PassageModel> passages;
  final List<BusTrackingModel> buses;
  final List<AppNotificationModel> notifications;
  final List<ComplaintModel> complaints;
  final int studentsCount;
  final List<AuditLogModel> auditLogs;
  final bool isFromCache;
}

class AuthException implements Exception {
  AuthException({required this.code, required this.message});
  final String code;
  final String message;

  @override
  String toString() => message;
}

/// Embedded local cache & offline fallback store mirroring the Dart backend seed.
class LocalFallbackData {
  static final Map<String, UserModel> users = {
    'ilyas.sekhsoukhi@mundiapolis.ma': const UserModel(
      id: 'user_ilyas',
      name: 'Ilyas Sekhsoukhi',
      email: 'ilyas.sekhsoukhi@mundiapolis.ma',
      role: UserRole.student,
      studentNumber: '2024-0892',
      selectedZoneId: 'zone_azhar',
      selectedStopId: 'stop_tanwir',
      tripsCount: 24,
      notifyAt17: false,
    ),
    'mohamed.benaounia@mundiapolis.ma': const UserModel(
      id: 'user_mohamed',
      name: 'Mohamed Benaounia',
      email: 'mohamed.benaounia@mundiapolis.ma',
      role: UserRole.student,
      studentNumber: '2024-0415',
      selectedZoneId: 'zone_ainsbaa',
      selectedStopId: 'stop_ainsbaa_gare',
      tripsCount: 18,
      notifyAt17: true,
    ),
    'admin@mundiapolis.ma': const UserModel(
      id: 'user_admin',
      name: 'Administrateur',
      email: 'admin@mundiapolis.ma',
      role: UserRole.admin,
      studentNumber: 'ADM-001',
      selectedZoneId: 'zone_azhar',
      selectedStopId: 'stop_mundiapolis',
    ),
  };

  static final Map<String, String> passwords = {
    'ilyas.sekhsoukhi@mundiapolis.ma': '123456',
    'mohamed.benaounia@mundiapolis.ma': '123456',
    'admin@mundiapolis.ma': 'admin123',
  };

  static List<ZoneModel> zones = const [
    ZoneModel(id: 'zone_azhar', name: 'Zone Azhar', colorHex: '#1E3A8A'),
    ZoneModel(id: 'zone_ainsbaa', name: 'Zone Ain sbaa', colorHex: '#0F766E'),
    ZoneModel(
        id: 'zone_sidimoumen', name: 'Zone Sidi moumen', colorHex: '#6D28D9'),
  ];

  static List<BusLineModel> lines = [
    const BusLineModel(
      id: 'line_n01',
      number: 'Transport N01',
      zoneId: 'zone_azhar',
      zoneName: 'Zone Azhar',
      departurePoint: 'Bernoussi',
      destination: 'Mundiapolis',
      departureTime: '07:40',
      returnDepartureTime: '17:15',
      status: LineStatus.active,
    ),
    const BusLineModel(
      id: 'line_n02',
      number: 'Transport N02',
      zoneId: 'zone_ainsbaa',
      zoneName: 'Zone Ain sbaa',
      departurePoint: 'Ain Sbaa Gare',
      destination: 'Mundiapolis',
      departureTime: '07:35',
      returnDepartureTime: '17:30',
      status: LineStatus.active,
    ),
    const BusLineModel(
      id: 'line_n03',
      number: 'Transport N03',
      zoneId: 'zone_sidimoumen',
      zoneName: 'Zone Sidi moumen',
      departurePoint: 'Sidi Moumen',
      destination: 'Mundiapolis',
      departureTime: '07:30',
      returnDepartureTime: '18:00',
      status: LineStatus.active,
    ),
  ];

  static List<StopModel> stops = [
    const StopModel(
        id: 'stop_bernoussi',
        name: 'Bernoussi',
        zoneId: 'zone_azhar',
        latitude: 33.6112,
        longitude: -7.5015),
    const StopModel(
        id: 'stop_afriquia',
        name: 'Station Afriquia',
        zoneId: 'zone_azhar',
        latitude: 33.6034,
        longitude: -7.5102),
    const StopModel(
        id: 'stop_tanwir',
        name: 'Tanwir',
        zoneId: 'zone_azhar',
        latitude: 33.5951,
        longitude: -7.5190),
    const StopModel(
        id: 'stop_anassi',
        name: 'Anassi',
        zoneId: 'zone_azhar',
        latitude: 33.5842,
        longitude: -7.5284),
    const StopModel(
        id: 'stop_ainsbaa_gare',
        name: 'Ain Sbaa Gare',
        zoneId: 'zone_ainsbaa',
        latitude: 33.6070,
        longitude: -7.5410),
    const StopModel(
        id: 'stop_roches_noires',
        name: 'Roches Noires',
        zoneId: 'zone_ainsbaa',
        latitude: 33.5965,
        longitude: -7.5680),
    const StopModel(
        id: 'stop_hay_mohammadi',
        name: 'Hay Mohammadi',
        zoneId: 'zone_ainsbaa',
        latitude: 33.5860,
        longitude: -7.5520),
    const StopModel(
        id: 'stop_sidimoumen',
        name: 'Sidi Moumen',
        zoneId: 'zone_sidimoumen',
        latitude: 33.5790,
        longitude: -7.5110),
    const StopModel(
        id: 'stop_attacharouk',
        name: 'Attacharouk',
        zoneId: 'zone_sidimoumen',
        latitude: 33.5715,
        longitude: -7.5230),
    const StopModel(
        id: 'stop_jawhara',
        name: 'Jawhara',
        zoneId: 'zone_sidimoumen',
        latitude: 33.5640,
        longitude: -7.5390),
    const StopModel(
        id: 'stop_sbata',
        name: 'Sbata',
        zoneId: 'zone_sidimoumen',
        latitude: 33.5540,
        longitude: -7.5620),
    const StopModel(
        id: 'stop_sidimaarouf',
        name: 'Sidi Maarouf',
        zoneId: 'zone_sidimoumen',
        latitude: 33.5370,
        longitude: -7.6240),
    const StopModel(
        id: 'stop_mundiapolis',
        name: 'Mundiapolis',
        zoneId: 'zone_azhar',
        latitude: 33.4480,
        longitude: -7.5310),
  ];

  static List<PassageModel> passages = [
    const PassageModel(
        id: 'pas_n01_1',
        lineId: 'line_n01',
        stopId: 'stop_bernoussi',
        stopName: 'Bernoussi',
        order: 1,
        time: '07:40',
        returnTime: '18:05'),
    const PassageModel(
        id: 'pas_n01_2',
        lineId: 'line_n01',
        stopId: 'stop_afriquia',
        stopName: 'Station Afriquia',
        order: 2,
        time: '07:43',
        returnTime: '17:55'),
    const PassageModel(
        id: 'pas_n01_3',
        lineId: 'line_n01',
        stopId: 'stop_tanwir',
        stopName: 'Tanwir',
        order: 3,
        time: '07:47',
        returnTime: '17:37'),
    const PassageModel(
        id: 'pas_n01_4',
        lineId: 'line_n01',
        stopId: 'stop_anassi',
        stopName: 'Anassi',
        order: 4,
        time: '07:52',
        returnTime: '17:28'),
    const PassageModel(
        id: 'pas_n01_5',
        lineId: 'line_n01',
        stopId: 'stop_mundiapolis',
        stopName: 'Mundiapolis',
        order: 5,
        time: '08:10',
        returnTime: '17:15',
        isShared: true),
    const PassageModel(
        id: 'pas_n02_1',
        lineId: 'line_n02',
        stopId: 'stop_ainsbaa_gare',
        stopName: 'Ain Sbaa Gare',
        order: 1,
        time: '07:35',
        returnTime: '18:00'),
    const PassageModel(
        id: 'pas_n02_2',
        lineId: 'line_n02',
        stopId: 'stop_roches_noires',
        stopName: 'Roches Noires',
        order: 2,
        time: '07:42',
        returnTime: '17:50'),
    const PassageModel(
        id: 'pas_n02_3',
        lineId: 'line_n02',
        stopId: 'stop_hay_mohammadi',
        stopName: 'Hay Mohammadi',
        order: 3,
        time: '07:50',
        returnTime: '17:42'),
    const PassageModel(
        id: 'pas_n02_4',
        lineId: 'line_n02',
        stopId: 'stop_mundiapolis',
        stopName: 'Mundiapolis',
        order: 4,
        time: '08:10',
        returnTime: '17:30',
        isShared: true),
    const PassageModel(
        id: 'pas_n03_1',
        lineId: 'line_n03',
        stopId: 'stop_sidimoumen',
        stopName: 'Sidi Moumen',
        order: 1,
        time: '07:30',
        returnTime: '18:45'),
    const PassageModel(
        id: 'pas_n03_2',
        lineId: 'line_n03',
        stopId: 'stop_attacharouk',
        stopName: 'Attacharouk',
        order: 2,
        time: '07:36',
        returnTime: '18:35'),
    const PassageModel(
        id: 'pas_n03_3',
        lineId: 'line_n03',
        stopId: 'stop_jawhara',
        stopName: 'Jawhara',
        order: 3,
        time: '07:42',
        returnTime: '18:25'),
    const PassageModel(
        id: 'pas_n03_4',
        lineId: 'line_n03',
        stopId: 'stop_sbata',
        stopName: 'Sbata',
        order: 4,
        time: '07:48',
        returnTime: '18:18'),
    const PassageModel(
        id: 'pas_n03_5',
        lineId: 'line_n03',
        stopId: 'stop_sidimaarouf',
        stopName: 'Sidi Maarouf',
        order: 5,
        time: '07:56',
        returnTime: '18:10'),
    const PassageModel(
        id: 'pas_n03_6',
        lineId: 'line_n03',
        stopId: 'stop_mundiapolis',
        stopName: 'Mundiapolis',
        order: 6,
        time: '08:10',
        returnTime: '18:00',
        isShared: true),
  ];

  static List<BusTrackingModel> buses = [
    BusTrackingModel(
      id: 'bus_n01',
      lineId: 'line_n01',
      lineNumber: 'Transport N01',
      latitude: 33.5992,
      longitude: -7.5146,
      nextStopId: 'stop_tanwir',
      nextStopName: 'Tanwir',
      nextStopTime: '07:47',
      remainingMinutes: 6,
      distanceKm: 2.4,
      trafficStatus: 'Trafic fluide',
      isGpsActive: true,
      progressRatio: 0.42,
      updatedAt: DateTime.now(),
    ),
    BusTrackingModel(
      id: 'bus_n02',
      lineId: 'line_n02',
      lineNumber: 'Transport N02',
      latitude: 33.5910,
      longitude: -7.5590,
      nextStopId: 'stop_hay_mohammadi',
      nextStopName: 'Hay Mohammadi',
      nextStopTime: '07:50',
      remainingMinutes: 8,
      distanceKm: 3.1,
      trafficStatus: 'Trafic modéré',
      isGpsActive: true,
      progressRatio: 0.55,
      updatedAt: DateTime.now(),
    ),
    BusTrackingModel(
      id: 'bus_n03',
      lineId: 'line_n03',
      lineNumber: 'Transport N03',
      latitude: 33.5680,
      longitude: -7.5310,
      nextStopId: 'stop_jawhara',
      nextStopName: 'Jawhara',
      nextStopTime: '07:42',
      remainingMinutes: 5,
      distanceKm: 1.9,
      trafficStatus: 'Trafic fluide',
      isGpsActive: true,
      progressRatio: 0.38,
      updatedAt: DateTime.now(),
    ),
  ];

  static List<ComplaintModel> complaints = [
    ComplaintModel(
      id: 'comp_1',
      trackingCode: 'REC-2026-001',
      authorId: 'user_ilyas',
      authorName: 'Ilyas Sekhsoukhi',
      authorEmail: 'ilyas.sekhsoukhi@mundiapolis.ma',
      lineId: 'line_n01',
      lineNumber: 'Transport N01',
      type: 'Retard de transport',
      description:
          'Le bus est arrivé avec 12 minutes de retard à l\'arrêt Tanwir ce matin.',
      status: ComplaintStatus.aTraiter,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    ComplaintModel(
      id: 'comp_2',
      trackingCode: 'REC-2026-002',
      authorId: 'user_mohamed',
      authorName: 'Mohamed Benaounia',
      authorEmail: 'mohamed.benaounia@mundiapolis.ma',
      lineId: 'line_n03',
      lineNumber: 'Transport N03',
      type: 'Changement de trajet',
      description:
          'Déviation temporaire constatée près de Jawhara sans notification préalable.',
      status: ComplaintStatus.aTraiter,
      createdAt: DateTime.now().subtract(const Duration(hours: 5)),
    ),
    ComplaintModel(
      id: 'comp_3',
      trackingCode: 'REC-2026-003',
      authorId: 'user_ilyas',
      authorName: 'Ilyas Sekhsoukhi',
      authorEmail: 'ilyas.sekhsoukhi@mundiapolis.ma',
      lineId: 'line_n01',
      lineNumber: 'Transport N01',
      type: 'Objet oublié',
      description:
          'J\'ai oublié un cahier bleu à l\'arrière du bus Transport N01.',
      status: ComplaintStatus.enCours,
      adminResponse:
          'Le chauffeur a été contacté pour vérifier les objets trouvés.',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      updatedAt: DateTime.now().subtract(const Duration(hours: 10)),
    ),
  ];

  static List<AppNotificationModel> notifications = [
    AppNotificationModel(
      id: 'notif_1',
      userId: 'all',
      title: 'Transport N01 en approche',
      body: 'Le bus N01 arrivera à Tanwir à 07:47.',
      type: 'bus',
      isRead: false,
      createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
    ),
    AppNotificationModel(
      id: 'notif_2',
      userId: 'user_ilyas',
      title: 'Réclamation REC-2026-003 en cours',
      body:
          'L\'administration vérifie votre signalement concernant l\'objet oublié.',
      type: 'complaint',
      isRead: false,
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
    ),
  ];

  static List<AuditLogModel> auditLogs = [
    AuditLogModel(
      id: 'audit_1',
      actorEmail: 'admin@mundiapolis.ma',
      action: 'Initialisation du réseau',
      target: '3 lignes · 13 arrêts configurés',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];
}
