#!/usr/bin/env bash
# Test of the sdd-wip-gate command hook: feed the script the tool-call payload
# of each client and check its decision.
#
# Run with: bash tools/bash_unit tests/e2e/wip_gate_hook_test.sh

set -u

METAPOWERS_ROOT="$(git rev-parse --show-toplevel)"
HOOK="$METAPOWERS_ROOT/skills/sdd-wip-gate/wip-gate-hook.sh"
SPEC="docs/wip/specs/2026-01-01-retry-design.md"

# Per-test fixture: a new git repository whose default branch is origin/main,
# and a feature branch that adds one spec in docs/wip/.
setup() {
    REPO_DIR="$(mktemp -d)"
    OTHER_DIR="$(mktemp -d)"
    cd "$REPO_DIR" || fail "cannot cd into $REPO_DIR"
    git init --quiet --initial-branch=main
    git config user.email "e2e@metapowers.test"
    git config user.name "metapowers e2e"
    echo "# project" >README.md
    git add README.md
    git commit --quiet -m "chore: init"
    set_default_branch
    git checkout --quiet -b feat
    mkdir -p docs/wip/specs src
    echo "# spec" >"$SPEC"
    git add docs
    git commit --quiet -m "docs: add spec"
}

# Point origin/main and origin/HEAD at the main branch, as a clone does.
set_default_branch() {
    git update-ref refs/remotes/origin/main refs/heads/main
    git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
}

# Commit a file on main, outside the feature branch, and return to the branch.
commit_on_main() {
    git checkout --quiet main
    mkdir -p "$(dirname "$1")"
    echo "# old" >"$1"
    git add "$1"
    git commit --quiet -m "docs: add $1"
    set_default_branch
    git checkout --quiet feat
}

teardown() {
    cd "$METAPOWERS_ROOT" || return
    rm -rf "$REPO_DIR" "$OTHER_DIR"
}

claude_payload() {
    printf '{"session_id":"s","cwd":"%s","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"%s"}}' "$REPO_DIR" "$1"
}

copilot_payload() {
    printf '{"timestamp":1,"cwd":"%s","toolName":"bash","toolArgs":"{\\"command\\":\\"%s\\"}"}' "$REPO_DIR" "$1"
}

# The clients execute the file directly, so the tests do the same.
run_claude() {
    claude_payload "$1" | UPSKILL_CLIENT=claude "$HOOK"
}

run_copilot() {
    copilot_payload "$1" | UPSKILL_CLIENT=copilot COPILOT_PROJECT_DIR="$REPO_DIR" "$HOOK"
}

claude_decision() {
    run_claude "$1" | jq -r '.hookSpecificOutput.permissionDecision'
}

claude_reason() {
    run_claude "$1" | jq -r '.hookSpecificOutput.permissionDecisionReason'
}

# Assert that the command produces no output and exit status 0 in both clients.
assert_silent() {
    out="$(run_claude "$1")"
    assert_equals 0 $? "claude exit status for: $1"
    assert_equals "" "$out" "claude output for: $1"
    out="$(run_copilot "$1")"
    assert_equals 0 $? "copilot exit status for: $1"
    assert_equals "" "$out" "copilot output for: $1"
}

test_script_is_executable() {
    assert "test -x '$HOOK'"
}

test_claude_denies_gh_pr_create_when_wip_is_tracked() {
    out="$(run_claude "gh pr create --fill")"
    assert_equals 0 $?
    assert_equals "PreToolUse" "$(echo "$out" | jq -r '.hookSpecificOutput.hookEventName')"
    assert_equals "deny" "$(echo "$out" | jq -r '.hookSpecificOutput.permissionDecision')"
    reason="$(echo "$out" | jq -r '.hookSpecificOutput.permissionDecisionReason')"
    assert "echo '$reason' | grep -qF '$SPEC'" "reason must list the file"
    assert "echo '$reason' | grep -q 'sdd-gardening'" "reason must name the skill"
}

test_copilot_denies_gh_pr_create_when_wip_is_tracked() {
    out="$(run_copilot "gh pr create --fill")"
    assert_equals 0 $?
    assert_equals "deny" "$(echo "$out" | jq -r '.permissionDecision')"
    reason="$(echo "$out" | jq -r '.permissionDecisionReason')"
    assert "echo '$reason' | grep -qF '$SPEC'" "reason must list the file"
    assert "echo '$reason' | grep -q 'sdd-gardening'" "reason must name the skill"
}

test_denies_each_form_of_the_create_command() {
    assert_equals "deny" "$(claude_decision "glab mr create --fill")"
    assert_equals "deny" "$(claude_decision "git push -u origin feat && gh pr create --fill")"
    assert_equals "deny" "$(claude_decision "gh   pr    create --fill")"
    assert_equals "deny" "$(claude_decision "gh -R owner/repo pr create --fill")"
    assert_equals "deny" "$(claude_decision "gh pr new --fill")"
    assert_equals "deny" "$(claude_decision "glab mr new --fill")"
}

test_silent_for_another_command() {
    assert_silent "gh pr list"
    assert_silent "glab mr list"
    assert_silent "git merge feat"
    assert_silent "git status"
    assert_silent "gh issue list; git log --grep create"
}

test_denies_from_a_subdirectory() {
    cd src || fail "cannot cd"
    assert_equals "deny" "$(claude_decision "gh pr create --fill")"
    assert "claude_reason 'gh pr create --fill' | grep -qF '$SPEC'" "reason must give the path from the repository root"
}

test_copilot_uses_the_project_directory() {
    cd "$OTHER_DIR" || fail "cannot cd"
    out="$(run_copilot "gh pr create --fill")"
    assert_equals "deny" "$(echo "$out" | jq -r '.permissionDecision')"
}

test_copilot_is_silent_when_the_project_directory_is_missing() {
    out="$(copilot_payload "gh pr create --fill" | UPSKILL_CLIENT=copilot COPILOT_PROJECT_DIR="$OTHER_DIR/missing" "$HOOK")"
    assert_equals 0 $?
    assert_equals "" "$out"
}

test_silent_when_wip_holds_only_placeholders() {
    git rm --quiet "$SPEC"
    mkdir -p docs/wip/specs
    touch docs/wip/.gitkeep docs/wip/specs/.gitkeep
    echo "# wip" >docs/wip/README.md
    git add docs
    git commit --quiet -m "docs: garden"
    assert_silent "gh pr create --fill"
}

test_denies_for_a_name_that_only_resembles_a_placeholder() {
    git rm --quiet "$SPEC"
    mkdir -p docs/wip
    echo "x" >docs/wip/README.md.bak
    echo "x" >docs/wip/notREADME.md
    git add docs
    git commit --quiet -m "docs: add files"
    reason="$(claude_reason "gh pr create --fill")"
    assert "echo '$reason' | grep -qF 'docs/wip/README.md.bak'"
    assert "echo '$reason' | grep -qF 'docs/wip/notREADME.md'"
}

test_silent_in_private_mode() {
    git rm --quiet --cached "$SPEC"
    echo "docs/wip/" >.gitignore
    git add .gitignore
    git commit --quiet -m "chore: ignore wip"
    assert_silent "gh pr create --fill"
}

test_silent_outside_a_git_repository() {
    cd "$OTHER_DIR" || fail "cannot cd"
    out="$(claude_payload "gh pr create --fill" | UPSKILL_CLIENT=claude "$HOOK")"
    assert_equals 0 $?
    assert_equals "" "$out"
}

test_reason_lists_every_file() {
    for i in $(seq 1 25); do echo "x" >"docs/wip/specs/s$i.md"; done
    git add docs
    git commit --quiet -m "docs: add specs"
    reason="$(claude_reason "gh pr create --fill")"
    assert "echo '$reason' | grep -qF 'docs/wip/specs/s25.md'"
}

test_reason_is_valid_json_for_unusual_file_names() {
    echo "x" >'docs/wip/specs/a "quoted" name.md'
    echo "x" >'docs/wip/specs/back\slash.md'
    echo "x" >"docs/wip/specs/caf$(printf '\303\251').md"
    git add docs
    git commit --quiet -m "docs: add plans"
    git config core.quotePath false
    out="$(run_claude "gh pr create --fill")"
    assert_equals "deny" "$(echo "$out" | jq -r '.hookSpecificOutput.permissionDecision')"
    reason="$(echo "$out" | jq -r '.hookSpecificOutput.permissionDecisionReason')"
    assert "echo '$reason' | grep -qF 'quoted'"
    assert "echo '$reason' | grep -qF 'slash.md'"
}

# ── Branch scope: only files that the branch adds count ──────────────────────

test_silent_when_the_spec_is_already_on_main_and_the_branch_adds_none() {
    git checkout --quiet main
    git checkout --quiet -b other
    commit_on_main "docs/wip/specs/2025-06-01-old-design.md"
    git checkout --quiet other
    git merge --quiet --no-edit main
    assert_silent "gh pr create --fill"
}

test_silent_when_the_branch_changes_a_spec_from_main() {
    commit_on_main "docs/wip/plans/2025-06-01-old-plan.md"
    git merge --quiet --no-edit main
    git rm --quiet "$SPEC"
    echo "update" >>docs/wip/plans/2025-06-01-old-plan.md
    git add docs
    git commit --quiet -m "docs: update the old plan"
    assert_silent "gh pr create --fill"
}

test_reason_lists_only_the_files_the_branch_adds() {
    commit_on_main "docs/wip/specs/2025-06-01-old-design.md"
    git merge --quiet --no-edit main
    reason="$(claude_reason "gh pr create --fill")"
    assert "echo '$reason' | grep -qF '$SPEC'" "reason must list the file of the branch"
    assert_fail "echo '$reason' | grep -qF '2025-06-01-old-design.md'" "reason must not list a file from main"
}

test_denies_when_main_moved_on_after_the_branch_started() {
    commit_on_main "src/other.txt"
    assert_equals "deny" "$(claude_decision "gh pr create --fill")"
}

test_silent_after_the_branch_gardens_its_spec() {
    mkdir -p docs/archive/specs
    git mv "$SPEC" docs/archive/specs/
    git commit --quiet -m "docs: garden"
    assert_silent "gh pr create --fill"
}

test_silent_without_a_default_branch() {
    git symbolic-ref --delete refs/remotes/origin/HEAD
    git update-ref -d refs/remotes/origin/main
    assert_silent "gh pr create --fill"
}

test_silent_on_the_default_branch_itself() {
    git checkout --quiet main
    git merge --quiet feat
    set_default_branch
    assert_silent "gh pr create --fill"
}
