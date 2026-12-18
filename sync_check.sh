#!/bin/sh
#
# Check that every photo/video on the phone is also on the rclone remote (same path and size).
#
# Usage: sync_check.sh [-f] [-h]
#   -f   flat layout: the remote mirrors SRC directly (no YYYY/MM folders)
#   -h   show this help
#
# By default it expects the layout created by rcloneS3termux/sync.sh: DEST/YYYY/MM/<file>.
# Settings come from env variables or from the same config file used by sync.sh
# (default: ~/.config/rclone-s3-uploader.conf). Exit code: 0 = all files present, 1 = something missing.

set -eu

# ---------------------------------------------------------------------------
# ⚙️ Settings (defaults)
# ---------------------------------------------------------------------------
CONFIG="${CONFIG:-$HOME/.config/rclone-s3-uploader.conf}"
# shellcheck disable=SC1090
[ -f "$CONFIG" ] && . "$CONFIG"

SRC="${SRC:-$HOME/storage/dcim/Camera}"          # 📁 local folder
DEST="${DEST:-s3remote:your-bucket/folder}"      # 🗂 remote base folder
REPORT="${REPORT:-$HOME/storage/shared/S3_files_missing.txt}"  # 📄 report file
LAYOUT="${LAYOUT:-dated}"                        # dated (YYYY/MM/...) or flat

while getopts "fh" opt; do
    case "$opt" in
        f) LAYOUT=flat ;;
        h) sed -n '3,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) exit 2 ;;
    esac
done

SRC="${SRC%/}"; DEST="${DEST%/}"

die() { echo "❌ $*" >&2; exit 2; }

human_size() {
    awk -v n="$1" 'BEGIN { s = "BKMGTPEZY"; l = 0
        while (n >= 1024 && l < 8) { n /= 1024; l++ }
        printf "%.2f %sB\n", n, (l ? substr(s, l + 1, 1) : "") }'
}

# ---------------------------------------------------------------------------
# 🔒 Pre-flight checks
# ---------------------------------------------------------------------------
command -v rclone >/dev/null 2>&1 || die "rclone not found (pkg install rclone)"
[ -d "$SRC" ] || die "Local folder not found: $SRC (did you run termux-setup-storage?)"
case "$LAYOUT" in dated|flat) ;; *) die "LAYOUT must be 'dated' or 'flat'" ;; esac
rclone listremotes | grep -qx "${DEST%%:*}:" || die "rclone remote '${DEST%%:*}:' is not configured (rclone config)"
rclone lsf --max-depth 1 "$DEST" >/dev/null 2>&1 || die "$DEST does not exist or is not accessible"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT INT TERM

# ---------------------------------------------------------------------------
# 📋 List both sides with rclone ("size|path" lines)
# ---------------------------------------------------------------------------
echo "⏳ Listing files on the phone and on the remote..."
rclone lsf -R --files-only --format sp --separator '|' \
    --exclude '.trashed-*' --exclude '.pending-*' "$SRC" > "$work/local"
rclone lsf -R --files-only --format sp --separator '|' "$DEST" > "$work/remote"

# ---------------------------------------------------------------------------
# 🔎 Compare. In "dated" layout the leading YYYY/MM/ of remote paths is ignored,
#    so a local file counts as present if it is in any month folder.
# ---------------------------------------------------------------------------
[ "$LAYOUT" = dated ] && dated=1 || dated=0
awk -v dated="$dated" -v miss="$work/missing" -v diff="$work/different" -v stats="$work/stats" '
function split_line() { sz = substr($0, 1, index($0, "|") - 1); p = substr($0, length(sz) + 2) }
FNR == NR {
    split_line()
    if (dated && p ~ /^[0-9][0-9][0-9][0-9]\/[0-9][0-9]\//) p = substr(p, 9)
    r[p] = r[p] " " sz " "; rc++; rb += sz; next
}
{
    split_line(); lc++; lb += sz; seen[p] = 1
    if (!(p in r))                       print p > miss
    else if (index(r[p], " " sz " ") == 0) print p "  (phone: " sz " B, remote:" r[p] "B)" > diff
}
END {
    for (p in r) if (!(p in seen)) extra++
    printf "%d %.0f %d %.0f %d\n", lc, lb, rc, rb, extra > stats
}' "$work/remote" "$work/local"

: >> "$work/missing"; : >> "$work/different"
read -r local_count local_bytes remote_count remote_bytes only_remote < "$work/stats"
missing=$(wc -l < "$work/missing" | tr -d ' ')
different=$(wc -l < "$work/different" | tr -d ' ')

# ---------------------------------------------------------------------------
# 📄 Summary and report
# ---------------------------------------------------------------------------
echo ""
echo "📱 Phone ($SRC): $local_count file(s), $(human_size "$local_bytes")"
echo "☁️ Remote ($DEST): $remote_count file(s), $(human_size "$remote_bytes")"
echo ""

{
    echo "Sync check: $(date)"
    echo "Phone:  $SRC ($local_count files)"
    echo "Remote: $DEST ($remote_count files, layout: $LAYOUT)"
    echo ""
    echo "== Missing on remote ($missing) =="
    LC_ALL=C sort "$work/missing"
    echo ""
    echo "== Different size ($different) =="
    LC_ALL=C sort "$work/different"
} > "$REPORT"

if [ "$missing" -eq 0 ] && [ "$different" -eq 0 ]; then
    echo "✅ All $local_count file(s) on the phone are on the remote."
else
    [ "$missing" -eq 0 ]   || { echo "❌ Missing on remote: $missing"; LC_ALL=C sort "$work/missing" | head -n 10 | sed 's/^/   /'; }
    [ "$different" -eq 0 ] || { echo "⚠️ Different size: $different"; LC_ALL=C sort "$work/different" | head -n 10 | sed 's/^/   /'; }
    [ $((missing + different)) -le 20 ] || echo "   … see the report for the full list"
fi
[ "${only_remote:-0}" -eq 0 ] || echo "ℹ️ $only_remote file(s) only on the remote (normal: deleted from the phone, sync.sh never deletes)"
echo "📄 Report saved to: $REPORT"

[ "$missing" -eq 0 ] && [ "$different" -eq 0 ]
