#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORKSPACE="$(dirname "$ROOT_DIR")/zento.xcworkspace"
ARCHIVE_PATH="$ROOT_DIR/.build/zento.xcarchive"
DERIVED_DATA=""
INSTALL=false
USE_WORKSPACE=true

usage() {
  cat <<EOF
Usage: $0 [--install] [--project] [--derived-data PATH]
Archive the zento scheme in Release using the sibling zento.xcworkspace when present.
  --install            Install or replace /Applications/zento.app.
  --project            Archive zento.xcodeproj directly.
  --derived-data PATH  Override Xcode's DerivedData location.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --install)
      INSTALL=true
      shift
      ;;
    --project)
      USE_WORKSPACE=false
      shift
      ;;
    --derived-data)
      if [[ $# -lt 2 || -z "$2" || "$2" == -* ]]; then
        usage >&2
        exit 2
      fi
      DERIVED_DATA="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
done

BUILD_ARGS=(
  -scheme zento
  -configuration Release
  -destination 'generic/platform=macOS'
)
if [[ "$USE_WORKSPACE" == true && -d "$WORKSPACE" ]]; then
  BUILD_ARGS+=(-workspace "$WORKSPACE")
else
  BUILD_ARGS+=(-project "$ROOT_DIR/zento.xcodeproj")
fi
if [[ -n "$DERIVED_DATA" ]]; then
  mkdir -p "$DERIVED_DATA"
  DERIVED_DATA="$(cd "$DERIVED_DATA" && pwd)"
  BUILD_ARGS+=(-derivedDataPath "$DERIVED_DATA")
fi

# Use the installed Xcode when the shell is configured for Command Line Tools only.
if [[ -z "${DEVELOPER_DIR:-}" && -x /Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild ]]; then
  if [[ "$(xcode-select -p 2>/dev/null || true)" != */Contents/Developer ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
  fi
fi

mkdir -p "$(dirname "$ARCHIVE_PATH")"
xcodebuild "${BUILD_ARGS[@]}" -archivePath "$ARCHIVE_PATH" archive
APP_BUNDLE="$ARCHIVE_PATH/Products/Applications/zento.app"

if [[ ! -x "$APP_BUNDLE/Contents/MacOS/zento" ]]; then
  printf 'App bundle missing or incomplete: %s\n' "$APP_BUNDLE" >&2
  exit 1
fi
printf 'Built %s\n' "$APP_BUNDLE"

if [[ "$INSTALL" == true ]]; then
  DESTINATION="/Applications/zento.app"
  STAGING_DIR="/Applications/.zento-install"
  BACKUP="$STAGING_DIR/previous.app"

  # Stage on the same volume and prevent two installs from replacing the app at once.
  mkdir -m 700 "$STAGING_DIR"
  cleanup_install() {
    if [[ -e "$BACKUP" && ! -e "$DESTINATION" && ! -L "$DESTINATION" ]]; then
      if ! mv -h "$BACKUP" "$DESTINATION"; then
        printf 'Could not restore the previous app. Backup: %s\n' "$BACKUP" >&2
        return 1
      fi
    fi
    rm -rf "$STAGING_DIR"
  }
  trap cleanup_install EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM

  if [[ -L "$DESTINATION" || ( -e "$DESTINATION" && ! -d "$DESTINATION" ) ]]; then
    printf 'Unexpected install destination: %s\n' "$DESTINATION" >&2
    exit 1
  fi

  /usr/bin/ditto "$APP_BUNDLE" "$STAGING_DIR/zento.app"
  if [[ -d "$DESTINATION" ]]; then
    mv -h "$DESTINATION" "$BACKUP"
  fi
  mv -h "$STAGING_DIR/zento.app" "$DESTINATION"
  printf 'Installed %s\n' "$DESTINATION"
fi
