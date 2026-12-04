# Changelog

## 0.2.0 (2026-12-04)

Shareable environments
- `cenv export <env>` writes an `environment.yml`-style file; `cenv create --file` recreates it.
- Skills from git: `cenv import <url>//<subpath> [--ref ref]`, recorded with their commit; `cenv update` refreshes them, `--ref` moves a pin.

Complete environments
- Agents and commands: a library like skills (`cenv import --agent|--command`, `add-agent`, `add-command`, `rm-agent`, `rm-command`).
- Per-environment `.claude/settings.json` and `.mcp.json` (`cenv edit <env> settings|mcp`), and plugins (`cenv add-plugin`, `rm-plugin`).

Everyday use
- `cenv` with no arguments (or `cenv pick`) lists environments, with fzf when installed, and starts the one you choose.
- `cenv current`, `cenv clone`, `cenv rename` (moves the env's Claude Code memory and history) and `cenv run` (same as `activate`, for `-p` runs).
- `activate` sets `CENV_ENV` for the session.
- zsh and fish completions; `install.sh` installs all three.

Checks
- `doctor` checks links inside `SKILL.md`, agent frontmatter, JSON files, skills also installed in `~/.claude/skills`, short descriptions, long `SKILL.md` files, and things that look like secrets.
- `zip` refuses a skill that looks like it holds a secret (unless `--force`); `export` warns.
- `import --name` now renames the copy's frontmatter too; without `--name`, a skill keeps the name in its frontmatter.

Desktop app (experimental, macOS)
- `cenv desktop status` and `cenv desktop sync` compare and write the app's saved environments. Sync backs up the file and refuses while the app is running.

Project
- Contributing guide, issue and PR templates, example agent, command and environment file.

## 0.1.1 (2026-12-04)

- License changed to Apache 2.0, with a `NOTICE` file and copyright headers.
- Release automation: a version tag runs the tests, creates the GitHub release from this changelog and opens a PR to update the Homebrew formula.

## 0.1.0 (2026-12-03)

- First release: environments (create, list, show, remove, activate, path, edit), folders, a shared skill library (import, add-skill, rm-skill), desktop upload zips, and `doctor` checks for skill frontmatter, links and folders.
