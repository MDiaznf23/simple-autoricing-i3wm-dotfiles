#!/bin/bash
# update.sh — updates these dotfiles without cloning them again. Used by Settings > Updates.
#
#   update.sh check     look for a newer version
#   update.sh apply     install it
#   update.sh undo      go back to the state before the last update
#
# Every file is compared three ways: the version you installed, your copy, and the new version.
# Files you never touched are replaced, files you edited are merged, so your settings stay.
URL=${DOTFILES_URL:-https://github.com/MDiaznf23/simple-autoricing-i3wm-dotfiles.git}
REPO=$HOME/.local/share/i3-dotfiles.git         # history only, no working copy
STATE=$HOME/.local/state/i3-dotfiles
STATUS=$STATE/status
export GIT_TERMINAL_PROMPT=0

git() { command git --git-dir="$REPO" -c core.quotePath=false "$@"; }
blob() { git cat-file blob "$1"; }
tell() { yazna msg update-status >/dev/null 2>&1; }
# status <state> [lines]: what the settings window shows
status() {
    local state=$1; shift
    { echo "state $state"; echo "time $(date +%s)"
      git rev-parse -q --verify refs/installed >/dev/null 2>&1 && git log -1 --date=format:'%-d %b %Y' --format='version %h, %cd' refs/installed
      [ -d "$STATE/last" ] && echo "undo yes"
      printf '%s\n' "$@"; } > "$STATUS.tmp" && mv "$STATUS.tmp" "$STATUS"
    tell
}
fail() { echo "$1" >&2; status error "message $1"; exit 1; }

# where a file of the repository lives on this computer
target() {
    case $1 in
        .config/*|.local/share/*|.local/bin/*|.xprofile|.Xresources) echo "$HOME/$1" ;;
        Wallpapers/*) echo "$HOME/Pictures/$1" ;;
        fonts/*)      echo "$HOME/.local/share/$1" ;;
    esac
}
put() {                                              # put <from> <to> <mode>
    mkdir -p "$(dirname "$2")"
    if [ -L "$2" ]; then cat "$1" > "$2"             # keep symlinked dotfiles symlinked
    else cp "$1" "$2.new~" && { [ "$3" = 100755 ] && chmod +x "$2.new~"; mv -f "$2.new~" "$2"; }; fi
}

prepare() {
    mkdir -p "$STATE"
    [ -d "$REPO" ] || command git init -q --bare "$REPO"
    # file contents (wallpapers!) are only downloaded when an update needs them
    git config remote.origin.url "$URL"; git config remote.origin.promisor true; git config remote.origin.partialclonefilter blob:none
}
fetch() {
    timeout 120 git --git-dir="$REPO" fetch -q --no-tags --filter=blob:none origin +HEAD:refs/upstream 2>"$STATE/log" || fail "Could not reach GitHub. Check your connection."
    git rev-parse -q --verify refs/installed >/dev/null && return
    # the commit install.sh was run from; not on GitHub or no clone at all? then look at the files
    [ -s "$STATE/seed" ] && git update-ref refs/installed "$(cat "$STATE/seed")" 2>/dev/null || guess
}
# installed before this script existed: take the version that matches the files here best
guess() {
    local c list=$STATE/files here=$STATE/here
    git rev-list -n 60 refs/upstream | while read -r c; do git ls-tree -r --name-only "$c"; done | sort -u |
        while IFS= read -r p; do case $p in
            .config/*|.local/*|Wallpapers/*|fonts/*) t=$(target "$p") ;; *) continue ;;
        esac; [ -f "$t" ] && printf '%s\t%s\n' "$p" "$t"; done > "$list"
    paste <(cut -f2 "$list" | git hash-object --no-filters --stdin-paths) <(cut -f1 "$list") > "$here"
    # one point for every identical file, minus one for every missing file; the newest wins a tie
    c=$(git rev-list -n 60 refs/upstream | while read -r c; do
        git ls-tree -r "$c" | awk -F'\t' -v c="$c" 'NR == FNR { h[$2] = $1; next }
            $2 ~ /^(\.config|\.local|Wallpapers|fonts)\// { split($1, m, " "); if (m[1] != "120000") { if (!($2 in h)) n--; else if (h[$2] == m[3]) { n++; same++ } } }
            END { if (same) print n + 0, c }' "$here" -
    done | sort -s -k1,1nr | head -n 1 | cut -d' ' -f2)
    rm -f "$list" "$here"
    [ -n "$c" ] || fail "These dotfiles are not installed here. Run install.sh first."
    git update-ref refs/installed "$c"
}
i3_errors() { i3 -C -c "$1" 2>&1 | grep -c ERROR; }
# packages the new version added and that are missing here
packages() { git show "$1:packages/arch.txt" "$1:packages/aur.txt" 2>/dev/null | grep -v '^#' | tr ' ' '\n' | grep . | sort -u; }
needed() {
    command -v pacman >/dev/null || return 0
    local old; old=$(packages refs/installed)
    [ -n "$old" ] || return 0
    comm -13 <(echo "$old") <(packages refs/upstream) | xargs -r pacman -T | tr '\n' ' '
}

check() {
    status checking
    fetch
    local new; new=$(git rev-list --count refs/installed..refs/upstream)
    if [ "$(git rev-parse refs/installed)" = "$(git rev-parse refs/upstream)" ]; then status current; return; fi
    local lines=("count $new")
    while IFS= read -r l; do lines+=("change $l"); done < <(git log --no-merges -n 8 --format=%s refs/installed..refs/upstream)
    local need; need=$(needed)
    [ -n "$need" ] && lines+=("need $need")
    status available "${lines[@]}"
}

apply() {
    status updating
    fetch
    [ "$(git rev-parse refs/installed)" = "$(git rev-parse refs/upstream)" ] && { status current; return; }
    [ -z "$(needed)" ] || fail "New packages are missing: $(needed)"
    local stage last=$STATE/last.new both=() mark=()
    stage=$(mktemp -d); trap 'rm -rf "$stage"' EXIT
    rm -rf "$last"; mkdir -p "$last/files"; : > "$last/added"; : > "$stage/list"
    git rev-parse refs/installed > "$last/version"

    # download the contents of the changed files in one go
    git diff --raw --no-renames --no-abbrev refs/installed refs/upstream -- .config .local .xprofile .Xresources Wallpapers fonts | awk '{ print $3; print $4 }' | grep -v '^0*$' | sort -u > "$stage/want"
    if [ -s "$stage/want" ]; then
        GIT_NO_LAZY_FETCH=1 git cat-file --batch-check < "$stage/want" 2>/dev/null | awk '$2 == "missing" { print $1 }' > "$stage/get"
        if [ -s "$stage/get" ]; then
            timeout 600 git --git-dir="$REPO" -c fetch.negotiationAlgorithm=noop fetch -q --no-tags --no-write-fetch-head --filter=blob:none --stdin origin < "$stage/get" 2>"$STATE/log" ||
                fail "The download stopped. Nothing was changed, try again."
        fi
    fi

    # 1. work out every change first, nothing is written yet
    local omode nmode old new st p t mine side n=0
    while IFS=$' \t' read -r omode nmode old new st p; do
        t=$(target "$p"); [ -n "$t" ] || continue
        [ "$nmode" = 120000 ] || [ "${omode#:}" = 120000 ] && continue
        mine=; [ -f "$t" ] && mine=$(git hash-object --no-filters "$t")
        if [ "$st" = D ]; then
            [ -n "$mine" ] && [ "$mine" = "$old" ] && printf 'D\t-\t-\t%s\t%s\n' "$p" "$t" >> "$stage/list"
            continue
        fi
        [ "$mine" = "$new" ] && continue
        [ "$st" != A ] && [ -z "$mine" ] && continue           # you deleted it, it stays deleted
        n=$((n + 1)); blob "$new" > "$stage/$n"
        if [ -n "$mine" ] && [ "$mine" != "$old" ]; then       # changed on both sides
            # where both changed the same lines: yours win in settings, the new ones in Yazna's code
            side=--ours
            case $p in .config/i3/yazna/pengaturan.lua) ;; .config/i3/yazna/*.lua) side=--theirs ;; esac
            if [ "$st" = A ]; then : > "$stage/base"; else blob "$old" > "$stage/base"; fi
            cp "$t" "$stage/mine"
            [ $side = --theirs ] && ! command git merge-file -p "$t" "$stage/base" "$stage/$n" >/dev/null 2>&1 && both+=("replaced $p")
            if ! command git merge-file -q "$side" "$stage/mine" "$stage/base" "$stage/$n" 2>/dev/null; then both+=("kept $p"); continue; fi
            case $p in
                *.lua) command -v luajit >/dev/null && ! luajit -bl "$stage/mine" >/dev/null 2>&1 && cp "$stage/$n" "$stage/mine" && both+=("replaced $p") ;;
                .config/i3/config) [ "$(i3_errors "$stage/mine")" -gt "$(i3_errors "$t")" ] && { both+=("kept $p"); continue; } ;;
            esac
            cmp -s "$stage/mine" "$t" && continue
            cp "$stage/mine" "$stage/$n"
        fi
        printf 'W\t%s\t%s\t%s\t%s\n' "$n" "$nmode" "$p" "$t" >> "$stage/list"
    done < <(git diff --raw --no-renames --no-abbrev refs/installed refs/upstream)

    # 2. back up what will change
    local op src mode
    while IFS=$'\t' read -r op src mode p t; do
        if [ -e "$t" ]; then mkdir -p "$last/files/$(dirname "$p")" && cp -L --preserve=mode "$t" "$last/files/$p" || fail "Could not write the backup. Nothing was changed."
        else echo "$p" >> "$last/added"; fi
    done < "$stage/list"
    rm -rf "$STATE/last"; mv "$last" "$STATE/last"

    # 3. write
    while IFS=$'\t' read -r op src mode p t; do
        if [ "$op" = D ]; then rm -f "$t"; else put "$stage/$src" "$t" "$mode" || fail "Could not write $t. Use Undo to go back."; fi
        case $p in
            .config/i3/autostart.sh|.config/i3/theme.sh|.xprofile|.Xresources) mark+=("relogin yes") ;;
            .config/m3-colors/templates/*|.config/warnaza/templates/*|.config/*/deploy.json) mark+=("recolor yes") ;;
            fonts/*) mark+=("fonts yes") ;;
        esac
    done < "$stage/list"
    git update-ref refs/installed refs/upstream
    finish "${both[@]}" "${mark[@]}"
}

undo() {
    [ -d "$STATE/last" ] || fail "There is no update to undo."
    status updating
    local p t
    while IFS= read -r p; do rm -f "$(target "$p")"; done < "$STATE/last/added"
    while IFS= read -r p; do
        t=$(target "$p"); [ -x "$STATE/last/files/$p" ] && put "$STATE/last/files/$p" "$t" 100755 || put "$STATE/last/files/$p" "$t"
    done < <(cd "$STATE/last/files" && find . -type f | sed 's|^\./||')
    git update-ref refs/installed "$(cat "$STATE/last/version")"
    rm -rf "$STATE/last"
    finish "undone yes"
}
finish() {
    [ -n "$RELOGIN" ] && set -- "$@" "relogin yes"
    [[ " $* " = *"fonts yes"* ]] && fc-cache >/dev/null 2>&1
    i3-msg reload >/dev/null 2>&1
    sleep 1.5                                        # Yazna reloads by itself first
    status "done" "$(printf '%s\n' "$@" | sort -u)"
    echo "Done. The previous files are in $STATE/last"
}

main() {
    prepare
    if [ "$1" = seed ]; then                         # called by install.sh: remember the installed version
        git update-ref -d refs/installed 2>/dev/null
        command git -C "$2" rev-parse -q --verify HEAD > "$STATE/seed" 2>/dev/null || rm -f "$STATE/seed"
        rm -f "$STATUS"; return 0
    fi
    exec 9>"$STATE/lock"; flock -n 9 || { echo "Already running" >&2; exit 1; }
    case $1 in
        check) check ;;
        apply) apply ;;
        undo)  undo ;;
        install)                                     # new packages first: runs in a terminal, asks for the password
            fetch
            helper=$(command -v yay || command -v paru) || fail "yay or paru is needed to install new packages."
            # shellcheck disable=SC2046
            [[ "$(needed)" = *yazna* ]] && RELOGIN=yes          # the running Yazna is still the old one
            if "$helper" -S --needed $(needed | sed 's/[<>=][^ ]*//g'); then apply; else fail "The packages were not installed. Nothing was changed."; fi ;;
        *) sed -n '2,10s/^# \{0,1\}//p' "$0" ;;
    esac
}
main "$@"
exit
