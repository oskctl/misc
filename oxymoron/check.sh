#!/usr/bin/env bash
# Check the oxymoron proof: it compiles silently, uses no escape hatches,
# and the command-line checker gives the expected answers.
# Needs `lean` on PATH (the version in lean-toolchain). Run from anywhere.
set -euo pipefail
cd "$(dirname "$0")"

fail() { echo "  FAIL: $*" >&2; exit 1; }

echo "  Lean: $(lean --version)"

# 1. Compiles with no output. Lean only *warns* on `sorry`, so any output fails.
out=$(lean Oxymoron.lean 2>&1) || fail "compile error:"$'\n'"$out"
[ -z "$out" ] || fail "compiler produced output (warnings or sorry):"$'\n'"$out"
echo "  Proofs compile with no warnings"

# 2. No escape hatches in the source.
if grep -nE '\b(sorry|admit|native_decide)\b|^\s*axiom\s' Oxymoron.lean; then
  fail "source uses sorry, admit, native_decide or a new axiom"
fi
echo "  No sorry, admit, native_decide or axioms"

# 3. The command-line checker answers correctly.
expect() {  # expect WORD SUBSTRING
  got=$(lean --run Oxymoron.lean "$1") || fail "'$1' exited non-zero"
  [[ "$got" == *"$2"* ]] || fail "'$1': expected '$2', got: $got"
}
expect bittersweet "bittersweet: oxymoron"
expect oxymoron    "oxymoron: oxymoron"
expect atom        "atom: not an oxymoron"
if lean --run Oxymoron.lean notaword >/dev/null 2>&1; then
  fail "unknown word should exit non-zero"
fi
echo "  Command-line checker gives the expected answers"
