import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/api_service.dart';
import '../../models/user_models.dart';
import '../../services/auth_service.dart';
import '../../services/base_service.dart';
import '../../services/app_preferences.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_routes.dart';
import '../../utils/image_utils.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_pill.dart';
import '../../widgets/identity_card.dart';
import '../../widgets/stats_row.dart';

/// Profil utilisateur — style iOS Settings.
/// Carte identité + 3 stats + sections groupées (Parcours / Préférences / Sécurité / À propos).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nom = '';
  String _email = '';
  String _niveauEtude = '';
  String _objectif = '';
  String _etablissement = '';
  String? _photoUrl;
  int _favorisCount = 0;
  int _rdvCount = 0;
  int _recoCount = 0;
  String _role = 'Élève';
  bool _isStudent = false;
  AppPillVariant _roleVariant = AppPillVariant.primary;
  bool _notificationsOn = true;
  bool _darkMode = false;
  bool _totpEnabled = false;
  EleveResponse? _eleve;
  String? _profileLoadError;
  bool _profileLoading = false;
  String _language = 'Français';

  String get _niveauLabel =>
      const {
        'COLLEGE': 'Collège',
        'LYCEE_2ND': 'Seconde',
        'LYCEE_1ERE': 'Première',
        'LYCEE_TLE': 'Terminale',
        'BAC_1': 'Licence 1',
        'BAC_2': 'Licence 2',
        'BAC_3': 'Licence 3',
      }[_niveauEtude.toUpperCase()] ??
      _niveauEtude;

  @override
  void initState() {
    super.initState();
    _darkMode = AppPreferences.themeMode.value == ThemeMode.dark;
    _language = switch (AppPreferences.locale.value.languageCode) {
      'en' => 'English',
      'pt' => 'Português',
      _ => 'Français'
    };
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _profileLoading = true);
    try {
      final nom = await BaseService.readSecure('user_nom') ?? '';
      final prenom = await BaseService.readSecure('user_prenom') ?? '';
      final email = await BaseService.readSecure('user_email') ?? '';
      final role = await BaseService.readSecure('user_role') ?? 'ELEVE';
      final trackingId = await BaseService.readSecure('user_tracking_id');
      final niveauEtude =
          await BaseService.readSecure('user_niveau_etude') ?? '';
      final filiere = await BaseService.readSecure('user_filiere') ?? '';
      final metierSouhaite =
          await BaseService.readSecure('user_metier_souhaite') ?? '';
      final etablissementActuel =
          await BaseService.readSecure('user_etablissement_actuel') ?? '';
      final photoUrl = await BaseService.readSecure('user_photo_url');
      String pretty = role;
      AppPillVariant variant = AppPillVariant.primary;
      switch (role.toUpperCase()) {
        case 'ELEVE':
          pretty = 'Élève 🎓';
          variant = AppPillVariant.primary;
          break;
        case 'PARENT':
          pretty = 'Parent 👨‍👩‍👧';
          variant = AppPillVariant.warning;
          break;
        case 'CONSEILLER':
          pretty = 'Conseiller 💼';
          variant = AppPillVariant.success;
          break;
        case 'ADMIN':
        case 'SUPER_ADMIN':
          pretty = 'Administrateur 🛡️';
          variant = AppPillVariant.error;
          break;
      }
      if (mounted) {
        setState(() {
          _nom = '$prenom $nom'.trim();
          _email = email;
          _niveauEtude = niveauEtude;
          _objectif = metierSouhaite.isNotEmpty ? metierSouhaite : filiere;
          _etablissement = etablissementActuel;
          _photoUrl = photoUrl;
          _role = pretty;
          _isStudent = role.toUpperCase() == 'ELEVE' &&
              trackingId != null &&
              trackingId.isNotEmpty;
          _roleVariant = variant;
        });
      }
      await _refreshFromBackend(role);
      await _loadDynamicStats(role);
      if (role.toUpperCase() == 'ELEVE') {
        try {
          _totpEnabled = await AuthService().getTotpStatus();
        } catch (_) {}
        if (mounted) setState(() {});
      }
    } catch (_) {
      // pas grave
    } finally {
      if (mounted) setState(() => _profileLoading = false);
    }
  }

  Future<void> _refreshFromBackend(String role) async {
    final trackingId = await BaseService.readSecure('user_tracking_id');
    if (trackingId == null || trackingId.isEmpty) return;
    if (role.toUpperCase() != 'ELEVE') return;

    try {
      final eleve = await AuthService().getEleve(trackingId);
      _eleve = eleve;
      _profileLoadError = null;
      await AuthService().saveEleveProfile(eleve);
      if (!mounted) return;
      setState(() {
        _nom = eleve.nomComplet.trim();
        _email = eleve.email;
        _niveauEtude = eleve.niveauEtude ?? '';
        _objectif = (eleve.metierSouhaite?.isNotEmpty ?? false)
            ? eleve.metierSouhaite!
            : (eleve.filiere ?? '');
        _etablissement = eleve.etablissementActuel ?? _etablissement;
        _photoUrl = eleve.photoUrl ?? _photoUrl;
      });
    } catch (error) {
      // /auth/me still provides the actual identity when the student profile
      // endpoint is temporarily unavailable (for example during API throttling).
      try {
        final me = await AuthService().getMe();
        final prenom = (me['prenom'] as String?)?.trim() ?? '';
        final nom = (me['nom'] as String?)?.trim() ?? '';
        final email = (me['email'] as String?)?.trim() ?? '';
        if (prenom.isNotEmpty || nom.isNotEmpty || email.isNotEmpty) {
          if (mounted) {
            setState(() {
              _nom = '$prenom $nom'.trim();
              _email = email;
            });
          }
        }
      } catch (_) {}
      _profileLoadError = error is Exception
          ? 'Le profil élève ne répond pas. Tes informations enregistrées restent disponibles.'
          : 'Impossible de récupérer le profil élève pour le moment.';
      if (mounted) setState(() {});
    }
  }

  Future<void> _loadDynamicStats(String role) async {
    final trackingId = await BaseService.readSecure('user_tracking_id');
    if (trackingId == null || trackingId.isEmpty) return;
    if (role.toUpperCase() != 'ELEVE') return;

    try {
      final api = ApiService();
      final stats = await Future.wait<Object>([
        api.explorer
            .getFavorisUtilisateur(trackingId, size: 100)
            .then<Object>((page) => page.content.length)
            .catchError((_) => 0),
        api.interaction
            .getRDVEleve(trackingId)
            .then<Object>((rdvs) => rdvs.length)
            .catchError((_) => 0),
        api.prediction
            .recommander3Signaux(trackingId)
            .then<Object>((recs) => recs.top.length)
            .catchError((_) => 0),
      ]);
      if (!mounted) return;
      setState(() {
        _favorisCount = stats[0] as int;
        _rdvCount = stats[1] as int;
        _recoCount = stats[2] as int;
      });
    } catch (_) {}
  }

  Future<void> _setDarkMode(bool value) async {
    await AppPreferences.setDarkMode(value);
    if (mounted) setState(() => _darkMode = value);
  }

  Future<void> _chooseLanguage() async {
    final selected = await showDialog<String>(
        context: context,
        builder: (context) =>
            SimpleDialog(title: const Text('Choisir la langue'), children: [
              for (final option in const [
                ('fr', 'Français'),
                ('en', 'English'),
                ('pt', 'Português')
              ])
                SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, option.$1),
                    child: Text(option.$2)),
            ]));
    if (selected == null) return;
    await AppPreferences.setLocale(selected);
    if (mounted)
      setState(() => _language = switch (selected) {
            'en' => 'English',
            'pt' => 'Português',
            _ => 'Français'
          });
  }

  Future<void> _editProfileField(String field) async {
    final controller = TextEditingController(
        text: field == 'objectif' ? _objectif : _etablissement);
    final value = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
              title: Text(
                  field == 'objectif' ? 'Mon objectif' : 'Mon établissement'),
              content: TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: InputDecoration(
                      labelText: field == 'objectif'
                          ? 'Métier ou filière visée'
                          : 'Nom de l’établissement')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler')),
                FilledButton(
                    onPressed: () =>
                        Navigator.pop(context, controller.text.trim()),
                    child: const Text('Enregistrer'))
              ],
            ));
    if (value == null || value.isEmpty || _eleve == null) return;
    final e = _eleve!;
    final type = TypeApprenant.values
            .where((v) => v.name == e.typeApprenant)
            .firstOrNull ??
        TypeApprenant.LYCEEN;
    try {
      final updated = await ApiService().modifierEleve(
          e.trackingId,
          EleveRequest(
            nom: e.nom,
            prenom: e.prenom,
            email: e.email,
            typeApprenant: type,
            telephone: e.telephone,
            niveauEtude: e.niveauEtude,
            filiere: field == 'objectif' ? value : e.filiere,
            etablissementActuel:
                field == 'etablissement' ? value : e.etablissementActuel,
            metierSouhaite: field == 'objectif' ? value : e.metierSouhaite,
          ));
      await AuthService().saveEleveProfile(updated);
      _eleve = updated;
      if (mounted)
        setState(() {
          _objectif = (updated.metierSouhaite?.isNotEmpty ?? false)
              ? updated.metierSouhaite!
              : updated.filiere ?? '';
          _etablissement = updated.etablissementActuel ?? '';
        });
    } catch (error) {
      _showMessage('Modification impossible : $error');
    }
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final values = await showDialog<List<String>>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Changer le mot de passe'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: current,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Mot de passe actuel')),
                TextField(
                    controller: next,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Nouveau mot de passe')),
                TextField(
                    controller: confirm,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Confirmer le nouveau mot de passe')),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler')),
                FilledButton(
                    onPressed: () => Navigator.pop(
                        context, [current.text, next.text, confirm.text]),
                    child: const Text('Mettre à jour'))
              ],
            ));
    if (values == null) return;
    if (values[1].length < 8 || values[1] != values[2]) {
      _showMessage('Vérifie la confirmation et utilise au moins 8 caractères.');
      return;
    }
    try {
      await AuthService().changePassword(values[0], values[1]);
      _showMessage('Mot de passe modifié. Reconnecte-toi avec le nouveau.');
      await AuthService().logout();
      if (mounted)
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    } catch (_) {
      _showMessage('Mot de passe actuel incorrect ou service indisponible.');
    }
  }

  Future<void> _editIdentity() async {
    final e = _eleve;
    if (e == null) return;
    final firstName = TextEditingController(text: e.prenom);
    final lastName = TextEditingController(text: e.nom);
    final phone = TextEditingController(text: e.telephone ?? '');
    final values = await showDialog<List<String>>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Modifier mon profil'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: firstName,
                    decoration: const InputDecoration(labelText: 'Prénom')),
                TextField(
                    controller: lastName,
                    decoration: const InputDecoration(labelText: 'Nom')),
                TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Téléphone')),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, [
                          firstName.text.trim(),
                          lastName.text.trim(),
                          phone.text.trim()
                        ]),
                    child: const Text('Enregistrer')),
              ],
            ));
    if (values == null) return;
    if (values[0].isEmpty || values[1].isEmpty) {
      _showMessage('Le prénom et le nom sont obligatoires.');
      return;
    }
    try {
      final type = TypeApprenant.values
              .where((v) => v.name == e.typeApprenant)
              .firstOrNull ??
          TypeApprenant.LYCEEN;
      final updated = await ApiService().modifierEleve(
          e.trackingId,
          EleveRequest(
            nom: values[1],
            prenom: values[0],
            email: e.email,
            telephone: values[2].isEmpty ? null : values[2],
            typeApprenant: type,
            niveauEtude: e.niveauEtude,
            filiere: e.filiere,
            etablissementActuel: e.etablissementActuel,
            metierSouhaite: e.metierSouhaite,
          ));
      await AuthService().saveEleveProfile(updated);
      _eleve = updated;
      if (mounted) setState(() => _nom = updated.nomComplet.trim());
    } catch (_) {
      _showMessage('Impossible d’enregistrer les changements pour le moment.');
    }
  }

  Future<void> _manageTotp() async {
    if (!_totpEnabled) {
      await Navigator.pushNamed(context, AppRoutes.totpSetup);
      try {
        _totpEnabled = await AuthService().getTotpStatus();
      } catch (_) {}
      if (mounted) setState(() {});
      return;
    }
    final disable = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Authentification à deux facteurs'),
              content: const Text(
                  'La validation en deux étapes est active sur ce compte.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Garder activée')),
                TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Désactiver'))
              ],
            ));
    if (disable == true) {
      await AuthService().disableTotp();
      if (mounted) setState(() => _totpEnabled = false);
    }
  }

  void _showMessage(String message) {
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
        ),
        title: const Text('Se déconnecter ?'),
        content:
            const Text('Tu devras te reconnecter pour accéder à ton compte.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await AuthService().logout();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        title: const Text('Profil'),
        actions: [
          if (_isStudent)
            IconButton(
              tooltip: 'Modifier mon profil',
              icon: const Icon(Icons.manage_accounts_outlined, color: null),
              onPressed: _editIdentity,
            ),
          if (_isStudent)
            IconButton(
              tooltip: 'Modifier mon niveau scolaire',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final updated = await Navigator.pushNamed(
                  context,
                  AppRoutes.selectionNiveau,
                  arguments: true,
                );
                if (mounted && updated == true)
                  await _refreshFromBackend('ELEVE');
              },
            ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // ─── Identité ────────────────────────────────────────────────
          IdentityCard(
            nom: _nom.isEmpty ? 'Utilisateur' : _nom,
            email: _email.isEmpty ? '—' : _email,
            photoUrl: _photoUrl != null ? resolveImageUrl(_photoUrl) : null,
            roleLabel: _role,
            roleVariant: _roleVariant,
            darkMode: dark,
          ),
          if (_profileLoading || _profileLoadError != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  if (_profileLoading)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    const Icon(Icons.info_outline, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _profileLoading
                          ? 'Synchronisation du profil…'
                          : _profileLoadError!,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  if (!_profileLoading)
                    IconButton(
                      tooltip: 'Réessayer',
                      onPressed: _load,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),

          // ─── Stats rapides ──────────────────────────────────────────
          StatsRow(items: [
            StatItem(
              value: '$_favorisCount',
              label: 'Favoris',
              icon: Icons.favorite_rounded,
              color: AppColors.error,
            ),
            StatItem(
              value: '$_recoCount',
              label: 'Recommandations',
              icon: Icons.psychology_alt_rounded,
              color: AppColors.primary,
            ),
            StatItem(
              value: '$_rdvCount',
              label: 'RDV à venir',
              icon: Icons.event_rounded,
              color: AppColors.accent,
            ),
          ]),
          const SizedBox(height: AppSpacing.lg),

          // ─── Mon parcours ───────────────────────────────────────────
          _Section(
            title: 'Mon parcours',
            children: [
              _Tile(
                icon: Icons.school_rounded,
                iconColor: AppColors.primary,
                title: 'Niveau actuel',
                trailing: _TrailingText(
                  _niveauEtude.isEmpty ? 'Non renseigné' : _niveauLabel,
                ),
                onTap: () async {
                  final updated = await Navigator.pushNamed(
                    context,
                    AppRoutes.selectionNiveau,
                    arguments: true,
                  );
                  if (updated == true) await _refreshFromBackend('ELEVE');
                },
              ),
              _Tile(
                icon: Icons.school_rounded,
                iconColor: AppColors.success,
                title: 'Université / Établissement',
                trailing: _TrailingText(
                  _etablissement.isEmpty ? 'Non renseigné' : _etablissement,
                ),
                onTap: () => _editProfileField('etablissement'),
              ),
              _Tile(
                icon: Icons.flag_rounded,
                iconColor: AppColors.success,
                title: 'Objectif',
                trailing: _TrailingText(
                  _objectif.isEmpty ? 'Non renseigné' : _objectif,
                ),
                onTap: () => _editProfileField('objectif'),
              ),
              _Tile(
                icon: Icons.history_rounded,
                iconColor: AppColors.accent,
                title: 'Mes bulletins',
                onTap: () => Navigator.pushNamed(
                    context, AppRoutes.bulletinsHistorique, arguments: {
                  'niveauCode': _niveauEtude,
                  'niveauLabel': _niveauLabel
                }),
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // ─── Préférences ────────────────────────────────────────────
          _Section(
            title: 'Préférences',
            children: [
              _Tile(
                icon: Icons.language_rounded,
                iconColor: AppColors.primary,
                title: 'Langue',
                trailing: Text(_language,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    )),
                onTap: _chooseLanguage,
              ),
              _Tile(
                icon: Icons.notifications_active_rounded,
                iconColor: AppColors.warning,
                title: 'Notifications',
                trailing: Switch(
                  value: _notificationsOn,
                  onChanged: (v) => setState(() => _notificationsOn = v),
                  activeColor: AppColors.primary,
                ),
                onTap: null,
              ),
              _Tile(
                icon: Icons.dark_mode_rounded,
                iconColor: AppColors.textMedium,
                title: 'Mode sombre',
                trailing: Switch(
                    value: _darkMode,
                    onChanged: _setDarkMode,
                    activeColor: AppColors.primary),
                onTap: () => _setDarkMode(!_darkMode),
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // ─── Sécurité ───────────────────────────────────────────────
          _Section(
            title: 'Sécurité',
            children: [
              _Tile(
                icon: Icons.lock_outline_rounded,
                iconColor: AppColors.primary,
                title: 'Changer le mot de passe',
                onTap: _changePassword,
              ),
              _Tile(
                icon: Icons.shield_outlined,
                iconColor: AppColors.success,
                title: 'Authentification 2FA',
                trailing: AppPill(
                  label: _totpEnabled ? 'Activé' : 'Désactivé',
                  variant: _totpEnabled
                      ? AppPillVariant.success
                      : AppPillVariant.warning,
                  icon: _totpEnabled ? Icons.check : Icons.shield_outlined,
                ),
                onTap: _manageTotp,
              ),
              _Tile(
                icon: Icons.logout_rounded,
                iconColor: AppColors.error,
                title: 'Se déconnecter',
                iconOnError: true,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  _logout();
                },
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // ─── À propos ───────────────────────────────────────────────
          _Section(
            title: 'À propos',
            children: [
              _Tile(
                icon: Icons.description_outlined,
                iconColor: AppColors.textMedium,
                title: 'Conditions générales',
                onTap: () {},
              ),
              _Tile(
                icon: Icons.privacy_tip_outlined,
                iconColor: AppColors.textMedium,
                title: 'Confidentialité',
                onTap: () {},
              ),
              _Tile(
                icon: Icons.info_outline_rounded,
                iconColor: AppColors.textMedium,
                title: 'Version',
                trailing: Text(
                  '1.2.0',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                onTap: null,
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

// ─── Sous-widgets ──────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.xs,
            bottom: AppSpacing.sm,
          ),
          child: Text(
            title.toUpperCase(),
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isLast;
  final bool iconOnError;

  const _Tile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.trailing,
    this.onTap,
    this.isLast = false,
    this.iconOnError = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : Border(
                  bottom: BorderSide(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white12
                        : AppColors.borderSubtle,
                    width: 1,
                  ),
                ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: (iconOnError ? AppColors.error : iconColor)
                    .withOpacity(0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 18,
                color: iconOnError ? AppColors.error : iconColor,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: iconOnError
                      ? AppColors.error
                      : Theme.of(context).colorScheme.onSurface,
                  fontWeight: iconOnError ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ],
            if (onTap != null && trailing == null) ...[
              const SizedBox(width: AppSpacing.sm),
              Icon(Icons.chevron_right,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  size: 18),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrailingText extends StatelessWidget {
  final String text;

  const _TrailingText(this.text);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.right,
        style: AppTextStyles.bodyMedium.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
