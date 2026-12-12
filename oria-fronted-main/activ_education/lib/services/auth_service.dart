import '../models/models.dart';
import '../widgets/common_widgets.dart';
import 'base_service.dart';

class AuthService extends BaseService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  /// JWT Login
  Future<TokenResponse> login(String email, String password) async {
    final body = LoginRequest(email: email, motDePasse: password);
    final res = await dio.post('/api/v1/auth/login', data: body.toJson());
    return TokenResponse.fromJson(res.data);
  }

  /// Get current user profile (JWT required)
  Future<Map<String, dynamic>> getMe() async {
    final res = await dioGet('/api/v1/auth/me');
    return (res.data as Map<String, dynamic>?) ?? {};
  }

  Future<void> changePassword(
      String currentPassword, String newPassword) async {
    await dio.post('/api/v1/auth/change-password', data: {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
  }

  /// Save JWT access token
  Future<void> saveToken(String token) async {
    await BaseService.writeSecure('auth_token', token);
    BaseService.cachedAccessToken = token;
  }

  /// Save refresh token
  Future<void> saveRefreshToken(String token) async {
    await BaseService.writeSecure('refresh_token', token);
    BaseService.cachedRefreshToken = token;
  }

  // TOTP / 2FA
  Future<Map<String, dynamic>> generateTotp() async {
    final res = await dio.post('/api/v1/auth/2fa/generate');
    return (res.data as Map<String, dynamic>?) ?? {};
  }

  Future<bool> verifyTotp(int code) async {
    final res = await dio.post('/api/v1/auth/2fa/verify', data: {'code': code});
    return res.data['success'] ?? false;
  }

  Future<void> disableTotp() async {
    await dio.post('/api/v1/auth/2fa/disable');
  }

  Future<bool> getTotpStatus() async {
    final res = await dio.get('/api/v1/auth/2fa/status');
    return res.data['enabled'] ?? false;
  }

  Future<TokenResponse> validateTotpLogin(
      String challengeToken, int code) async {
    final res = await dio.post('/api/v1/auth/2fa/validate', data: {
      'challengeToken': challengeToken,
      'code': code,
    });
    return TokenResponse.fromJson(res.data);
  }

  Future<void> saveUserData({
    required String trackingId,
    required String role,
    String? nom,
    String? prenom,
    String? email,
    String? niveauEtude,
    String? filiere,
    String? metierSouhaite,
    String? etablissementActuel,
    String? photoUrl,
  }) async {
    await BaseService.writeSecure('user_tracking_id', trackingId);
    await BaseService.writeSecure('user_role', role);
    if (nom != null) await BaseService.writeSecure('user_nom', nom);
    if (prenom != null) await BaseService.writeSecure('user_prenom', prenom);
    if (email != null) await BaseService.writeSecure('user_email', email);
    if (niveauEtude != null) {
      await BaseService.writeSecure('user_niveau_etude', niveauEtude);
    }
    if (filiere != null) await BaseService.writeSecure('user_filiere', filiere);
    if (metierSouhaite != null) {
      await BaseService.writeSecure('user_metier_souhaite', metierSouhaite);
    }
    if (etablissementActuel != null) {
      await BaseService.writeSecure(
          'user_etablissement_actuel', etablissementActuel);
    }
    if (photoUrl != null) {
      await BaseService.writeSecure('user_photo_url', photoUrl);
    }
    BaseService.cachedTrackingId = trackingId;
    BaseService.cachedUserRole = role;
  }

  Future<void> saveEleveProfile(EleveResponse eleve) async {
    await saveUserData(
      trackingId: eleve.trackingId,
      role: 'ELEVE',
      nom: eleve.nom,
      prenom: eleve.prenom,
      email: eleve.email,
      niveauEtude: eleve.niveauEtude,
      filiere: eleve.filiere,
      metierSouhaite: eleve.metierSouhaite,
      etablissementActuel: eleve.etablissementActuel,
      photoUrl: eleve.photoUrl,
    );
  }

  Future<void> logout() async {
    try {
      await dio.post('/api/v1/auth/logout');
    } catch (_) {}
    BaseService.clearCache();
    BaseService.clearUserCache();
    await BaseService.deleteAllSecure();
    _nomCache.clear();
    AuthImage.clearTokenCache();
  }

  Future<void> logoutAll() async {
    try {
      await dio.post('/api/v1/auth/logout-all');
    } catch (_) {}
    BaseService.clearCache();
    BaseService.clearUserCache();
    await BaseService.deleteAllSecure();
    _nomCache.clear();
    AuthImage.clearTokenCache();
  }

  // Forgot Password & OTP
  Future<void> forgotPassword(String email) async {
    await dio.post('/api/v1/auth/forgot-password', data: {'email': email});
  }

  Future<Map<String, dynamic>> verifyOtp(String email, String code) async {
    final res = await dio.post('/api/v1/auth/otp/verify', data: {
      'email': email,
      'code': code,
    });
    return (res.data as Map<String, dynamic>?) ?? {};
  }

  Future<void> resetPassword(
      String email, String resetToken, String newPassword) async {
    await dio.post('/api/v1/auth/reset-password', data: {
      'email': email,
      'resetToken': resetToken,
      'nouveauMotDePasse': newPassword,
    });
  }

  // Registration (public endpoints)
  Future<EleveResponse> inscrireEleve(EleveRequest request) async {
    final res = await dio.post('/api/v1/eleves', data: request.toJson());
    return EleveResponse.fromJson(res.data);
  }

  Future<ParentResponse> inscrireParent(ParentRequest request) async {
    final res = await dio.post('/api/v1/parents', data: request.toJson());
    return ParentResponse.fromJson(res.data);
  }

  Future<ConseillerResponse> inscrireConseiller(
      ConseillerRequest request) async {
    final res = await dio.post('/api/v1/conseillers', data: request.toJson());
    return ConseillerResponse.fromJson(res.data);
  }

  Future<AdministrateurResponse> creerAdministrateur(
      AdministrateurRequest request) async {
    final res =
        await dio.post('/api/v1/administrateurs', data: request.toJson());
    return AdministrateurResponse.fromJson(res.data);
  }

  // User lookup
  Future<EleveResponse> getEleve(String trackingId) async {
    final res = await dioGet('/api/v1/eleves/$trackingId');
    return EleveResponse.fromJson(res.data);
  }

  Future<ConseillerResponse> getConseiller(String trackingId) async {
    final res = await dioGet('/api/v1/conseillers/$trackingId');
    return ConseillerResponse.fromJson(res.data);
  }

  Future<ParentResponse> getParent(String trackingId) async {
    final res = await dioGet('/api/v1/parents/$trackingId');
    return ParentResponse.fromJson(res.data);
  }

  Future<AdministrateurResponse> getAdministrateur(String trackingId) async {
    final res = await dioGet('/api/v1/administrateurs/$trackingId');
    return AdministrateurResponse.fromJson(res.data);
  }

  Future<PageResponse<AdministrateurResponse>> listerAdmins(
      {int page = 0, int size = 10}) async {
    final res = await dioGet('/api/v1/administrateurs',
        queryParameters: {'page': page, 'size': size});
    return PageResponse.fromJson(
        res.data, (json) => AdministrateurResponse.fromJson(json));
  }

  static final Map<String, Map<String, String>> _nomCache = {};
  static const int _nomCacheMax = 50;

  Future<Map<String, String>> getUtilisateurNom(String trackingId) async {
    if (_nomCache.containsKey(trackingId)) return _nomCache[trackingId]!;
    try {
      final conseiller = await getConseiller(trackingId);
      final result = {
        'nom': conseiller.nom,
        'prenom': conseiller.prenom,
        'type': 'conseiller'
      };
      _setCache(trackingId, result);
      return result;
    } catch (_) {
      try {
        final eleve = await getEleve(trackingId);
        final result = {
          'nom': eleve.nom,
          'prenom': eleve.prenom,
          'type': 'eleve'
        };
        _setCache(trackingId, result);
        return result;
      } catch (_) {
        final short =
            trackingId.length >= 8 ? trackingId.substring(0, 8) : trackingId;
        final result = {'nom': short, 'prenom': 'Élève', 'type': 'inconnu'};
        _setCache(trackingId, result);
        return result;
      }
    }
  }

  void _setCache(String key, Map<String, String> value) {
    if (_nomCache.length >= _nomCacheMax) {
      _nomCache.remove(_nomCache.keys.first);
    }
    _nomCache[key] = value;
  }

  Future<List<ConseillerResponse>> getConseillers(
      {int page = 0, int size = 100}) async {
    final res = await dioGet('/api/v1/conseillers',
        queryParameters: {'page': page, 'size': size});
    final pageResponse = PageResponse.fromJson(
        res.data, (json) => ConseillerResponse.fromJson(json));
    return pageResponse.content;
  }
}
