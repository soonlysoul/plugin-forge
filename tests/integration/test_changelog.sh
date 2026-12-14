#!/usr/bin/env bash
# forge.sh changelog-add and changelog-check: each pull request of new and change adds what it
# changes under the day's dated entry of CHANGELOG.md, « ## AAAA-MM-JJ », in the sections of Keep a
# Changelog (M5), and the delivery checks that the branch did — from a git worktree too. The add
# writes one line and commits nothing; the check reads the commits of the branch and writes nothing.
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
. "$PLUGIN_ROOT/tests/helpers/forge.sh"
. "$PLUGIN_ROOT/tests/helpers/plugin.sh"
SUITE="CHANGELOG : une entrée datée par pull request"
isolate

# code <label> <expected exit code> <command...>: the command exits with that code. OUT keeps its output.
code() {
  local label=$1 want=$2 rc
  shift 2
  OUT=$("$@" 2>&1); rc=$?
  if [[ $rc == "$want" ]]; then pass "$label"; else fail "$label" "attendu exit $want, obtenu exit $rc ; ${OUT:0:400}"; fi
}
# add <date> <dir> <rubrique> <texte>: forge.sh changelog-add on that day.
add() { local day=$1; shift; FORGE_TODAY=$day forge changelog-add "$@"; }
# check <dir> [base]: forge.sh changelog-check.
check() { forge changelog-check "$@"; }
sum() { (cd "$1" && find . -type f -not -path './.git/*' -exec sha256sum {} + | sort | sha256sum); }

echo "-- forge.sh help"
help=$(forge help)
has "forge.sh help liste changelog-add" $'\n'"$help" $'\n''  changelog-add <dir> <rubrique> <texte> — '
has "forge.sh help liste changelog-check" $'\n'"$help" $'\n''  changelog-check <dir> [base] — '

echo "-- changelog-add : l'entrée du jour, posée en tête"
d=$TMP/plugin-essai
make_plugin "$d"
head_before=$(git -C "$d" rev-parse HEAD)
code "une ligne sous une entrée du jour absente : posée" 0 add 2026-12-14 "$d" Ajouté "Une commande de plus."
same "la sortie tient en une ligne" "$(wc -l <<<"$OUT")" "1"
has "… elle dit l'entrée du jour" "$OUT" "2026-12-14"
has "… la rubrique" "$OUT" "Ajouté"
has "… et le texte écrit" "$OUT" "Une commande de plus."
same "l'entrée du jour en tête, au-dessus de l'entrée d'avant" "$(<"$d/CHANGELOG.md")" "# Journal des modifications

## 2026-12-14

### Ajouté

- Une commande de plus.

## 2026-12-07

### Ajouté

- Charpente."

echo "-- changelog-add : les rubriques dans l'ordre de Keep a Changelog"
code "Corrigé : rubrique posée dans l'entrée du jour" 0 add 2026-12-14 "$d" Corrigé "Une faute."
code "Modifié : rubrique posée entre Ajouté et Corrigé" 0 add 2026-12-14 "$d" Modifié "Un message plus clair."
code "Ajouté : une ligne de plus sous la rubrique déjà là" 0 add 2026-12-14 "$d" Ajouté "Une deuxième commande."
code "Retiré : rubrique posée à la fin de l'entrée du jour" 0 add 2026-12-14 "$d" Retiré "Une option inutile."
same "l'entrée du jour : Ajouté, Modifié, Corrigé, Retiré, chaque ligne sous la sienne" "$(<"$d/CHANGELOG.md")" "# Journal des modifications

## 2026-12-14

### Ajouté

- Une commande de plus.
- Une deuxième commande.

### Modifié

- Un message plus clair.

### Corrigé

- Une faute.

### Retiré

- Une option inutile.

## 2026-12-07

### Ajouté

- Charpente."

echo "-- changelog-add : idempotent, une ligne identique n'est pas doublée"
before=$(sum "$d")
code "une ligne identique : sortie 0" 0 add 2026-12-14 "$d" Ajouté "Une commande de plus."
has "… elle dit que la ligne est déjà là" "$OUT" "déjà là"
same "… et n'écrit rien" "$(sum "$d")" "$before"
code "le tiret de liste donné avec le texte n'est pas doublé" 0 add 2026-12-14 "$d" Ajouté "- Une commande de plus."
same "… la ligne, déjà là, n'est pas écrite une seconde fois" "$(sum "$d")" "$before"
code "un texte sur deux lignes devient une ligne" 0 add 2026-12-14 "$d" Corrigé $'Une coquille\ndans le README.'
same "… sous Corrigé, en une ligne" "$(grep -cxF -- '- Une coquille dans le README.' "$d/CHANGELOG.md")" "1"
odd='`forge.sh x` & 50 % \ « guillemets » /chemin/ $HOME'
code "un texte aux caractères spéciaux" 0 add 2026-12-14 "$d" Modifié "$odd"
same "… écrit tel quel" "$(grep -cxF -- "- $odd" "$d/CHANGELOG.md")" "1"

echo "-- changelog-add : rien n'est commité, le modèle tient"
same "HEAD inchangé : aucun commit" "$(git -C "$d" rev-parse HEAD)" "$head_before"
same "seul CHANGELOG.md a changé" "$(git -C "$d" status --porcelain)" " M CHANGELOG.md"
ok "forge.sh check : aucun écart" forge check "$d"

echo "-- changelog-add : sous l'entrée du jour déjà en tête"
d2=$TMP/meme-jour/plugin-essai
make_plugin "$d2"
code "le jour de l'entrée en tête : la ligne va sous elle" 0 add 2026-12-07 "$d2" Ajouté "Un skill."
same "aucune seconde entrée du même jour" "$(<"$d2/CHANGELOG.md")" "# Journal des modifications

## 2026-12-07

### Ajouté

- Charpente.
- Un skill."

echo "-- changelog-add : CHANGELOG absent, vide, numéroté ou sans entrée"
d3=$TMP/absent/plugin-essai
make_plugin "$d3"
rm "$d3/CHANGELOG.md"
code "CHANGELOG absent : posé avec l'en-tête du modèle" 0 add 2026-12-14 "$d3" Ajouté "Première ligne."
changelog=$(<"$d3/CHANGELOG.md")
same "… son titre" "$(head -n 1 <<<"$changelog")" "# Journal des modifications"
has "… son en-tête : pas de numéro de version" "$changelog" 'la version du plugin est le commit de `main`'
same "… sa première entrée, du jour" "$(grep -m 1 '^## ' <<<"$changelog")" "## 2026-12-14"
has "… la ligne sous sa rubrique" "$changelog" $'### Ajouté\n\n- Première ligne.'
ok "… forge.sh check : aucun écart" forge check "$d3"
: >"$d3/CHANGELOG.md"
code "CHANGELOG vide : posé de même" 0 add 2026-12-14 "$d3" Ajouté "Première ligne."
same "… le même texte" "$(<"$d3/CHANGELOG.md")" "$changelog"

printf '# Journal des versions\n\nAncien en-tête.\n\n## [0.2.0] — 2026-12-01\n\n### Ajouté\n\n- Ancien.\n' >"$d3/CHANGELOG.md"
code "première entrée numérotée : l'entrée du jour au-dessus" 0 add 2026-12-14 "$d3" Modifié "Une reprise."
same "… l'entrée numérotée reste, en dessous" "$(<"$d3/CHANGELOG.md")" "# Journal des versions

Ancien en-tête.

## 2026-12-14

### Modifié

- Une reprise.

## [0.2.0] — 2026-12-01

### Ajouté

- Ancien."

printf '# Journal des modifications\n\nIntroduction.\n' >"$d3/CHANGELOG.md"
code "en-tête sans entrée : l'entrée du jour à la suite" 0 add 2026-12-14 "$d3" Ajouté "Une ligne."
same "… après une ligne vide" "$(<"$d3/CHANGELOG.md")" "# Journal des modifications

Introduction.

## 2026-12-14

### Ajouté

- Une ligne."

echo "-- changelog-add : refus (sortie 2), rien d'écrit"
before=$(sum "$d")
# refused <label> <command...>: exit 2, a « refusé : » line, the plugin untouched.
refused() {
  local label=$1
  shift
  code "$label" 2 "$@"
  has "… « refusé : » dit" "$OUT" "refusé : "
  same "… rien d'écrit" "$(sum "$d")" "$before"
}
refused "texte vide refusé" add 2026-12-14 "$d" Ajouté ""
refused "texte blanc refusé" add 2026-12-14 "$d" Ajouté "   "
refused "texte réduit au tiret refusé" add 2026-12-14 "$d" Ajouté "- "
refused "rubrique inconnue refusée" add 2026-12-14 "$d" Nouveau "Une ligne."
has "… le refus nomme les quatre rubriques" "$OUT" "Ajouté, Modifié, Corrigé, Retiré"
refused "rubrique sans sa majuscule refusée" add 2026-12-14 "$d" ajouté "Une ligne."
refused "arguments manquants refusés" add 2026-12-14 "$d" Ajouté
mkdir -p "$TMP/vide"
refused "dossier sans plugin refusé" add 2026-12-14 "$TMP/vide" Ajouté "Une ligne."
[[ ! -e $TMP/vide/CHANGELOG.md ]] && pass "… aucun CHANGELOG posé hors d'un plugin" || fail "… aucun CHANGELOG posé hors d'un plugin"
refused "dossier absent refusé" add 2026-12-14 "$TMP/absent-ici" Ajouté "Une ligne."

echo "-- changelog-check : dans un worktree, base origin/main"
w=$TMP/depot
src=$w/plugin-essai
make_plugin "$src"
git clone -q --bare "$src" "$w/origin.git"
git -C "$src" remote add origin "$w/origin.git"
git -C "$src" fetch -q origin
wt=$w/chantier
git -C "$src" worktree add -q --no-track -b feat/essai "$wt" origin/main
code "branche sans commit : CHANGELOG inchangé (sortie 1)" 1 check "$wt"
has "… la raison : CHANGELOG.md inchangé sur la branche" "$OUT" "CHANGELOG.md inchangé sur la branche"
has "… depuis origin/main, la base par défaut" "$OUT" "origin/main"
has "… elle nomme la commande qui ajoute la ligne" "$OUT" "forge.sh changelog-add"
echo "fonction" >"$wt/notes.txt"
git -C "$wt" add notes.txt && git -C "$wt" commit -q -m "feat: une fonction"
code "un commit fonctionnel sans ligne au CHANGELOG : sortie 1" 1 check "$wt"
has "… CHANGELOG.md inchangé sur la branche" "$OUT" "CHANGELOG.md inchangé sur la branche"
add 2026-12-14 "$wt" Ajouté "Une fonction." >/dev/null
code "la ligne écrite mais pas commitée : sortie 1" 1 check "$wt"
has "… la raison dit qu'elle n'est pas commitée" "$OUT" "pas commité"
git -C "$wt" add CHANGELOG.md && git -C "$wt" commit -q -m "docs(changelog): entrée du jour"
status=$(git -C "$wt" status --porcelain)
before=$(sum "$wt")
code "la ligne commitée sous l'entrée datée en tête : sortie 0" 0 check "$wt"
has "… la sortie nomme l'entrée" "$OUT" "## 2026-12-14"
has "… et la base" "$OUT" "origin/main"
same "changelog-check n'écrit rien" "$(sum "$wt")" "$before"
same "… ni ne touche à git" "$(git -C "$wt" status --porcelain)" "$status"
code "base donnée : main" 0 check "$wt" main
code "base inconnue : refusée (sortie 2)" 2 check "$wt" nulle-part
has "… « refusé : » dit" "$OUT" "refusé : "

echo "-- changelog-check : sans origin, base main ; la base de la branche, pas la pointe de main"
r=$TMP/local/plugin-essai
make_plugin "$r"
add 2026-12-10 "$r" Ajouté "Une entrée de main." >/dev/null
git -C "$r" commit -q -am "docs(changelog): entrée du 10"
start=$(git -C "$r" rev-parse HEAD)
git -C "$r" worktree add -q -b feat/a "$TMP/local/a" "$start"
git -C "$r" worktree add -q -b feat/b "$TMP/local/b" "$start"
git -C "$r" worktree add -q -b feat/c "$TMP/local/c" "$start"
git -C "$r" worktree add -q -b feat/d "$TMP/local/d" "$start"
add 2026-12-14 "$TMP/local/a" Corrigé "Une faute." >/dev/null
git -C "$TMP/local/a" commit -q -am "fix: une faute"
# main moves on after the branches left it: another pull request, merged, with its own entry.
add 2026-12-12 "$r" Ajouté "Une autre pull request." >/dev/null
git -C "$r" commit -q -am "docs(changelog): entrée du 12"
code "sans origin/main, base main : la branche a sa ligne, sortie 0" 0 check "$TMP/local/a"
has "… la base main" "$OUT" "main"
code "une branche sans ligne, même quand main a bougé : sortie 1" 1 check "$TMP/local/b"
has "… CHANGELOG.md inchangé sur la branche" "$OUT" "CHANGELOG.md inchangé sur la branche"
# A line under an older entry only is no line of this pull request.
sed -i 's/^- Charpente\.$/- Charpente.\n- Rattrapage./' "$TMP/local/c/CHANGELOG.md"
git -C "$TMP/local/c" commit -q -am "docs: rattrapage"
code "une ligne sous une entrée plus ancienne seulement : sortie 1" 1 check "$TMP/local/c"
has "… CHANGELOG.md inchangé sur la branche" "$OUT" "CHANGELOG.md inchangé sur la branche"
# The same day as the entry already at the head: the line goes under it, and counts.
add 2026-12-10 "$TMP/local/d" Modifié "Le même jour." >/dev/null
git -C "$TMP/local/d" commit -q -am "docs(changelog): le même jour"
code "une ligne sous l'entrée du même jour, déjà en tête : sortie 0" 0 check "$TMP/local/d"

echo "-- changelog-check : première entrée non datée, CHANGELOG absent"
git -C "$r" worktree add -q -b feat/e "$TMP/local/e" "$start"
sed -i 's/^## 2026-12-10$/## [Non publié]/' "$TMP/local/e/CHANGELOG.md"
printf -- '- Une ligne.\n' >>"$TMP/local/e/CHANGELOG.md"
git -C "$TMP/local/e" commit -q -am "docs: non publié"
code "première entrée non datée : sortie 1" 1 check "$TMP/local/e"
has "… la raison : non datée" "$OUT" "« ## [Non publié] » non datée"
git -C "$r" worktree add -q -b feat/f "$TMP/local/f" "$start"
git -C "$TMP/local/f" rm -q CHANGELOG.md && git -C "$TMP/local/f" commit -q -m "chore: sans CHANGELOG"
code "CHANGELOG retiré sur la branche : sortie 1" 1 check "$TMP/local/f"
has "… la raison : absent" "$OUT" "CHANGELOG.md absent"

echo "-- changelog-check : refus (sortie 2)"
code "dossier sans plugin refusé" 2 check "$TMP/vide"
has "… « refusé : » dit" "$OUT" "refusé : "
nogit=$TMP/sans-git/plugin-essai
mkdir -p "$(dirname "$nogit")" && cp -r "$d" "$nogit" && rm -rf "$nogit/.git"
code "plugin hors d'un dépôt git refusé" 2 check "$nogit"
has "… « refusé : » dit" "$OUT" "refusé : "
t=$TMP/tronc/plugin-essai
make_plugin "$t"
git -C "$t" branch -q -m main tronc
code "ni origin/main ni main : refusé" 2 check "$t"
has "… le refus dit de donner la base" "$OUT" "changelog-check"
finish
