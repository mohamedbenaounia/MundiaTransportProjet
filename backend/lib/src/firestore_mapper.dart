/// Converts plain Dart JSON maps to and from Google Cloud Firestore REST API v1
/// document field format (`fields: { key: { stringValue: ... } }`).
class FirestoreMapper {
  static Map<String, dynamic> toFirestoreDocument(Map<String, dynamic> data) {
    final fields = <String, dynamic>{};
    data.forEach((key, value) {
      fields[key] = _encodeValue(value);
    });
    return {'fields': fields};
  }

  static Map<String, dynamic> fromFirestoreDocument(Map<String, dynamic> doc) {
    final result = <String, dynamic>{};
    final fields = doc['fields'] as Map<String, dynamic>? ?? {};
    fields.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        result[key] = _decodeValue(value);
      }
    });
    if (!result.containsKey('id') && doc['name'] is String) {
      final segments = (doc['name'] as String).split('/');
      if (segments.isNotEmpty) {
        result['id'] = segments.last;
      }
    }
    return result;
  }

  static Map<String, dynamic> _encodeValue(dynamic value) {
    if (value == null) return {'nullValue': null};
    if (value is bool) return {'booleanValue': value};
    if (value is int) return {'integerValue': value.toString()};
    if (value is double) return {'doubleValue': value};
    if (value is String) return {'stringValue': value};
    if (value is DateTime) {
      return {'timestampValue': value.toUtc().toIso8601String()};
    }
    if (value is List) {
      return {
        'arrayValue': {
          'values': value.map(_encodeValue).toList(),
        }
      };
    }
    if (value is Map<String, dynamic>) {
      final mapped = <String, dynamic>{};
      value.forEach((k, v) {
        mapped[k] = _encodeValue(v);
      });
      return {
        'mapValue': {'fields': mapped}
      };
    }
    return {'stringValue': value.toString()};
  }

  static dynamic _decodeValue(Map<String, dynamic> value) {
    if (value.containsKey('nullValue')) return null;
    if (value.containsKey('booleanValue')) return value['booleanValue'];
    if (value.containsKey('integerValue')) {
      return int.tryParse(value['integerValue'].toString()) ?? 0;
    }
    if (value.containsKey('doubleValue')) {
      return (value['doubleValue'] as num).toDouble();
    }
    if (value.containsKey('stringValue')) return value['stringValue'];
    if (value.containsKey('timestampValue')) return value['timestampValue'];
    if (value.containsKey('arrayValue')) {
      final arr = value['arrayValue'] as Map<String, dynamic>? ?? {};
      final values = arr['values'] as List<dynamic>? ?? [];
      return values
          .whereType<Map<String, dynamic>>()
          .map(_decodeValue)
          .toList();
    }
    if (value.containsKey('mapValue')) {
      final mapVal = value['mapValue'] as Map<String, dynamic>? ?? {};
      final fields = mapVal['fields'] as Map<String, dynamic>? ?? {};
      final out = <String, dynamic>{};
      fields.forEach((k, v) {
        if (v is Map<String, dynamic>) {
          out[k] = _decodeValue(v);
        }
      });
      return out;
    }
    return null;
  }
}
