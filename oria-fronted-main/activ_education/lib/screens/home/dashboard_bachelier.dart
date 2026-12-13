// lib/screens/home/dashboard_bachelier.dart
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/journey_ui.dart';
import '../../theme/app_routes.dart';
import '../../services/api_service.dart';
import '../../services/base_service.dart';
import '../../models/models.dart';
import '../../widgets/skeleton_widget.dart';
import '../../widgets/oria_proactive_banner.dart';
import '../../utils/image_utils.dart';
import '../../utils/profile_completion.dart';
import '../explorer/fiche_detail_screen.dart';
import '../documents/documents_screen.dart';

class DashboardBachelier extends StatefulWidget {
  final String? typeApprenant;
  const DashboardBachelier({super.key, this.typeApprenant});

  @override
  State<DashboardBachelier> createState() => _DashboardBachelierState();
}

class _DashboardBachelierState extends State<DashboardBachelier>
    with RouteAware {
  final _api = ApiService();

  String? _userTrackingId;
  String? _userName;
  int _unreadMessagesCount = 0;
  int _unreadNotificationsCount = 0;
  ResultatDiagnosticResponse? _dernierResultat;
  EleveResponse? _userProfile;
  Map<String, dynamic>? _suiviLycee;
  String? _iaRecommandation;
  double _profilCompletion = 0;
  bool _hasNotes = false;
  bool _profileLoaded = false;
  bool _establishmentsUnavailable = false;
  bool _suiviUnavailable = false;
  List<FicheEtablissementResponse> _etablissements = const [];

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppRoutes.routeObserver.subscribe(this, ModalRoute.of(context)!);
  }

  @override
  void dispose() {
    AppRoutes.routeObserver.unsubscribe(this);
    super.dispose();
  }

  DateTime _lastLoad = DateTime(2000);

  @override
  void didPopNext() {
    if (DateTime.now().difference(_lastLoad).inSeconds > 30) {
      _loadDashboardData();
    }
  }

  @override
  void didPush() {
    // initState already starts the initial request; don't duplicate the full
    // dashboard batch when the route observer reports the first push.
  }

  Future<void> _loadDashboardData({bool showLoading = true}) async {
    try {
      if (showLoading && mounted) setState(() => _isLoading = true);
      _userTrackingId = await _api.getTrackingId();
      if (_userTrackingId == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }
      final id = _userTrackingId!;

      // Prénom garanti : 1) stockage local (écrit à la connexion),
      // 2) /auth/me (tous types de comptes), 3) profil élève.
      try {
        final stored = await BaseService.readSecure('user_prenom');
        if (stored != null && stored.trim().isNotEmpty) {
          _userName = stored.trim();
        }
      } catch (_) {}
      if (_userName == null) {
        try {
          final me = await _api.auth.getMe();
          final prenom = (me['prenom'] as String?)?.trim();
          if (prenom != null && prenom.isNotEmpty) {
            _userName = prenom;
            await BaseService.writeSecure('user_prenom', prenom);
          }
        } catch (_) {}
      }

      try {
        final p = await _api.getEleve(id);
        _userProfile = p;
        if (p.prenom.isNotEmpty) _userName = p.prenom;
      } catch (_) {
        _userName ??= 'Invité';
      }
      _profileLoaded = _userProfile != null;

      await Future.wait([
        _api.getMessagesNonLus(id).then((c) {
          _unreadMessagesCount = c;
        }).catchError((_) {}),
        _api.interaction.getNotificationsNonLusCount(id).then((c) {
          _unreadNotificationsCount = c;
        }).catchError((_) {}),
        _api.getResultatsEleve(id, page: 0, size: 1).then((page) {
          if (page.content.isNotEmpty) {
            _dernierResultat = page.content.first;
          }
        }).catchError((_) {}),
        _api.prediction.getMoyennesGenerales(id).then((notes) {
          _hasNotes = notes.isNotEmpty;
        }).catchError((_) {}),
        _api.explorer
            .listerEtablissements(page: 0, size: 1000, useCache: false)
            .then((page) {
          _etablissements = page.content;
          _establishmentsUnavailable = false;
        }).catchError((_) {
          _establishmentsUnavailable = true;
        }),
        _api.dio
            .get<Map<String, dynamic>>('/api/v1/eleves/$id/suivi')
            .then((response) {
          _suiviLycee = response.data;
          _suiviUnavailable = false;
        }).catchError((_) {
          _suiviUnavailable = true;
        }),
        _api.getRecommandationIA(id).then((recommendation) {
          _iaRecommandation = recommendation;
        }),
      ]);

      _iaRecommandation ??= _dernierResultat?.recommandation;

      _profilCompletion = calculateProfileCompletion(
        telephone: _userProfile?.telephone,
        etablissementActuel: _userProfile?.etablissementActuel,
        filiere: _userProfile?.filiere,
        matieresPreferees: _userProfile?.matieresPreferees,
        hasNotes: _hasNotes,
        hasDiagnostic: _dernierResultat != null,
      );

      _lastLoad = DateTime.now();
      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('Erreur chargement dashboard: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: journeyBackground,
      body: SafeArea(
        child: _isLoading
            ? const SkeletonDashboard()
            : RefreshIndicator(
                onRefresh: () => _loadDashboardData(showLoading: false),
                color: AppColors.primary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 880),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeader(),
                          const SizedBox(height: 12),
                          _buildOrientationCard(),
                          const SizedBox(height: 24),
                          const JourneyHeading('Raccourcis'),
                          const SizedBox(height: 10),
                          _buildQuickServices(),
                          const SizedBox(height: 22),
                          _buildProfileProgress(),
                          const SizedBox(height: 22),
                          _buildSuiviProgress(),
                          const SizedBox(height: 22),
                          if (_iaRecommandation != null &&
                              _iaRecommandation!.trim().isNotEmpty) ...[
                            _buildIaRecommandation(),
                            const SizedBox(height: 20),
                          ],
                          if (_userTrackingId != null) ...[
                            OriaProactiveBanner(
                                studentTrackingId: _userTrackingId!),
                            const SizedBox(height: 20),
                          ],
                          _buildEstablishmentCarousel(),
                          const SizedBox(height: 20),
                          _buildExplorerCta(),
                          const SizedBox(height: 20),
                          _buildHelpSection(),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHeader() {
    final prenom = (_userProfile?.prenom.isNotEmpty ?? false)
        ? _userProfile!.prenom
        : (_userName ?? '');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.backgroundGrey,
                  image: _userProfile?.photoUrl != null &&
                          resolveImageUrl(_userProfile!.photoUrl) != null
                      ? DecorationImage(
                          image: NetworkImage(
                              resolveImageUrl(_userProfile!.photoUrl)!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: _userProfile?.photoUrl == null
                    ? Center(
                        child: prenom.isNotEmpty
                            ? Text(
                                prenom[0].toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            : ClipOval(
                                child: Image.asset(
                                  'assets/images/logo2.jpeg',
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                ),
                              ),
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        prenom.isNotEmpty ? 'Salut, $prenom !' : 'Salut !',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                          fontFamily: 'Inter',
                          height: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.waving_hand_rounded,
                        size: 18, color: AppColors.accent),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  'Ton espace d’orientation',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMedium,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.notifications),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.cardBorder),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 6),
                    ],
                  ),
                  child: const Center(
                    child: Icon(Icons.notifications_none_rounded,
                        size: 20, color: AppColors.textDark),
                  ),
                ),
              ),
              if (_unreadNotificationsCount > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileProgress() {
    final pct = _profilCompletion.round();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.track_changes_rounded,
              size: 22, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _profileLoaded
                  ? 'Profil complété à $pct%'
                  : 'Progression du profil indisponible',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark),
            ),
          ),
          const SizedBox(width: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 96,
              height: 8,
              child: LinearProgressIndicator(
                value: _profileLoaded ? _profilCompletion / 100 : null,
                backgroundColor: Colors.grey[200],
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.primary),
                minHeight: 8,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuiviProgress() {
    final suivi = _suiviLycee;
    if (suivi == null) {
      if (!_suiviUnavailable) return const SizedBox.shrink();
      return _ProgressNotice(
        title: 'Suivi momentanément indisponible',
        message: 'Tes données sont conservées. Réessaie de les charger.',
        onRetry: () => _loadDashboardData(showLoading: false),
      );
    }

    final actions =
        (suivi['actions'] as List? ?? const []).whereType<Map>().toList();
    final completed =
        actions.where((action) => action['terminee'] == true).length;
    final total = actions.length;
    final activeDays = (suivi['joursActifs'] as num?)?.toInt() ?? 0;
    final level = (suivi['niveau'] as String?)?.trim();
    final objective = (suivi['objectif'] as String?)?.trim();

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.pushNamed(context, AppRoutes.suiviLycee),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.route_rounded, color: AppColors.primary),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text('Ma progression scolaire',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ),
                Text('$completed/$total aujourd’hui',
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12)),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : completed / total,
                minHeight: 8,
                backgroundColor: const Color(0xFFE9EDFA),
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              [
                if (level != null && level.isNotEmpty) level,
                if (objective != null && objective.isNotEmpty)
                  'Objectif : $objective',
                '$activeDays jour${activeDays > 1 ? 's' : ''} actif${activeDays > 1 ? 's' : ''}',
              ].join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textMedium, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIaRecommandation() {
    final recommendation = _iaRecommandation!.trim();
    final preview = recommendation.length > 150
        ? '${recommendation.substring(0, 150)}…'
        : recommendation;
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => Navigator.pushNamed(context, AppRoutes.recommandationIA),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF303EAA), Color(0xFF6157C8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text('Ma recommandation ORIA',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 10),
            Text(preview,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, height: 1.4)),
            const SizedBox(height: 12),
            const Text('Voir ma recommandation  →',
                style: TextStyle(
                    color: Color(0xFFDDE3FF), fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickServices() {
    // Couleurs Tailwind (blue/orange/green/pink-100) du design.
    final services = <_QuickService>[
      _QuickService(
        icon: Icons.chat_bubble_rounded,
        iconColor: const Color(0xFF2563EB),
        label: 'Chat avec ORIA',
        color: const Color(0xFFDBEAFE),
        badge: _unreadMessagesCount,
        onTap: () => Navigator.pushNamed(context, AppRoutes.oria),
      ),
      _QuickService(
        icon: Icons.description_rounded,
        iconColor: const Color(0xFFEA580C),
        label: 'Mes Documents',
        color: const Color(0xFFFFEDD5),
        onTap: () {
          final id = _userTrackingId;
          if (id == null) return;
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => DocumentsScreen(trackingId: id)),
          );
        },
      ),
      _QuickService(
        icon: Icons.calendar_month_rounded,
        iconColor: const Color(0xFF16A34A),
        label: 'Calendrier',
        color: const Color(0xFFDCFCE7),
        onTap: () => Navigator.pushNamed(context, AppRoutes.rdvList),
      ),
      _QuickService(
        icon: Icons.star_rounded,
        iconColor: const Color(0xFFDB2777),
        label: 'Favoris',
        color: const Color(0xFFFCE7F3),
        onTap: () => Navigator.pushNamed(context, AppRoutes.favorites),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: constraints.maxWidth >= 600 ? 4 : 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 112,
        ),
        itemCount: services.length,
        itemBuilder: (context, index) {
          final s = services[index];
          return GestureDetector(
            onTap: s.onTap,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.cardBorder),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2)),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: s.color,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Icon(s.icon, color: s.iconColor, size: 26),
                      ),
                      if (s.badge > 0)
                        Positioned(
                          top: -4,
                          right: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: Colors.white, width: 1.5),
                            ),
                            child: Text(
                              s.badge > 9 ? '9+' : '${s.badge}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.label,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrientationCard() {
    return LayoutBuilder(builder: (context, constraints) {
      final photoWidth =
          (constraints.maxWidth * 0.30).clamp(88.0, 208.0).toDouble();
      return Container(
        decoration: BoxDecoration(
          color: journeyIndigo,
          borderRadius: BorderRadius.circular(28),
          gradient:
              const LinearGradient(colors: [journeyIndigo, Color(0xFF3548BE)]),
        ),
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mon suivi ORIA',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Tes actions et tes progrès, de la seconde au bac.',
                      style: TextStyle(
                          color: Color(0xFFE4E9FF), fontSize: 14, height: 1.35),
                    ),
                    const SizedBox(height: 15),
                    FilledButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.suiviLycee),
                      style: FilledButton.styleFrom(
                          backgroundColor: journeyMint,
                          foregroundColor: journeyInk),
                      child: const Text('Ouvrir mon suivi'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: Image.asset(
                'assets/images/oria-suivi-hero.webp',
                width: photoWidth,
                height: photoWidth + 10,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, error, stackTrace) => Container(
                  width: photoWidth,
                  height: photoWidth + 10,
                  color: const Color(0xFF6374DD),
                  child: const Icon(Icons.school_outlined,
                      color: journeyMint, size: 44),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildEstablishmentCarousel() {
    final real = _etablissements.isNotEmpty;
    final schools = [..._etablissements]
      ..sort((a, b) => _matchScore(b).compareTo(_matchScore(a)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Établissements suggérés',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark),
                  ),
                  Text(
                    'Selon les intérêts renseignés dans ton profil',
                    style: TextStyle(fontSize: 12, color: AppColors.textMedium),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.explorer),
              child: const Text('Voir tout',
                  style: TextStyle(
                      color: AppColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (!real && _isLoading)
          const SizedBox(
              height: 120,
              child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary)))
        else if (!real && _establishmentsUnavailable)
          _ProgressNotice(
            title: 'Catalogue momentanément indisponible',
            message: 'Réessaie dans un instant pour retrouver tes suggestions.',
            onRetry: () => _loadDashboardData(showLoading: false),
          )
        else if (!real)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: const Text(
              'Aucun établissement affiché. Tu peux consulter la bibliothèque.',
              style: TextStyle(
                  fontSize: 13, color: AppColors.textMedium, height: 1.4),
              textAlign: TextAlign.center,
            ),
          )
        else
          SizedBox(
            height: 175,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: schools.length,
              itemBuilder: (context, index) {
                final etab = schools[index];
                return _EstablishmentCard(
                  etablissement: etab,
                  match: _matchScore(etab),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => FicheDetailScreen(fiche: etab)),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  int _matchScore(FicheEtablissementResponse etab) {
    final interestText = [
      if (_userProfile?.filiere != null) _userProfile!.filiere!,
      if (_userProfile?.metierSouhaite != null) _userProfile!.metierSouhaite!,
      ...?_userProfile?.matieresPreferees,
    ].join(' ').toLowerCase();
    final tokens = interestText
        .split(RegExp(r'[^a-z0-9à-ÿ]+'))
        .where((token) => token.length > 3)
        .toSet();
    if (tokens.isEmpty) return 0;

    final content = '${etab.titre} ${etab.offreFormation ?? ''} ${etab.resume} '
            '${etab.typeEtablissement ?? ''} ${etab.niveau ?? ''}'
        .toLowerCase();
    final matches = tokens.where(content.contains).length;
    return (matches * 20).clamp(0, 100);
  }

  Widget _buildExplorerCta() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.accent.withValues(alpha: 0.15),
            AppColors.accent.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: AppColors.accent.withValues(alpha: 0.2), width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Explorer les filières',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Découvre toutes les formations disponibles',
                  style: AppTextStyles.caption
                      .copyWith(color: AppColors.textMedium),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.explorer),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_forward_rounded,
                  color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Besoin d\'aide ?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Consultez notre foire aux questions ou contactez l\'assistance.',
            style: TextStyle(color: AppColors.textMedium),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _HelpAction(
                  icon: Icons.help_outline_rounded,
                  label: 'FAQ',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.faq),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HelpAction(
                  icon: Icons.support_agent_rounded,
                  label: 'Support',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.messages),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickService {
  final IconData icon;
  final Color iconColor;
  final String label;
  final Color color;
  final int badge;
  final VoidCallback onTap;

  const _QuickService({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.color,
    required this.onTap,
    this.badge = 0,
  });
}

class _ProgressNotice extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;

  const _ProgressNotice({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppColors.textMedium),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(message,
                    style: const TextStyle(
                        color: AppColors.textMedium, fontSize: 12)),
              ],
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    );
  }
}

class _EstablishmentCard extends StatelessWidget {
  final FicheEtablissementResponse etablissement;
  final int match;
  final VoidCallback onTap;

  const _EstablishmentCard({
    required this.etablissement,
    this.match = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final etab = etablissement;
    final photo = resolveImageUrl(etab.imageUrl);
    final sousTitre = [
      if ((etab.offreFormation ?? '').isNotEmpty) etab.offreFormation,
      if ((etab.ville ?? '').isNotEmpty) etab.ville,
    ].whereType<String>().join(' • ');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 240,
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 48,
                height: 48,
                child: photo != null
                    ? Image.network(
                        photo,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const _EtabEmojiBox(),
                      )
                    : const _EtabEmojiBox(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              etab.titre.isNotEmpty ? etab.titre : 'Sans nom',
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              sousTitre.isNotEmpty
                  ? sousTitre
                  : (etab.typeEtablissement ?? 'Établissement'),
              style: const TextStyle(fontSize: 11, color: AppColors.textMedium),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (match > 0) ...[
              const SizedBox(height: 4),
              const Text('Centres d’intérêt proches',
                  style: TextStyle(
                      fontSize: 10,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700)),
            ],
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF9FAFB),
                  foregroundColor: AppColors.textDark,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                ),
                child: const Text('Voir détails',
                    style:
                        TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EtabEmojiBox extends StatelessWidget {
  const _EtabEmojiBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFE0E7FF),
      alignment: Alignment.center,
      child:
          const Icon(Icons.school_rounded, size: 24, color: Color(0xFF4338CA)),
    );
  }
}

class _HelpAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HelpAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.backgroundGrey,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
