#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail_main_ff() {
  echo "main cannot be updated by a clean fast-forward from origin/main."
  exit 1
}

if [[ -n "$(git status --porcelain)" ]]; then
  echo "The working tree is dirty."
  exit 1
fi

git fetch origin

git rev-parse --verify main >/dev/null 2>&1 || fail_main_ff
git rev-parse --verify origin/main >/dev/null 2>&1 || fail_main_ff

if ! git merge-base --is-ancestor main origin/main; then
  fail_main_ff
fi

main_rev="$(git rev-parse main)"
origin_main_rev="$(git rev-parse origin/main)"

if [[ "$main_rev" != "$origin_main_rev" ]]; then
  current_branch="$(git branch --show-current)"
  if [[ "$current_branch" == "main" ]]; then
    git merge --ff-only origin/main
  else
    git fetch origin main:main
  fi
fi

cat <<'EOF'
This release command will:

- Use main, which is up to date with origin/main.
- Ask you to choose major, minor, or patch.
- Create release/vX.Y.Z from main, bump pubspec.yaml, and build an Android APK
  and a macOS app.
- Leave build output uncommitted.
- On success, leave the version bump uncommitted. Do not commit.
- It will not write CHANGELOG.md, push, open a pull request, or create a tag.
- Afterward, run the repo-local skill that finishes the release.

Continue? (y/yes)
EOF

read -r confirm || confirm=""
confirm_lower="$(printf '%s' "$confirm" | tr '[:upper:]' '[:lower:]')"
if [[ "$confirm_lower" != "y" && "$confirm_lower" != "yes" ]]; then
  echo "Stopped before any bump, branch, or build."
  exit 0
fi

while true; do
  printf 'Bump: major, minor, or patch? '
  read -r bump || bump=""
  bump_lower="$(printf '%s' "$bump" | tr '[:upper:]' '[:lower:]')"
  case "$bump_lower" in
    major | minor | patch) break ;;
    *)
      echo "Enter major, minor, or patch."
      ;;
  esac
done

pubspec_main="$(git show main:pubspec.yaml)"
version_line="$(printf '%s\n' "$pubspec_main" | grep -E '^version: [0-9]+\.[0-9]+\.[0-9]+\+[0-9]+$' || true)"
if [[ -z "$version_line" ]]; then
  echo "pubspec.yaml on main does not have a valid version line."
  exit 1
fi

if [[ ! "$version_line" =~ version:\ ([0-9]+)\.([0-9]+)\.([0-9]+)\+([0-9]+) ]]; then
  echo "pubspec.yaml on main does not have a valid version line."
  exit 1
fi

x="${BASH_REMATCH[1]}"
y="${BASH_REMATCH[2]}"
z="${BASH_REMATCH[3]}"
n="${BASH_REMATCH[4]}"
new_n=$((n + 1))

case "$bump_lower" in
  patch)
    new_x="$x"
    new_y="$y"
    new_z=$((z + 1))
    ;;
  minor)
    new_x="$x"
    new_y=$((y + 1))
    new_z=0
    ;;
  major)
    new_x=$((x + 1))
    new_y=0
    new_z=0
    ;;
esac

version_name="${new_x}.${new_y}.${new_z}"
new_version="${version_name}+${new_n}"
release_branch="release/v${version_name}"

if git show-ref --verify --quiet "refs/heads/${release_branch}"; then
  echo "${release_branch} already exists."
  exit 1
fi

if git show-ref --verify --quiet "refs/remotes/origin/${release_branch}"; then
  echo "origin/${release_branch} already exists."
  exit 1
fi

git checkout -b "$release_branch" main
sed -i '' "s/^version: .*/version: ${new_version}/" pubspec.yaml

if ! flutter build apk; then
  echo "flutter build apk failed; the bumped pubspec.yaml was left uncommitted."
  exit 1
fi

if ! flutter build macos; then
  echo "flutter build macos failed; the bumped pubspec.yaml was left uncommitted."
  exit 1
fi

status="$(git status --porcelain)"
updated=""
untracked=""
if [[ -n "$status" ]]; then
  updated="$(printf '%s\n' "$status" | grep -v '^??' || true)"
  untracked="$(printf '%s\n' "$status" | grep '^??' || true)"
fi

echo "The version was bumped to v${version_name}. The following files have been updated:"
if [[ -n "$updated" ]]; then
  printf '%s\n' "$updated"
fi

if [[ -n "$untracked" ]]; then
  echo "The following files are untracked. git add them or remove them before running the skill that finishes the release:"
  printf '%s\n' "$untracked"
fi

cat <<EOF
Android APK: build/app/outputs/flutter-apk/app-release.apk
macOS app: build/macos/Build/Products/Release/hypomnema.app

Run the repo-local skill that finishes the release.
EOF
