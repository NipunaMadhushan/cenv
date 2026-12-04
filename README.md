# cenv

Conda-style environments for Claude Code: named sets of skills, agents, commands, settings and folders that you switch between with one command.

```sh
cenv activate research        # Claude Code with only your research skills and folders
cenv activate backend         # ...or only your backend ones
cenv                          # pick one from a list
```

It's a single bash script. It works with the Claude Code CLI and with the desktop app's Code tab, on macOS and Linux.

> Unofficial community tool. Not affiliated with or endorsed by Anthropic.

## Why

Claude Code loads skills and `CLAUDE.md` from the folder a session starts in. Skills you install globally, or upload to your account, load in every session. If you keep skills for unrelated work (a company platform, a side project, coursework), you end up either carrying all of them everywhere or remembering which folder holds which skills.

`cenv` keeps every skill, agent and command in one library and gives each environment its own folder that links to what it needs. You only remember environment names. Environments can be exported to a file and recreated on another machine, with skills pulled from git.

## How it works

```
~/claude-envs/
  skills/<skill>/                 every skill, once (SKILL.md + references/)
  agents/<agent>.md               subagents
  commands/<command>.md           slash commands
  envs/<env>/                     one folder per environment
    CLAUDE.md                     instructions for sessions in this env
    folders.txt                   extra folders to attach, one per line
    .claude/skills/<skill>        links into skills/
    .claude/agents/<agent>.md     links into agents/
    .claude/commands/<cmd>.md     links into commands/
    .claude/settings.json         optional: permissions, model, hooks, plugins
    .mcp.json                     optional: MCP servers
  dist/<skill>.zip                upload zips for the desktop app
```

`cenv activate <env>` changes into the env folder and runs `claude --add-dir <folder>` for each folder in `folders.txt`. Because the session starts in the env folder, Claude Code loads exactly that env's skills, agents, commands, settings, MCP servers and `CLAUDE.md`, and keeps a separate memory and history for it.

Nothing is wrapped or patched: `claude` keeps working as before.

## Install

With Homebrew (macOS and Linux):

```sh
brew install nipunamadhushan/tap/cenv
cenv init               # creates ~/claude-envs
```

Homebrew also installs bash, zsh and fish completion.

From source:

```sh
git clone https://github.com/NipunaMadhushan/cenv.git
cd cenv
./install.sh            # cenv and completions into ~/.local (PREFIX=/usr/local for /usr/local)
cenv init
```

Requirements: bash 3.2 or later. Optional: `git` (skills from git), `jq` (plugins, desktop sync, JSON checks), `fzf` (nicer picker), `zip` (desktop upload zips). macOS ships all of these except `fzf`.

Windows: use WSL. There is no native PowerShell version.

### Troubleshooting the install

- **`Error: Your Command Line Tools are too outdated.`** Homebrew refuses every install, not only cenv, when the Xcode Command Line Tools are older than macOS. Update them in System Settings → General → Software Update, then run `brew install` again.
- **`cenv` still runs an old copy.** Check `which cenv`. If it isn't Homebrew's (`$(brew --prefix)/bin/cenv`), remove the other folder from your `PATH` or uninstall that copy.
- **Homebrew asks you to trust the tap.** Recent Homebrew versions can require trust for third-party taps. Trust only this formula with `brew trust --formula nipunamadhushan/tap/cenv`.

## Quick start

```sh
# 1. Fill the library
cenv import ~/path/to/my-skill                                 # a local skill folder (--link to symlink)
cenv import https://github.com/org/skills//skills/review       # a skill from git (//subpath, --ref to pin)
cenv import ~/agents/reviewer.md --agent                       # a subagent
cenv import ~/commands/deploy.md --command                     # a slash command

# 2. Create an environment
cenv create backend -s my-skill -s review -a reviewer -c deploy -f ~/code/api -f ~/code/infra

# 3. Use it
cenv activate backend
cenv activate backend --continue                               # extra args go to claude
cenv run backend -p "summarise the open TODOs"                 # one-off, non-interactive
```

## Commands

### Environments

| Command | What it does |
|---|---|
| `cenv init` | Create the root folder |
| `cenv` / `cenv pick` | Choose an environment (with fzf if installed) and start it |
| `cenv list` | Environments with their skills, agents, commands, plugins and folders |
| `cenv show <env>` | One environment, flagging broken links and missing folders |
| `cenv create <env> [-s skill]... [-a agent]... [-c command]... [-f folder]...` | New environment |
| `cenv create [<env>] --file env.yml` | Recreate an environment from an exported file |
| `cenv export <env> [-o file]` | Write the environment as a shareable YAML file |
| `cenv clone <env> <new>` | Copy an environment |
| `cenv rename <env> <new> [-y]` | Rename it and move its Claude Code memory and history |
| `cenv remove <env> [-y]` | Delete an environment (library and folders are untouched) |
| `cenv activate <env> [claude args]` | Start Claude Code in the environment (`cenv run` is the same) |
| `cenv current` | The environment of this session (`CENV_ENV`), env folder or attached folder |
| `cenv path <env>` | Print the env folder |
| `cenv edit <env> [claude\|settings\|mcp\|folders]` | Open `CLAUDE.md`, `.claude/settings.json`, `.mcp.json` or `folders.txt` in `$EDITOR` |
| `cenv add-folder <env> <path>` / `rm-folder` | Attach or detach a folder |

### Library

| Command | What it does |
|---|---|
| `cenv skills` / `agents` / `commands` | List the library (skills from git show their source and commit) |
| `cenv import <path\|git-url> [--link] [--ref ref] [--name name] [--agent\|--command]` | Add to the library |
| `cenv update [<skill>...] [--ref ref]` | Refresh skills imported from git; `--ref` moves the pin |
| `cenv add-skill <env> <skill>...` / `rm-skill` | Attach or detach skills (also `add-agent`, `add-command`, `rm-agent`, `rm-command`) |
| `cenv add-plugin <env> <plugin@marketplace>` / `rm-plugin` | Turn a Claude Code plugin on in one environment (needs jq) |
| `cenv zip <skill> [--force]` | Build an upload zip for the desktop app (refuses if it finds secrets) |

### Checks and the desktop app

| Command | What it does |
|---|---|
| `cenv doctor` | Check skills (frontmatter, links, size), agents, folders, JSON files, duplicates in `~/.claude/skills`, and anything that looks like a secret |
| `cenv desktop status` | Compare the desktop app's saved environments with cenv's (experimental) |
| `cenv desktop sync [<env>...] [--force]` | Write cenv's folders into the desktop app's saved environments (experimental) |

Settings: `CENV_ROOT` (default `~/claude-envs`), `CENV_CLAUDE_BIN` (default `claude`), `CLAUDE_CONFIG_DIR` (default `~/.claude`) and `CENV_DESKTOP_PRESETS`.

## Sharing environments

`cenv export` writes an `environment.yml`-style file:

```yaml
# cenv environment. Recreate it with: cenv create --file <this file>
cenv: 0.2.0
name: "backend"
skills:
  - name: "review"
    source: "https://github.com/org/skills"
    path: "skills/review"
    ref: "v1.2.0"
    commit: "4f1c0d2e..."
  - name: "my-skill"
agents:
  - name: "reviewer"
commands:
  - name: "deploy"
plugins:
  - name: "demo@market"
folders:
  - "~/code/api"
claude_md: |
  # Environment: backend
  ...
settings_json: |
  { "permissions": { "deny": ["Bash(kubectl delete:*)"] } }
```

`cenv create --file backend.yml` recreates it. Skills with a `source` are fetched from git at the recorded commit; skills, agents and commands without one must already be in the library. Folders under your home folder are written with `~`, so the file works on another machine if the repos sit in the same place.

The file holds your `CLAUDE.md` and settings, so `cenv export` warns when it sees something that looks like a secret. Read it before you share it.

## Per-environment settings, MCP servers and plugins

Everything Claude Code reads from a project folder works per environment:

- `cenv edit backend settings` opens `.claude/settings.json`: permissions, model, hooks, environment variables. For example, a research environment with no shell access to production tools.
- `cenv edit backend mcp` opens `.mcp.json`: MCP servers only this environment gets.
- `cenv add-plugin backend name@marketplace` turns a plugin on only here.

## cenv and Claude Code plugins

Claude Code plugins also package skills (along with commands, agents, hooks and MCP servers), and a project can turn plugins on in its `.claude/settings.json`. If all you need is "these skills in this repo", plugins may be enough.

`cenv` covers a different case: work that spans several repos, or skills you want to reuse across unrelated projects without installing them globally.

| | Plugins | cenv |
|---|---|---|
| Unit | A package you install from a marketplace | A named environment you create locally |
| Scope | Turned on per project or per user | Whatever you `activate`, independent of any repo |
| Bundles | Skills, commands, agents, hooks, MCP servers | Skills, agents, commands, settings, MCP servers, a `CLAUDE.md`, folders, and its own memory and history |
| Folders | The repo you're in | Any number of repos, attached with `--add-dir` |
| Switching | Edit settings, or reinstall | `cenv activate <env>` |
| Changes to your repos | Adds or edits `.claude/settings.json` | None: everything lives in `~/claude-envs` |

They work together: `cenv add-plugin` turns a plugin on in one environment, and a skill in the cenv library can be the same folder you publish in a plugin.

## Desktop app

In the Code tab, a saved environment whose first folder is the env folder gets that env's skills, settings, `CLAUDE.md` and memory:

1. Set the first folder to the env folder: `cenv path <env>`.
2. Add the folders listed by `cenv show <env>`.

Or let cenv do it (experimental, macOS): quit the app, run `cenv desktop sync`, and start the app again. It updates saved environments named after your cenv environments (or adds them), changing only their folders. It backs up the app's file first and refuses while the app is running. The file it edits, `~/Library/Application Support/Claude/ccd-session-presets.json`, is undocumented and may change in any app release; `cenv desktop status` shows what would change.

To use a skill in plain desktop chats too, run `cenv zip <skill>` and upload the zip. Uploaded skills load in every environment, so switch them off in the app if you want environments kept separate.

## Writing skills

A skill is a folder with a `SKILL.md` that starts with YAML frontmatter:

```markdown
---
name: my-skill
description: What the skill covers and when Claude should use it.
---
```

`name` must match the folder (lowercase letters, digits, `-`). Keep `description` under 1024 characters with no angle brackets, and specific enough that Claude knows when to use it. Put long material in `references/` and link to it from `SKILL.md`, so Claude reads it only when needed. `cenv doctor` checks these rules. See `examples/skills/example-skill/`.

Don't put secrets in skills, and be careful what you upload: skill files are read by Claude in every matching session. `cenv doctor`, `cenv zip` and `cenv export` look for things that look like keys and tokens, but they can't catch everything.

## Development

```sh
/bin/bash tests/run.sh       # needs git; uses temporary roots and a stub claude
shellcheck bin/cenv tests/run.sh install.sh && shellcheck -s bash completions/cenv.bash
```

`cenv` targets bash 3.2 (the macOS default) and later. CI runs shellcheck and the tests on Linux and macOS, and checks the zsh and fish completions. See [CONTRIBUTING.md](CONTRIBUTING.md).

### Releasing

1. Bump `CENV_VERSION` in `bin/cenv` and the version check in `tests/run.sh`, and add the release to `CHANGELOG.md`.
2. Commit, then push a tag:
   ```sh
   git tag -a vX.Y.Z -m "cenv X.Y.Z" && git push origin vX.Y.Z
   ```
3. The release workflow checks the tag matches `CENV_VERSION`, runs the tests, creates the GitHub release from `CHANGELOG.md`, and opens a PR on [homebrew-tap](https://github.com/NipunaMadhushan/homebrew-tap) with the new `url` and `sha256`. The tap's CI installs, tests and audits it; merge the PR to publish.

The tap PR needs a `TAP_GITHUB_TOKEN` secret on this repo: a fine-grained token with Contents and Pull requests write access to the tap repo only. Without it, the workflow skips that step and the formula is updated by hand:

```sh
curl -sL https://github.com/NipunaMadhushan/cenv/archive/refs/tags/vX.Y.Z.tar.gz | shasum -a 256
```

## License

Apache License 2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).

Copyright 2026 NipunaMadhushan
