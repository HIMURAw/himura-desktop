#!/usr/bin/env bash
# Takes himura-desktop back out, all of it or only some parts:
#
#   ./uninstall.sh                  everything
#   ./uninstall.sh dock widgets     only these parts (island dock widgets windows files away-lock)
#   ./uninstall.sh --purge [...]    also delete their sources in ~/.local/src
#
# Extensions are turned off and removed; files gives folders back to Nautilus. Taking everything
# out also removes glass-theme and the colour choice. Distro packages stay.
set -uo pipefail

SRC="${HIMURA_SRC:-$HOME/.local/src}"
PARTS=(island dock widgets windows files away-lock)
declare -A UUID=(
    [island]=dynamic-island@himuraw [dock]=glass-dock@himuraw [widgets]=glass-widgets@himuraw
    [windows]=glass-windows@himuraw [away-lock]=away-lock@himuraw
)
declare -A SOURCES=(
    [island]=gnome-dynamic-island [dock]=gnome-glass-dock [widgets]=gnome-glass-widgets
    [windows]=glass-windows [files]=glass-files [away-lock]=gnome-away-lock
)

PURGE=0
declare -A WANT=()
for arg in "$@"; do
    case "$arg" in
    --purge) PURGE=1 ;;
    -h|--help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)
        if [[ -n "${SOURCES[$arg]+x}" ]]; then WANT[$arg]=1
        else echo "Unknown part: $arg (parts: ${PARTS[*]})" >&2; exit 1
        fi ;;
    esac
done
if ((${#WANT[@]} == 0)); then for p in "${PARTS[@]}"; do WANT[$p]=1; done; fi
want() { [[ -n "${WANT[$1]:-}" ]]; }

for p in island dock widgets windows away-lock; do
    want $p || continue
    uuid=${UUID[$p]}
    gnome-extensions disable "$uuid" 2>/dev/null
    enabled=$(gsettings get org.gnome.shell enabled-extensions)
    gsettings set org.gnome.shell enabled-extensions "$(sed "s/, *'$uuid'//; s/'$uuid', *//; s/'$uuid'//" <<<"$enabled")"
    dest="$HOME/.local/share/gnome-shell/extensions/$uuid"
    [[ -L "$dest" ]] && rm "$dest"
    echo "  removed $p"
done
want island && rm -f "$HOME/.local/bin/dynada"

if want files; then
    [[ -x "$SRC/glass-files/install.sh" ]] && (cd "$SRC/glass-files" && ./install.sh --undo-default >/dev/null)
    rm -f "$HOME/.local/bin/glass-files" "$HOME/.local/share/applications/io.github.himuraw.GlassFiles.desktop"
    echo "  removed files"
fi

# glass-theme and the colour choice go only when every part is gone.
all=1; for p in "${PARTS[@]}"; do want "$p" || all=0; done
if ((all)); then
    rm -f "$HOME/.local/bin/glass-theme"
    rm -rf "$HOME/.config/tema"
    ((PURGE)) && rm -rf "${SRC:?}/himura-desktop"
    echo "  removed glass-theme"
fi

if ((PURGE)); then
    for p in "${PARTS[@]}"; do
        want "$p" || continue
        for repo in ${SOURCES[$p]}; do rm -rf "${SRC:?}/$repo"; done
    done
fi
echo "Done. Log out and back in to finish."
