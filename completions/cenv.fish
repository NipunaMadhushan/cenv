# Copyright 2026 NipunaMadhushan
# SPDX-License-Identifier: Apache-2.0
# Fish completion for cenv. Copy to ~/.config/fish/completions/ (Homebrew does this).

function __cenv_root
    if set -q CENV_ROOT
        echo $CENV_ROOT
    else
        echo $HOME/claude-envs
    end
end

function __cenv_names
    set -l root (__cenv_root)
    switch $argv[1]
        case envs
            for d in $root/envs/*/
                basename $d
            end
        case skills
            for f in $root/skills/*/SKILL.md
                basename (dirname $f)
            end
        case agents commands
            for f in $root/$argv[1]/*.md
                basename $f .md
            end
    end
end

set -l cmds init list show create export clone rename remove activate run pick current path edit \
    add-folder rm-folder skills agents commands import update add-skill rm-skill add-agent rm-agent \
    add-command rm-command add-plugin rm-plugin zip doctor desktop version help
set -l env_cmds show export clone rename remove activate run path edit add-folder rm-folder \
    add-skill rm-skill add-agent rm-agent add-command rm-command add-plugin rm-plugin

complete -c cenv -f
complete -c cenv -n "not __fish_seen_subcommand_from $cmds" -a "$cmds"
complete -c cenv -n "__fish_seen_subcommand_from $env_cmds; and test (count (commandline -opc)) -eq 2" -a "(__cenv_names envs)"
complete -c cenv -n "__fish_seen_subcommand_from add-skill rm-skill zip update; and test (count (commandline -opc)) -ge 2" -a "(__cenv_names skills)"
complete -c cenv -n "__fish_seen_subcommand_from add-agent rm-agent; and test (count (commandline -opc)) -ge 3" -a "(__cenv_names agents)"
complete -c cenv -n "__fish_seen_subcommand_from add-command rm-command; and test (count (commandline -opc)) -ge 3" -a "(__cenv_names commands)"
complete -c cenv -n "__fish_seen_subcommand_from edit; and test (count (commandline -opc)) -eq 3" -a "claude settings mcp folders"
complete -c cenv -n "__fish_seen_subcommand_from desktop; and test (count (commandline -opc)) -eq 2" -a "status sync"
complete -c cenv -n "__fish_seen_subcommand_from add-folder rm-folder import" -F
complete -c cenv -n "__fish_seen_subcommand_from create" -s s -l skill -x -a "(__cenv_names skills)"
complete -c cenv -n "__fish_seen_subcommand_from create" -s a -l agent -x -a "(__cenv_names agents)"
complete -c cenv -n "__fish_seen_subcommand_from create" -s c -l command -x -a "(__cenv_names commands)"
complete -c cenv -n "__fish_seen_subcommand_from create" -s f -l folder -r -F
complete -c cenv -n "__fish_seen_subcommand_from create" -l file -r -F
