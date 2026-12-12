import 'package:flutter/material.dart';

import '../../models/common.dart';
import '../../models/explorer_models.dart';
import '../../screens/explorer/fiche_detail_screen.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/app_filter_chip.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/app_section_header.dart';
import '../../widgets/skeleton_widget.dart';

/// Catalogue Bibliothèque — établissements.
/// Sticky search bar + chips filtres pays/type + grille 2 colonnes.
/// Style Notion : épuré, hiérarchie forte, skeleton au chargement.
class ExplorerScreen extends StatefulWidget {
  const ExplorerScreen({super.key});

  @override
  State<ExplorerScreen> createState() => _ExplorerScreenState();
}

class _ExplorerScreenState extends State<ExplorerScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedPays = 'TG';
  bool _loading = true;
  List<dynamic> _items = const [];
  int _total = 0;
  String _query = '';

  static const _paysOpts = [
    ('TG', '🇹🇬 Togo'),
    ('BJ', '🇧🇯 Bénin'),
    ('CI', '🇨🇮 Côte d\'Ivoire'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ApiService();
      // Pas de cache : le catalogue doit refléter immédiatement la base.
      // size=1000 : les 3 pays (929 établissements) tiennent dans une réponse,
      // le filtrage pays se fait ensuite côté client.
      final PageResponse<FicheEtablissementResponse> res = await api.explorer
          .listerEtablissements(page: 0, size: 1000, useCache: false);

      final filtered = res.content
          .where((e) => (e.countryCode ?? 'TG').toUpperCase() == _selectedPays)
          .toList();

      _total = filtered.length;
      _items = filtered;
    } catch (_) {
      _items = const [];
      _total = 0;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildHeader()),
            SliverToBoxAdapter(child: _buildDiscoveryBanner()),
            SliverToBoxAdapter(child: _buildSearchBar()),
            SliverToBoxAdapter(child: _buildPaysChips()),
            SliverToBoxAdapter(
              child: AppSectionHeader(
                title: _loading
                    ? 'Chargement…'
                    : '${_visibleItems.length} établissements'
                        ' ${_paysCountLabel(_selectedPays)}',
              ),
            ),
            if (_loading)
              const SliverToBoxAdapter(child: _SkeletonGrid())
            else if (_items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: AppEmptyState(
                  icon: Icons.travel_explore,
                  title: 'Aucun établissement trouvé',
                  subtitle: 'Essaie de changer de pays.',
                  actionLabel: 'Voir tous',
                  onAction: _load,
                ),
              )
            else if (_visibleItems.isEmpty)
              const SliverFillRemaining(
                  hasScrollBody: false,
                  child: AppEmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'Aucun résultat',
                    subtitle: 'Essaie un autre nom ou une autre ville.',
                  ))
            else
              SliverLayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.crossAxisExtent;
                  final columns = width >= 1000 ? 3 : 2;
                  final cardWidth = (width -
                          AppSpacing.md * 2 -
                          AppSpacing.xs * (columns - 1)) /
                      columns;
                  final targetHeight = width >= 760 ? 240.0 : 214.0;
                  return SliverPadding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: AppSpacing.xs,
                        crossAxisSpacing: AppSpacing.xs,
                        childAspectRatio: cardWidth / targetHeight,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => _buildCard(_visibleItems[i]),
                        childCount: _visibleItems.length,
                      ),
                    ),
                  );
                },
              ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
          ],
        ),
      ),
    );
  }

  List<dynamic> get _visibleItems => _items.where((item) {
        final etab = item as FicheEtablissementResponse;
        final q = _query.trim().toLowerCase();
        return q.isEmpty ||
            '${etab.titre} ${etab.ville ?? ''} ${etab.typeEtablissement ?? ''}'
                .toLowerCase()
                .contains(q);
      }).toList();

  String _paysCountLabel(String code) => switch (code) {
        'TG' => 'au Togo',
        'BJ' => 'au Bénin',
        'CI' => "en Côte d’Ivoire",
        _ => '',
      };

  Widget _buildDiscoveryBanner() => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.sm),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppColors.gradientStart, AppColors.gradientEnd]),
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          child: const Row(children: [
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Explore tes possibilités',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800)),
                  SizedBox(height: 5),
                  Text('Écoles et formations pour construire ton projet.',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                ])),
            Icon(Icons.travel_explore_rounded, color: Colors.white, size: 36),
          ]),
        ),
      );

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.textDark),
            onPressed: () => Navigator.pop(context),
          ),
          const Expanded(
            child: Text('Bibliothèque', style: AppTextStyles.headingLarge),
          ),
          const Icon(Icons.explore_rounded, color: AppColors.primary),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: AppSearchBar(
        controller: _searchCtrl,
        hintText: 'Chercher une école, une filière…',
        onChanged: (value) => setState(() => _query = value),
        onMicTap: () {},
      ),
    );
  }

  Widget _buildPaysChips() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        itemCount: _paysOpts.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, i) {
          final (code, label) = _paysOpts[i];
          return AppFilterChip(
            label: label,
            selected: _selectedPays == code,
            onTap: () {
              setState(() => _selectedPays = code);
              _load();
            },
          );
        },
      ),
    );
  }

  Widget _buildCard(dynamic e) {
    final FicheEtablissementResponse etab = e as FicheEtablissementResponse;
    final nom = etab.titre.isNotEmpty ? etab.titre : 'Sans nom';
    final ville = etab.ville ?? '';
    final type = etab.typeEtablissement ?? '';
    final photo = etab.imageUrls.isNotEmpty ? etab.imageUrls.first : null;
    final logo = _logoFor(nom, etab.countryCode ?? 'TG');

    return AppCard(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => FicheDetailScreen(fiche: etab)),
        );
      },
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppSpacing.radius),
            ),
            child: SizedBox(
              height: 96,
              width: double.infinity,
              child: logo != null
                  ? Container(
                      color: logo.endsWith('universite_kara.png') ||
                              logo.endsWith('universite_parakou.png')
                          ? const Color(0xFF202B45)
                          : const Color(0xFFF4F6FF),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      child: Image.asset(logo, fit: BoxFit.contain),
                    )
                  : photo != null
                      ? Image.network(
                          photo,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _placeholder(nom),
                        )
                      : _placeholder(nom),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nom,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingSmall,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 12, color: AppColors.textLight),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        ville.isEmpty ? '—' : ville,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption,
                      ),
                    ),
                  ],
                ),
                if (type.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      type,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _logoFor(String name, String countryCode) {
    final normalized = name.toLowerCase();
    final country = countryCode.toUpperCase();
    if (normalized.contains('esiba')) {
      return 'assets/images/etablissements/esiba.png';
    }
    if (normalized.contains('business school') || normalized.contains('lbs')) {
      return 'assets/images/etablissements/lome_business_school.png';
    }
    if (normalized.contains('eamau') ||
        normalized.contains('architecture et de l’urbanisme') ||
        normalized.contains("architecture et de l'urbanisme")) {
      return 'assets/images/etablissements/eamau.jpg';
    }
    if (normalized.contains('esgis')) {
      return 'assets/images/etablissements/esgis.png';
    }
    if (normalized.contains('institut africain') ||
        normalized.contains('iai')) {
      return 'assets/images/etablissements/iai_togo.jpeg';
    }
    if (normalized.contains('université de kara') ||
        normalized.contains('universite de kara')) {
      return 'assets/images/etablissements/universite_kara.png';
    }
    if (normalized.contains('université de lom') ||
        normalized.contains('universite de lom')) {
      return 'assets/images/etablissements/universite_lome.png';
    }
    if (country == 'BJ' &&
        (normalized.contains('abomey-calavi') ||
            normalized.contains('uac') ||
            normalized.contains('abomey calavi'))) {
      return 'assets/images/etablissements/uac.png';
    }
    if (country == 'BJ' &&
        (normalized.contains('université de parakou') ||
            normalized.contains('universite de parakou') ||
            normalized.contains('parakou'))) {
      return 'assets/images/etablissements/universite_parakou.png';
    }
    if (country == 'BJ' && normalized.contains('unstim')) {
      return 'assets/images/etablissements/unstim.png';
    }
    if (country == 'BJ' &&
        (normalized.contains('agriculture') || normalized.contains('una'))) {
      return 'assets/images/etablissements/una_benin.png';
    }
    if (country == 'CI' &&
        (normalized.contains('félix houphouët') ||
            normalized.contains('felix houphouet') ||
            normalized.contains('ufhb'))) {
      return 'assets/images/etablissements/ufhb.png';
    }
    if (country == 'CI' && normalized.contains('alassane ouattara')) {
      return 'assets/images/etablissements/uao.png';
    }
    if (country == 'CI' && normalized.contains('lorougnon')) {
      return 'assets/images/etablissements/ujlog.png';
    }
    if (country == 'CI' && normalized.contains('peleforo')) {
      return 'assets/images/etablissements/upgc.png';
    }
    if (country == 'CI' &&
        (normalized.contains('université de man') ||
            normalized.contains('universite de man'))) {
      return 'assets/images/etablissements/universite_man.png';
    }
    if (country == 'CI' && normalized.contains('bondoukou')) {
      return 'assets/images/etablissements/universite_bondoukou.png';
    }
    if (country == 'CI' &&
        (normalized.contains('nangui abrogoua') ||
            normalized.contains('una'))) {
      return 'assets/images/etablissements/una.png';
    }
    return null;
  }

  Widget _placeholder(String name) {
    final words = name
        .replaceAll(RegExp(r'[^A-Za-zÀ-ÿ0-9 ]'), ' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    final initials = words.take(3).map((word) => word[0].toUpperCase()).join();
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE9EEFF), Color(0xFFF8F9FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.85),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary.withOpacity(0.16)),
              ),
              child: Text(
                initials.isEmpty ? 'É' : initials,
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(height: 5),
            const Icon(Icons.school_rounded,
                color: AppColors.primary, size: 16),
          ],
        ),
      ),
    );
  }
}

class _SkeletonGrid extends StatelessWidget {
  const _SkeletonGrid();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.xs,
        crossAxisSpacing: AppSpacing.xs,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 0.82,
        children: List.generate(
          6,
          (_) => const SkeletonWidget(height: 160),
        ),
      ),
    );
  }
}
