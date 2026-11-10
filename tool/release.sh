#!/bin/sh
# Builds the signed release APK of the version in pubspec.yaml and publishes
# it as the GitHub release v<version>, like the release job of
# .github/workflows/flutter.yml. Run it from a clean main that is in sync
# with origin/main.
#
# Usage: tool/release.sh [--dry-run]
#   --dry-run  do all the checks and the build, but do not publish.
#
# Needs git, flutter, gh, the Android SDK build-tools (apksigner) and
# android/key.properties with the release key.
set -eu

cd "$(dirname "$0")/.."

# Prints the error and stops the script.
fail() {
  echo "release: $*" >&2
  exit 1
}

# Prints the version in pubspec.yaml, without the build number.
read_version() {
  version=$(sed -n 's/^version: *\([^+ ]*\).*/\1/p' pubspec.yaml)
  [ -n "$version" ] || fail "cannot read the version from pubspec.yaml."
  echo "$version"
}

# Prints the version code for MAJOR.MINOR.PATCH: major*10000 + minor*100 +
# patch. The CI release job uses the same formula.
build_number_of() {
  echo "$1" | grep -Eq '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]?)\.(0|[1-9][0-9]?)$' ||
    fail "version $1 must be MAJOR.MINOR.PATCH, with MINOR and PATCH below 100."
  major=${1%%.*}
  rest=${1#*.}
  minor=${rest%%.*}
  patch=${rest#*.}
  echo $((major * 10000 + minor * 100 + patch))
}

# Stops unless the working tree is clean and HEAD is main, equal to
# origin/main.
check_clean_main() {
  [ -z "$(git status --porcelain)" ] ||
    fail "the working tree has changes. Commit or stash them first."
  branch=$(git symbolic-ref --quiet --short HEAD || true)
  [ "$branch" = main ] || fail "the current branch is '$branch', not main."
  git fetch --quiet origin main
  [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] ||
    fail "main is not in sync with origin/main. Pull or push first."
}

# Stops if origin already has the tag v<version>.
check_tag_is_new() {
  tags=$(git ls-remote --tags origin "refs/tags/v$1")
  [ -z "$tags" ] ||
    fail "version $1 is already released (tag v$1 exists). Increase the version in pubspec.yaml."
}

# Writes the CHANGELOG.md section of version $1 to file $2. The awk program
# is the same as in the release job.
write_notes() {
  awk -v heading="## [$1]" '
    index($0, heading) == 1 { found = 1; next }
    found && /^## \[/ { exit }
    found { print }
  ' CHANGELOG.md > "$2"
  grep -q '[^[:space:]]' "$2" ||
    fail "CHANGELOG.md has no notes for version $1."
}

# Prints the path of apksigner in the newest build-tools of the Android SDK.
find_apksigner() {
  sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}
  [ -d "$sdk/build-tools" ] || fail "no build-tools in the Android SDK at $sdk. Set ANDROID_HOME."
  latest=$(ls "$sdk/build-tools" | sort -t. -k1,1n -k2,2n -k3,3n | tail -n 1)
  apksigner="$sdk/build-tools/$latest/apksigner"
  [ -x "$apksigner" ] || fail "cannot find apksigner in $sdk/build-tools/$latest."
  echo "$apksigner"
}

# Stops unless the APK $1 has a valid signature from the release key.
verify_signature() {
  certs=$("$2" verify --print-certs "$1") || fail "the signature of $1 is not valid."
  echo "$certs"
  if echo "$certs" | grep -q 'CN=Android Debug'; then
    fail "$1 has the debug signature. Check android/key.properties."
  fi
}

dry_run=false
case "${1:-}" in
  '') ;;
  --dry-run) dry_run=true ;;
  *) fail "unknown argument '$1'. Usage: tool/release.sh [--dry-run]" ;;
esac

version=$(read_version)
build_number=$(build_number_of "$version")
echo "Version $version, build number $build_number."

check_clean_main
check_tag_is_new "$version"

notes=$(mktemp)
trap 'rm -f "$notes"' EXIT
write_notes "$version" "$notes"

[ -f android/key.properties ] ||
  fail "android/key.properties does not exist. Without it, the APK gets the debug key."
apksigner=$(find_apksigner)
if [ "$dry_run" = false ]; then
  gh auth status >/dev/null 2>&1 || fail "gh is not logged in. Run 'gh auth login'."
fi

flutter analyze --fatal-infos
flutter test
flutter build apk --release --target-platform android-arm64 --build-number="$build_number"

# The asset name on GitHub is the file name. build/ is ignored by git, so
# the copy keeps the working tree clean.
apk="build/release/gym-way-v$version.apk"
mkdir -p build/release
cp build/app/outputs/flutter-apk/app-release.apk "$apk"
verify_signature "$apk" "$apksigner"

if [ "$dry_run" = true ]; then
  echo "Dry run: $apk is ready. The release notes are:"
  cat "$notes"
  exit 0
fi

gh release create "v$version" \
  --title "gym-way v$version" \
  --notes-file "$notes" \
  --target "$(git rev-parse HEAD)" \
  --latest \
  "$apk"
