#!/usr/bin/env bash
# Assemble and verify a release locally. No upload or tag creation here.
set -euo pipefail
cd "$(dirname "$0")/../app"
version=$(awk '/^version: / {print $2}' pubspec.yaml)
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+\+[1-9][0-9]*$ ]]; then
  echo 'Expected version: X.Y.Z+BUILD in app/pubspec.yaml' >&2
  exit 1
fi
tag="v${version%+*}"
if [[ ${1:-} != "$tag" ]]; then
  echo "Expected tag $tag for $version" >&2
  exit 1
fi
server=${ANFILADA_SERVER:-}
if [[ -n "$server" ]]; then
  python3 - "$server" <<'PY'
import sys
from urllib.parse import urlsplit
url = urlsplit(sys.argv[1])
if (url.scheme != 'https' or not url.hostname or url.username is not None
        or url.query or url.fragment or sys.argv[1].endswith('/')
        or any(c.isspace() for c in sys.argv[1])):
    raise SystemExit('Expected an HTTPS API base URL without credentials, query, fragment or final slash')
_ = url.port
PY
fi
[[ ${2:-} == --check ]] && exit 0
: "${ANFILADA_KEYSTORE:?Signing key required}"
: "${ANFILADA_KEY_ALIAS:?Missing alias}"
: "${ANFILADA_STORE_PASSWORD:?Missing store password}"
: "${ANFILADA_KEY_PASSWORD:?Missing key password}"
[[ -s $ANFILADA_KEYSTORE ]] || { echo "Missing keystore" >&2; exit 1; }
export ANFILADA_KEYSTORE="$(realpath "$ANFILADA_KEYSTORE")"
flutter build apk --release --no-pub --dart-define="ANFILADA_SERVER=$server"
apk=build/app/outputs/flutter-apk/app-release.apk
tools="${ANDROID_HOME:?}/build-tools/36.0.0"
"$tools/apksigner" verify "$apk"
metadata=$("$tools/aapt" dump badging "$apk" | sed -n '1p')
[[ $metadata == *"name='ru.spbu.anfilada' versionCode='${version#*+}' versionName='${tag#v}'"* ]] || {
  echo "Unexpected Android package: $metadata" >&2; exit 1;
}
mkdir -p build/distribution
dest="build/distribution/Anfilada-$tag.apk"
"$tools/apksigner" sign --ks "$ANFILADA_KEYSTORE" --ks-key-alias "$ANFILADA_KEY_ALIAS" \
  --ks-pass env:ANFILADA_STORE_PASSWORD --key-pass env:ANFILADA_KEY_PASSWORD \
  --out "$dest" "$apk"
"$tools/apksigner" verify --print-certs "$dest"
sha=$(git rev-parse HEAD)
cd build/distribution
sha256sum "Anfilada-$tag.apk" > SHA256SUMS
printf 'Anfilada Android %s\nGit %s\nAPI %s\n' "$version" "$sha" "${server:-offline guest}" > BUILD.txt
