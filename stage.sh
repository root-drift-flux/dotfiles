#!/bin/sh
# stage.sh — install this repo's files into their live locations.
#
#   ./stage.sh [--dry-run]              stage user configs in $HOME
#   doas ./stage.sh --root [--dry-run]  stage /etc/portage and /usr/local
#
# --dry-run only prints actions; nothing is changed.
# Files already matching the repo are left untouched, and unrelated live
# files (such as Portage ._cfg* files or backups) are left alone.
# Any live file this script changes or removes is backed up first.

set -eu

SELF=$(readlink -f -- "$0")
REPO=$(CDPATH= cd -- "$(dirname -- "$SELF")" && pwd)
MODE=user
DRY_RUN=0
BACKUP_DIR=

usage() {
    sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
    case "$1" in
        --root) MODE=root ;;
        --dry-run|-n) DRY_RUN=1 ;;
        --help|-h) usage; exit 0 ;;
        *) echo "stage.sh: unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

say() { printf '%s\n' "$*"; }

init_backup_dir() {
    if [ -n "$BACKUP_DIR" ]; then
        return 0
    fi

    stamp=$(date +%Y%m%d-%H%M%S)
    if [ "$MODE" = root ]; then
        base=/var/backups/dotfiles-stage
    else
        base="$HOME/.local/state/dotfiles-stage"
    fi
    candidate="$base/$stamp"
    n=1
    while [ -e "$candidate" ] || [ -L "$candidate" ]; do
        candidate="$base/$stamp-$n"
        n=$((n + 1))
    done
    BACKUP_DIR=$candidate
}

backup_path() {
    path=$1
    if [ ! -e "$path" ] && [ ! -L "$path" ]; then
        return 0
    fi
    if [ -d "$path" ] && [ ! -L "$path" ]; then
        echo "stage.sh: refusing to overwrite directory: $path" >&2
        exit 1
    fi
    if [ ! -f "$path" ] && [ ! -L "$path" ]; then
        echo "stage.sh: refusing to overwrite special file: $path" >&2
        exit 1
    fi

    init_backup_dir
    dest="$BACKUP_DIR$path"
    if [ "$DRY_RUN" -eq 1 ]; then
        say "would back up $path -> $dest"
    else
        (umask 077 && mkdir -p -- "$(dirname -- "$dest")") || {
            echo "stage.sh: failed to create backup directory for $path" >&2
            exit 1
        }
        cp -a -- "$path" "$dest" || {
            echo "stage.sh: failed to back up $path" >&2
            exit 1
        }
        say "backed up $path -> $dest"
    fi
}

list_files() {
    list_dir=$1
    shift
    LIST=$(find "$list_dir" "$@") || {
        echo "stage.sh: failed to list files under $list_dir" >&2
        exit 1
    }
    [ -n "$LIST" ] || {
        echo "stage.sh: no files found under $list_dir" >&2
        exit 1
    }
}

install_atomic() {
    src=$1
    dst=$2
    mode=$3
    dir=$(dirname -- "$dst")

    mkdir -p -- "$dir" || {
        echo "stage.sh: failed to create directory for $dst" >&2
        exit 1
    }
    tmp=$(mktemp "$dir/.stage.XXXXXX") || {
        echo "stage.sh: failed to create temporary file for $dst" >&2
        exit 1
    }
    if ! install -m "$mode" -- "$src" "$tmp"; then
        rm -f -- "$tmp"
        echo "stage.sh: failed to copy $src to $dst" >&2
        exit 1
    fi
    if ! mv -f -- "$tmp" "$dst"; then
        rm -f -- "$tmp"
        echo "stage.sh: failed to replace $dst" >&2
        exit 1
    fi
}

install_file() {
    src=$1
    dst=$2
    mode=$3

    if [ -L "$dst" ]; then
        if cmp -s -- "$src" "$dst"; then
            return 0
        fi
        backup_path "$dst"
        if [ "$DRY_RUN" -eq 1 ]; then
            say "would replace symlink $dst with $src"
        else
            install_atomic "$src" "$dst" "$mode"
            say "replaced symlink $dst"
        fi
        return 0
    fi

    if [ -f "$dst" ] && cmp -s -- "$src" "$dst"; then
        cur=$(stat -c '%a' -- "$dst")
        if [ "$cur" != "$mode" ]; then
            backup_path "$dst"
            if [ "$DRY_RUN" -eq 1 ]; then
                say "would chmod $mode $dst"
            else
                chmod "$mode" -- "$dst"
                say "chmod $mode $dst"
            fi
        fi
        return 0
    fi

    backup_path "$dst"
    if [ "$DRY_RUN" -eq 1 ]; then
        say "would install -m $mode $src -> $dst"
    else
        install_atomic "$src" "$dst" "$mode"
        say "installed $dst"
    fi
}

install_link() {
    target=$1
    dst=$2

    if [ -L "$dst" ] && [ "$(readlink -- "$dst")" = "$target" ]; then
        return 0
    fi

    backup_path "$dst"
    if [ "$DRY_RUN" -eq 1 ]; then
        say "would link $dst -> $target"
    else
        mkdir -p -- "$(dirname -- "$dst")"
        rm -f -- "$dst"
        ln -s -- "$target" "$dst"
        say "linked $dst -> $target"
    fi
}

remove_if_matches() {
    path=$1
    expected=$2

    if [ ! -e "$path" ] && [ ! -L "$path" ]; then
        return 0
    fi
    if [ -L "$path" ] || [ ! -f "$path" ]; then
        say "kept $path (not a regular file; remove manually if stale)"
        return 0
    fi

    actual=$(sha256sum -- "$path")
    actual=${actual%% *}
    if [ "$actual" != "$expected" ]; then
        say "kept $path (differs from the deleted repo version)"
        return 0
    fi

    backup_path "$path"
    if [ "$DRY_RUN" -eq 1 ]; then
        say "would remove $path"
    else
        rm -f -- "$path"
        say "removed $path"
    fi
}

stage_user() {
    [ -n "${HOME:-}" ] || { echo "stage.sh: HOME is not set" >&2; exit 1; }
    init_backup_dir

    list_files "$REPO/config" -type f
    while IFS= read -r src; do
        rel=${src#"$REPO/config/"}
        case "$rel" in
            */*) dst="$HOME/.config/$rel" ;;
            .*)  dst="$HOME/$rel" ;;
            *)   echo "stage.sh: unexpected top-level config file: $rel" >&2; exit 1 ;;
        esac
        install_file "$src" "$dst" 644
    done <<EOF
$LIST
EOF

    say
    if [ "$DRY_RUN" -eq 1 ]; then
        say "Dry run complete; no changes made."
    else
        say "User config staged in $HOME."
    fi
    say "Root-owned files still need:"
    say "  doas $REPO/stage.sh --root"
}

stage_root() {
    if [ "$(id -u)" -ne 0 ]; then
        echo "stage.sh: --root must be run as root (for example: doas $0 --root)" >&2
        exit 1
    fi
    init_backup_dir

    list_files "$REPO/etc/portage" \( -type f -o -type l \)
    while IFS= read -r src; do
        rel=${src#"$REPO/etc/portage/"}
        dst="/etc/portage/$rel"
        if [ -L "$src" ]; then
            install_link "$(readlink -- "$src")" "$dst"
        else
            install_file "$src" "$dst" 644
        fi
    done <<EOF
$LIST
EOF

    list_files "$REPO/local/bin" -type f
    while IFS= read -r src; do
        install_file "$src" "/usr/local/bin/$(basename -- "$src")" 755
    done <<EOF
$LIST
EOF

    list_files "$REPO/local/sbin" -type f
    while IFS= read -r src; do
        install_file "$src" "/usr/local/sbin/$(basename -- "$src")" 755
    done <<EOF
$LIST
EOF

    # Stale files removed from the repo during cleanup. Only delete a live
    # file if it still exactly matches the version removed from the repo;
    # keep modified copies and report them for manual inspection.
    remove_if_matches /usr/local/bin/start-lisgd \
        66e1dc2ce55cc8862ee531087200f58b7cd6a76766d5efe0d84e0830708cb7c2
    remove_if_matches /usr/local/sbin/world-update \
        64b41ad2b298890d15016cf43861ee847700e649618e7d2529deb5a66b159014
    remove_if_matches /etc/portage/package.accept_keywords/firefox \
        e9db5533ed9265c7c9d5d062cc4f5c9da9f198df954e4669b7cf24ff3c9dceaa
    remove_if_matches /etc/portage/package.accept_keywords/sway \
        ef6c56afeef6787c3f93be88a431dcd6c44e18df78225ca50bcc3e67f1cefe55
    remove_if_matches /etc/portage/savedconfig/sys-kernel/gentoo-kernel-6.18.48 \
        765dc6cc6f0e82d1b69203a85487e4a29667f6c9b417d92e726fc1190a008da4

    say
    if [ "$DRY_RUN" -eq 1 ]; then
        say "Dry run complete; no changes made."
    else
        say "Root-owned files staged."
    fi
}

case "$MODE" in
    user) stage_user ;;
    root) stage_root ;;
esac
