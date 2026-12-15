# shellcheck shell=bash
# The CHANGELOG of a plugin of the model (M5): each pull request of new and change adds what it
# changes under the day's dated entry, « ## AAAA-MM-JJ », in the sections of Keep a Changelog, and
# the delivery checks that the branch did. The add writes one line and commits nothing; the check
# reads the commits of the branch — from a git worktree too — and writes nothing.

# The sections an entry may hold, in the order they come in it.
CHANGELOG_HEADINGS=(Ajouté Modifié Corrigé Retiré)

# changelog_rank <section>: its place in the order; a section of another name comes after them all.
changelog_rank() {
  local i
  for i in "${!CHANGELOG_HEADINGS[@]}"; do
    [[ $1 == "${CHANGELOG_HEADINGS[i]}" ]] && { echo "$i"; return; }
  done
  echo "${#CHANGELOG_HEADINGS[@]}"
}
# changelog_list <separator>: the sections, joined.
changelog_list() { local out; out=$(printf "%s$1" "${CHANGELOG_HEADINGS[@]}"); printf '%s' "${out%"$1"}"; }
# cl_emit <line...>: the lines, nothing at all when there is none.
cl_emit() { (($# == 0)) || printf '%s\n' "$@"; }
# cl_blank <line>: empty or white, a CR included.
cl_blank() { [[ -z ${1//[[:space:]]/} ]]; }

# changelog_place <file> <date> <section> <text>: « - <text> » written under « ### <section> » of
# the entry « ## <date> », each made when absent — the entry above the first « ## », the section in
# its order. Prints what it did: entrée, rubrique, ligne, or déjà when the line was there. The file
# is read whole first, so it is rewritten in place, its mode kept.
changelog_place() {
  local file=$1 day=$2 section=$3 item="- $4" i n start=-1 end sec=-1 send last at=-1 rank name
  local dated="^## ${day}([[:space:]]|\$)" heading='^### (.*[^[:space:]])[[:space:]]*$'
  local -a lines entry
  mapfile -t lines <"$file"
  n=${#lines[@]}
  for i in "${!lines[@]}"; do
    [[ ${lines[i]} =~ $dated ]] && { start=$i; break; }
  done
  if ((start < 0)); then
    # No entry of the day: it goes above the first entry, or after the head when there is none.
    mapfile -t entry < <(changelog_entry "$day" "$section" "$4")
    for i in "${!lines[@]}"; do [[ ${lines[i]} == '## '* ]] && { at=$i; break; }; done
    {
      if ((at >= 0)); then
        cl_emit "${lines[@]:0:at}"
        ((at == 0)) || cl_blank "${lines[at - 1]}" || echo
        cl_emit "${entry[@]}" "" "${lines[@]:at}"
      else
        last=$((n - 1))
        while ((last >= 0)) && cl_blank "${lines[last]}"; do last=$((last - 1)); done
        cl_emit "${lines[@]:0:last+1}"
        ((last < 0)) || echo
        cl_emit "${entry[@]}"
      fi
    } >"$file" || return 1
    echo entrée
    return
  fi
  end=$n
  for ((i = start + 1; i < n; i++)); do [[ ${lines[i]} == '## '* ]] && { end=$i; break; }; done
  for ((i = start + 1; i < end; i++)); do
    [[ ${lines[i]} =~ $heading && ${BASH_REMATCH[1]} == "$section" ]] && { sec=$i; break; }
  done
  if ((sec >= 0)); then
    # The section is there: the line, unless already there, becomes its last.
    send=$end
    for ((i = sec + 1; i < end; i++)); do [[ ${lines[i]} == '### '* ]] && { send=$i; break; }; done
    for ((i = sec + 1; i < send; i++)); do
      [[ ${lines[i]%$'\r'} == "$item" ]] && { echo déjà; return; }
    done
    last=$((send - 1))
    while ((last > sec)) && cl_blank "${lines[last]}"; do last=$((last - 1)); done
    {
      cl_emit "${lines[@]:0:last+1}"
      ((last > sec)) || echo
      cl_emit "$item" "${lines[@]:last+1}"
    } >"$file" || return 1
    echo ligne
    return
  fi
  # The section is new: before the first section of the entry that comes after it, else at its end.
  rank=$(changelog_rank "$section")
  for ((i = start + 1; i < end; i++)); do
    [[ ${lines[i]} =~ $heading ]] || continue
    name=${BASH_REMATCH[1]}
    (($(changelog_rank "$name") > rank)) && { at=$i; break; }
  done
  {
    if ((at >= 0)); then
      cl_emit "${lines[@]:0:at}"
      cl_blank "${lines[at - 1]}" || echo
      cl_emit "### $section" "" "$item" "" "${lines[@]:at}"
    else
      last=$((end - 1))
      while ((last > start)) && cl_blank "${lines[last]}"; do last=$((last - 1)); done
      cl_emit "${lines[@]:0:last+1}" "" "### $section" "" "$item"
      ((end == n)) || cl_emit "" "${lines[@]:end}"
    fi
  } >"$file" || return 1
  echo rubrique
}

# changelog_items <heading>: of stdin, a CHANGELOG, the list lines of the entry under that heading.
changelog_items() {
  H=$1 awk '{ sub(/\r$/, "") } /^## / { inside = ($0 == ENVIRON["H"]); next } inside && /^[-*] / { print }'
}

# @cmd changelog-add <dir> <rubrique> <texte> — écrit « - <texte> » sous « ### <rubrique> » (Ajouté, Modifié, Corrigé ou Retiré) de l'entrée du jour « ## AAAA-MM-JJ » du CHANGELOG, chacune posée si elle manque, l'entrée en tête ; une ligne déjà là n'est pas doublée ; ne commite rien
cmd_changelog_add() {
  (($# == 3)) || die "usage : forge.sh changelog-add <dir> <rubrique> <texte>"
  local d section=$2 text day file result dash='^-([[:space:]]+|$)(.*)$'
  d=$(abs_dir "$1") || exit 2
  [[ -n $(plugin_name "$d") ]] || die "pas de plugin dans $d : .claude-plugin/plugin.json illisible"
  [[ " ${CHANGELOG_HEADINGS[*]} " == *" $section "* ]] \
    || die "rubrique inconnue : « $section » — $(changelog_list ', ')"
  # One line, without the list dash the text may bring: the dash is the file's.
  text=$(one_line "$3")
  [[ $text =~ $dash ]] && text=${BASH_REMATCH[2]}
  [[ -n $text ]] || die "texte vide : ce que la pull request change, en une ligne"
  day=$(today) file=$d/CHANGELOG.md
  if [[ ! -s $file ]]; then
    changelog_text "$(changelog_entry "$day" "$section" "$text")" >"$file"
    say "CHANGELOG.md posé, entrée du $day — $section : $text"
    return 0
  fi
  result=$(changelog_place "$file" "$day" "$section" "$text") || die "CHANGELOG.md illisible ou non inscriptible : $file"
  case $result in
    entrée) say "CHANGELOG.md : entrée du $day posée en tête — $section : $text" ;;
    rubrique) say "CHANGELOG.md, entrée du $day : rubrique $section posée — $text" ;;
    ligne) say "CHANGELOG.md, entrée du $day, $section : $text" ;;
    déjà) say "CHANGELOG.md, entrée du $day, $section : déjà là, rien d'écrit — $text" ;;
  esac
}

# @cmd changelog-check <dir> [base] — à la livraison : la branche ajoute au moins une ligne sous la première entrée du CHANGELOG, datée « ## AAAA-MM-JJ », depuis son point de départ sur la base (origin/main, sinon main) ; lit les commits, depuis un worktree aussi, n'écrit rien ; sortie 0 quand c'est fait, 1 sinon
cmd_changelog_check() {
  (($# == 1 || $# == 2)) || die "usage : forge.sh changelog-check <dir> [base]"
  local d base=${2:-} fork now first before added hint pending=''
  d=$(abs_dir "$1") || exit 2
  [[ -n $(plugin_name "$d") ]] || die "pas de plugin dans $d : .claude-plugin/plugin.json illisible"
  git -C "$d" rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "$d n'est pas dans un dépôt git : la livraison se contrôle sur sa branche"
  git -C "$d" rev-parse --verify --quiet HEAD >/dev/null || die "aucun commit dans $d"
  if [[ -n $base ]]; then
    git -C "$d" rev-parse --verify --quiet "$base^{commit}" >/dev/null || die "base introuvable dans $d : $base"
  else
    for base in origin/main main; do
      git -C "$d" rev-parse --verify --quiet "$base^{commit}" >/dev/null && break
      base=''
    done
    [[ -n $base ]] || die "ni origin/main ni main dans $d : forge.sh changelog-check <dir> <base>"
  fi
  # What the branch changed is read from where it left the base: main may have moved on since.
  fork=$(git -C "$d" merge-base "$base" HEAD 2>/dev/null) || fork=$(git -C "$d" rev-parse "$base^{commit}")
  hint="forge.sh changelog-add $d <$(changelog_list '|')> \"<texte>\", puis commit"
  [[ -z $(git -C "$d" status --porcelain -- CHANGELOG.md 2>/dev/null) ]] \
    || pending=" — CHANGELOG.md modifié dans l'arbre de travail, pas commité"
  if ! now=$(git -C "$d" show "HEAD:./CHANGELOG.md" 2>/dev/null); then
    say "CHANGELOG.md absent de la branche : $hint$pending"
    return 1
  fi
  first=$(grep -m 1 '^## ' <<<"$now" | tr -d '\r')
  if [[ -z $first ]]; then
    say "CHANGELOG.md sans entrée — « ## AAAA-MM-JJ » attendu en tête : $hint$pending"
    return 1
  elif [[ ! $first =~ $DATED_ENTRY ]]; then
    say "CHANGELOG.md : première entrée « ${first:0:60} » non datée — « ## AAAA-MM-JJ » attendu en tête : $hint$pending"
    return 1
  fi
  before=$(git -C "$d" show "$fork:./CHANGELOG.md" 2>/dev/null | changelog_items "$first")
  added=$(LC_ALL=C comm -23 <(changelog_items "$first" <<<"$now" | LC_ALL=C sort -u) <(LC_ALL=C sort -u <<<"$before") | grep -c .)
  if ((added == 0)); then
    say "CHANGELOG.md inchangé sur la branche depuis $base : rien de neuf sous sa première entrée « $first » — $hint$pending"
    return 1
  fi
  say "CHANGELOG.md : $added ligne(s) ajoutée(s) sur la branche sous « $first », depuis $base"
}
