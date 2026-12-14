#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
VERSION="${1:?Usage: generate-version.sh <version> <build> [hotfix]}"
BUILD="${2:?Missing build number}"
HOTFIX="${3:-false}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Invalid semantic version: $VERSION"
    exit 1
fi

if [[ ! "$BUILD" =~ ^[0-9]+$ ]]; then
    echo "Invalid build number: $BUILD"
    exit 1
fi

if [[ "$HOTFIX" != "true" && "$HOTFIX" != "false" ]]; then
    echo "Hotfix must be true or false."
    exit 1
fi

SUFFIX=""
if [[ "$HOTFIX" == "true" ]]; then
    SUFFIX="H"
fi

FULL_VERSION="${VERSION}+${BUILD}${SUFFIX}"

cat > src/version.luau <<EOF
return {
    Version = "$FULL_VERSION",
}
EOF

echo "Generated TowerLab version: $FULL_VERSION"