import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A personal geo-tagged note/memory dropped during or after a run.
class RunPostcard {
  final String id;
  final LatLng location;
  final String note;
  final String mood;
  final DateTime createdAt;
  final String? runId;

  const RunPostcard({
    required this.id,
    required this.location,
    required this.note,
    required this.mood,
    required this.createdAt,
    this.runId,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'lat': location.latitude,
    'lng': location.longitude,
    'note': note,
    'mood': mood,
    'createdAt': createdAt.toIso8601String(),
    if (runId != null) 'runId': runId,
  };

  factory RunPostcard.fromJson(Map<String, dynamic> json) => RunPostcard(
    id: json['id'] as String,
    location: LatLng(
      (json['lat'] as num).toDouble(),
      (json['lng'] as num).toDouble(),
    ),
    note: json['note'] as String? ?? '',
    mood: json['mood'] as String? ?? 'Strong',
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    runId: json['runId'] as String?,
  );
}

/// Local-first personal map-diary of Run Postcards persisted in SharedPreferences.
class RunPostcardService {
  static final RunPostcardService _instance = RunPostcardService._internal();
  factory RunPostcardService() => _instance;
  RunPostcardService._internal();

  static const String _storageKey = 'territory_run_postcards_v1';
  static const int maxPostcards = 200;

  final ValueNotifier<List<RunPostcard>> postcardsNotifier =
      ValueNotifier<List<RunPostcard>>(const []);

  bool _loaded = false;

  Future<void> initialize() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        postcardsNotifier.value = decoded
            .whereType<Map<String, dynamic>>()
            .map(RunPostcard.fromJson)
            .toList();
      }
      _loaded = true;
    } catch (_) {
      _loaded = true;
    }
  }

  Future<RunPostcard> addPostcard({
    required LatLng location,
    required String note,
    String mood = 'Strong',
    String? runId,
  }) async {
    await initialize();
    final trimmed = note.trim();
    final postcard = RunPostcard(
      id: 'pc_${DateTime.now().microsecondsSinceEpoch}',
      location: location,
      note: trimmed.isEmpty ? 'Checkpoint along the loop' : trimmed,
      mood: mood,
      createdAt: DateTime.now(),
      runId: runId,
    );
    final updated = [
      postcard,
      ...postcardsNotifier.value,
    ].take(maxPostcards).toList();
    postcardsNotifier.value = updated;
    await _persist(updated);
    return postcard;
  }

  Future<void> deletePostcard(String id) async {
    await initialize();
    final updated = postcardsNotifier.value.where((p) => p.id != id).toList();
    postcardsNotifier.value = updated;
    await _persist(updated);
  }

  Future<void> _persist(List<RunPostcard> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  void resetForTesting() {
    _loaded = false;
    postcardsNotifier.value = const [];
  }
}
