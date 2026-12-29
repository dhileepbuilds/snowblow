#!/usr/bin/env bash
set -euo pipefail

# Computes the next sequential SemVer release from existing git tags (`vX.Y.Z`).
# Usage: next_semver.sh [auto|patch|minor|major]

BUMP_OVERRIDE="${1:-auto}"

git fetch --tags --force >/dev/null 2>&1 || true

LATEST_VER="$(
  git tag --list 'v[0-9]*.[0-9]*.[0-9]*' \
    | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' \
    | sed 's/^v//' \
    | sort -t. -k1,1n -k2,2n -k3,3n \
    | tail -n1 \
    || true
)"

if [[ -z "$LATEST_VER" ]]; then
  PREV_TAG=""
  VERSION="1.0.0"
else
  PREV_TAG="v${LATEST_VER}"
  IFS='.' read -r MAJOR MINOR PATCH <<< "$LATEST_VER"
  COMMITS="$(git log "${PREV_TAG}..HEAD" --pretty=format:'%s%n%b' 2>/dev/null || true)"

  case "$BUMP_OVERRIDE" in
    major|minor|patch)
      BUMP="$BUMP_OVERRIDE"
      ;;
    *)
      if printf '%s\n' "$COMMITS" | grep -qE '(^BREAKING CHANGE:|^[a-zA-Z0-9_-]+(\([^)]+\))?!:|\[major\])'; then
        BUMP="major"
      elif printf '%s\n' "$COMMITS" | grep -qE '(^feat(\([^)]+\))?:|\[minor\])'; then
        BUMP="minor"
      else
        BUMP="patch"
      fi
      ;;
  esac

  case "$BUMP" in
    major)
      VERSION="$((MAJOR + 1)).0.0"
      ;;
    minor)
      VERSION="${MAJOR}.$((MINOR + 1)).0"
      ;;
    patch)
      VERSION="${MAJOR}.${MINOR}.$((PATCH + 1))"
      ;;
  esac
fi

# Guarantee monotonic sequential version with no tag collisions
IFS='.' read -r CUR_MAJ CUR_MIN CUR_PAT <<< "$VERSION"
while git rev-parse "refs/tags/v${CUR_MAJ}.${CUR_MIN}.${CUR_PAT}" >/dev/null 2>&1; do
  CUR_PAT=$((CUR_PAT + 1))
done
VERSION="${CUR_MAJ}.${CUR_MIN}.${CUR_PAT}"
TAG="v${VERSION}"
BUILD_NUMBER="$(git rev-list --count HEAD 2>/dev/null || echo 1)"

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  {
    echo "version=${VERSION}"
    echo "tag=${TAG}"
    echo "prev_tag=${PREV_TAG}"
    echo "build_number=${BUILD_NUMBER}"
  } >> "$GITHUB_OUTPUT"
fi

echo "PREV_TAG=${PREV_TAG:-none} NEXT_TAG=${TAG} VERSION=${VERSION} BUILD_NUMBER=${BUILD_NUMBER}"
