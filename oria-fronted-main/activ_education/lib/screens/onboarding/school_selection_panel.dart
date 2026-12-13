import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';

class SchoolSelectionPanel extends StatefulWidget {
  const SchoolSelectionPanel({
    super.key,
    required this.selectedSchool,
    required this.countryCode,
    required this.onSchoolSelected,
    required this.onCountryChanged,
  });

  final String? selectedSchool;
  final String countryCode;
  final ValueChanged<String> onSchoolSelected;
  final ValueChanged<String> onCountryChanged;

  @override
  State<SchoolSelectionPanel> createState() => _SchoolSelectionPanelState();
}

class _SchoolSelectionPanelState extends State<SchoolSelectionPanel> {
  final _searchController = TextEditingController();
  final _manualController = TextEditingController();
  late final Future<List<_School>> _schoolsFuture = _loadSchools();
  String _query = '';

  static const _countries = <(String, String, String)>[
    ('TG', '🇹🇬', 'Togo'),
    ('BJ', '🇧🇯', 'Bénin'),
    ('CI', '🇨🇮', "Côte d’Ivoire"),
  ];

  Future<List<_School>> _loadSchools() async {
    final raw = await rootBundle.loadString('assets/data/lycees_togo.json');
    final rows = jsonDecode(raw) as List<dynamic>;
    return rows
        .whereType<Map<String, dynamic>>()
        .map(_School.fromJson)
        .toList(growable: false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _manualController.dispose();
    super.dispose();
  }

  bool _matches(_School school) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return true;
    return '${school.name} ${school.locality} ${school.commune} ${school.prefecture} ${school.region}'
        .toLowerCase()
        .contains(query);
  }

  @override
  Widget build(BuildContext context) {
    final country = _countries.firstWhere(
      (item) => item.$1 == widget.countryCode,
      orElse: () => _countries.first,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 600;
        final shortScreen = MediaQuery.sizeOf(context).height < 700;
        final dense = compact || shortScreen;
        final schoolList = widget.countryCode == 'TG'
            ? FutureBuilder<List<_School>>(
                future: _schoolsFuture,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _emptyMessage(
                        'Le répertoire ne peut pas être chargé. Tu peux saisir ton établissement ci-dessous.');
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final matches = snapshot.data!.where(_matches).toList();
                  if (matches.isEmpty) {
                    return _emptyMessage(
                        'Aucun résultat. Saisis son nom ci-dessous.');
                  }
                  return ListView.separated(
                    padding:
                        EdgeInsets.fromLTRB(0, 4, 0, shortScreen ? 16 : 20),
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: matches.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final school = matches[index];
                      final selected = school.name == widget.selectedSchool;
                      final location = [school.locality, school.commune]
                          .where((value) =>
                              value.trim().isNotEmpty &&
                              value.toLowerCase() != 'nsp')
                          .toSet()
                          .join(' · ');
                      return Material(
                        color: selected
                            ? AppColors.primary.withValues(alpha: .09)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(13),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(13),
                          onTap: () => widget.onSchoolSelected(school.name),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: shortScreen ? 6 : (compact ? 8 : 12)),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.cardBorder),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                    selected
                                        ? Icons.check_circle_rounded
                                        : Icons.account_balance_rounded,
                                    color: AppColors.primary,
                                    size: 21),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(school.name,
                                            style: AppTextStyles.bodyMedium
                                                .copyWith(
                                                    fontWeight:
                                                        FontWeight.w700)),
                                        if (location.isNotEmpty)
                                          Text(location,
                                              style: AppTextStyles.caption
                                                  .copyWith(
                                                      color: AppColors
                                                          .textMedium)),
                                      ]),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              )
            : _emptyMessage(
                'La liste de lycées de ce pays n’est pas encore disponible. Indique le nom exact pour continuer.');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: dense ? 0 : 8),
            Text(
              shortScreen
                  ? 'Choisis ton établissement'
                  : 'Commençons par ton établissement',
              style: dense
                  ? AppTextStyles.displayMedium
                      .copyWith(fontSize: shortScreen ? 19 : 21, height: 1.2)
                  : AppTextStyles.displayMedium,
            ),
            if (!shortScreen) ...[
              SizedBox(height: compact ? 3 : 9),
              Text(
                'Choisis ton lycée pour personnaliser ton suivi dès ton inscription.',
                style: compact
                    ? AppTextStyles.bodyLarge
                        .copyWith(fontSize: 13, height: 1.3)
                    : AppTextStyles.bodyLarge,
              ),
              SizedBox(height: compact ? 6 : 16),
              Container(
                padding: EdgeInsets.all(compact ? 7 : 12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.school_rounded, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Ton établissement aide ORIA à suivre ton parcours scolaire.',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textDark,
                          fontSize: compact ? 12 : 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: dense ? 5 : 18),
            if (!shortScreen) ...[
              Text('Établissement · ${country.$3}', style: AppTextStyles.label),
              SizedBox(height: compact ? 4 : 8),
            ],
            DropdownButtonFormField<String>(
              initialValue: widget.countryCode,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                isDense: dense,
                contentPadding: EdgeInsets.symmetric(
                    horizontal: 14, vertical: dense ? 8 : 12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide.none),
              ),
              items: _countries
                  .map((item) => DropdownMenuItem(
                        value: item.$1,
                        child: Text('${item.$2}  ${item.$3}'),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  _searchController.clear();
                  setState(() => _query = '');
                  widget.onCountryChanged(value);
                }
              },
            ),
            SizedBox(height: dense ? 5 : 12),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Rechercher par nom ou par ville',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Colors.white,
                isDense: dense,
                contentPadding: EdgeInsets.symmetric(vertical: dense ? 8 : 12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide.none),
              ),
            ),
            SizedBox(height: dense ? 3 : 8),
            if (widget.countryCode == 'TG')
              Text(
                  shortScreen
                      ? 'Répertoire des lycées du Togo'
                      : 'Répertoire des lycées du Togo · export du 18/12/2024 · recherche par nom ou localité',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMedium,
                    fontSize: dense ? 10 : 12,
                    height: dense ? 1.15 : null,
                  )),
            SizedBox(height: dense ? 2 : 8),
            Expanded(child: schoolList),
            SizedBox(height: dense ? 4 : 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _manualController,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Mon établissement n’est pas dans la liste',
                      filled: true,
                      fillColor: Colors.white,
                      isDense: dense,
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 12, vertical: dense ? 8 : 12),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: BorderSide.none),
                    ),
                    onSubmitted: _useManualEntry,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Utiliser ce nom',
                  constraints: BoxConstraints.tightFor(
                    width: dense ? 40 : 48,
                    height: dense ? 40 : 48,
                  ),
                  padding: EdgeInsets.zero,
                  iconSize: dense ? 20 : 24,
                  onPressed: _manualController.text.trim().isEmpty
                      ? null
                      : () => _useManualEntry(_manualController.text),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            if (widget.selectedSchool != null) ...[
              const SizedBox(height: 7),
              Text('Sélection : ${widget.selectedSchool}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                      color: AppColors.primary, fontWeight: FontWeight.w700)),
            ],
          ],
        );
      },
    );
  }

  Widget _emptyMessage(String text) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(text,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppColors.textMedium)),
        ),
      );

  void _useManualEntry(String value) {
    final name = value.trim();
    if (name.isNotEmpty) widget.onSchoolSelected(name);
  }
}

class _School {
  const _School(
      {required this.name,
      required this.locality,
      required this.commune,
      required this.prefecture,
      required this.region});

  final String name;
  final String locality;
  final String commune;
  final String prefecture;
  final String region;

  factory _School.fromJson(Map<String, dynamic> json) => _School(
        name: json['name'] as String? ?? '',
        locality: json['locality'] as String? ?? '',
        commune: json['commune'] as String? ?? '',
        prefecture: json['prefecture'] as String? ?? '',
        region: json['region'] as String? ?? '',
      );
}
