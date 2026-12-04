#!/usr/bin/env bash
# Copyright 2026 NipunaMadhushan
# SPDX-License-Identifier: Apache-2.0
# Tests for cenv. No dependencies beyond git: runs against temporary roots with a stub claude.
# Tests that need jq, zip, zsh or fish are skipped when those are missing.
set -uo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
CENV="$HERE/../bin/cenv"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
TMP=$(cd "$TMP" && pwd -P)

export CENV_ROOT="$TMP/root"
export HOME="$TMP/home"
export CLAUDE_CONFIG_DIR="$TMP/claude-home"
export CENV_DESKTOP_PRESETS="$TMP/presets.json"
unset CENV_ENV
mkdir -p "$HOME" "$CLAUDE_CONFIG_DIR"

# A stub claude that records where it ran and with which arguments.
mkdir -p "$TMP/bin"
cat > "$TMP/bin/fake-claude" <<'EOF'
#!/usr/bin/env bash
echo "cwd=$(pwd -P)"
echo "env=${CENV_ENV:-}"
printf 'arg=%s\n' "$@"
EOF
chmod +x "$TMP/bin/fake-claude"
export CENV_CLAUDE_BIN="$TMP/bin/fake-claude"

pass=0; fail=0; skipped=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
ko() { fail=$((fail + 1)); echo "FAIL $1"; if [ -n "${2:-}" ]; then echo "     $2" | head -20; fi; }
skip() { skipped=$((skipped + 1)); echo "skip $1"; }
has() { command -v "$1" >/dev/null 2>&1; }
expect() { # expect <description> <expected substring> <command...>
  local desc="$1" want="$2"; shift 2
  local out; out=$("$@" 2>&1)
  case "$out" in *"$want"*) ok "$desc" ;; *) ko "$desc" "got: $out" ;; esac
}
expect_not() { # expect_not <description> <unexpected substring> <command...>
  local desc="$1" bad="$2"; shift 2
  local out; out=$("$@" 2>&1)
  case "$out" in *"$bad"*) ko "$desc" "got: $out" ;; *) ok "$desc" ;; esac
}
expect_fail() { # expect_fail <description> <command...>
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then ko "$desc" "command succeeded"; else ok "$desc"; fi
}
check() { # check <description> <test command...>
  local desc="$1"; shift
  if "$@"; then ok "$desc"; else ko "$desc"; fi
}

make_skill() { # make_skill <dir> <name> [description]
  mkdir -p "$1"
  printf -- '---\nname: %s\ndescription: %s\n---\n\n# %s\n' "$2" "${3:-A test skill used by the cenv test suite to check environments.}" "$2" > "$1/SKILL.md"
}
make_agent() { # make_agent <file> <name>
  printf -- '---\nname: %s\ndescription: A test agent.\n---\n\nYou review things.\n' "$2" > "$1"
}
G() { git -c user.name=test -c user.email=test@example.com -c init.defaultBranch=main "$@"; }

echo "== basics"
expect "help prints usage" "Usage: cenv" "$CENV" help
expect "version" "cenv 0.2.0" "$CENV" version
expect "no command without a terminal prints usage" "Usage: cenv" "$CENV"
expect_fail "list before init fails" "$CENV" list
expect "init" "initialised" "$CENV" init
check "init makes agents and commands" [ -d "$CENV_ROOT/agents" ] && [ -d "$CENV_ROOT/commands" ]
expect "list with no envs" "no environments yet" "$CENV" list
expect_fail "unknown command fails" "$CENV" nope

echo "== library"
make_skill "$TMP/src/alpha" alpha
make_skill "$TMP/src/beta" beta
expect "import copies a skill" "imported alpha" "$CENV" import "$TMP/src/alpha"
expect "import links a skill" "linked beta" "$CENV" import "$TMP/src/beta" --link
expect_fail "import refuses a duplicate" "$CENV" import "$TMP/src/alpha"
expect "import --name renames" "imported gamma" "$CENV" import "$TMP/src/alpha" --name gamma
expect "skills lists the library" "gamma" "$CENV" skills
check "import --name rewrites the copy's frontmatter" grep -qx "name: gamma" "$CENV_ROOT/skills/gamma/SKILL.md"
check "import --name leaves the source alone" grep -qx "name: alpha" "$TMP/src/alpha/SKILL.md"
expect_fail "a linked skill cannot be renamed" "$CENV" import "$TMP/src/beta" --link --name delta
mkdir -p "$TMP/src/folder-name"; make_skill "$TMP/src/folder-name" fm-name
expect "import defaults to the frontmatter name" "imported fm-name" "$CENV" import "$TMP/src/folder-name"
make_agent "$TMP/src/reviewer.md" reviewer
printf 'Deploy the thing.\n' > "$TMP/src/deploy.md"
expect "import an agent" "imported agent reviewer" "$CENV" import "$TMP/src/reviewer.md" --agent
expect "import a command" "imported command deploy" "$CENV" import "$TMP/src/deploy.md" --command
expect "agents lists the library" "reviewer" "$CENV" agents
expect "commands lists the library" "deploy" "$CENV" commands
expect_fail "an agent must be a .md file" "$CENV" import "$TMP/src/alpha" --agent

echo "== environments"
mkdir -p "$TMP/repo-a" "$TMP/repo b with spaces"
expect "create with skill, agent, command and folder" "created" \
  "$CENV" create work -s alpha -a reviewer -c deploy -f "$TMP/repo-a"
expect_fail "create refuses a bad name" "$CENV" create "Bad Name"
expect_fail "create refuses an unknown skill" "$CENV" create other -s nope
expect_fail "create refuses a duplicate env" "$CENV" create work
W="$CENV_ROOT/envs/work"
check "skill link created" [ -L "$W/.claude/skills/alpha" ]
check "agent link created" [ -L "$W/.claude/agents/reviewer.md" ]
check "command link created" [ -L "$W/.claude/commands/deploy.md" ]
check "CLAUDE.md created" [ -f "$W/CLAUDE.md" ]
expect "add-skill takes several names" "attached skill gamma" "$CENV" add-skill work beta gamma
expect "add-folder with spaces" "attached" "$CENV" add-folder work "$TMP/repo b with spaces"
expect "add-folder twice is a no-op" "already attached" "$CENV" add-folder work "$TMP/repo-a"
expect "show lists agents" "reviewer" "$CENV" show work
expect "list shows commands" "deploy" "$CENV" list

out=$("$CENV" activate work --continue 2>&1)
case "$out" in *"cwd=$W"*) ok "activate starts in the env folder" ;; *) ko "activate starts in the env folder" "$out" ;; esac
case "$out" in *"env=work"*) ok "activate sets CENV_ENV" ;; *) ko "activate sets CENV_ENV" "$out" ;; esac
case "$out" in *"arg=--add-dir"*"arg=$TMP/repo-a"*"arg=--add-dir"*"arg=$TMP/repo b with spaces"*"arg=--continue"*) ok "activate passes folders (with spaces) and args" ;; *) ko "activate passes folders and args" "$out" ;; esac
expect "run is activate" "env=work" "$CENV" run work -p hello
CENV_CLAUDE_BIN=no-such-claude expect "activate without claude fails clearly" "not found" "$CENV" activate work
expect_fail "pick without a terminal fails" "$CENV" pick

echo "== current"
expect "current from CENV_ENV" "work" env CENV_ENV=work "$CENV" current
expect "current inside the env folder" "work" sh -c "cd '$W/.claude' && '$CENV' current"
expect "current in an attached folder" "attached folder" sh -c "cd '$TMP/repo-a' && '$CENV' current"
expect_fail "current elsewhere" sh -c "cd '$TMP' && '$CENV' current"

echo "== clone and rename"
expect "clone" "cloned work to play" "$CENV" clone work play
check "clone keeps links" [ -L "$CENV_ROOT/envs/play/.claude/skills/alpha" ]
expect "clone retitles CLAUDE.md" "# Environment: play" head -1 "$CENV_ROOT/envs/play/CLAUDE.md"
store=$(printf '%s' "$CENV_ROOT/envs/play" | sed 's/[^A-Za-z0-9]/-/g')
mkdir -p "$CLAUDE_CONFIG_DIR/projects/$store/memory"; echo note > "$CLAUDE_CONFIG_DIR/projects/$store/memory/MEMORY.md"
expect "rename moves history" "moved history" "$CENV" rename play game -y
store2=$(printf '%s' "$CENV_ROOT/envs/game" | sed 's/[^A-Za-z0-9]/-/g')
check "history is at the new path" [ -f "$CLAUDE_CONFIG_DIR/projects/$store2/memory/MEMORY.md" ]
check "old env is gone" [ ! -e "$CENV_ROOT/envs/play" ]
expect "remove -y" "removed game" "$CENV" remove game -y

echo "== folders and detach"
rmdir "$TMP/repo b with spaces"
expect "activate skips a missing folder" "skipping missing folder" "$CENV" activate work
mkdir -p "$TMP/repo b with spaces"
expect "rm-folder" "detached" "$CENV" rm-folder work "$TMP/repo b with spaces"
expect "rm-skill" "detached skill gamma" "$CENV" rm-skill work gamma
expect_fail "rm-skill twice fails" "$CENV" rm-skill work gamma
expect "rm-agent" "detached agent reviewer" "$CENV" rm-agent work reviewer
expect "add-agent" "attached agent reviewer" "$CENV" add-agent work reviewer
expect "path prints the env folder" "/envs/work" "$CENV" path work

echo "== git sources"
if has git; then
  R="$TMP/upstream"; mkdir -p "$R/skills"; G init -q "$R"
  make_skill "$R/skills/remote" remote "A skill fetched from git by the cenv test suite, version one."
  G -C "$R" add -A >/dev/null; G -C "$R" commit -qm one; G -C "$R" tag v1
  c1=$(G -C "$R" rev-parse HEAD)
  expect "import from git with a subpath" "imported remote from file://$R" "$CENV" import "file://$R//skills/remote"
  expect "skills show the source" "file://$R@" "$CENV" skills
  check "source recorded" grep -q "commit=$c1" "$CENV_ROOT/skills/remote/.cenv-source"
  expect "update when nothing changed" "up to date" "$CENV" update remote
  printf '\nVersion two.\n' >> "$R/skills/remote/SKILL.md"; G -C "$R" commit -qam two
  c2=$(G -C "$R" rev-parse HEAD)
  expect "update moves to the new commit" "-> ${c2:0:7}" "$CENV" update
  check "update replaced the files" grep -q "Version two" "$CENV_ROOT/skills/remote/SKILL.md"
  expect "update --ref pins a tag" "-> ${c1:0:7}" "$CENV" update remote --ref v1
  expect "import --ref by commit" "imported pinned" "$CENV" import "file://$R//skills/remote" --ref "$c1" --name pinned
  expect "update skips a commit pin" "pinned to" "$CENV" update pinned
  expect_fail "import from a missing subpath fails" "$CENV" import "file://$R//skills/nope"
  "$CENV" add-skill work remote >/dev/null
else
  skip "git sources (no git)"
fi

echo "== settings, plugins and export"
if has jq; then
  expect "add-plugin" "turned on demo@market" "$CENV" add-plugin work demo@market
  expect "list shows the plugin" "demo@market" "$CENV" list
  printf '{\n  "mcpServers": {}\n}\n' > "$W/.mcp.json"
else
  skip "plugins (no jq)"
fi
printf '# Environment: work\n\nSay "hello" with a colon: like this.\n\nLast line.\n' > "$W/CLAUDE.md"
"$CENV" export work -o "$TMP/work.yml" 2>/dev/null
check "export wrote a file" [ -s "$TMP/work.yml" ]
expect "export lists folders with ~ when under HOME" "repo-a" cat "$TMP/work.yml"
if has git; then expect "export records git sources" "source: \"file://$R\"" cat "$TMP/work.yml"; fi

# Recreate in a fresh root with an empty library.
export CENV_ROOT="$TMP/root2"
"$CENV" init >/dev/null
make_agent "$TMP/src2-reviewer.md" reviewer; "$CENV" import "$TMP/src2-reviewer.md" --agent --name reviewer >/dev/null
out=$("$CENV" create --file "$TMP/work.yml" 2>&1)
case "$out" in *"created"*) ok "create --file" ;; *) ko "create --file" "$out" ;; esac
case "$out" in *"skill alpha is not in the library and has no source"*) ok "create --file skips local-only skills" ;; *) ko "create --file skips local-only skills" "$out" ;; esac
W2="$CENV_ROOT/envs/work"
check "create --file attached the agent" [ -L "$W2/.claude/agents/reviewer.md" ]
check "create --file restored folders" grep -qx "$TMP/repo-a" "$W2/folders.txt"
check "create --file restored CLAUDE.md exactly" cmp -s "$TMP/root/envs/work/CLAUDE.md" "$W2/CLAUDE.md"
if has git; then check "create --file imported the git skill" [ -f "$CENV_ROOT/skills/remote/SKILL.md" ]; fi
if has jq; then
  expect "create --file turned the plugin on" "demo@market" "$CENV" show work
  check "create --file restored .mcp.json" cmp -s "$TMP/root/envs/work/.mcp.json" "$W2/.mcp.json"
fi
expect "create --file with another name" "created" "$CENV" create copy --file "$TMP/work.yml"
export CENV_ROOT="$TMP/root"

echo "== doctor"
expect "doctor passes" "no problems found" "$CENV" doctor
make_skill "$TMP/src/short" short "Too short."
"$CENV" import "$TMP/src/short" >/dev/null 2>&1
expect "doctor warns about a short description" "description is short" "$CENV" doctor
rm -rf "$CENV_ROOT/skills/short"
mkdir -p "$TMP/src/linky"; make_skill "$TMP/src/linky" linky
printf 'See [details](references/details.md).\n' >> "$TMP/src/linky/SKILL.md"
"$CENV" import "$TMP/src/linky" >/dev/null 2>&1
expect "doctor flags a missing reference" "links to missing references/details.md" "$CENV" doctor
rm -rf "$CENV_ROOT/skills/linky"
mkdir -p "$TMP/src/broken"; echo "# no frontmatter" > "$TMP/src/broken/SKILL.md"
"$CENV" import "$TMP/src/broken" >/dev/null 2>&1
expect "doctor flags missing frontmatter" "must start with YAML frontmatter" "$CENV" doctor
rm -rf "$CENV_ROOT/skills/broken"
mkdir -p "$CLAUDE_CONFIG_DIR/skills/alpha"
expect "doctor warns about a global duplicate" "also installed in" "$CENV" doctor
rm -rf "$CLAUDE_CONFIG_DIR/skills/alpha"
echo 'aws = "AKIAABCDEFGHIJKLMNOP"' >> "$CENV_ROOT/skills/alpha/SKILL.md"
expect "doctor finds a secret" "possible AWS access key" "$CENV" doctor
if has zip; then
  expect_fail "zip refuses a skill with a secret" "$CENV" zip alpha
  expect "zip --force builds anyway" "alpha.zip" "$CENV" zip alpha --force
fi
sed -i.bak '/AKIA/d' "$CENV_ROOT/skills/alpha/SKILL.md"; rm -f "$CENV_ROOT/skills/alpha/SKILL.md.bak"
if has jq; then
  echo '{ not json' > "$W/.mcp.json"
  expect "doctor flags invalid JSON" ".mcp.json is not valid JSON" "$CENV" doctor
  rm -f "$W/.mcp.json"
fi
rm -rf "$CENV_ROOT/skills/beta"   # beta was imported with --link; break the env link
rm -f "$TMP/src/beta/SKILL.md"
expect "doctor flags a broken link" "broken skill link beta" "$CENV" doctor
"$CENV" rm-skill work beta >/dev/null

if has zip && has git; then
  "$CENV" zip remote >/dev/null
  expect_not "zip leaves out .cenv-source" ".cenv-source" unzip -l "$CENV_ROOT/dist/remote.zip"
fi

echo "== desktop (experimental)"
if has jq && has uuidgen; then
  cat > "$CENV_DESKTOP_PRESETS" <<EOF
{"byAccount": {"acct": {"presets": [{"id": "x", "name": "work", "createdAt": 1, "lastUsedAt": 1, "settings": {"worktree": false}, "target": {"kind": "local", "cwd": "/old", "additionalFolders": []}}], "seededFromDraft": true}}}
EOF
  expect "desktop status sees a difference" "work: differs" "$CENV" desktop status
  CENV_TEST_DESKTOP_RUNNING=1 expect_fail "desktop sync refuses while the app runs" "$CENV" desktop sync work
  CENV_TEST_DESKTOP_RUNNING=0 expect "desktop sync updates" "work: updated" "$CENV" desktop sync work
  expect "desktop status is in sync" "work: in sync" "$CENV" desktop status
  check "desktop sync kept other fields" [ "$(jq -r '.byAccount.acct.seededFromDraft' "$CENV_DESKTOP_PRESETS")" = true ]
  "$CENV" create extra >/dev/null
  CENV_TEST_DESKTOP_RUNNING=0 expect "desktop sync adds a new env" "extra: added" "$CENV" desktop sync extra
  check "added preset has a uuid" [ "$(jq -r '.byAccount.acct.presets[1].id | length' "$CENV_DESKTOP_PRESETS")" = 36 ]
  check "desktop sync left a backup" ls "$CENV_DESKTOP_PRESETS".cenv-backup-* >/dev/null 2>&1
else
  skip "desktop (no jq or uuidgen)"
fi

echo "== completions"
C="$HERE/../completions"
check "bash completion parses" bash -n "$C/cenv.bash"
if has zsh; then check "zsh completion parses" zsh -n "$C/_cenv"; else skip "zsh completion (no zsh)"; fi
if has fish; then check "fish completion parses" fish -n "$C/cenv.fish"; else skip "fish completion (no fish)"; fi

echo
echo "$pass passed, $fail failed, $skipped skipped"
[ "$fail" -eq 0 ]
