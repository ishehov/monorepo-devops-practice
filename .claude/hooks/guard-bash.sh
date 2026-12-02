#!/usr/bin/env bash
# PreToolUse hook for Bash: blocks commands that break the hard rules in CLAUDE.md.
# Input: hook JSON on stdin (tool_input.command). Exit 2 + stderr = blocked.
# Deliberately blunt string matching: false positives are acceptable, misses are not.
# Regexes live in variables: required for bash 3.2 (macOS) as well as bash 5.
set -euo pipefail

cmd=$(jq -r '.tool_input.command // empty')
[[ -z "$cmd" ]] && exit 0

block() {
  echo "BLOCKED by .claude/hooks/guard-bash.sh: $1" >&2
  echo "This is a hard rule (CLAUDE.md). Do not work around it; hand the exact command to the human." >&2
  exit 2
}

# Normalise whitespace so patterns see single spaces.
c=$(printf '%s' "$cmd" | tr '\n\t' '  ' | tr -s ' ')

B='(^|[^[:alnum:]_-])'   # word start
E='([^[:alnum:]_-]|$)'   # word end
TF="${B}terraform( +-[^ ]+)* +"   # terraform + optional flags (e.g. -chdir=x)

re_tf_mutate="${TF}(apply|destroy|import|taint|untaint|force-unlock)${E}"
re_tf_state_mutate="${TF}state +(rm|mv|push|replace-provider)${E}"
re_tf_print="${TF}(show|console)${E}"
re_tf_state_print="${TF}state +(pull|show)${E}"
re_tf_output="${TF}output${E}"
re_json_raw='(^|[[:space:]])-(json|raw)([=[:space:]]|$)'
re_tf_secret='\.tfvars|\.tfstate'
re_env="${B}\.env${E}"
re_env_dot="${B}\.env\.[[:alnum:]]"
re_vault='vault\.ya?ml|ansible-vault'
re_kubectl_delete="${B}kubectl [^|;&]*delete${E}"
re_playbook="${B}ansible-playbook${E}"
re_check='(^|[[:space:]])(--check|-C)([[:space:]]|$)'

if [[ "$c" =~ $re_tf_mutate ]]; then
  block "terraform ${BASH_REMATCH[3]} changes infrastructure or state"
fi
if [[ "$c" =~ $re_tf_state_mutate ]]; then
  block "terraform state ${BASH_REMATCH[3]} changes state"
fi
if [[ "$c" =~ $re_tf_print ]] || [[ "$c" =~ $re_tf_state_print ]]; then
  block "this terraform command prints state or plan contents (may contain secrets)"
fi
if [[ "$c" =~ $re_tf_output ]] && [[ "$c" =~ $re_json_raw ]]; then
  block "terraform output -json/-raw prints sensitive values unredacted"
fi

# Secret files, any command (cat, grep, cp, editors, -var-file=...).
stripped=${c//.env.example/}
if [[ "$stripped" =~ $re_tf_secret ]]; then
  block "command references *.tfvars / *.tfstate (secrets)"
fi
if [[ "$stripped" =~ $re_env ]] || [[ "$stripped" =~ $re_env_dot ]]; then
  block "command references a .env file (secrets)"
fi
if [[ "$c" =~ $re_vault ]]; then
  block "command references Ansible vault (secrets)"
fi

if [[ "$c" =~ $re_kubectl_delete ]]; then
  block "kubectl delete"
fi

if [[ "$c" =~ $re_playbook ]] && ! [[ "$c" =~ $re_check ]]; then
  block "ansible-playbook must run with --check"
fi

exit 0
