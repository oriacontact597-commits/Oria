import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../theme/app_routes.dart';
import '../../widgets/journey_ui.dart';
import '../chat/oria_screen.dart';

class SuiviLyceeScreen extends StatefulWidget {
  const SuiviLyceeScreen({super.key});

  @override
  State<SuiviLyceeScreen> createState() => _SuiviLyceeScreenState();
}

class _SuiviLyceeScreenState extends State<SuiviLyceeScreen> {
  final _api = ApiService();
  String? _id;
  Map<String, dynamic>? _suivi;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String get _path => '/api/v1/eleves/$_id/suivi';

  Future<void> _load() async {
    try {
      _id ??= await _api.getTrackingId();
      if (_id == null) {
        if (mounted) {
          setState(() => _error =
              'Ta session élève n’a pas été retrouvée. Reconnecte-toi pour ouvrir ton suivi.');
        }
        return;
      }
      final response = await _api.dio.get<Map<String, dynamic>>(_path);
      if (response.data == null) {
        throw const FormatException('Réponse de suivi vide.');
      }
      if (mounted) {
        setState(() {
          _suivi = response.data;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = _api.handleError(error));
    }
  }

  Future<void> _action(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await operation();
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_api.handleError(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deposerBac() => _action(() async {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf'],
          withData: true,
        );
        if (result == null || !mounted) return;
        await _api.uploadDocument(
          _id!,
          result.files.single,
          typeDocument: 'RELEVE_NOTES',
          description: 'Demande de vérification du bac',
        );
      });

  Future<void> _partager() async {
    try {
      final response =
          await _api.dio.get<Map<String, dynamic>>('$_path/partage');
      if (!mounted) return;
      final partage = response.data!;
      final conseillers =
          (partage['conseillers'] as List).cast<Map<String, dynamic>>();
      final choix = await showDialog<String>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: const Text('Partager mon suivi'),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                  'Le conseiller choisi voit tes moyennes, ton objectif et tes actions. Tu peux arrêter le partage à tout moment.'),
            ),
            if (conseillers.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child:
                    Text('Choisis un conseiller après un premier rendez-vous.'),
              ),
            for (final conseiller in conseillers)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(
                    dialogContext, conseiller['trackingId'] as String),
                child: Text(
                    conseiller['trackingId'] == partage['conseillerActuel']
                        ? "${conseiller['nom']} · accès actuel"
                        : conseiller['nom'] as String),
              ),
            if (partage['conseillerActuel'] != null)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, ''),
                child: const Text('Arrêter le partage'),
              ),
          ],
        ),
      );
      if (choix == null || !mounted) return;
      await _action(() async {
        await _api.dio.put('$_path/partage',
            data: {'conseillerId': choix.isEmpty ? null : choix});
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_api.handleError(error))));
      }
    }
  }

  Future<void> _ouvrir(String route, {Object? arguments}) async {
    await Navigator.pushNamed(context, route, arguments: arguments);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final suivi = _suivi;
    return Scaffold(
      backgroundColor: journeyBackground,
      appBar: AppBar(
        backgroundColor: journeyBackground,
        foregroundColor: journeyInk,
        title: const Text('Mon suivi ORIA'),
        actions: [
          IconButton(
              tooltip: 'Actualiser',
              onPressed: _busy ? null : _load,
              icon: const Icon(Icons.refresh_rounded)),
          const SizedBox(width: 8),
        ],
      ),
      body: _error != null
          ? Center(
              child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const JourneyIcon(Icons.cloud_off_rounded),
                  const SizedBox(height: 16),
                  Text(_error!, textAlign: TextAlign.center),
                  TextButton(onPressed: _load, child: const Text('Réessayer')),
                ],
              ),
            ))
          : suivi == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(onRefresh: _load, child: _contenu(suivi)),
    );
  }

  Widget _contenu(Map<String, dynamic> suivi) {
    final admis = suivi['bacConfirmeLe'] != null;
    final niveau = suivi['niveau'] as String?;
    final objectif = suivi['objectif'] as String?;
    final actions = (suivi['actions'] as List).cast<Map<String, dynamic>>();
    final notes = (suivi['moyennes'] as List).cast<Map<String, dynamic>>();

    return LayoutBuilder(builder: (context, constraints) {
      final horizontal = constraints.maxWidth >= 720;
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
            horizontal ? 28 : 16, 8, horizontal ? 28 : 16, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _parcours(niveau, objectif, admis),
                  const SizedBox(height: 20),
                  if (horizontal)
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              flex: 3,
                              child: Column(children: [
                                _actions(suivi, actions),
                                const SizedBox(height: 16),
                                _conseiller(),
                              ])),
                          const SizedBox(width: 16),
                          Expanded(
                              flex: 2,
                              child: Column(children: [
                                _moyennes(notes),
                                const SizedBox(height: 16),
                                _bac(admis, suivi['releveDepose'] == true),
                              ])),
                        ])
                  else ...[
                    _actions(suivi, actions),
                    const SizedBox(height: 16),
                    _moyennes(notes),
                    const SizedBox(height: 16),
                    _conseiller(),
                    const SizedBox(height: 16),
                    _bac(admis, suivi['releveDepose'] == true),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _parcours(String? niveau, String? objectif, bool admis) {
    const etapes = ['Seconde', 'Première', 'Terminale', 'Bac'];
    final active = admis ? 3 : etapes.indexOf(niveau ?? '');
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient:
            const LinearGradient(colors: [journeyIndigo, Color(0xFF3F53CB)]),
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(admis ? 'Bienvenue après le bac' : 'De la seconde au bac',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1)),
          if (objectif != null && objectif.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Ton objectif · $objectif',
                style: const TextStyle(color: Color(0xFFE5EAFF), height: 1.35)),
          ],
          const SizedBox(height: 22),
          Row(
            children: [
              for (final (index, etape) in etapes.indexed)
                Expanded(
                    child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 5,
                      decoration: BoxDecoration(
                        color: index <= active
                            ? journeyMint
                            : const Color(0xFF6A79DB),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(etape,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: index == active
                              ? journeyMint
                              : const Color(0xFFE5EAFF),
                          fontSize: 12,
                          fontWeight: index == active
                              ? FontWeight.w800
                              : FontWeight.w500,
                        )),
                  ],
                )),
            ],
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () =>
                _ouvrir(AppRoutes.selectionNiveau, arguments: true),
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: Text(niveau == null
                ? 'Renseigner mon niveau'
                : 'Modifier mon niveau'),
          ),
        ],
      ),
    );
  }

  Widget _actions(
      Map<String, dynamic> suivi, List<Map<String, dynamic>> actions) {
    final completed =
        actions.where((action) => action['terminee'] == true).length;
    final jours = suivi['joursActifs'] as int? ?? 0;
    return JourneySurface(
        child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        JourneyHeading('Tes actions du jour',
            subtitle:
                '$completed sur ${actions.length} terminées · $jours jour(s) actif(s)'),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: LinearProgressIndicator(
            minHeight: 7,
            value: actions.isEmpty ? 0 : completed / actions.length,
            color: journeyBlue,
            backgroundColor: journeyBorder,
          ),
        ),
        const SizedBox(height: 10),
        for (final action in actions)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: journeyBlue,
            title: Text(action['texte'] as String,
                style: const TextStyle(
                    fontSize: 14, height: 1.4, color: journeyInk)),
            subtitle: action['code'] == 'CONSEIL'
                ? const Text('Action de ton conseiller')
                : null,
            value: action['terminee'] == true,
            onChanged: _busy
                ? null
                : (done) => _action(() async {
                      await _api.dio
                          .put("$_path/actions/${action['code']}", data: {
                        'jour': suivi['jour'],
                        'terminee': done == true,
                      });
                    }),
          ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: journeyBlue),
            icon: const Icon(Icons.auto_awesome_outlined, size: 18),
            label: const Text('Faire le point avec ORIA'),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const OriaScreen(
                      initialPrompt:
                          'Faisons mon point du jour. Demande-moi ce que j’ai appris et propose une action pour demain.'),
                )),
          ),
        ),
      ],
    ));
  }

  Widget _moyennes(List<Map<String, dynamic>> notes) => JourneySurface(
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const JourneyHeading('Tes moyennes',
              subtitle: 'Ta progression par année scolaire'),
          const SizedBox(height: 12),
          if (notes.isEmpty)
            const Text('Ajoute une première moyenne pour commencer.',
                style: TextStyle(color: journeyMuted)),
          for (final note in notes)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const JourneyIcon(Icons.bar_chart_rounded),
              title: Text(note['annee'].toString(),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: note['classe'] == null
                  ? null
                  : Text(note['classe'].toString()),
              trailing: Text("${note['valeur']}/20",
                  style: const TextStyle(
                      color: journeyBlue, fontWeight: FontWeight.w800)),
            ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => _ouvrir(AppRoutes.bulletinsHistorique,
                arguments: {'returnToFollowUp': true}),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Mes bulletins et moyennes'),
          ),
        ],
      ));

  Widget _conseiller() => JourneySurface(
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const JourneyHeading('Ton conseiller'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: [
            TextButton.icon(
              onPressed: () => _ouvrir(AppRoutes.conseillers),
              icon: const Icon(Icons.chat_outlined, size: 18),
              label: const Text('Contacter'),
            ),
            TextButton.icon(
              onPressed: _busy ? null : _partager,
              icon: const Icon(Icons.lock_outline_rounded, size: 18),
              label: const Text('Gérer le partage'),
            ),
          ]),
        ],
      ));

  Widget _bac(bool admis, bool depose) => JourneySurface(
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JourneyIcon(admis ? Icons.verified_outlined : Icons.school_outlined,
              background: journeyMint, foreground: journeyInk),
          const SizedBox(height: 12),
          JourneyHeading(admis ? 'Tes pistes post-bac' : 'Ton relevé du bac',
              subtitle: admis
                  ? 'Ton admission est confirmée.'
                  : depose
                      ? 'Relevé déposé. La confirmation est en attente.'
                      : 'Dépose ton relevé après ton admission pour ouvrir tes recommandations.'),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: admis
                ? () => _ouvrir(AppRoutes.recommandation3Signaux)
                : _busy
                    ? null
                    : _deposerBac,
            icon: Icon(
                admis
                    ? Icons.arrow_forward_rounded
                    : Icons.upload_file_outlined,
                size: 18),
            label: Text(admis ? 'Voir mes filières' : 'Déposer un relevé PDF'),
          ),
        ],
      ));
}
