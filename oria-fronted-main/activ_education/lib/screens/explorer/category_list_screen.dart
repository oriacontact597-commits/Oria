import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../widgets/skeleton_widget.dart';
import '../errors/empty_content_screen.dart';
import 'fiche_detail_screen.dart';
import 'catalogue_filter_sheet.dart';

enum CategoryType { series, filieres, metiers, etablissements }

class CategoryListScreen extends StatefulWidget {
  final CategoryType type;
  final String title;

  const CategoryListScreen({
    super.key,
    required this.type,
    required this.title,
  });

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

class _CategoryListScreenState extends State<CategoryListScreen> {
  final _api = ApiService();
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  List<FicheBase> _items = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 0;
  bool _hasMore = true;
  CatalogueFilters _filters = const CatalogueFilters();
  String _searchQuery = '';

  List<FicheBase> get _visibleItems {
    if (widget.type != CategoryType.etablissements) return _items;
    final query = _searchQuery.trim().toLowerCase();
    return _items.where((item) {
      if (item is! FicheEtablissementResponse) return false;
      final matchesQuery = query.isEmpty ||
          '${item.titre} ${item.ville ?? ''} ${item.typeEtablissement ?? ''}'
              .toLowerCase()
              .contains(query);
      final matchesCity = _filters.ville == null ||
          (item.ville ?? '')
              .toLowerCase()
              .contains(_filters.ville!.toLowerCase());
      final matchesType = !_filters.onlyPublic || item.estPublic;
      return matchesQuery && matchesCity && matchesType;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadPage(0);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore) {
      _loadMore();
    }
  }

  Future<void> _loadPage(int page) async {
    try {
      setState(() => _isLoading = page == 0);

      final size = 20;
      PageResponse result;
      switch (widget.type) {
        case CategoryType.series:
          result = await _api.listerSeries(page: page, size: size);
          break;
        case CategoryType.filieres:
          result = await _api.listerFilieres(page: page, size: size);
          break;
        case CategoryType.metiers:
          result = await _api.listerMetiers(page: page, size: size);
          break;
        case CategoryType.etablissements:
          result = await _api.listerEtablissements(page: page, size: size);
          break;
      }

      final newItems = result.content as List<FicheBase>? ?? [];

      setState(() {
        if (page == 0) {
          _items = newItems;
        } else {
          _items.addAll(newItems);
        }
        _currentPage = page;
        _hasMore = !result.last;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  Future<void> _loadMore() async {
    _isLoadingMore = true;
    await _loadPage(_currentPage + 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGrey,
      appBar: AppBar(
        title: Text(widget.title,
            style:
                AppTextStyles.headingMedium.copyWith(color: AppColors.primary)),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: _filters.hasActiveFilters,
              label: Text('!',
                  style: const TextStyle(fontSize: 10, color: Colors.white)),
              child: const Icon(Icons.tune_rounded),
            ),
            onPressed: _showFilters,
          ),
        ],
      ),
      body: _isLoading
          ? const SkeletonListPage()
          : _items.isEmpty
              ? Center(
                  child: EmptyContentScreen(
                    icon: Icons.search_off_rounded,
                    title: 'Aucun résultat',
                    subtitle: _filters.hasActiveFilters
                        ? 'Essayez de modifier vos filtres'
                        : 'Revenez plus tard, le catalogue s\'enrichit.',
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _loadPage(0),
                  color: AppColors.primary,
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    itemCount: _visibleItems.length +
                        (widget.type == CategoryType.etablissements ? 1 : 0) +
                        (_hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (widget.type == CategoryType.etablissements &&
                          index == 0) {
                        return _EstablishmentHeader(
                          count: _visibleItems.length,
                          query: _searchQuery,
                          controller: _searchController,
                          onSearchChanged: (value) =>
                              setState(() => _searchQuery = value),
                        );
                      }
                      final itemIndex = index -
                          (widget.type == CategoryType.etablissements ? 1 : 0);
                      if (itemIndex >= _visibleItems.length) {
                        if (!_hasMore) {
                          return _visibleItems.isEmpty
                              ? const Padding(
                                  padding: EdgeInsets.only(top: 32),
                                  child: Center(
                                    child: Text(
                                        'Aucun établissement ne correspond à ta recherche.'),
                                  ),
                                )
                              : const SizedBox.shrink();
                        }
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: AppColors.primary)),
                        );
                      }
                      final fiche = _visibleItems[itemIndex];
                      if (fiche is FicheEtablissementResponse) {
                        return _EstablishmentCard(
                          fiche: fiche,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FicheDetailScreen(fiche: fiche),
                            ),
                          ),
                        );
                      }
                      return _CategoryCard(
                        fiche: fiche,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FicheDetailScreen(fiche: fiche),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  void _showFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CatalogueFilterSheet(
        current: _filters,
        onApply: (f) {
          setState(() => _filters = f);
          _loadPage(0);
        },
      ),
    );
  }
}

class _EstablishmentHeader extends StatelessWidget {
  const _EstablishmentHeader({
    required this.count,
    required this.query,
    required this.controller,
    required this.onSearchChanged,
  });

  final int count;
  final String query;
  final TextEditingController controller;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF202B80), Color(0xFF5265E8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Trouve ton prochain établissement',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: 7),
                        Text(
                            'Compare les écoles et les formations près de chez toi.',
                            style: TextStyle(
                                color: Color(0xFFE0E5FF), height: 1.4)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(Icons.account_balance_rounded,
                        color: Colors.white, size: 28),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              onChanged: onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Rechercher par nom ou par ville',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Effacer la recherche',
                        onPressed: () {
                          controller.clear();
                          onSearchChanged('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE3E8F4)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE3E8F4)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
                '$count établissement${count == 1 ? '' : 's'} affiché${count == 1 ? '' : 's'}',
                style: const TextStyle(
                    color: AppColors.textLight, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

class _EstablishmentCard extends StatelessWidget {
  const _EstablishmentCard({required this.fiche, required this.onTap});

  final FicheEtablissementResponse fiche;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent =
        fiche.estPublic ? const Color(0xFF138A67) : const Color(0xFF6750C8);
    final details = [
      if ((fiche.ville ?? '').isNotEmpty) fiche.ville!,
      if ((fiche.typeEtablissement ?? '').isNotEmpty) fiche.typeEtablissement!,
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE7EAF3)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(Icons.account_balance_rounded,
                    color: accent, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fiche.titre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.label.copyWith(
                            fontSize: 15, fontWeight: FontWeight.w800)),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(details.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption
                              .copyWith(color: AppColors.textLight)),
                    ],
                    const SizedBox(height: 9),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(fiche.estPublic ? 'Public' : 'Privé',
                          style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: AppColors.textLight),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final FicheBase fiche;
  final VoidCallback onTap;

  const _CategoryCard({required this.fiche, required this.onTap});

  Color get _typeColor {
    final type = fiche.typeFiche?.toLowerCase() ?? '';
    if (type.contains('serie')) return AppColors.primary;
    if (type.contains('filiere')) return const Color(0xFF10B981);
    if (type.contains('metier')) return AppColors.accent;
    return const Color(0xFF8B5CF6);
  }

  String get _typeLabel {
    final type = fiche.typeFiche?.toLowerCase() ?? '';
    if (type.contains('serie')) return 'Série';
    if (type.contains('filiere')) return 'Filière';
    if (type.contains('metier')) return 'Métier';
    return 'Établissement';
  }

  String get _subtitle {
    if (fiche is FicheSerieResponse) {
      return (fiche as FicheSerieResponse).niveau ?? '';
    }
    if (fiche is FicheFiliereResponse) {
      final f = fiche as FicheFiliereResponse;
      return '${f.domaine ?? ''}${f.duree != null ? ' • ${f.duree}' : ''}';
    }
    if (fiche is FicheMetierResponse) {
      return (fiche as FicheMetierResponse).secteur ?? '';
    }
    if (fiche is FicheEtablissementResponse) {
      final e = fiche as FicheEtablissementResponse;
      return '${e.ville ?? ''}${e.estPublic ? ' • Public' : ' • Privé'}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _typeColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(
                  fiche is FicheSerieResponse
                      ? Icons.book_rounded
                      : fiche is FicheFiliereResponse
                          ? Icons.account_tree_rounded
                          : fiche is FicheMetierResponse
                              ? Icons.work_rounded
                              : Icons.location_city_rounded,
                  color: _typeColor,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fiche.titre,
                    style: AppTextStyles.label
                        .copyWith(fontWeight: FontWeight.w700, fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _subtitle,
                    style: AppTextStyles.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _typeColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(_typeLabel,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: _typeColor)),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textLight, size: 20),
          ],
        ),
      ),
    );
  }
}
