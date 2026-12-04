#!/usr/bin/env bash
# Test of the sdd-wip-gate command hook: feed the script the tool-call payload
# of each client and check its decision.
#
# Run with: bash tools/bash_unit tests/e2e/wip_gate_hook_test.sh

set -u

METAPOWERS_ROOT="$(git rev-parse --show-toplevel)"
HOOK="$METAPOWERS_ROOT/skills/sdd-wip-gate/wip-gate-hook.sh"

# Per-test fixture: a new git repository with one tracked spec in docs/wip/.
setup() {
    REPO_DIR="$(mktemp -d)"
    cd "$REPO_DIR" || fail "cannot cd into $REPO_DIR"
    git init --quiet --initial-branch=main
    git config user.email "e2e@metapowers.test"
    git config user.name "metapowers e2e"
    mkdir -p docs/wip/specs
    echo "# spec" >docs/wip/specs/2026-01-01-retry-design.md
    git add docs
    git commit --quiet -m "docs: add spec"
}

teardown() {
    cd "$METAPOWERS_ROOT" || return
    rm -rf "$REPO_DIR"
}

claude_payload() {
    printf '{"session_id":"s","cwd":"%s","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"%s"}}' "$REPO_DIR" "$1"
}

copilot_payload() {
    printf '{"timestamp":1,"cwd":"%s","toolName":"bash","toolArgs":"{\\"command\\":\\"%s\\"}"}' "$REPO_DIR" "$1"
}

run_claude() {
    claude_payload "$1" | UPSKILL_CLIENT=claude sh "$HOOK"
}

run_copilot() {
    copilot_payload "$1" | UPSKILL_CLIENT=copilot COPILOT_PROJECT_DIR="$REPO_DIR" sh "$HOOK"
}

test_claude_denies_gh_pr_create_when_wip_is_tracked() {
    out="$(run_claude "gh pr create --fill")"
    assert_equals "PreToolUse" "$(echo "$out" | jq -r '.hookSpecificOutput.hookEventName')"
    assert_equals "deny" "$(echo "$out" | jq -r '.hookSpecificOutput.permissionDecision')"
    reason="$(echo "$out" | jq -r '.hookSpecificOutput.permissionDecisionReason')"
    assert "echo '$reason' | grep -q 'docs/wip/specs/2026-01-01-retry-design.md'" "reason must list the file"
    assert "echo '$reason' | grep -q 'sdd-gardening'" "reason must name the skill"
}

test_claude_denies_glab_mr_create_when_wip_is_tracked() {
    out="$(run_claude "glab mr create --fill")"
    assert_equals "deny" "$(echo "$out" | jq -r '.hookSpecificOutput.permissionDecision')"
}

test_claude_denies_a_compound_command() {
    out="$(run_claude "git push -u origin feat && gh pr create --fill")"
    assert_equals "deny" "$(echo "$out" | jq -r '.hookSpecificOutput.permissionDecision')"
}

test_copilot_denies_gh_pr_create_when_wip_is_tracked() {
    out="$(run_copilot "gh pr create --fill")"
    assert_equals "deny" "$(echo "$out" | jq -r '.permissionDecision')"
    reason="$(echo "$out" | jq -r '.permissionDecisionReason')"
    assert "echo '$reason' | grep -q 'sdd-gardening'" "reason must name the skill"
}

test_exit_status_is_zero_on_deny() {
    run_claude "gh pr create --fill" >/dev/null
    assert_equals 0 $?
}

test_silent_for_another_command() {
    assert_equals "" "$(run_claude "gh pr list")"
    assert_equals "" "$(run_claude "git merge feat")"
    assert_equals "" "$(run_copilot "git status")"
}

test_silent_when_wip_holds_only_placeholders() {
    git rm --quiet docs/wip/specs/2026-01-01-retry-design.md
    mkdir -p docs/wip
    touch docs/wip/.gitkeep
    echo "# wip" >docs/wip/README.md
    git add docs
    git commit --quiet -m "docs: garden"
    assert_equals "" "$(run_claude "gh pr create --fill")"
}

test_silent_in_private_mode() {
    git rm --quiet --cached docs/wip/specs/2026-01-01-retry-design.md
    echo "docs/wip/" >.gitignore
    git add .gitignore
    git commit --quiet -m "chore: ignore wip"
    assert_equals "" "$(run_claude "gh pr create --fill")"
}

test_silent_outside_a_git_repository() {
    cd "$(mktemp -d)" || fail "cannot cd"
    out="$(claude_payload "gh pr create --fill" | UPSKILL_CLIENT=claude sh "$HOOK")"
    assert_equals 0 $?
    assert_equals "" "$out"
}

test_reason_is_valid_json_for_a_file_name_with_a_quote() {
    echo "# plan" >'docs/wip/specs/a "quoted" name.md'
    git add docs
    git commit --quiet -m "docs: add plan"
    out="$(run_claude "gh pr create --fill")"
    assert_equals "deny" "$(echo "$out" | jq -r '.hookSpecificOutput.permissionDecision')"
}
