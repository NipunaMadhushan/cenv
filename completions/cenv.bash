# Copyright 2026 NipunaMadhushan
# SPDX-License-Identifier: Apache-2.0
# Bash completion for cenv. Source it from ~/.bashrc:
#   source /path/to/cenv/completions/cenv.bash
# zsh users can load it with: autoload -U +X bashcompinit && bashcompinit && source .../cenv.bash

# shellcheck disable=SC2207,SC2012  # compgen output is split on purpose; names are a-z0-9-
_cenv() {
  local cur prev root
  cur="${COMP_WORDS[COMP_CWORD]}"
  prev="${COMP_WORDS[1]:-}"
  root="${CENV_ROOT:-$HOME/claude-envs}"
  local commands="init list show create remove activate path edit add-folder rm-folder skills import add-skill rm-skill zip doctor version help"
  local envs skills
  envs=$(cd "$root/envs" 2>/dev/null && ls -d -- */ 2>/dev/null | tr -d '/')
  skills=$(cd "$root/skills" 2>/dev/null && ls 2>/dev/null)

  if [ "$COMP_CWORD" -eq 1 ]; then
    COMPREPLY=($(compgen -W "$commands" -- "$cur"))
    return
  fi
  case "$prev" in
    show|remove|activate|path|edit|add-folder|rm-folder|add-skill|rm-skill)
      if [ "$COMP_CWORD" -eq 2 ]; then COMPREPLY=($(compgen -W "$envs" -- "$cur")); return; fi
      case "$prev" in
        add-skill|rm-skill) COMPREPLY=($(compgen -W "$skills" -- "$cur")) ;;
        add-folder|rm-folder) COMPREPLY=($(compgen -d -- "$cur")) ;;
      esac ;;
    zip) COMPREPLY=($(compgen -W "$skills" -- "$cur")) ;;
    import) COMPREPLY=($(compgen -d -- "$cur")) ;;
    create)
      case "${COMP_WORDS[COMP_CWORD-1]}" in
        -s|--skill) COMPREPLY=($(compgen -W "$skills" -- "$cur")) ;;
        -f|--folder) COMPREPLY=($(compgen -d -- "$cur")) ;;
      esac ;;
  esac
}
complete -F _cenv cenv
