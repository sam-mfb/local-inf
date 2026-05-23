#!/usr/bin/env bash
# clean-orphan-blobs.sh — delete ollama blobs that no manifest references.
# Default is dry-run; pass --apply to actually delete.
#
# Orphans accumulate when models lose their manifests (e.g. across ollama
# upgrades or interrupted pulls). Blobs are the heavy storage; manifests
# are tiny JSON pointers into the blob store.
set -euo pipefail

OLLAMA_DIR="${OLLAMA_DIR:-$HOME/.ollama}"
MANIFEST_DIR="$OLLAMA_DIR/models/manifests"
BLOB_DIR="$OLLAMA_DIR/models/blobs"
APPLY="${1:-}"

[[ -d "$BLOB_DIR"     ]] || { echo "No blob dir at $BLOB_DIR" >&2; exit 1; }
[[ -d "$MANIFEST_DIR" ]] || { echo "No manifest dir at $MANIFEST_DIR" >&2; exit 1; }

# Refuse to run mid-pull — partial blobs would look like orphans.
if find "$BLOB_DIR" -maxdepth 1 \( -name '*.partial' -o -name '*-partial-*' \) -print -quit | grep -q .; then
  echo "Refusing to run: in-flight blob detected (partial files). Wait for pulls to finish." >&2
  exit 1
fi

# Collect referenced digests from every manifest JSON.
# Digests in JSON look like "sha256:abc..."; blob filenames are "sha256-abc...".
referenced=$(find "$MANIFEST_DIR" -type f -print0 \
  | xargs -0 grep -ohE '"sha256:[a-f0-9]{64}"' \
  | sed 's/"//g; s/^sha256:/sha256-/' \
  | sort -u)

# All blob files.
all=$(find "$BLOB_DIR" -maxdepth 1 -type f -name 'sha256-*' -exec basename {} \; | sort -u)

# Set difference: all - referenced.
orphans=$(comm -23 <(printf "%s\n" "$all") <(printf "%s\n" "$referenced"))

if [[ -z "$orphans" ]]; then
  echo "No orphan blobs. Nothing to clean."
  exit 0
fi

# Size accounting (stat is BSD on macOS, GNU on linux).
total=0
count=0
while IFS= read -r b; do
  size=$(stat -f%z "$BLOB_DIR/$b" 2>/dev/null || stat -c%s "$BLOB_DIR/$b")
  total=$((total + size))
  count=$((count + 1))
done <<< "$orphans"
human=$(awk -v t="$total" 'BEGIN{ printf "%.2f GB", t/1024/1024/1024 }')

echo "Found $count orphan blob(s) totaling $human."

if [[ "$APPLY" != "--apply" ]]; then
  echo "Dry run. Re-run with --apply to delete."
  echo "Sample (first 5):"
  echo "$orphans" | head -5 | sed 's/^/  /'
  exit 0
fi

echo "Deleting…"
while IFS= read -r b; do
  rm -f "$BLOB_DIR/$b"
done <<< "$orphans"
echo "Done. Reclaimed $human."
