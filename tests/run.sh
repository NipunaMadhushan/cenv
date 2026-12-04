#!/usr/bin/env bash
# Copyright 2026 NipunaMadhushan
# SPDX-License-Identifier: Apache-2.0
# Tests for cenv. No dependencies: runs against a temporary root with a stub claude.
set -uo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
CENV="$HERE/../bin/cenv"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

export CENV_ROOT="$TMP/root"
export HOME="$TMP/home"
mkdir -p "$HOME"

# A stub claude that records where it ran and with which arguments.
mkdir -p "$TMP/bin"
cat > "$TMP/bin/fake-claude" <<'EOF'
#!/usr/bin/env bash
echo "cwd=$(pwd -P)"
echo "args=$*"
EOF
chmod +x "$TMP/bin/fake-claude"
export CENV_CLAUDE_BIN="$TMP/bin/fake-claude"

pass=0; fail=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
ko() { fail=$((fail + 1)); echo "FAIL $1"; [ -n "${2:-}" ] && echo "     $2"; }
expect() { # expect <description> <expected substring> <command...>
  local desc="$1" want="$2"; shift 2
  local out; out=$("$@" 2>&1)
  case "$out" in *"$want"*) ok "$desc" ;; *) ko "$desc" "got: $out" ;; esac
}
check() { # check <description> <test command...>
  local desc="$1"; shift
  if "$@"; then ok "$desc"; else ko "$desc"; fi
}
expect_fail() { # expect_fail <description> <command...>
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then ko "$desc" "command succeeded"; else ok "$desc"; fi
}

make_skill() { # make_skill <dir> <name> <description>
  mkdir -p "$1"
  printf -- '---\nname: %s\ndescription: %s\n---\n\n# %s\n' "$2" "$3" "$2" > "$1/SKILL.md"
}

expect "help prints usage" "Usage: cenv" "$CENV" help
expect "version" "cenv 0.1.1" "$CENV" version
expect_fail "list before init fails" "$CENV" list
expect "init" "initialised" "$CENV" init
expect "list with no envs" "no environments yet" "$CENV" list

make_skill "$TMP/src/alpha" alpha "Alpha skill for tests."
make_skill "$TMP/src/beta" beta "Beta skill for tests."
expect "import copies a skill" "imported alpha" "$CENV" import "$TMP/src/alpha"
expect "import links a skill" "linked beta" "$CENV" import "$TMP/src/beta" --link
expect_fail "import refuses a duplicate" "$CENV" import "$TMP/src/alpha"
expect "skills lists both" "beta" "$CENV" skills

mkdir -p "$TMP/repo-a" "$TMP/repo-b"
expect "create with skill and folder" "created" "$CENV" create work -s alpha -f "$TMP/repo-a"
expect_fail "create refuses a bad name" "$CENV" create "Bad Name"
expect_fail "create refuses an unknown skill" "$CENV" create other -s nope
expect_fail "create refuses a duplicate env" "$CENV" create work
check "skill link created" [ -L "$CENV_ROOT/envs/work/.claude/skills/alpha" ]
check "CLAUDE.md created" [ -f "$CENV_ROOT/envs/work/CLAUDE.md" ]

expect "add-skill" "attached beta to work" "$CENV" add-skill work beta
expect "add-folder" "attached" "$CENV" add-folder work "$TMP/repo-b"
expect "add-folder twice is a no-op" "already attached" "$CENV" add-folder work "$TMP/repo-b"
expect "show lists the skill" "beta" "$CENV" show work
expect "list shows the env" "work" "$CENV" list

out=$("$CENV" activate work --continue 2>&1)
case "$out" in *"cwd=$(cd "$CENV_ROOT/envs/work" && pwd -P)"*) ok "activate starts in the env folder" ;; *) ko "activate starts in the env folder" "$out" ;; esac
case "$out" in *"--add-dir $(cd "$TMP/repo-a" && pwd -P)"*"--add-dir $(cd "$TMP/repo-b" && pwd -P)"*"--continue"*) ok "activate passes folders and args" ;; *) ko "activate passes folders and args" "$out" ;; esac

rmdir "$TMP/repo-b"
expect "activate skips a missing folder" "skipping missing folder" "$CENV" activate work
expect_fail "doctor reports a missing folder" "$CENV" doctor
mkdir -p "$TMP/repo-b"

expect "rm-folder" "detached" "$CENV" rm-folder work "$TMP/repo-b"
expect "rm-skill" "detached beta from work" "$CENV" rm-skill work beta
expect_fail "rm-skill twice fails" "$CENV" rm-skill work beta
expect "path prints the env folder" "/envs/work" "$CENV" path work
expect "doctor passes" "no problems found" "$CENV" doctor

mkdir -p "$TMP/src/broken"; echo "# no frontmatter" > "$TMP/src/broken/SKILL.md"
"$CENV" import "$TMP/src/broken" >/dev/null 2>&1
expect "doctor flags missing frontmatter" "must start with YAML frontmatter" "$CENV" doctor
rm -rf "$CENV_ROOT/skills/broken"

if command -v zip >/dev/null 2>&1; then
  expect "zip builds an archive" "alpha.zip" "$CENV" zip alpha
  check "zip file exists" [ -f "$CENV_ROOT/dist/alpha.zip" ]
fi

expect "remove -y" "removed work" "$CENV" remove work -y
expect_fail "removed env is gone" "$CENV" show work
expect_fail "unknown command fails" "$CENV" nope

echo
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
