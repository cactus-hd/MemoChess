#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
STASH="$ROOT/.chessmemo-bootstrap-stash"

if [[ -d android || -d ios ]]; then
  echo "Android/iOS folders already exist. Refusing to bootstrap over an existing platform project." >&2
  exit 1
fi
if [[ -e "$STASH" ]]; then
  echo "A previous bootstrap stash exists. Restore or remove it before running again." >&2
  exit 1
fi

mkdir -p "$STASH"
mv lib "$STASH/lib"
mv pubspec.yaml "$STASH/pubspec.yaml"
CREATE_STATUS=1
restore_sources() {
  rm -rf lib
  [[ ! -d "$STASH/lib" ]] || mv "$STASH/lib" lib
  rm -f pubspec.yaml
  [[ ! -f "$STASH/pubspec.yaml" ]] || mv "$STASH/pubspec.yaml" pubspec.yaml
  rm -rf "$STASH"
}
trap restore_sources EXIT

flutter create --platforms=android,ios --org com.chessmemo --project-name chessmemo .
CREATE_STATUS=$?
restore_sources
trap - EXIT
if [[ "$CREATE_STATUS" -ne 0 ]]; then
  echo "flutter create failed; application source files were restored." >&2
  exit "$CREATE_STATUS"
fi
flutter pub get
echo "ChessMemo platform runners are ready. Connect a device and run: flutter run"
