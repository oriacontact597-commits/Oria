// lib/screens/diagnostic/resultats_screen.dart
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_routes.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';

class ResultatsScreen extends StatefulWidget {
  final double? score;
  final String? quizId;
  final String? profil;
  final String? iaRecommandation;

  const ResultatsScreen({
    super.key,
    this.score,
    this.quizId,
    this.profil,
    this.iaRecommandation,
  });

  @override
  State<ResultatsScreen> createState() => _ResultatsScreenState();
}

class _ResultatsScreenState extends State<ResultatsScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _api = ApiService();

  ResultatDiagnosticResponse? _resultat;
  List<ResultatDiagnosticResponse> _historiqueResultats = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 0;
  bool _hasMore = true;
  String? _iaRecommandation;
  final ScrollController _scrollController = ScrollController();

  late AnimationController _animController;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _iaRecommandation = widget.iaRecommandation;
    _loadResultats();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore) {
      _loadMoreResultats();
    }
  }

  void _initAnimations() {
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _scaleAnim = Tween<double>(begin: 0.75, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.elasticOut),
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMoreResultats() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    try {
      final trackingId = await _api.getTrackingId();
      if (trackingId == null) return;
      final nextPage = _currentPage + 1;
      final page = await _api.getResultatsEleve(trackingId, page: nextPage, size: 10);
      if (!mounted) return;
      setState(() {
        _historiqueResultats.addAll(page.content);
        _currentPage = nextPage;
        _hasMore = !page.last;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _loadResultats() async {
    try {
      setState(() => _isLoading = true);

      final trackingId = await _api.getTrackingId();
      if (!mounted) return;
      if (trackingId == null) {
        setState(() => _isLoading = false);
        return;
      }

      if (widget.score == null || widget.quizId == null) {
        final page = await _api.getResultatsEleve(trackingId, page: 0, size: 10);
        if (!mounted) return;
        _currentPage = 0;
        _hasMore = !page.last;
        _historiqueResultats = page.content;
        _resultat = page.content.firstOrNull;
      }
      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors du chargement des résultats')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final score = widget.score ?? (_resultat?.scoreFinal ?? 0.0);
    final intScore = score.toInt();

    return Scaffold(
      backgroundColor: AppColors.backgroundGrey,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                slivers: [
                  // Header
                  SliverToBoxAdapter(
                    child: Container(
                      color: Colors.white,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.backgroundGrey,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: AppColors.textDark,
                                  size: 18),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Résultats du diagnostic',
                            style: AppTextStyles.headingMedium
                                .copyWith(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          const SizedBox(width: 40),
                        ],
                      ),
                    ),
                  ),

                  // Score Card avec animation
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      child: FadeTransition(
                        opacity: _fadeAnim,
                        child: ScaleTransition(
                          scale: _scaleAnim,
                          child: _buildScoreCard(score, intScore),
                        ),
                      ),
                    ),
                  ),

                  // Recommandation IA
                  if (_iaRecommandation != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.primary, AppColors.primaryDark],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Recommandation personnalisée',
                                    style: AppTextStyles.headingMedium.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _iaRecommandation!,
                                style: AppTextStyles.bodyLarge.copyWith(
                                  color: Colors.white,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pushNamed(
                          context, AppRoutes.suiviLycee,
                        ),
                        icon: const Icon(Icons.explore_outlined),
                        label: const Text('Mon suivi ORIA'),
                      ),
                    ),
                  ),

                  // Historique des résultats (paginé)
                  if (_historiqueResultats.length > 1)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                        child: Text(
                          'Historique de vos résultats',
                          style: AppTextStyles.headingMedium,
                        ),
                      ),
                    ),

                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    sliver: _historiqueResultats.length > 1
                        ? SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final r = _historiqueResultats[index];
                                final isFirst = index == 0;
                                return _HistoriqueResultatCard(
                                  resultat: r,
                                  isLatest: isFirst,
                                );
                              },
                              childCount: _historiqueResultats.length,
                            ),
                          )
                        : SliverToBoxAdapter(),
                  ),

                  // Load more indicator
                  if (_isLoadingMore)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
      // Floating Action Button pour actions rapides
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.quiz),
        label: const Text('Refaire un quiz'),
        icon: const Icon(Icons.replay_rounded),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  Widget _buildScoreCard(double score, int intScore) {
    String title;
    String subtitle;
    Color accentColor;

    if (intScore >= 85) {
      title = "Excellent résultat !";
      subtitle = "Votre profil est très clair et affirmé";
      accentColor = AppColors.success;
    } else if (intScore >= 70) {
      title = "Très bon résultat !";
      subtitle = "Vous avez de solides orientations";
      accentColor = AppColors.primary;
    } else if (intScore >= 50) {
      title = "Bon début";
      subtitle = "Continuez à explorer vos intérêts";
      accentColor = AppColors.accent;
    } else {
      title = "Diagnostic en cours";
      subtitle = "Plus de réponses permettront d'affiner votre profil";
      accentColor = AppColors.textMedium;
    }

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accentColor.withValues(alpha: 0.12),
            accentColor.withValues(alpha: 0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accentColor.withValues(alpha: 0.25), width: 2),
      ),
      child: Column(
        children: [
          // Cercle de score
          SizedBox(
            width: 160,
            height: 160,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 160,
                  height: 160,
                  child: CircularProgressIndicator(
                    value: score / 100,
                    strokeWidth: 14,
                    backgroundColor: Colors.white.withValues(alpha: 0.3),
                    valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$intScore',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 48,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                    Text(
                      '%',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: accentColor.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: AppTextStyles.headingLarge.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style:
                AppTextStyles.bodyLarge.copyWith(color: AppColors.textMedium),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

}

class _HistoriqueResultatCard extends StatelessWidget {
  final ResultatDiagnosticResponse resultat;
  final bool isLatest;

  const _HistoriqueResultatCard({
    required this.resultat,
    this.isLatest = false,
  });

  @override
  Widget build(BuildContext context) {
    final score = resultat.scoreFinal ?? 0.0;
    final date = resultat.datePassage != null
        ? '${resultat.datePassage!.day}/${resultat.datePassage!.month}/${resultat.datePassage!.year}'
        : 'Date inconnue';
    final profil = resultat.profilDecouvert ?? 'Non défini';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLatest ? AppColors.primary.withValues(alpha: 0.3) : AppColors.cardBorder,
          width: isLatest ? 2 : 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: isLatest
                  ? AppColors.primary.withValues(alpha: 0.1)
                  : AppColors.backgroundGrey,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                '${score.toInt()}%',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: isLatest ? AppColors.primary : AppColors.textDark,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profil,
                  style: AppTextStyles.label.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  date,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMedium,
                  ),
                ),
              ],
            ),
          ),
          if (isLatest)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Dernier',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
