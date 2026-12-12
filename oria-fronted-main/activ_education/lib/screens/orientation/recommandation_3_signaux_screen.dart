import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_routes.dart';
import '../../models/models.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/markdown_text.dart';
import '../../widgets/journey_ui.dart';

class Recommandation3SignauxScreen extends StatefulWidget {
  const Recommandation3SignauxScreen({super.key});

  @override
  State<Recommandation3SignauxScreen> createState() =>
      _Recommandation3SignauxScreenState();
}

class _Recommandation3SignauxScreenState
    extends State<Recommandation3SignauxScreen> {
  final _api = ApiService();

  Recommandation3SignauxModel? _data;
  bool _isLoading = true;
  bool _bacConfirme = false;
  String? _openingId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final id = await _api.getTrackingId();
      if (!mounted) return;
      if (id == null) {
        setState(() {
          _error = 'Vous devez être connecté';
          _isLoading = false;
        });
        return;
      }
      final suivi =
          await _api.dio.get<Map<String, dynamic>>('/api/v1/eleves/$id/suivi');
      if (!mounted) return;
      if (suivi.data?['bacConfirmeLe'] == null) {
        setState(() {
          _bacConfirme = false;
          _isLoading = false;
        });
        return;
      }
      final res = await _api.prediction.recommander3Signaux(id);
      if (!mounted) return;
      setState(() {
        _bacConfirme = true;
        _data = res;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _api.handleError(e);
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: journeyBackground,
      appBar: AppBar(
        title: const Text('Mes pistes d’orientation'),
        backgroundColor: journeyBackground,
        foregroundColor: journeyInk,
        elevation: 0,
        actions: [
          IconButton(
              tooltip: 'Actualiser',
              onPressed: _isLoading ? null : _load,
              icon: const Icon(Icons.refresh_rounded)),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : _buildContent(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: AppColors.error),
            const SizedBox(height: 24),
            Text(_error!,
                style: AppTextStyles.bodyLarge, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Réessayer', onPressed: _load),
            const SizedBox(height: 12),
            OutlineButton(
              label: 'Discuter avec ORIA',
              onPressed: () => Navigator.pushNamed(context, AppRoutes.oria),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (!_bacConfirme) {
      return Center(
          child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                'Tes recommandations s’ouvrent après confirmation de ton admission au bac.',
                textAlign: TextAlign.center),
            TextButton(
              onPressed: () =>
                  Navigator.pushReplacementNamed(context, AppRoutes.suiviLycee),
              child: const Text('Retour à mon suivi'),
            ),
          ],
        ),
      ));
    }
    final data = _data;
    if (data == null) {
      return const Center(child: Text('Aucune donnée'));
    }
    if (data.top.isEmpty) {
      return _buildEmpty(data.profil?.niveau);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(data),
              const SizedBox(height: 18),
              for (final (index, filiere) in data.top.indexed)
                _buildFiliereCard(filiere, index + 1),
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.oria),
                icon: const Icon(Icons.auto_awesome_outlined),
                label: const Text('Discuter de mes pistes avec ORIA'),
              ),
            ],
          ),
        )),
      ],
    );
  }

  Widget _buildHeader(Recommandation3SignauxModel data) {
    final profil = data.profil;
    return JourneySurface(
        child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const JourneyIcon(Icons.explore_outlined,
            background: journeyMint, foreground: journeyInk),
        const SizedBox(height: 12),
        JourneyHeading(
          '${data.top.length} piste${data.top.length == 1 ? '' : 's'} à explorer',
          subtitle:
              'Compare les filières, leurs prérequis et les raisons de leur classement.',
        ),
        if (profil != null) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (profil.profilDecouvert?.isNotEmpty == true)
                Chip(label: Text('RIASEC · ${profil.profilDecouvert}')),
              if (profil.noteActuelle != null)
                Chip(
                    label: Text(
                        'Moyenne · ${profil.noteActuelle!.toStringAsFixed(1)}/20')),
              if (profil.profilDecouvert == null)
                ActionChip(
                    label: const Text('Faire le diagnostic'),
                    onPressed: () async {
                      await Navigator.pushNamed(context, AppRoutes.quiz);
                      if (mounted) _load();
                    }),
              if (profil.noteActuelle == null)
                ActionChip(
                    label: const Text('Ajouter une moyenne'),
                    onPressed: () async {
                      await Navigator.pushNamed(
                          context, AppRoutes.bulletinsHistorique,
                          arguments: {'returnToFollowUp': true});
                      if (mounted) _load();
                    }),
            ],
          ),
        ],
      ],
    ));
  }

  Future<void> _ouvrirFiliere(FiliereScoreeModel item) async {
    if (_openingId != null) return;
    setState(() => _openingId = item.trackingId);
    try {
      final fiche = await _api.explorer.getFiliere(item.trackingId);
      if (!mounted) return;
      await Navigator.pushNamed(context, AppRoutes.ficheDetail,
          arguments: {'fiche': fiche});
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_api.handleError(error))));
      }
    } finally {
      if (mounted) setState(() => _openingId = null);
    }
  }

  Widget _buildFiliereCard(FiliereScoreeModel f, int rang) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: f.estDecouverte ? const Color(0xFF87CAA9) : journeyBorder,
          width: f.estDecouverte ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _openingId != null ? null : () => _ouvrirFiliere(f),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: journeyBlue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '#$rang',
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          f.titre,
                          style: AppTextStyles.headingMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (f.domaine.isNotEmpty || f.duree.isNotEmpty)
                          Text(
                            [f.domaine, f.duree]
                                .where((s) => s.isNotEmpty)
                                .join(' • '),
                            style: AppTextStyles.caption
                                .copyWith(color: AppColors.textMedium),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_openingId == f.trackingId)
                    const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${(f.scoreFinal * 100).toStringAsFixed(0)}%',
                          style: AppTextStyles.headingMedium
                              .copyWith(color: AppColors.primary),
                        ),
                        Text(
                          'Indice',
                          style: AppTextStyles.caption
                              .copyWith(color: journeyMuted),
                        ),
                      ],
                    ),
                ],
              ),
              if (f.estDecouverte) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lightbulb_outline,
                          size: 14, color: AppColors.warning),
                      const SizedBox(width: 4),
                      Text(
                        'Découverte — à explorer',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _ScoreBar(
                label: 'Aspiration (RIASEC)',
                value: f.scoreAspiration,
                color: AppColors.primary,
              ),
              const SizedBox(height: 6),
              _ScoreBar(
                label: 'Repère scolaire',
                value: f.scoreRealite,
                color: AppColors.success,
              ),
              const SizedBox(height: 6),
              _ScoreBar(
                label: 'Engagement (consultations)',
                value: f.scoreEngagement,
                color: AppColors.warning,
                hint: 'plafonné à 20%',
              ),
              if (f.raisonClassement != null &&
                  f.raisonClassement!.isNotEmpty) ...[
                const SizedBox(height: 8),
                MarkdownText(
                  f.raisonClassement!,
                  style: AppTextStyles.caption
                      .copyWith(color: AppColors.textMedium),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(String? niveau) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 64, color: AppColors.textLight),
            const SizedBox(height: 24),
            Text(
              'Pas encore de recommandation',
              style: AppTextStyles.headingMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              niveau == null
                  ? 'Renseigne ton niveau scolaire pour obtenir des pistes adaptées.'
                  : 'Le catalogue ne propose pas encore de filière publiée pour ton niveau. Tu peux explorer d’autres pistes avec ORIA.',
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppColors.textMedium),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: niveau == null
                  ? 'Renseigner mon niveau'
                  : 'Explorer la bibliothèque',
              onPressed: () async {
                await Navigator.pushNamed(
                  context,
                  niveau == null
                      ? AppRoutes.selectionNiveau
                      : AppRoutes.explorer,
                  arguments: niveau == null ? true : null,
                );
                if (mounted) _load();
              },
            ),
            const SizedBox(height: 12),
            OutlineButton(
              label: 'Discuter avec ORIA',
              onPressed: () => Navigator.pushNamed(context, AppRoutes.oria),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreBar extends StatelessWidget {
  final String label;
  final double value; // 0..1
  final Color color;
  final String? hint;

  const _ScoreBar({
    required this.label,
    required this.value,
    required this.color,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style:
                    AppTextStyles.caption.copyWith(color: AppColors.textMedium),
              ),
            ),
            Text(
              '${(value * 100).toStringAsFixed(0)}%',
              style: AppTextStyles.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: AppColors.backgroundGrey,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        if (hint != null)
          Text(
            hint!,
            style: AppTextStyles.caption
                .copyWith(color: AppColors.textLight, fontSize: 10),
          ),
      ],
    );
  }
}
