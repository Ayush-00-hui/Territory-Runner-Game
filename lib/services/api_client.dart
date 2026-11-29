import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../core/logging/app_logger.dart';
import '../models/crew.dart';
import '../models/duel.dart';
import '../models/faction_standing.dart';
import '../models/feed_item.dart';
import '../models/friend.dart';
import '../models/leaderboard_entry.dart';
import '../models/league_standing.dart';
import '../models/privacy_zone.dart';
import '../models/runner_profile.dart';
import '../models/season.dart';
import '../models/territory.dart';
import '../ui/theme/app_colors.dart';
import 'firebase_service.dart';
import 'motion_sensor_service.dart';

/// Exception thrown when API calls encounter unrecoverable network or server errors.
class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;

  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
  });

  @override
  String toString() => 'ApiException($statusCode, $code: $message)';
}

/// Service managing communication with the Go backend server.
class ApiClient {
  static ApiClient _instance = ApiClient._internal();

  /// Injects a test mock instance for widget testing.
  static void setMockInstance(ApiClient client) {
    _instance = client;
  }

  /// Resets the singleton instance back to default.
  static void resetMockInstance() {
    _instance = ApiClient._internal();
  }

  final http.Client _httpClient;
  final FirebaseService _firebaseService;
  final String baseUrl;
  final int maxRetries;

  static String get defaultBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:8080';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  factory ApiClient({
    http.Client? httpClient,
    FirebaseService? firebaseService,
    String? baseUrl,
    int maxRetries = 3,
  }) {
    if (httpClient != null ||
        firebaseService != null ||
        baseUrl != null ||
        maxRetries != 3) {
      return ApiClient.custom(
        httpClient: httpClient,
        firebaseService: firebaseService,
        baseUrl: baseUrl,
        maxRetries: maxRetries,
      );
    }
    return _instance;
  }

  ApiClient.custom({
    http.Client? httpClient,
    FirebaseService? firebaseService,
    String? baseUrl,
    this.maxRetries = 3,
  }) : _httpClient = httpClient ?? http.Client(),
       _firebaseService = firebaseService ?? FirebaseService(),
       baseUrl = (baseUrl != null && baseUrl.isNotEmpty)
           ? baseUrl
           : const String.fromEnvironment(
               'API_BASE_URL',
               defaultValue: '',
             ).isNotEmpty
           ? const String.fromEnvironment('API_BASE_URL')
           : defaultBaseUrl;

  ApiClient._internal()
    : _httpClient = http.Client(),
      _firebaseService = FirebaseService(),
      maxRetries = 3,
      baseUrl =
          const String.fromEnvironment(
            'API_BASE_URL',
            defaultValue: '',
          ).isNotEmpty
          ? const String.fromEnvironment('API_BASE_URL')
          : defaultBaseUrl;

  /// Builds standard headers including Firebase ID token or dev header
  Future<Map<String, String>> _buildHeaders() async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    try {
      final user = _firebaseService.currentUser;
      if (user != null) {
        final token = await user.getIdToken();
        if (token != null && token.isNotEmpty) {
          headers['Authorization'] = 'Bearer $token';
        }
      }
    } catch (e) {
      AppLogger.warning(
        'Error fetching auth token: $e',
        tag: 'ApiClient',
        error: e,
      );
    }

    // Include dev user header for local Go testing in AUTH_MODE=dev
    headers['X-Dev-User'] = _firebaseService.currentUserId;

    return headers;
  }

  /// Executes an HTTP request with exponential backoff retry on transient failures
  Future<http.Response> _executeWithRetry(
    Future<http.Response> Function() requestFn, {
    int? maxRetries,
    Duration initialDelay = const Duration(milliseconds: 500),
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final retries = maxRetries ?? this.maxRetries;
    int attempts = 0;
    Duration delay = initialDelay;
    final random = math.Random();

    while (true) {
      attempts++;
      try {
        final response = await requestFn().timeout(timeout);
        // Only retry on transient 5xx server errors
        if (response.statusCode >= 500 && attempts <= retries) {
          AppLogger.warning(
            'Server error ${response.statusCode}, retry $attempts/$retries',
            tag: 'ApiClient',
          );
        } else {
          return response;
        }
      } on Exception catch (e) {
        if (attempts > retries) {
          AppLogger.error(
            'Request failed after $attempts attempts: $e',
            tag: 'ApiClient',
            error: e,
          );
          rethrow;
        }
        AppLogger.debug(
          'Transient failure ($e), retrying $attempts/$retries in ${delay.inMilliseconds}ms',
          tag: 'ApiClient',
        );
      }

      // Exponential backoff with jitter
      final jitterMs = random.nextInt(200);
      await Future.delayed(delay + Duration(milliseconds: jitterMs));
      delay *= 2;
    }
  }

  /// Checks server liveness (GET /healthz)
  Future<bool> checkHealth() async {
    try {
      final uri = Uri.parse('$baseUrl/healthz');
      final res = await _httpClient
          .get(uri)
          .timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (e) {
      AppLogger.debug('Health check failed: $e', tag: 'ApiClient');
      return false;
    }
  }

  static List<({double speed, double heading})> _computeKinematics(
    List<LatLng> points,
    int effectiveDuration,
    List<DateTime>? timestamps,
  ) {
    if (points.isEmpty) return const [];
    const distance = Distance();
    final int n = points.length;
    final double defaultDt = n > 1 ? effectiveDuration / (n - 1) : 1.0;

    final result = List<({double speed, double heading})>.filled(n, (
      speed: 0.0,
      heading: 0.0,
    ));
    double lastHeading = 0.0;

    for (int i = 0; i < n; i++) {
      final int prevIdx = i == 0 ? 0 : i - 1;
      final int nextIdx = i == 0 ? (n > 1 ? 1 : 0) : i;
      if (prevIdx == nextIdx) {
        result[i] = (speed: 0.0, heading: 0.0);
        continue;
      }

      final p1 = points[prevIdx];
      final p2 = points[nextIdx];
      final double distM = distance.as(LengthUnit.Meter, p1, p2);

      double dtSec = defaultDt;
      if (timestamps != null && timestamps.length == n) {
        final ms = timestamps[nextIdx]
            .difference(timestamps[prevIdx])
            .inMilliseconds;
        if (ms > 0) {
          dtSec = ms / 1000.0;
        }
      }

      final double speedMs = (dtSec > 0 && distM >= 0)
          ? (distM / dtSec).clamp(0.0, 25.0)
          : 0.0;

      if (distM > 0.25) {
        final double lat1 = p1.latitude * math.pi / 180.0;
        final double lat2 = p2.latitude * math.pi / 180.0;
        final double dLng = (p2.longitude - p1.longitude) * math.pi / 180.0;
        final double y = math.sin(dLng) * math.cos(lat2);
        final double x =
            math.cos(lat1) * math.sin(lat2) -
            math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
        lastHeading = ((math.atan2(y, x) * 180.0 / math.pi) + 360.0) % 360.0;
      }

      result[i] = (speed: speedMs, heading: lastHeading);
    }
    return result;
  }

  /// Submits a completed run to the server (POST /v1/runs)
  Future<Map<String, dynamic>> submitRun({
    required String idempotencyKey,
    required List<LatLng> points,
    required int durationSeconds,
    required double distanceMeters,
    String activityType = 'running',
    double? clientPreviewArea,
    int? clientPreviewXp,
    List<MotionWindow>? motionWindows,
    int? stepCount,
    List<DateTime>? timestamps,
    bool simulated = false,
  }) async {
    final uri = Uri.parse('$baseUrl/v1/runs');
    final headers = await _buildHeaders();

    final now = DateTime.now();
    final effectiveDuration = durationSeconds > 0
        ? durationSeconds
        : points.length;
    final double stepSeconds = points.length > 1
        ? effectiveDuration / (points.length - 1)
        : 1.0;
    final startTime = now.subtract(Duration(seconds: effectiveDuration));
    final kinematics = _computeKinematics(
      points,
      effectiveDuration,
      timestamps,
    );

    final Map<String, dynamic> payload = {
      'idempotency_key': idempotencyKey,
      'activity_type': activityType,
      'duration_seconds': durationSeconds,
      'distance_meters': distanceMeters,
      'step_count': ?stepCount,
      if (simulated) 'simulated': true,
      'client_preview': {
        'area_claimed': clientPreviewArea ?? 0.0,
        'xp_awarded': clientPreviewXp ?? 0,
      },
      'points': points.asMap().entries.map((entry) {
        final idx = entry.key;
        final p = entry.value;
        final ptTime =
            (timestamps != null && timestamps.length == points.length)
            ? timestamps[idx]
            : startTime.add(
                Duration(milliseconds: (idx * stepSeconds * 1000).round()),
              );
        final kin = kinematics[idx];
        return {
          'latitude': p.latitude,
          'longitude': p.longitude,
          'timestamp': ptTime.toUtc().toIso8601String(),
          'speed': double.parse(kin.speed.toStringAsFixed(2)),
          'heading': double.parse(kin.heading.toStringAsFixed(1)),
          'is_mocked': false,
        };
      }).toList(),
    };

    if (motionWindows != null && motionWindows.isNotEmpty) {
      payload['motion_windows'] = motionWindows.map((w) => w.toJson()).toList();
    }

    final body = jsonEncode(payload);

    final response = await _executeWithRetry(
      () => _httpClient.post(uri, headers: headers, body: body),
    );

    if (response.statusCode == 200 ||
        response.statusCode == 201 ||
        response.statusCode == 202) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    final errorBody = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: errorBody['error'] ?? 'SUBMIT_ERROR',
      message: errorBody['detail'] ?? 'Failed to submit run',
    );
  }

  RunnerProfile _parseRunnerProfile(Map<String, dynamic> data) {
    return RunnerProfile(
      id: data['id'] as String? ?? _firebaseService.currentUserId,
      runnerCode: data['runner_code'] as String? ?? '',
      username: data['username'] as String? ?? 'Runner',
      faction: FactionStanding.canonicalFaction(data['faction'] as String?),
      xp: (data['xp'] as num?)?.toInt() ?? 0,
      level: (data['level'] as num?)?.toInt() ?? 1,
      totalTerritoriesClaimed: (data['total_runs'] as num?)?.toInt() ?? 0,
      totalDistanceKm: 0.0,
    );
  }

  /// Fetches runner profile (GET /v1/me)
  Future<RunnerProfile> getMe() async {
    final uri = Uri.parse('$baseUrl/v1/me');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return _parseRunnerProfile(data);
    }

    final errorBody = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: errorBody['error'] ?? 'PROFILE_ERROR',
      message: errorBody['detail'] ?? 'Failed to fetch runner profile',
    );
  }

  /// Syncs the athlete's display name with the backend and retrieves their permanent Runner ID (PUT /v1/me)
  Future<RunnerProfile> updateMe({required String username}) async {
    final uri = Uri.parse('$baseUrl/v1/me');
    final headers = await _buildHeaders();
    final body = jsonEncode({'username': username});

    final response = await _executeWithRetry(
      () => _httpClient.put(uri, headers: headers, body: body),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return _parseRunnerProfile(data);
    }

    final errorBody = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: errorBody['error'] ?? 'PROFILE_UPDATE_ERROR',
      message: errorBody['detail'] ?? 'Failed to update runner profile',
    );
  }

  /// Fetches territories in visible map bounding box (GET /v1/territories)
  Future<List<Territory>> getTerritoriesInBBox({
    required double minLng,
    required double minLat,
    required double maxLng,
    required double maxLat,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/v1/territories?bbox=$minLng,$minLat,$maxLng,$maxLat',
    );
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final features = data['features'] as List<dynamic>? ?? [];

      final territories = <Territory>[];
      for (final f in features) {
        final feat = f as Map<String, dynamic>;
        final props = feat['properties'] as Map<String, dynamic>? ?? {};
        final geom = feat['geometry'] as Map<String, dynamic>?;

        final ownerId = props['owner_id'] as String? ?? 'unknown';
        final areaSqm = (props['area_sqm'] as num?)?.toDouble() ?? 0.0;
        final id = feat['id'] as String? ?? 'poly_${ownerId}_territory';

        List<List<LatLng>> multiPolys = [];
        if (geom != null && geom['coordinates'] is List) {
          final rawCoords = geom['coordinates'] as List<dynamic>;
          final geomType = geom['type'] as String?;
          final List<dynamic> outerRings = geomType == 'Polygon'
              ? (rawCoords.isNotEmpty ? [rawCoords.first] : const [])
              : rawCoords
                    .whereType<List<dynamic>>()
                    .where((poly) => poly.isNotEmpty)
                    .map((poly) => poly.first)
                    .toList();
          for (final ring in outerRings) {
            if (ring is List) {
              final ringPoints = <LatLng>[];
              for (final pt in ring) {
                if (pt is List && pt.length >= 2) {
                  ringPoints.add(
                    LatLng(
                      (pt[1] as num).toDouble(),
                      (pt[0] as num).toDouble(),
                    ),
                  );
                }
              }
              if (ringPoints.isNotEmpty) {
                multiPolys.add(ringPoints);
              }
            }
          }
        }

        final isSelf = ownerId == _firebaseService.currentUserId;
        final color = isSelf ? AppColors.accent : AppColors.rival;
        final double? strength = (props['strength'] as num?)?.toDouble();
        final DateTime? lastDefendedAt = props['last_defended_at'] != null
            ? DateTime.tryParse(props['last_defended_at'].toString())
            : null;
        final DateTime? cooldownUntil = props['cooldown_until'] != null
            ? DateTime.tryParse(props['cooldown_until'].toString())
            : null;
        final DateTime capturedAt =
            (props['updated_at'] != null
                ? DateTime.tryParse(props['updated_at'].toString())
                : null) ??
            lastDefendedAt ??
            DateTime.now();

        territories.add(
          Territory(
            id: id,
            ownerId: ownerId,
            polygon: multiPolys.isNotEmpty ? multiPolys.first : [],
            polygons: multiPolys,
            areaSqMeters: areaSqm,
            capturedAt: capturedAt,
            lastDefendedAt: lastDefendedAt,
            cooldownUntil: cooldownUntil,
            strength: strength,
            color: color,
          ),
        );
      }
      return territories;
    }

    final errorBody = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: errorBody['error'] ?? 'TERRITORY_ERROR',
      message: errorBody['detail'] ?? 'Failed to load territories',
    );
  }

  /// Fetches global leaderboard ranked by total captured territory area (GET /v1/leaderboard)
  Future<List<LeaderboardEntry>> getLeaderboard({
    int limit = 50,
    String? activityType,
  }) async {
    final queryParams = <String, String>{'limit': limit.toString()};
    if (activityType != null && activityType.isNotEmpty) {
      queryParams['activity_type'] = activityType;
    }
    final uri = Uri.parse('$baseUrl/v1/leaderboard')
        .replace(queryParameters: queryParams);
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final list = data['leaderboard'] as List<dynamic>? ?? [];
      return list
          .map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    final errorBody = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: errorBody['error'] ?? 'LEADERBOARD_ERROR',
      message: errorBody['detail'] ?? 'Failed to load leaderboard',
    );
  }

  /// Registers an FCM device registration token for push notifications (POST /v1/device-token)
  Future<void> registerDeviceToken(String token) async {
    final uri = Uri.parse('$baseUrl/v1/device-token');
    final headers = await _buildHeaders();
    final body = jsonEncode({'token': token});

    final response = await _executeWithRetry(
      () => _httpClient.post(uri, headers: headers, body: body),
      maxRetries: 2,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    final errorBody = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: errorBody['error'] ?? 'DEVICE_TOKEN_ERROR',
      message: errorBody['detail'] ?? 'Failed to register device token',
    );
  }

  /// Fetches active weekly league standing and tier thresholds (GET /v1/league/current)
  Future<LeagueStanding> getCurrentLeague({String? activityType}) async {
    var uri = Uri.parse('$baseUrl/v1/league/current');
    if (activityType != null && activityType.isNotEmpty) {
      uri = uri.replace(queryParameters: {'activity_type': activityType});
    }
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
      maxRetries: 2,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return LeagueStanding.fromJson(data);
    }

    final errorBody = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: errorBody['error'] ?? 'LEAGUE_ERROR',
      message: errorBody['detail'] ?? 'Failed to load weekly league standings',
    );
  }

  /// Requests post-run coaching insight from backend Gemini proxy (POST /v1/runs/{id}/coach)
  Future<Map<String, dynamic>> getRunCoachInsight({
    required String runId,
    required double distanceKm,
    required int durationSeconds,
    int? territoriesClaimed,
    int? hexesClaimed,
    String? currentPace,
    int? level,
    int? streakDays,
    double? totalDistanceKm,
  }) async {
    final int effectiveTerritories = territoriesClaimed ?? hexesClaimed ?? 0;
    final uri = Uri.parse('$baseUrl/v1/runs/$runId/coach');
    final headers = await _buildHeaders();
    final body = jsonEncode({
      'distance_km': distanceKm,
      'duration_seconds': durationSeconds,
      'territories_claimed': effectiveTerritories,
      'zones_claimed': effectiveTerritories,
      'hexes_claimed': effectiveTerritories,
      'current_pace': currentPace ?? '',
      'level': level ?? 1,
      'streak_days': streakDays ?? 0,
      'total_distance_km': totalDistanceKm ?? 0.0,
    });

    final response = await _executeWithRetry(
      () => _httpClient.post(uri, headers: headers, body: body),
      maxRetries: 0,
      timeout: const Duration(seconds: 12),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    final errorBody = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: errorBody['error'] ?? 'COACH_ERROR',
      message: errorBody['detail'] ?? 'Failed to get coach insight',
    );
  }

  Map<String, dynamic> _parseError(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } catch (e) {
      AppLogger.debug(
        'Error response body is not JSON ($e): $body',
        tag: 'ApiClient',
      );
      return {'error': 'UNKNOWN', 'detail': body};
    }
  }

  /// Fetches global turf war standings aggregated by faction (GET /v1/factions/standings)
  Future<FactionStandingsResponse?> getFactionStandings() async {
    final uri = Uri.parse('$baseUrl/v1/factions/standings');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return FactionStandingsResponse.fromJson(data);
    }
    return null;
  }

  /// Updates user's chosen athletic faction (PUT /v1/me/faction)
  Future<bool> updateUserFaction(String faction) async {
    final uri = Uri.parse('$baseUrl/v1/me/faction');
    final headers = await _buildHeaders();
    final body = jsonEncode({'faction': faction});

    final response = await _executeWithRetry(
      () => _httpClient.put(uri, headers: headers, body: body),
    );

    if (response.statusCode == 200) {
      return true;
    }

    final errorBody = _parseError(response.body);
    final detail = errorBody['detail'] as String?;
    final errCode = errorBody['error'] as String?;
    throw ApiException(
      statusCode: response.statusCode,
      code: (errCode != null && errCode.isNotEmpty) ? errCode : 'UNKNOWN',
      message: (detail != null && detail.isNotEmpty) ? detail : '',
    );
  }

  /// Fetches confirmed friends list (GET /v1/friends)
  Future<List<FriendUser>> getFriends() async {
    final uri = Uri.parse('$baseUrl/v1/friends');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data
          .map((e) => FriendUser.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw http.ClientException('HTTP ${response.statusCode}: ${response.body}');
  }

  /// Fetches pending friend requests (GET /v1/friends/requests)
  Future<List<FriendRequestDetail>> getFriendRequests() async {
    final uri = Uri.parse('$baseUrl/v1/friends/requests');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data
          .map((e) => FriendRequestDetail.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw http.ClientException('HTTP ${response.statusCode}: ${response.body}');
  }

  /// Searches runners by Unique Runner ID or Name (GET /v1/users/search)
  Future<List<RunnerSearchResult>> searchUsers(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    final uri = Uri.parse(
      '$baseUrl/v1/users/search?q=${Uri.encodeQueryComponent(trimmed)}',
    );
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data
          .map((e) => RunnerSearchResult.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw http.ClientException('HTTP ${response.statusCode}: ${response.body}');
  }

  /// Sends a friend request to a target runner (POST /v1/friends/request)
  Future<bool> sendFriendRequest(String targetUserId) async {
    final uri = Uri.parse('$baseUrl/v1/friends/request');
    final headers = await _buildHeaders();
    final body = jsonEncode({'target_user_id': targetUserId});

    final response = await _executeWithRetry(
      () => _httpClient.post(uri, headers: headers, body: body),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return true;
    }

    Map<String, dynamic>? data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>?;
    } catch (e) {
      AppLogger.debug(
        'Friend request response was not JSON: ${response.body}',
        tag: 'ApiClient',
      );
    }
    final errorMsg =
        data?['detail'] as String? ??
        data?['error'] as String? ??
        'Failed to send friend request';
    throw ApiException(
      statusCode: response.statusCode,
      code: data?['error'] as String? ?? 'FRIEND_REQUEST_ERROR',
      message: errorMsg,
    );
  }

  /// Responds to a friend request (PUT /v1/friends/request/{id})
  Future<bool> respondFriendRequest(String requestId, String action) async {
    final uri = Uri.parse('$baseUrl/v1/friends/request/$requestId');
    final headers = await _buildHeaders();
    final body = jsonEncode({'action': action});

    final response = await _executeWithRetry(
      () => _httpClient.put(uri, headers: headers, body: body),
    );

    return response.statusCode == 200;
  }

  /// Fetches duels for the current user (GET /v1/duels)
  Future<List<Duel>> getDuels() async {
    final uri = Uri.parse('$baseUrl/v1/duels');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Duel.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw http.ClientException('HTTP ${response.statusCode}: ${response.body}');
  }

  /// Initiates a head-to-head duel (POST /v1/duels)
  Future<Duel?> createDuel({
    required String opponentId,
    required String targetType,
    required double targetValue,
    String activityType = 'running',
    int xpStake = 500,
  }) async {
    final uri = Uri.parse('$baseUrl/v1/duels');
    final headers = await _buildHeaders();
    final body = jsonEncode({
      'opponent_id': opponentId,
      'target_type': targetType,
      'target_value': targetValue,
      'activity_type': activityType,
      'xp_stake': xpStake,
    });

    final response = await _executeWithRetry(
      () => _httpClient.post(uri, headers: headers, body: body),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return Duel.fromJson(data);
    }
    final errBody = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: errBody['error'] as String? ?? 'DUEL_ERROR',
      message: errBody['detail'] as String? ?? 'Failed to create duel',
    );
  }

  /// Accepts an incoming duel challenge (PUT /v1/duels/{id}/accept)
  Future<bool> acceptDuel(String duelId) async {
    final uri = Uri.parse('$baseUrl/v1/duels/$duelId/accept');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.put(uri, headers: headers),
    );

    return response.statusCode == 200;
  }

  /// Declines an incoming duel challenge (PUT /v1/duels/{id}/decline)
  Future<bool> declineDuel(String duelId) async {
    final uri = Uri.parse('$baseUrl/v1/duels/$duelId/decline');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.put(uri, headers: headers),
    );

    return response.statusCode == 200;
  }

  /// Fetches user privacy zones from server (GET /v1/me/privacy-zones)
  Future<List<PrivacyZone>> getPrivacyZones() async {
    final uri = Uri.parse('$baseUrl/v1/me/privacy-zones');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = jsonDecode(response.body);
      final list = data['privacy_zones'] as List<dynamic>? ?? [];
      return list
          .map((e) => PrivacyZone.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  /// Replaces user privacy zones on server (PUT /v1/me/privacy-zones)
  Future<bool> putPrivacyZones(List<PrivacyZone> zones) async {
    final uri = Uri.parse('$baseUrl/v1/me/privacy-zones');
    final headers = await _buildHeaders();
    final body = jsonEncode({
      'privacy_zones': zones.map((z) => z.toJson()).toList(),
    });

    final response = await _executeWithRetry(
      () => _httpClient.put(uri, headers: headers, body: body),
    );

    return response.statusCode == 200;
  }

  /// Fetches user settings (GET /v1/me/settings)
  Future<Map<String, dynamic>?> getSettings() async {
    final uri = Uri.parse('$baseUrl/v1/me/settings');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final errBody = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: errBody['error'] as String? ?? 'SETTINGS_ERROR',
      message: errBody['detail'] as String? ?? 'Failed to update settings',
    );
  }

  /// Updates user settings (PUT /v1/me/settings)
  Future<Map<String, dynamic>?> updateSettings(
    Map<String, dynamic> settings,
  ) async {
    final uri = Uri.parse('$baseUrl/v1/me/settings');
    final headers = await _buildHeaders();
    final body = jsonEncode(settings);

    final response = await _executeWithRetry(
      () => _httpClient.put(uri, headers: headers, body: body),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final errBody = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: errBody['error'] as String? ?? 'SETTINGS_ERROR',
      message: errBody['detail'] as String? ?? 'Failed to update settings',
    );
  }

  /// Permanently purges runner account and all server-persisted data (DELETE /v1/me)
  Future<bool> deleteAccount() async {
    final uri = Uri.parse('$baseUrl/v1/me');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.delete(uri, headers: headers),
    );

    return response.statusCode == 200 || response.statusCode == 204;
  }

  /// Fetches current season status, time remaining, runner and faction standings (GET /v1/seasons/current)
  Future<CurrentSeasonData?> getCurrentSeason() async {
    final uri = Uri.parse('$baseUrl/v1/seasons/current');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return CurrentSeasonData.fromJson(data);
    }
    return null;
  }

  /// Fetches current runner's crew, weekly members stats, and active goal (GET /v1/crews/my)
  Future<MyCrewData?> getMyCrew() async {
    final uri = Uri.parse('$baseUrl/v1/crews/my');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return MyCrewData.fromJson(data);
    }
    return null;
  }

  /// Creates a new runner crew (POST /v1/crews)
  Future<Crew?> createCrew(String name) async {
    final uri = Uri.parse('$baseUrl/v1/crews');
    final headers = await _buildHeaders();
    final body = jsonEncode({'name': name});

    final response = await _executeWithRetry(
      () => _httpClient.post(uri, headers: headers, body: body),
    );

    if (response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return Crew.fromJson(data);
    }
    final data = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: data['error'] as String? ?? 'CREATE_CREW_ERROR',
      message: data['detail'] as String? ?? 'Failed to create crew',
    );
  }

  /// Joins an existing runner crew with a join code (POST /v1/crews/join)
  Future<Crew?> joinCrew(String joinCode) async {
    final uri = Uri.parse('$baseUrl/v1/crews/join');
    final headers = await _buildHeaders();
    final body = jsonEncode({'join_code': joinCode});

    final response = await _executeWithRetry(
      () => _httpClient.post(uri, headers: headers, body: body),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return Crew.fromJson(data);
    }
    final data = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: data['error'] as String? ?? 'JOIN_CREW_ERROR',
      message: data['detail'] as String? ?? 'Failed to join crew',
    );
  }

  /// Sets the active weekly goal for a crew (POST /v1/crews/goals)
  Future<CrewGoal?> setCrewGoal(String goalType, double targetValue) async {
    final uri = Uri.parse('$baseUrl/v1/crews/goals');
    final headers = await _buildHeaders();
    final body = jsonEncode({
      'goal_type': goalType,
      'target_value': targetValue,
    });

    final response = await _executeWithRetry(
      () => _httpClient.post(uri, headers: headers, body: body),
    );

    if (response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return CrewGoal.fromJson(data);
    }
    final data = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: data['error'] as String? ?? 'SET_GOAL_ERROR',
      message: data['detail'] as String? ?? 'Failed to set crew goal',
    );
  }

  /// Fetches shared runs activity feed from accepted friends (GET /v1/feed)
  Future<List<FeedItem>> getActivityFeed({
    int limit = 20,
    int offset = 0,
  }) async {
    final uri = Uri.parse('$baseUrl/v1/feed?limit=$limit&offset=$offset');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final list = data['feed'] as List<dynamic>? ?? [];
      return list
          .map((e) => FeedItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  /// Sends a reaction / kudos on a shared friend's run (POST /v1/feed/{id}/kudos)
  Future<bool> sendKudos(String runId, String reaction) async {
    final uri = Uri.parse('$baseUrl/v1/feed/$runId/kudos');
    final headers = await _buildHeaders();
    final body = jsonEncode({'reaction': reaction});

    final response = await _executeWithRetry(
      () => _httpClient.post(uri, headers: headers, body: body),
    );

    return response.statusCode == 200;
  }

  /// Removes a reaction from a shared friend's run (DELETE /v1/feed/{id}/kudos)
  Future<bool> removeKudos(String runId) async {
    final uri = Uri.parse('$baseUrl/v1/feed/$runId/kudos');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.delete(uri, headers: headers),
    );

    return response.statusCode == 200;
  }

  /// Hides a specific shared run from the current user's activity feed (POST /v1/feed/{id}/hide)
  Future<bool> hidePost(String runId) async {
    final uri = Uri.parse('$baseUrl/v1/feed/$runId/hide');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.post(uri, headers: headers),
    );

    return response.statusCode == 200;
  }

  /// Blocks a user and dissolves any mutual friendship (POST /v1/moderation/block)
  Future<bool> blockUser(String userId) async {
    final uri = Uri.parse('$baseUrl/v1/moderation/block');
    final headers = await _buildHeaders();
    final body = jsonEncode({'user_id': userId});

    final response = await _executeWithRetry(
      () => _httpClient.post(uri, headers: headers, body: body),
    );

    return response.statusCode == 200;
  }

  /// Unblocks a user (DELETE /v1/moderation/block/{id})
  Future<bool> unblockUser(String userId) async {
    final uri = Uri.parse('$baseUrl/v1/moderation/block/$userId');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.delete(uri, headers: headers),
    );

    return response.statusCode == 200;
  }

  /// Submits a moderation report for inappropriate content or conduct (POST /v1/moderation/report)
  Future<bool> reportContent({
    required String reportedUserId,
    String? runId,
    required String reason,
    String details = '',
  }) async {
    final uri = Uri.parse('$baseUrl/v1/moderation/report');
    final headers = await _buildHeaders();
    final payload = <String, dynamic>{
      'reported_user_id': reportedUserId,
      'reason': reason,
      'details': details,
    };
    if (runId != null) {
      payload['run_id'] = runId;
    }
    final body = jsonEncode(payload);

    final response = await _executeWithRetry(
      () => _httpClient.post(uri, headers: headers, body: body),
    );

    return response.statusCode == 201;
  }

  /// Fetches recent completed runs for the authenticated runner (GET /v1/runs).
  Future<List<Map<String, dynamic>>> getRuns({int limit = 20}) async {
    final uri = Uri.parse('$baseUrl/v1/runs?limit=$limit');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.get(uri, headers: headers),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final runs = data['runs'] as List<dynamic>? ?? const [];
      return runs.whereType<Map<String, dynamic>>().toList();
    }

    final errorBody = _parseError(response.body);
    throw ApiException(
      statusCode: response.statusCode,
      code: errorBody['error'] ?? 'RUNS_FETCH_ERROR',
      message: errorBody['detail'] ?? 'Failed to fetch runs',
    );
  }

  /// Removes a mutual friend connection (DELETE /v1/friends/{friendId}).
  Future<bool> removeFriend(String friendId) async {
    final uri = Uri.parse('$baseUrl/v1/friends/$friendId');
    final headers = await _buildHeaders();

    final response = await _executeWithRetry(
      () => _httpClient.delete(uri, headers: headers),
    );

    return response.statusCode == 200;
  }
}
