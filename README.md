# cenv

Conda-style environments for Claude Code: named sets of skills, instructions and folders that you switch between with one command.

```sh
cenv activate research        # Claude Code with only your research skills and folders
cenv activate backend         # ...or only your backend ones
```

It's a single bash script with no dependencies. It works with the Claude Code CLI and with the desktop app's Code tab.

> Unofficial community tool. Not affiliated with or endorsed by Anthropic.

## Why

Claude Code loads skills and `CLAUDE.md` from the folder a session starts in. Skills you install globally, or upload to your account, load in every session. If you keep skills for unrelated work (a company platform, a side project, coursework), you end up either carrying all of them everywhere or remembering which folder holds which skills.

`cenv` keeps every skill in one library and gives each environment its own folder that links to the skills it needs. You only remember environment names.

## How it works

```
~/claude-envs/
  skills/<skill>/              every skill, once (SKILL.md + references/)
  envs/<env>/                  one folder per environment
    CLAUDE.md                  instructions for sessions in this env
    folders.txt                extra folders to attach, one per line
    .claude/skills/<skill>     links into skills/
  dist/<skill>.zip             upload zips for the desktop app
```

`cenv activate <env>` changes into the env folder and runs `claude --add-dir <folder>` for each folder in `folders.txt`. Because the session starts in the env folder, Claude Code loads exactly that env's skills and `CLAUDE.md`, and keeps a separate memory and history for it.

Nothing is wrapped or patched: `claude` keeps working as before.

## cenv and Claude Code plugins

Claude Code plugins also package skills (along with commands, agents, hooks and MCP servers), and a project can turn plugins on in its `.claude/settings.json`. If all you need is "these skills in this repo", plugins may be enough.

`cenv` covers a different case: work that spans several repos, or skills you want to reuse across unrelated projects without installing them globally.

| | Plugins | cenv |
|---|---|---|
| Unit | A package you install from a marketplace | A named environment you create locally |
| Scope | Turned on per project or per user | Whatever you `activate`, independent of any repo |
| Bundles | Skills, commands, agents, hooks, MCP servers | Skills, a `CLAUDE.md`, a set of folders, and its own memory and history |
| Folders | The repo you're in | Any number of repos, attached with `--add-dir` |
| Switching | Edit settings, or reinstall | `cenv activate <env>` |
| Changes to your repos | Adds or edits `.claude/settings.json` | None: everything lives in `~/claude-envs` |

They work together: a skill in the cenv library can be the same folder you publish in a plugin, and plugins you have turned on stay on inside a cenv environment.

## Install

With Homebrew (macOS and Linux):

```sh
brew install nipunamadhushan/tap/cenv
cenv init               # creates ~/claude-envs
```

Homebrew also installs bash completion.

From source:

```sh
git clone https://github.com/NipunaMadhushan/cenv.git
cd cenv
./install.sh            # installs cenv to ~/.local/bin (PREFIX=/usr/local for /usr/local/bin)
cenv init
```

Optional bash completion from source: `source completions/cenv.bash` in `~/.bashrc`.

### Troubleshooting the install

- **`Error: Your Command Line Tools are too outdated.`** Homebrew refuses every install, not only cenv, when the Xcode Command Line Tools are older than macOS. Update them in System Settings → General → Software Update, then run `brew install` again.
- **`cenv` still runs an old copy.** Check `which cenv`. If it isn't Homebrew's (`$(brew --prefix)/bin/cenv`), remove the other folder from your `PATH` or uninstall that copy.
- **Homebrew asks you to trust the tap.** Recent Homebrew versions can require trust for third-party taps. Trust only this formula with `brew trust --formula nipunamadhushan/tap/cenv`.

## Quick start

```sh
# 1. Put skills in the library
cenv import ~/path/to/my-skill            # copies it (use --link to symlink instead)
cp -R examples/skills/example-skill ~/claude-envs/skills/    # or start from the template

# 2. Create an environment with skills and folders
cenv create backend -s my-skill -f ~/code/api -f ~/code/infra

# 3. Use it
cenv activate backend
cenv activate backend --continue          # any extra args go to claude
```

## Commands

| Command | What it does |
|---|---|
| `cenv init` | Create the root folder |
| `cenv list` | Environments with their skills and folders |
| `cenv show <env>` | One environment, flagging broken links and missing folders |
| `cenv create <env> [-s skill]... [-f folder]...` | New environment |
| `cenv remove <env> [-y]` | Delete an environment (skills and folders are untouched) |
| `cenv activate <env> [claude args]` | Start Claude Code in the environment |
| `cenv path <env>` | Print the env folder |
| `cenv edit <env>` | Open the env's `CLAUDE.md` in `$EDITOR` |
| `cenv add-folder <env> <path>` / `rm-folder` | Attach or detach a folder |
| `cenv skills` | Skills in the library |
| `cenv import <path> [--link]` | Copy or link a skill folder into the library |
| `cenv add-skill <env> <skill>` / `rm-skill` | Attach or detach a skill |
| `cenv zip <skill>` | Build an upload zip for the desktop app |
| `cenv doctor` | Check skill frontmatter, links and folders |

Settings: `CENV_ROOT` (default `~/claude-envs`) and `CENV_CLAUDE_BIN` (default `claude`).

## Desktop app

In the Code tab, create one saved environment per `cenv` environment:

1. Set the first folder to the env folder: `cenv path <env>`.
2. Add the folders listed by `cenv show <env>`.

Sessions started from it get that env's skills, `CLAUDE.md` and memory. The app doesn't read `folders.txt`, so update its folder list when you change one.

To use a skill in plain desktop chats too, run `cenv zip <skill>` and upload the zip. Uploaded skills load in every environment, so switch them off in the app if you want environments kept separate.

## Writing skills

A skill is a folder with a `SKILL.md` that starts with YAML frontmatter:

```markdown
---
name: my-skill
description: What the skill covers and when Claude should use it.
---
```

`name` must match the folder (lowercase letters, digits, `-`). Keep `description` under 1024 characters with no angle brackets. Put long material in `references/` and link to it from `SKILL.md`, so Claude reads it only when needed. `cenv doctor` checks these rules. See `examples/skills/example-skill/`.

Don't put secrets in skills, and be careful what you upload: skill files are read by Claude in every matching session.

## Development

```sh
/bin/bash tests/run.sh       # no dependencies; uses a temporary root and a stub claude
shellcheck bin/cenv tests/run.sh install.sh
```

`cenv` targets bash 3.2 (the macOS default) and later. CI runs shellcheck and the tests on Linux and macOS.

### Releasing

1. Bump `CENV_VERSION` in `bin/cenv` and the version check in `tests/run.sh`, and add the release to `CHANGELOG.md`.
2. Commit, then tag and publish:
   ```sh
   git tag -a vX.Y.Z -m "cenv X.Y.Z" && git push origin vX.Y.Z
   gh release create vX.Y.Z --title "cenv X.Y.Z" --notes "..."
   ```
3. Get the tarball checksum:
   ```sh
   curl -sL https://github.com/NipunaMadhushan/cenv/archive/refs/tags/vX.Y.Z.tar.gz | shasum -a 256
   ```
4. In [homebrew-tap](https://github.com/NipunaMadhushan/homebrew-tap), update `url` and `sha256` in `Formula/cenv.rb` and push. The tap's CI installs the formula on macOS and Linux and runs `brew test` and `brew audit --strict --online`.

## License

Apache License 2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).

Copyright 2026 NipunaMadhushan
