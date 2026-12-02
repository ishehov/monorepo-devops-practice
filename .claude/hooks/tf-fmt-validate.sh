#!/usr/bin/env bash
# PostToolUse hook for Edit|Write: after a .tf edit, run terraform fmt on the file
# and terraform validate in its directory. Exit 2 + stderr = feedback to Claude.
set -uo pipefail

file=$(jq -r '.tool_input.file_path // empty')
[[ "$file" == *.tf ]] || exit 0
[[ -f "$file" ]] || exit 0
command -v terraform >/dev/null || { echo "tf-fmt-validate: terraform not installed, skipped" >&2; exit 0; }

dir=$(dirname "$file")

if ! out=$(terraform fmt -no-color "$file" 2>&1); then
  printf 'terraform fmt failed for %s:\n%s\n' "$file" "$out" >&2
  exit 2
fi

init() {
  if ! out=$(terraform -chdir="$dir" init -backend=false -input=false -no-color 2>&1); then
    printf 'terraform init -backend=false failed in %s:\n%s\n' "$dir" "$out" >&2
    exit 2
  fi
}

[[ -d "$dir/.terraform" ]] || init

# A stale .terraform/ (e.g. missing lock file or new provider) fails validate:
# init once and retry before reporting.
if ! terraform -chdir="$dir" validate -no-color >/dev/null 2>&1; then
  init
  if ! out=$(terraform -chdir="$dir" validate -no-color 2>&1); then
    printf 'terraform validate failed in %s:\n%s\n' "$dir" "$out" >&2
    exit 2
  fi
fi

exit 0
