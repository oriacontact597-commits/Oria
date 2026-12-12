# Audit du catalogue des établissements

**État au 19 novembre 2026.** Audit des sources statiques et du parcours Explorer; les données déjà présentes en base restent à corriger via une migration de données ou un import contrôlé.

## Constats vérifiés

- Le seed `oria-fronted-main/seed/seed_etablissements.sh` contient 97 lignes de fiches portant toutes un identifiant `TG-*`. Il ne renseigne pas `countryCode`; l'API les classe donc au Togo par défaut.
- Dans ces 97 fiches, 90 affichent Lomé, 46 n'ont pas d'adresse, 69 n'ont pas de site et 46 ont une description générique. Ces chiffres viennent d'une lecture statique du seed, sans l'exécuter.
- L'extraction complète des 97 lignes et leurs champs est disponible dans [`AUDIT_DETAIL_SEED_TOGO.csv`](AUDIT_DETAIL_SEED_TOGO.csv), avec les champs manquants et les incohérences de ville déduites du nom signalés pour vérification.
- La génération rapprochait les noms par similarité de préfixe et utilisait Lomé comme ville de secours. Cela a associé des informations d'une école à une autre et a produit des lieux erronés.
- Exemples à corriger dans le catalogue existant : ENS d'Atakpamé est située à Atakpamé et publique; IFNTI est à Sokodé; ESCG est à Tsévié; ISTA-Kara est à Kara; LUCAS est une institution privée. Le seed actuel donne respectivement plusieurs de ces fiches comme Lomé et/ou privé/public à tort.
- Le référentiel Togo fourni pour 2025-2026 comprend 97 établissements. Une publication officielle annonce 115 établissements reconnus pour 2026-2027 : le nombre 97 ne doit donc plus être présenté comme le catalogue actuel complet.

## Universités publiques : villes confirmées

Les quatre universités publiques du Bénin et les neuf universités publiques de Côte d'Ivoire sont consignées avec leurs liens institutionnels dans [`universites_publiques_verifiees.json`](../oria-fronted-main/seed/universites_publiques_verifiees.json). Les lieux manquants dans les fiches doivent être alignés sur cette liste; l'adresse postale n'est renseignée que lorsqu'une source institutionnelle la confirme.

| Pays | Université | Ville confirmée |
|---|---|---|
| Bénin | UAC | Abomey-Calavi |
| Bénin | Université de Parakou | Parakou |
| Bénin | UNSTIM | Abomey |
| Bénin | Université Nationale d'Agriculture | Kétou |
| Côte d'Ivoire | UFHB | Abidjan, Cocody |
| Côte d'Ivoire | Université Nangui Abrogoua | Abidjan, Abobo-Adjamé |
| Côte d'Ivoire | UAO | Bouaké |
| Côte d'Ivoire | UJLoG | Daloa |
| Côte d'Ivoire | UPGC | Korhogo |
| Côte d'Ivoire | Université de Man | Man |
| Côte d'Ivoire | UVCI | Abidjan |
| Côte d'Ivoire | Université de San-Pédro | San-Pédro |
| Côte d'Ivoire | Université de Bondoukou | Bondoukou |

## Corrections appliquées dans cette passe

- Le générateur du seed n'accepte maintenant que des noms exactement rapprochés. Il ignore avec un avertissement les fiches sans ville et adresse validées, au lieu de leur attribuer Lomé et des formations inventées.
- Explorer associe désormais les logos UAC, Parakou, UNSTIM et UNA-Bénin aux fiches béninoises, et UFHB, UNA, UAO, UJLoG, UPGC, Man et Bondoukou aux fiches ivoiriennes. Il ne confond pas les deux UNA.
- Les fiches qui n'ont pas encore de logo ou photo officiels affichent un visuel d'attente soigné avec les initiales de l'établissement; ce visuel n'est pas présenté comme le logo officiel.
- Les logos UVCI ne doivent pas être copiés sans autorisation : ses conditions d'utilisation interdisent la réutilisation de ses marques et photos sans accord.

## Suite nécessaire pour fiabiliser toute la base

1. Comparer chaque fiche Togo avec la liste ministérielle 2026-2027, et marquer les établissements non confirmés comme « à vérifier » au lieu de les présenter comme reconnus.
2. Corriger ville, pays, statut public/privé, adresse, site, formations et doublons à partir d'une source officielle propre à l'établissement.
3. Ajouter les 13 universités publiques Bénin/Côte d'Ivoire absentes de la base, après déduplication par pays + nom normalisé; ne pas créer un import aveugle à partir du seul référentiel de contrôle.
4. Obtenir les logos officiels manquants ou une autorisation de réutilisation, conserver l'URL/source/licence avec chaque média, puis compléter les images des autres établissements.
5. Ajouter au modèle d'établissement des champs de provenance et de date de vérification, ainsi qu'un statut de validation distinct de `estPublie`.

## Sources officielles

- Togo, liste ministérielle 2025-2026 : [PDF du ministère](https://edusup.gouv.tg/wp-content/uploads/2025/10/LISTE-DES-ETS-RENTREE-2025-2026.pdf).
- Togo, annonce officielle 2026-2027 : [115 établissements reconnus](https://www.republiquetogolaise.tg/education/0909-12261-enseignement-superieur-115-etablissements-reconnus-pour-l-annee-academique-2026-2027).
- Bénin : [liste ministérielle des universités publiques](https://enseignementsuperieur.gouv.bj/universites/TYPE_UNIVERSITE_UNIVERSITE), [UNSTIM - contact](https://unstim.bj/contact), [UNA - contact](https://www.una.bj/?page_id=792), [Université de Parakou](https://univ-parakou.bj/).
- Côte d'Ivoire : [ministère - liste des universités](https://www.enseignement.gouv.ci/accueil), [publication ministérielle sur les universités et leurs villes](https://www.enseignement.gouv.ci/actualite/333), [Université de Bondoukou](https://ubkou.edu.ci/).
- Images : logos pris sur les sites officiels [UFHB](https://univ-fhb.edu.ci/), [UNA Côte d'Ivoire](https://una.una.edu.ci/), [UPGC](https://www.univ-pgc.edu.ci/), [UAO](https://univ-ao.edu.ci/), [UJLoG](https://ujlog.uvci.edu.ci/), [Université de Man](https://www.univ-man.edu.ci/), [Université de Bondoukou](https://ubkou.edu.ci/), [UNSTIM](https://unstim.bj/) et [UNA Bénin](https://www.una.bj/). Les [conditions d'utilisation UVCI](https://www.profere.uvci.edu.ci/website/cgu.html) demandent une autorisation pour réutiliser son logo et ses photos.
