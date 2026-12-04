# Contributing

Thanks for helping. cenv is small on purpose: one bash script, no runtime dependencies beyond what macOS and most Linux systems ship.

## Ground rules

- **bash 3.2.** macOS still ships bash 3.2, so no associative arrays, `mapfile`, `${var,,}` or `declare -n`. Guard empty arrays with `${arr[@]+"${arr[@]}"}` (needed with `set -u` on 3.2).
- **No new required tools.** `git`, `jq`, `zip` and `fzf` are optional and must fail with a clear message when missing.
- **Never touch what you don't own.** cenv writes only under `$CENV_ROOT`, except `rename` (moves the env's history in `$CLAUDE_CONFIG_DIR/projects/`) and `desktop sync` (backs up, then edits, the desktop app's presets file).
- **Short, plain messages.** Errors say what failed and what to do next.

## Before you open a PR

```sh
/bin/bash tests/run.sh
shellcheck bin/cenv tests/run.sh install.sh
shellcheck -s bash completions/cenv.bash
```

- Add tests to `tests/run.sh` for new behaviour. They run against a temporary root with a stub `claude`; keep them that way.
- New commands also go in `usage()`, the README tables and all three completion files.
- Add a line to `CHANGELOG.md` under an "Unreleased" heading.

## Reporting bugs

Open an issue with your OS, `bash --version`, `cenv version`, the command you ran and its output. Leave out anything private: skill contents, tokens, internal paths.
