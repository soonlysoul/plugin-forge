#!/usr/bin/env bash
# forge.sh scaffold: the frame of a plugin of the model, which passes its own suite.
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
. "$PLUGIN_ROOT/tests/helpers/forge.sh"
SUITE="charpente d'un plugin généré"
isolate
d=$TMP/plugin-essai

ko "nom hors forme refusé" forge scaffold "$TMP/x" essai "Un essai."
ko "nom qui se lit comme un plugin d'Anthropic refusé" forge scaffold "$TMP/y" plugin-claude "Un essai."
[[ ! -e $TMP/x/.claude-plugin && ! -e $TMP/y/.claude-plugin ]] && pass "un refus n'écrit rien" || fail "un refus n'écrit rien"
ok "scaffold pose la charpente" forge scaffold "$d" plugin-essai "Relit les migrations SQL."
for f in .claude-plugin/plugin.json .claude-plugin/marketplace.json LICENSE README.md CHANGELOG.md .gitignore \
  tests/run-all.sh tests/lib.sh tests/memory-form.sh tests/components-form.sh tests/static/test_manifest.sh \
  tests/static/test_memory.sh tests/static/test_components.sh docs/memoire/ETAT.md docs/memoire/CADRAGE.md; do
  [[ -s $d/$f ]] && pass "$f écrit" || fail "$f écrit"
done
has "licence MIT au nom de Soon, année du jour" "$(cat "$d/LICENSE")" "Copyright (c) 2026 Soon"
has "la suite d'un plugin généré alerte sans échouer au-delà du budget" "$(cat "$d/tests/run-all.sh")" "OVER_BUDGET=alert"
has "README en français par défaut" "$(cat "$d/README.md")" "## Dépannage"
[[ ! -d $d/.git ]] && pass "scaffold ne crée pas de dépôt et ne commite rien" || fail "scaffold ne crée pas de dépôt et ne commite rien"
ko "scaffold refuse un plugin existant" forge scaffold "$d" plugin-essai "Autre."

# No version anywhere (M3, M4): the version is the commit of main. The CHANGELOG opens on an entry
# dated the day of the scaffold (M5) and announces no version numbering.
ok "plugin.json sans champ version : la version est le commit de main" jq -e 'has("version") | not' "$d/.claude-plugin/plugin.json"
ok "marketplace locale : l'entrée sans version" jq -e '.plugins[0] | has("version") | not' "$d/.claude-plugin/marketplace.json"
changelog=$(cat "$d/CHANGELOG.md")
same "CHANGELOG : la première entrée est datée du jour" "$(grep -m 1 '^## ' <<<"$changelog")" "## $FORGE_TODAY"
has "CHANGELOG : la charpente, sous l'entrée du jour" "$changelog" $'### Ajouté\n\n- Charpente du plugin.'
lacks "CHANGELOG : aucun versionnage SemVer annoncé" "$changelog" "SemVer"
lacks "CHANGELOG : aucune entrée numérotée" "$changelog" "## ["
has "CHANGELOG : une entrée datée par pull request, dit l'en-tête" "$(awk '/^## / { exit } { print }' <<<"$changelog")" "## AAAA-MM-JJ"

ko "charpente neuve : le README reste à compléter" forge check "$d"
same "c'est le seul écart" "$(grep -c '^\[' <<<"$OUT")" "1"
has "écart du README" "$OUT" "[racine] README.md"
sed -i -E 's/^(À compléter).*/Demande « relis cette migration ».\n/' "$d/README.md"
ok "README complété : aucun écart" forge check "$d"

if command -v claude >/dev/null 2>&1; then
  # M17: strict validation, the warning « No version specified » alone tolerated.
  ok "validation stricte du plugin généré, au seul avis de version près" validate_strict "$d"
  OUT=$(bash "$d/tests/run-all.sh" 2>&1); rc=$?
  same "la suite du plugin généré est verte" "$rc" "0"
  has "verdict de la suite" "$(tail -n 1 <<<"$OUT")" "suite verte"
else
  skip "validation stricte et suite du plugin généré" "claude introuvable"
fi

# The scaffold keeps a memory and a README that already exist.
e=$TMP/plugin-depot; mkdir -p "$e"
printf '# plugin-depot\n\nDéjà écrit par Soon.\n' >"$e/README.md"
forge memory-init "$e" créer plugin-depot >/dev/null
forge cadrage-set "$e" besoin dit "un besoin déjà dit" >/dev/null
ok "scaffold dans un dépôt qui a déjà sa mémoire" forge scaffold "$e" plugin-depot "Un essai." --lang anglais
has "mémoire gardée" "$(cat "$e/docs/memoire/CADRAGE.md")" "un besoin déjà dit"
has "README de Soon gardé" "$(cat "$e/README.md")" "Déjà écrit par Soon."

# A plugin of the former frame — a version in plugin.json, a CHANGELOG that announces SemVer and
# opens on a numbered entry — is brought to the model by conform: the version leaves the manifest,
# an entry dated the day opens the CHANGELOG, the numbered entries stay below it.
o=$TMP/plugin-ancien
forge scaffold "$o" plugin-ancien "Relit les migrations SQL." >/dev/null
sed -i -E 's/^(À compléter).*/Demande « relis cette migration »./' "$o/README.md"
jq '.version = "1.2.0"' "$o/.claude-plugin/plugin.json" >"$TMP/pj" && cat "$TMP/pj" >"$o/.claude-plugin/plugin.json"
cat >"$o/CHANGELOG.md" <<'CHANGELOG'
# Journal des versions

Format inspiré de [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) ; versionnage [SemVer](https://semver.org/lang/fr/).

## [1.2.0] — 2026-11-02

### Corrigé

- Une migration vide n'est plus signalée.

## [0.1.0] — 2026-10-01

### Ajouté

- Charpente du plugin.
CHANGELOG
ko "l'ancienne charpente a ses écarts" forge check "$o"
has "écart : le champ version" "$OUT" "[manifeste] version « 1.2.0 »"
has "écart : la première entrée numérotée" "$OUT" "première entrée « ## [1.2.0] — 2026-11-02 » non datée"
ok "conform met l'ancienne charpente au modèle" forge conform "$o"
has "conform dit la version retirée" "$OUT" "version « 1.2.0 » retirée"
has "conform dit l'entrée datée posée" "$OUT" "CHANGELOG.md : entrée $FORGE_TODAY"
ok "plus de champ version dans plugin.json" jq -e 'has("version") | not' "$o/.claude-plugin/plugin.json"
changelog=$(cat "$o/CHANGELOG.md")
same "CHANGELOG : l'entrée du jour en tête" "$(grep -m 1 '^## ' <<<"$changelog")" "## $FORGE_TODAY"
has "CHANGELOG : la mise au modèle, sous l'entrée du jour" "$(awk '/^## / { n++ } n == 1' <<<"$changelog")" \
  $'### Modifié\n\n- Mise au modèle des plugins de Soon, sans changement de comportement.'
same "CHANGELOG : les entrées numérotées restent, dans l'ordre, sous l'entrée du jour" \
  "$(grep '^## ' <<<"$changelog" | tr '\n' '|')" "## $FORGE_TODAY|## [1.2.0] — 2026-11-02|## [0.1.0] — 2026-10-01|"
has "CHANGELOG : l'ancienne entrée garde son texte" "$changelog" "- Une migration vide n'est plus signalée."
lacks "CHANGELOG : l'en-tête de l'ancienne charpente n'annonce plus SemVer" "$changelog" "SemVer"
ok "plus aucun écart au modèle" forge check "$o"
before=$(sha256sum "$o/CHANGELOG.md" "$o/.claude-plugin/plugin.json")
ok "un second conform ne trouve plus rien" forge conform "$o"
has "aucune correction la seconde fois" "$OUT" "0 sorte(s) de correction mécanique"
same "un second conform ne touche ni au CHANGELOG ni au manifeste" "$(sha256sum "$o/CHANGELOG.md" "$o/.claude-plugin/plugin.json")" "$before"
finish
