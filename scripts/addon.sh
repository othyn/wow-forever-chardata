#!/usr/bin/env bash
# Links this repo into the game's AddOns folder, or removes that link.
#   scripts/addon.sh install | uninstall | status
# WOW_DIR overrides the game folder (default: the macOS install's _forever_).
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
name=$(basename "$repo")
wow_dir=${WOW_DIR:-"/Applications/World of Warcraft/_forever_"}
addons="$wow_dir/Interface/AddOns"
target="$addons/$name"

# WoW only loads a folder holding a .toc of the same name.
[ -f "$repo/$name.toc" ] || { echo "No $name.toc in $repo: the folder and .toc names must match." >&2; exit 1; }

linked() { [ -L "$target" ] && [ "$(readlink "$target")" = "$repo" ]; }

case "${1:-}" in
install)
    [ -d "$addons" ] || { echo "No AddOns folder at $addons (set WOW_DIR)." >&2; exit 1; }
    if linked; then
        echo "Already installed: $target -> $repo"
    elif [ -e "$target" ] || [ -L "$target" ]; then
        echo "$target exists and is not a link to this repo. Remove it first." >&2
        exit 1
    else
        ln -s "$repo" "$target"
        echo "Installed: $target -> $repo. Restart the game to load it."
    fi
    ;;
uninstall)
    if linked; then
        rm "$target"
        echo "Uninstalled: removed $target. Saved data in WTF is kept."
    elif [ -e "$target" ] || [ -L "$target" ]; then
        # only ever removes our own link, never a real folder
        echo "$target is not a link to this repo; left alone." >&2
        exit 1
    else
        echo "Not installed: no $target"
    fi
    ;;
status)
    if linked; then echo "Installed: $target -> $repo"; else echo "Not installed at $target"; fi
    ;;
*)
    echo "Usage: $0 install | uninstall | status" >&2
    exit 2
    ;;
esac
