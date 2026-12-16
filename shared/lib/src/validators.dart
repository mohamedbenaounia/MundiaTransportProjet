class DomainValidators {
  static const String universityDomain = '@mundiapolis.ma';
  static final RegExp _timeRegex = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static bool isValidEmailFormat(String email) {
    return _emailRegex.hasMatch(email.trim().toLowerCase());
  }

  static bool isMundiapolisEmail(String email) {
    final normalized = email.trim().toLowerCase();
    return isValidEmailFormat(normalized) &&
        normalized.endsWith(universityDomain);
  }

  static bool isValidTime(String time) {
    return _timeRegex.hasMatch(time.trim());
  }

  static int? timeToMinutes(String time) {
    final match = _timeRegex.firstMatch(time.trim());
    if (match == null) return null;
    final hours = int.parse(match.group(1)!);
    final minutes = int.parse(match.group(2)!);
    return hours * 60 + minutes;
  }

  /// Ensures [newTime] respects chronological order relative to [previousTime]
  /// and [nextTime] in a bus route.
  static String? validateStopChronology({
    required String newTime,
    String? previousTime,
    String? nextTime,
  }) {
    final newMins = timeToMinutes(newTime);
    if (newMins == null) {
      return 'Format d\'heure invalide (utilisez HH:mm).';
    }
    if (previousTime != null) {
      final prevMins = timeToMinutes(previousTime);
      if (prevMins != null && newMins < prevMins) {
        return 'L\'heure doit être supérieure ou égale à l\'arrêt précédent ($previousTime).';
      }
    }
    if (nextTime != null) {
      final nextMins = timeToMinutes(nextTime);
      if (nextMins != null && newMins > nextMins) {
        return 'L\'heure doit être inférieure ou égale à l\'arrêt suivant ($nextTime).';
      }
    }
    return null;
  }
}
