#!/bin/sh
# Check (and optionally fix) permissions of the secrets/ directory and the secret files in it.
#
# Usage: check-secrets-permissions.sh [--fix] [SECRETS_DIR]
#
#   --fix        chmod offending paths to the expected modes instead of only reporting them
#   SECRETS_DIR  directory to check (default: <repo root>/secrets)
#
# Environment overrides:
#   SECRETS_DIR_MODE   expected mode of directories  (default: 700)
#   SECRETS_FILE_MODE  expected mode of secret files (default: 600)
#
# Skipped: the tracked "examples/" directory and ".gitignore" (they hold no secrets).
# Ownership is also verified (everything must belong to the current user) but is only
# reported, never fixed, as that would need elevated privileges.
#
# Exit codes: 0 = all OK, 1 = problems found (or remain), 2 = usage/setup error.
#
# POSIX sh only: works with dash, bash, zsh, busybox ash, etc.

set -u

DIR_MODE="${SECRETS_DIR_MODE:-700}"
FILE_MODE="${SECRETS_FILE_MODE:-600}"
FIX=0
TARGET=""

for arg in "$@"; do
    case "$arg" in
        --fix) FIX=1 ;;
        -h|--help)
            sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        -*)
            echo "Unknown option: $arg" >&2
            exit 2
            ;;
        *) TARGET="$arg" ;;
    esac
done

if [ -z "$TARGET" ]; then
    SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
    TARGET="$SCRIPT_DIR/../secrets"
fi

if [ ! -d "$TARGET" ]; then
    echo "Secrets directory not found: $TARGET" >&2
    exit 2
fi
TARGET=$(CDPATH='' cd -- "$TARGET" && pwd)

CURRENT_USER=$(id -un)

# Print the octal mode of a path (GNU stat, then BSD stat, then give up).
mode_of() {
    stat -c '%a' "$1" 2>/dev/null || stat -f '%Lp' "$1" 2>/dev/null || echo '?'
}

TMP_PERMS=$(mktemp) || exit 2
TMP_OWNER=$(mktemp) || exit 2
trap 'rm -f "$TMP_PERMS" "$TMP_OWNER"' EXIT INT TERM

# Paths with the wrong mode (the root dir itself is included; skipped paths are pruned).
find "$TARGET" \
    \( \( -type d -name examples \) -o -name .gitignore \) -prune -o \
    \( -type d ! -perm "$DIR_MODE" -print \) -o \
    \( -type f ! -perm "$FILE_MODE" -print \) >"$TMP_PERMS"

# Paths not owned by the current user.
find "$TARGET" \
    \( \( -type d -name examples \) -o -name .gitignore \) -prune -o \
    ! -user "$CURRENT_USER" -print >"$TMP_OWNER"

PROBLEMS=0

while IFS= read -r path; do
    [ -n "$path" ] || continue
    if [ -d "$path" ]; then expected="$DIR_MODE"; else expected="$FILE_MODE"; fi
    actual=$(mode_of "$path")
    if [ "$FIX" -eq 1 ] && chmod "$expected" "$path"; then
        echo "FIXED  $path ($actual -> $expected)"
    else
        echo "BAD    $path (mode $actual, expected $expected)"
        PROBLEMS=$((PROBLEMS + 1))
    fi
done <"$TMP_PERMS"

while IFS= read -r path; do
    [ -n "$path" ] || continue
    echo "OWNER  $path (not owned by $CURRENT_USER)"
    PROBLEMS=$((PROBLEMS + 1))
done <"$TMP_OWNER"

if [ "$PROBLEMS" -eq 0 ]; then
    echo "OK: $TARGET (dirs $DIR_MODE, files $FILE_MODE)"
    exit 0
fi

echo "$PROBLEMS problem(s) found. Re-run with --fix to correct modes." >&2
exit 1
