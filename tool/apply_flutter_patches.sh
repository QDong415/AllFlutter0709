#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
flutter_bin="$(command -v flutter)"
flutter_root="$(cd "$(dirname "$flutter_bin")/.." && pwd)"
patch_file="$project_root/tool/flutter_patches/user_gesture_settling.patch"

if git -C "$flutter_root" apply --reverse --check "$patch_file" >/dev/null 2>&1; then
  echo "Flutter userGestureSettling patch is already applied."
  exit 0
fi

git -C "$flutter_root" apply --check "$patch_file"
git -C "$flutter_root" apply "$patch_file"
echo "Applied Flutter userGestureSettling patch to $flutter_root."
