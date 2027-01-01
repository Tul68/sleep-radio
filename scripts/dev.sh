#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [[ $# != 1 ]]; then
  printf '%s\n' 'Usage: ./scripts/dev.sh {run|build|test|package|capture}' >&2
  exit 2
fi

flutter=flutter
if [[ -n ${FLUTTER_SDK:-} ]]; then
  flutter="$FLUTTER_SDK/bin/flutter"
fi

case "$1" in
  run|build)
    export PUB_HOSTED_URL=${PUB_HOSTED_URL:-https://pub.flutter-io.cn}
    "$flutter" pub get
    if [[ $1 == run ]]; then
      exec "$flutter" run --no-pub -d chrome
    fi
    exec "$flutter" build web --no-pub
    ;;
  test|capture|package)
    exec bash tool/ci.sh "$1"
    ;;
  *)
    printf '%s\n' 'Usage: ./scripts/dev.sh {run|build|test|package|capture}' >&2
    exit 2
    ;;
esac
