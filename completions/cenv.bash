# Copyright 2026 NipunaMadhushan
# SPDX-License-Identifier: Apache-2.0
# Bash completion for cenv. Source it from ~/.bashrc:
#   source /path/to/cenv/completions/cenv.bash

_cenv_names() { # _cenv_names <envs|skills|agents|commands>
  local root="${CENV_ROOT:-$HOME/claude-envs}" f
  case "$1" in
    envs) for f in "$root"/envs/*/; do [ -d "$f" ] && basename "$f"; done ;;
    skills) for f in "$root"/skills/*/; do [ -f "$f/SKILL.md" ] && basename "$f"; done ;;
    agents|commands) for f in "$root/$1"/*.md; do [ -f "$f" ] && basename "$f" .md; done ;;
  esac
}

# shellcheck disable=SC2207  # compgen output is split on purpose; names are a-z0-9-
_cenv() {
  local cur="${COMP_WORDS[COMP_CWORD]}" cmd="${COMP_WORDS[1]:-}" prev="${COMP_WORDS[COMP_CWORD-1]}"
  local commands="init list show create export clone rename remove activate run pick current path edit
    add-folder rm-folder skills agents commands import update add-skill rm-skill add-agent rm-agent
    add-command rm-command add-plugin rm-plugin zip doctor desktop version help"

  if [ "$COMP_CWORD" -eq 1 ]; then COMPREPLY=($(compgen -W "$commands" -- "$cur")); return; fi
  case "$prev" in
    -s|--skill) COMPREPLY=($(compgen -W "$(_cenv_names skills)" -- "$cur")); return ;;
    -a|--agent) COMPREPLY=($(compgen -W "$(_cenv_names agents)" -- "$cur")); return ;;
    -c|--command) COMPREPLY=($(compgen -W "$(_cenv_names commands)" -- "$cur")); return ;;
    -f|--folder) COMPREPLY=($(compgen -d -- "$cur")); return ;;
    --file|-o) COMPREPLY=($(compgen -f -- "$cur")); return ;;
  esac
  case "$cmd" in
    show|export|clone|rename|remove|activate|run|path|edit|add-folder|rm-folder|add-skill|rm-skill|add-agent|rm-agent|add-command|rm-command|add-plugin|rm-plugin)
      if [ "$COMP_CWORD" -eq 2 ]; then COMPREPLY=($(compgen -W "$(_cenv_names envs)" -- "$cur")); return; fi
      case "$cmd" in
        add-skill|rm-skill) COMPREPLY=($(compgen -W "$(_cenv_names skills)" -- "$cur")) ;;
        add-agent|rm-agent) COMPREPLY=($(compgen -W "$(_cenv_names agents)" -- "$cur")) ;;
        add-command|rm-command) COMPREPLY=($(compgen -W "$(_cenv_names commands)" -- "$cur")) ;;
        add-folder|rm-folder) COMPREPLY=($(compgen -d -- "$cur")) ;;
        edit) COMPREPLY=($(compgen -W "claude settings mcp folders" -- "$cur")) ;;
      esac ;;
    zip|update) COMPREPLY=($(compgen -W "$(_cenv_names skills)" -- "$cur")) ;;
    import) COMPREPLY=($(compgen -f -- "$cur")) ;;
    desktop)
      if [ "$COMP_CWORD" -eq 2 ]; then COMPREPLY=($(compgen -W "status sync" -- "$cur"))
      else COMPREPLY=($(compgen -W "$(_cenv_names envs) --force" -- "$cur")); fi ;;
  esac
}
complete -F _cenv cenv
