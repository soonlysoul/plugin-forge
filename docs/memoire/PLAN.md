# Plan — plugin-forge

## Accord

- accord : « Oui » — 2026-12-14T18:38:51Z — cadrage 4b5a50a6a60a497ad039e5a17fc3cdd81ed7e2cc

## Étapes

### 1. Modèle et contrôle : plus de champ version

- but : MODELE.md M3, M4, M5, M17, M27 disent : pas de champ version (la version est le commit de main), CHANGELOG dont la première entrée est datée, validation stricte qui ne tolère que « No version specified », entrée du catalogue sans étiquette ; check.sh signale un champ version et une première entrée non datée
- fichiers : docs/MODELE.md, scripts/lib/check.sh, tests/integration/test_check.sh, tests/static/test_model.sh
- test : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/integration/test_check.sh
- vérification : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/static/test_model.sh
- commit : feat(modele): plus de champ version, la version est le commit
- statut : fait

### 2. Mise au modèle et charpente sans version

- but : conform retire le champ version de plugin.json et pose une entrée « ## AAAA-MM-JJ » quand la première n'est pas datée ; scaffold crée plugin.json sans version et un CHANGELOG à entrée datée
- fichiers : scripts/lib/conform.sh, scripts/lib/scaffold.sh, tests/integration/test_change.sh, tests/integration/test_scaffold.sh, tests/integration/test_create.sh
- test : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/integration/test_scaffold.sh
- vérification : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/integration/test_change.sh
- commit : feat(conform): retirer la version, dater le CHANGELOG
- statut : fait

### 3. Validation stricte qui tolère le seul avis de version

- but : tests/run-all.sh (copié dans chaque plugin créé), tests/static/test_manifest.sh et l'audit acceptent claude plugin validate --strict quand son seul avertissement est « No version specified », et échouent sur tout autre
- fichiers : tests/run-all.sh, tests/static/test_manifest.sh, scripts/lib/audit.sh, tests/integration/test_self.sh
- test : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/integration/test_self.sh
- vérification : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/static/test_manifest.sh
- commit : feat(validation): tolérer le seul avertissement « No version specified »
- statut : bloqué — sans objet : tout son contenu a été fait à l'étape 1 (écart du 2026-12-14) — validate_strict dans tests/lib.sh, run-all.sh et audit.sh, test_self.sh 307/307 et test_manifest.sh verts au journal de l'étape 1 ; ms_validate de market.sh valide le catalogue, dont les entrées github ne portent pas de version : rien à tolérer

### 4. CHANGELOG daté à chaque PR

- but : une commande forge.sh changelog-add <dir> <section> <texte> écrit sous l'entrée du jour ; la livraison de new et change exige une entrée ajoutée sur la branche (PARCOURS, skills new et change, conditions de fin)
- fichiers : scripts/lib/scaffold.sh ou une nouvelle bibliothèque, scripts/forge.sh, docs/PARCOURS.md, skills/new/SKILL.md, skills/change/SKILL.md, tests/integration/test_changelog.sh, tests/static/test_parcours.sh
- test : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/integration/test_changelog.sh
- vérification : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/static/test_parcours.sh
- commit : feat(changelog): une entrée datée par pull request
- statut : fait

### 5. Retrait du skill release

- but : skills/release, scripts/lib/release.sh et ses commandes, leurs tests et les règles de la garde qui leur sont propres disparaissent ; les mentions dans PARCOURS, MODELE (M23), les skills et le README renvoient à la fusion sur main et à /plugin-forge:marketplace
- fichiers : skills/release/, scripts/lib/release.sh, scripts/forge.sh, hooks/scripts/guard.sh, tests/integration/test_release.sh, tests/hooks/test_guard.sh, tests/static/test_skills.sh, tests/static/test_independence.sh, docs/PARCOURS.md, docs/MODELE.md, README.md
- test : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/static/test_skills.sh
- vérification : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/hooks/test_guard.sh
- commit : feat!: retirer le skill release, chaque fusion sur main publie
- statut : fait

### 6. Catalogue : ni version ni étiquette attendues

- but : market-status et market-add n'attendent plus d'étiquette <nom>--v<version>, signalent un plugin.json qui porte encore une version, et notent sans écart un dépôt privé ; le skill marketplace le dit
- fichiers : scripts/lib/market.sh, skills/marketplace/SKILL.md, tests/integration/test_market.sh, tests/helpers/fake-gh.sh
- test : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/integration/test_market.sh
- vérification : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/integration/test_market.sh
- commit : feat(market): ni version ni étiquette attendues, dépôt privé noté
- statut : fait

### 7. Faits de plateforme de la version

- but : la base de faits porte : sans version, validate avertit (sonde validate) et la version est le commit (documentation) ; le modèle cite ces faits
- fichiers : scripts/facts/facts.json, docs/MODELE.md, tests/static/test_facts.sh
- test : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/static/test_facts.sh
- vérification : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/scripts/forge.sh facts check
- commit : feat(faits): la version absente, avertissement et commit
- statut : fait

### 8. plugin-forge lui-même sans version

- but : son plugin.json perd la version, son CHANGELOG gagne l'entrée du jour, son README dit le mode de publication et la liste des skills sans release ; forge.sh check : 0 écart
- fichiers : chore(modele) : .claude-plugin/plugin.json, CHANGELOG.md, README.md, tests/static/test_manifest.sh
- test : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/static/test_manifest.sh
- vérification : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/scripts/forge.sh check /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit
- commit : chore(modele): plugin-forge sans champ version
- statut : fait

### 9. Vérifications finales

- but : suite complète verte, validation stricte au seul avis de version, check sans écart, déclencheurs, coût, mémoire en forme
- fichiers : aucun
- test : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/tests/run-all.sh
- vérification : bash /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit/scripts/forge.sh check /home/soon/Documents/plugins/chantiers/plugin-forge-version-commit
- commit : docs(memoire): vérifications finales
- statut : bloqué — suite 38 réussies, 1 échouée : test_reaudit, rouge avant ce plan — le fait bin-warns-in-strict est périmé depuis Claude Code 2.1.346 (validate --strict ne refuse plus bin/), hors du cadrage, à trancher par /plugin-forge:reaudit ; tous les autres contrôles de fin sont verts (check, triggers, cost, memory-check, changelog-check, validate_strict)

## Hypothèses et risques

- hypothèse : la branche part de la tête de la PR #7 (feat/releve-session, 24c2016) ; une fois #7 fusionnée, origin/main y est fusionné, jamais de push forcé
- hypothèse : un dépôt privé au catalogue est noté par market-status, pas compté comme écart (choix de Soon du 2026-12-14 : engineering et klart, privés)
- risque : la PR #7, ouverte, touche des fichiers voisins (PARCOURS, skills change et new, guard.sh) : conflit possible, réglé par fusion d'origin/main dans la branche
- risque : le skill release retiré : une session ou une habitude qui l'appelle ne le trouve plus ; README et PARCOURS renvoient à la fusion et à /plugin-forge:marketplace
- risque : les tests de latence des hooks échouent quand une autre suite charge le poste (leçon du 2026-12-09) : suite complète lancée poste calme
- hypothèse : CHANGELOG de plugin-forge : l'entrée « ## [Non publié] » de la PR #7 devient « ## 2026-12-09 », date de l'ouverture de la PR #7 : avec la version = le commit, une fusion publie et « non publié » n'a plus de sens ; à rétablir si Soon préfère la garder
- hypothèse : une branche qui dure plusieurs jours reçoit une entrée par jour : changelog-add date au jour (FORGE_TODAY dans les tests) ; changelog-check ne lit que la première entrée ; à fusionner à la main si Soon veut une seule entrée par PR
- hypothèse : un commit de mise au modèle (chore(modele)) n'ajoute pas de ligne : conform pose sa propre entrée quand la première n'est pas datée ; une PR de seule mise au modèle d'un plugin déjà daté ajoute la sienne à la livraison, que changelog-check exige
- hypothèse : Étape 5 : le mode « publier » reste accepté par tests/memory-form.sh (MF_MODES), que chaque plugin du modèle porte : aucune mémoire ne l'utilise et plus rien ne l'ouvre, mais le retirer change le contrôle de forme de tous les plugins — à trancher par la session principale ou à l'étape 9
- hypothèse : Étape 6 : la note d'un dépôt privé donne gh auth login et gh auth setup-git pour connecter un poste à GitHub ; la base de faits n'a aucun fait sur la lecture d'une source github privée par Claude Code (installation par les identifiants git du poste, mise à jour automatique en arrière-plan) : à vérifier sur la documentation du jour, au ré-audit ou à l'étape 7
- hypothèse : Étape 6 : MODELE.md M27 ne dit rien d'un dépôt privé au catalogue (noté, pas un écart, chaque poste connecté à GitHub) : la règle vient du cadrage « dépôt privé au catalogue » ; à porter dans M27 à l'étape 7 (qui touche MODELE.md) ou à laisser au cadrage
- hypothèse : Étape 8 : le README dit que la mise à jour automatique s'active par /plugin → Marketplaces → soon → Enable auto-update et arrive quelques minutes après le premier message, /reload-plugins l'appliquant : repris du README du catalogue (branche refonte-catalogue) ; aucun fait de la base ne le dit ni ne le sonde (manifest-version-absent-commit, à vérifier, couvre seulement le calcul de la version) — à porter dans la base au ré-audit si Soon le veut
- hypothèse : Étape 8 : lignes du README périmées, hors de l'étape, laissées telles quelles : le dépôt soonlysoul/plugin-claude est déjà renommé plugin-forge et plugin-forge est au catalogue sur main, mais l'introduction dit encore le remplacement à faire par « la pull request du catalogue qui suit ce travail » et le renommage à Soon (gh repo rename), et l'installation « que Soon renomme » ; test_self.sh exige « gh repo rename » : à corriger dans une étape à part, test compris

## Gestes sortants

- push de la branche chore/version-commit sur soonlysoul/plugin-forge (public)
- pull request chore/version-commit → main sur soonlysoul/plugin-forge, ouverte quand la PR #7 est fusionnée ; si elle ne l'est pas encore à la livraison, base feat/releve-session

## Écarts après l'accord

- 2026-12-14 : l'étape 1 prend aussi la tolérance de validation de l'étape 3 (tests/run-all.sh, tests/static/test_manifest.sh, audit.sh) et la mise au modèle de plugin-forge lui-même de l'étape 8 (plugin.json sans version, entrée datée au CHANGELOG) : sa propre suite contrôle plugin-forge (test_self.sh : forge check, validate --strict), elle ne peut être verte qu'avec les trois ; deux commits, feat(modele) puis chore(modele) ; l'étape 3 garde ce qui reste, l'étape 8 le README
- 2026-12-14 : étape 1 : la suite reste rouge (30 réussies, 9 échouées) sur ce que les étapes 2 et 5 changent : test_scaffold, test_create, test_change, test_components, test_context_plugin et test_usage_memory, parce que scaffold et conform écrivent encore une version et une entrée « ## [x.y.z] » (étape 2) ; test_release, parce que release.sh exige et écrit une version (étape 5) ; test_independence, qui les rejoue. Leurs appels directs à claude plugin validate --strict passeront à validate_strict quand la charpente perdra sa version (étape 2, ou le reste de l'étape 3)
- 2026-12-14 : hors du plan version : test_reaudit et le contrôle bin/ de test_components échouent déjà sur HEAD (4afb1b3) : Claude Code 2.1.346 ne refuse plus bin/ en strict, le fait bin-warns-in-strict est en écart au ré-audit ; à trancher par /plugin-forge:reaudit, pas dans ce plan
- 2026-12-14 : étape 2 : touche aussi tests/integration/test_components.sh, test_context_plugin.sh et test_usage_memory.sh, hors de la liste de l'étape : leur appel direct à claude plugin validate --strict sur un plugin créé passe à validate_strict (la règle M17 a changé, ce n'est pas un affaiblissement) ; test_components n'attend plus 0.1.0 dans le manifeste et vérifie qu'il reste sans champ version
- 2026-12-14 : étape 2 : conform remplace aussi, mot pour mot, l'en-tête que l'ancienne charpente écrivait au CHANGELOG (« # Journal des versions » et la phrase « versionnage SemVer ») par celui du modèle, sans numéro de version ; tout autre en-tête reste tel quel. Même commit « chore(modele): fichiers racine » que l'entrée datée
- 2026-12-14 : étape 2 : le contrôle « fait de plateforme : bin/ fait échouer la validation stricte » de test_components passe désormais pour une autre raison : la charpente n'a plus de version, et claude plugin validate --strict échoue sur « No version specified », pas sur bin/ (Claude Code 2.1.346 n'en fait plus qu'une note). Le passer à validate_strict lui rendrait son sens — et son rouge d'avant le plan ; ce changement a été refusé dans le contexte de l'étape 2 (consigne : ne pas toucher au contrôle bin/) : à trancher avec le ré-audit du fait bin-warns-in-strict
- 2026-12-14 : étape 4 : CHANGELOG.md de plugin-forge gagne deux lignes sous l'entrée du 2026-12-14 (Ajouté : changelog-add et changelog-check ; Modifié : le parcours), écrites avec forge.sh changelog-add — hors de la liste des fichiers de l'étape, mais c'est la règle que l'étape pose ; l'étape 8 garde le README
- 2026-12-14 : Étape 5 : test_self.sh — le CHANGELOG garde l'historique : une commande citée existe, ou une rubrique « ### Retiré » la nomme (la ligne Retiré du 2026-12-14 nomme les sept commandes release-*) ; l'entrée 0.1.0, qui cite forge.sh release-check, n'est pas réécrite
- 2026-12-14 : Étape 5 : test_independence.sh rejoue test_market.sh à la place de test_release.sh retiré (la suite du catalogue lit la marketplace du poste) ; test_parcours.sh : PINNED sans release, budget 1626 → 1345 (moins les 281 octets de la description de release), épingle de marketplace 306 → 271 après sa description raccourcie
- 2026-12-14 : Étape 6 : touche aussi tests/static/test_skills.sh (trois règles clés du skill marketplace : ni version ni étiquette, plugin.json versionné corrigé par change, dépôt privé noté), README.md (les seules lignes de market-status et market-add) et CHANGELOG.md (une ligne Modifié par changelog-add), hors de la liste de l'étape ; le reste du README reste à l'étape 8
- 2026-12-14 : Étape 6 : test_market.sh — assertions changées parce que la règle a changé : plus d'étiquette attendue (ok de plugin-nixos sans version ni étiquette, l'écart « étiquette absente » de plugin-motion devient une note de dépôt privé, la lecture manquée du catalogue en ordre porte sur le dépôt au lieu des étiquettes) ; une entrée versionnée est un écart quelle que soit la version du plugin.json ; un plugin.json versionné est un écart (plugin-sql, 0.3.0) ; plugin-orphelin hors catalogue sans version affichée ; market-add : plus d'avertissement d'étiquette, avertissement de version pour plugin-neuf (description du fixture « Un plugin neuf | encore versionné. ») ; le dépôt privé passe du refus à l'entrée écrite avec une note ; le décompte reste 10 écarts
- 2026-12-14 : Étape 7 : MODELE.md cite aussi manifest-version-absent-warns en M4 (son contrôle dit l'avertissement de l'entrée à la racine) et manifest-version-absent-commit en M27 (l'entrée github sans version suit le commit) ; M27 gagne la phrase du dépôt privé noté, sa raison, sa source Soon « dépôt privé au catalogue » et, dans son contrôle, « dépôt privé noté sans écart » ; test_model.sh contrôle ces citations
- 2026-12-14 : Étape 8 : les contrôles du README vont dans tests/integration/test_self.sh, qui confronte le README au disque, et non dans tests/static/test_manifest.sh, harnais copié dans chaque plugin créé : mode de publication sans version et mise à jour à la main, « publication » dite de la seule fusion sur main, ligne datée du CHANGELOG, changelog-add et changelog-check à la syntaxe de forge.sh help, règles M3 M4 M5 M17 M27 citées et présentes dans MODELE.md, validate_strict au dépannage, skills nommés et lignes du tableau égaux aux skills du disque ; plugin.json et le CHANGELOG étaient faits à l'étape 1 ; message de commit docs(readme): … plutôt que chore(modele): …, au choix de la session principale
- 2026-12-14 : étape 8 commitée en docs(readme) et non chore(modele) : plugin.json et CHANGELOG étaient déjà à l'étape 1, il ne restait que le README ; ses contrôles vont dans test_self.sh, test_manifest.sh étant copié dans chaque plugin créé
