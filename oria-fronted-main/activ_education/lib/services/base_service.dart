import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CacheEntry {
  final dynamic data;
  final DateTime expiresAt;
  _CacheEntry(this.data, this.expiresAt);
}

abstract class BaseService {
  static final Dio _dio = _initDio();
  static FlutterSecureStorage? _storage;
  static FlutterSecureStorage? get secureStorageOrNull {
    if (_storage == null) {
      try {
        _storage = const FlutterSecureStorage();
      } catch (_) {
        return null;
      }
    }
    return _storage;
  }

  static final Map<String, String> _memoryStorage = {};
  static Completer<bool>? _refreshCompleter;
  static String? cachedRefreshToken;
  static final Map<String, _CacheEntry> _cache = {};
  static const Duration _cacheTtl = Duration(minutes: 5);

  static dynamic _cachedGet(String url, {Map<String, dynamic>? params}) {
    final key = _cacheKey(url, params);
    final entry = _cache[key];
    if (entry != null && entry.expiresAt.isAfter(DateTime.now())) {
      return entry.data;
    }
    return null;
  }

  static void _setCache(String url, dynamic data,
      {Map<String, dynamic>? params}) {
    final key = _cacheKey(url, params);
    _cache[key] = _CacheEntry(data, DateTime.now().add(_cacheTtl));
    if (_cache.length > 100) {
      _cache.remove(_cache.keys.first);
    }
  }

  static void clearCache() => _cache.clear();

  static String _cacheKey(String url, Map<String, dynamic>? params) {
    if (params == null || params.isEmpty) return url;
    final sorted = params.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return '$url?${sorted.map((e) => '${e.key}=${e.value}').join('&')}';
  }

  static Future<String?> readSecure(String key) async {
    final s = secureStorageOrNull;
    if (s != null) {
      try {
        return await s.read(key: key);
      } catch (_) {}
    }
    if (kIsWeb) {
      try {
        // Pour le Web, on utilise un stockage plus sécurisé ou on recommande l'usage de cookies HttpOnly
        // Ici, on conserve SharedPreferences mais on marque l'avertissement de sécurité
        final prefs = await SharedPreferences.getInstance();
        return prefs.getString(key);
      } catch (_) {}
    }
    return _memoryStorage[key];
  }

  static Future<void> writeSecure(String key, String value) async {
    final s = secureStorageOrNull;
    if (s != null) {
      try {
        await s.write(key: key, value: value);
      } catch (_) {}
    }
    if (kIsWeb) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(key, value);
      } catch (_) {}
    }
    _memoryStorage[key] = value;
  }

  static Future<void> deleteAllSecure() async {
    final s = secureStorageOrNull;
    if (s != null) {
      try {
        await s.deleteAll();
      } catch (_) {}
    }
    if (kIsWeb) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
      } catch (_) {}
    }
    _memoryStorage.clear();
  }

  static Future<String?> getRefreshToken() async {
    if (cachedRefreshToken != null) return cachedRefreshToken;
    cachedRefreshToken = await readSecure('refresh_token');
    return cachedRefreshToken;
  }

  Future<Response> dioGet(String url,
      {Map<String, dynamic>? queryParameters, bool useCache = true}) async {
    if (useCache) {
      final cached = _cachedGet(url, params: queryParameters);
      if (cached != null) return cached;
    }
    final response = await dio.get(url, queryParameters: queryParameters);
    if (useCache) _setCache(url, response, params: queryParameters);
    return response;
  }

  static String get apiBaseUrl {
    const override = String.fromEnvironment('API_BASE_URL');
    // Le compose local ORIA expose le backend sur 8085. Les builds distants
    // peuvent fournir leur propre adresse avec --dart-define=API_BASE_URL=...
    return override.isNotEmpty ? override : 'http://localhost:8085';
  }

  static Dio _initDio() {
    final baseUrl = apiBaseUrl;

    final dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      // Fail promptly when the API host is unreachable; keep receive timeout
      // longer because some AI endpoints can take time to produce a response.
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 120),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final path = options.path;
        if (path.endsWith('/auth/login') || path.endsWith('/auth/refresh')) {
          handler.next(options);
          return;
        }
        final token =
            BaseService.cachedAccessToken ?? await readSecure('auth_token');
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final requestUrl = error.requestOptions.path;
        final retryFlag = error.requestOptions.headers['X-Retry-After-Refresh'];

        if (error.response?.statusCode == 401 && retryFlag != 'true') {
          debugPrint('401 received');
          if (requestUrl.endsWith('/api/v1/auth/login') ||
              requestUrl.endsWith('/api/v1/auth/refresh')) {
            await deleteAllSecure();
            BaseService.clearUserCache();
            return handler.next(error);
          }

          final refreshed = await _refreshWithLock();
          if (!refreshed) {
            await deleteAllSecure();
            BaseService.clearUserCache();
            return handler.next(error);
          }

          final token =
              BaseService.cachedAccessToken ?? await readSecure('auth_token');
          if (token == null || token.isEmpty) {
            await deleteAllSecure();
            BaseService.clearUserCache();
            return handler.next(error);
          }

          final opts = error.requestOptions;
          opts.headers['Authorization'] = 'Bearer $token';
          opts.headers['X-Retry-After-Refresh'] = 'true';

          // Retrying request after token refresh

          try {
            final retryResponse = await _dio.fetch(opts);
            if (retryResponse.statusCode != null &&
                retryResponse.statusCode! >= 200 &&
                retryResponse.statusCode! < 300) {
              return handler.resolve(retryResponse);
            }
            return handler.next(error);
          } catch (_) {
            return handler.next(error);
          }
        }
        handler.next(error);
      },
    ));

    return dio;
  }

  static Future<bool> _refreshWithLock() async {
    if (_refreshCompleter != null) return _refreshCompleter!.future;
    _refreshCompleter = Completer<bool>();
    try {
      final result = await _tryRefreshToken();
      _refreshCompleter!.complete(result);
      return result;
    } catch (_) {
      _refreshCompleter!.complete(false);
      return false;
    } finally {
      _refreshCompleter = null;
    }
  }

  static Future<bool> _tryRefreshToken() async {
    try {
      final refreshToken = await getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        return false;
      }
      final baseUrl = apiBaseUrl;
      final response = await Dio().post(
        '$baseUrl/api/v1/auth/refresh',
        data: {'refreshToken': refreshToken},
        options: Options(validateStatus: (_) => true),
      );
      // Token response logged only in debug builds, redacted in release
      if (response.statusCode != 200) {
        return false;
      }
      final data = (response.data as Map<String, dynamic>?) ?? {};
      final newAccess = data['accessToken'] as String?;
      final newRefresh = data['refreshToken'] as String?;
      if (newAccess != null && newAccess.isNotEmpty) {
        await writeSecure('auth_token', newAccess);
        cachedAccessToken = newAccess;
        if (newRefresh != null && newRefresh.isNotEmpty) {
          await writeSecure('refresh_token', newRefresh);
          cachedRefreshToken = newRefresh;
        }
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Dio get dio => _dio;

  String handleError(dynamic e) {
    if (e is DioException) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return "Le serveur met trop de temps à répondre.";
      }
      if (e.type == DioExceptionType.connectionError) {
        return "Impossible de se connecter au serveur. Vérifiez votre connexion.";
      }
      if (e.response?.statusCode == 401) {
        return "Votre session a expiré. Veuillez vous reconnecter.";
      }
      if (e.response?.statusCode == 403) {
        return "Vous n'avez pas accès à cette ressource.";
      }
      if (e.response?.statusCode == 429) {
        return "Le serveur est très sollicité. Réessaie dans une minute.";
      }
      if (e.response != null) {
        final data = e.response?.data;
        if (data is Map && data.containsKey('message')) {
          return data['message'];
        }
        return "Erreur serveur : ${e.response?.statusCode}";
      }
    }
    if (e is StateError) return e.message;
    if (e is FormatException) {
      return "La réponse du serveur n'a pas le format attendu. Réessaie plus tard.";
    }
    return "Une erreur inattendue est survenue.";
  }

  static String? cachedTrackingId;
  static String? cachedUserRole;
  static String? cachedAccessToken;

  Future<String?> getTrackingId() async {
    if (cachedTrackingId != null) return cachedTrackingId;
    cachedTrackingId = await readSecure('user_tracking_id');
    return cachedTrackingId;
  }

  Future<String?> getUserRole() async {
    if (cachedUserRole != null) return cachedUserRole;
    cachedUserRole = await readSecure('user_role');
    return cachedUserRole;
  }

  Future<String?> getAccessToken() async {
    if (cachedAccessToken != null) return cachedAccessToken;
    cachedAccessToken = await readSecure('auth_token');
    return cachedAccessToken;
  }

  static void clearUserCache() {
    cachedTrackingId = null;
    cachedUserRole = null;
    cachedAccessToken = null;
    cachedRefreshToken = null;
  }
}
