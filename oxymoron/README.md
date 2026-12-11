# oxymoron

A Lean 4 proof that decides whether a word is an oxymoron: two of its
morphemes carry opposite senses (bitter + sweet, piano + forte, and
*oxymoron* itself: Greek *oxys* "sharp" + *moros* "dull").

```bash
lean Oxymoron.lean                          # check every proof (silent = all pass)
lean --run Oxymoron.lean bittersweet atom   # classify words
lean --run Oxymoron.lean                    # usage + known words
./check.sh                                  # everything CI checks
```

CI (`.github/workflows/oxymoron.yml`) runs `check.sh` on every push and PR
that touches `oxymoron/`. It fails if the proofs don't compile, if Lean prints
any warning (Lean only *warns* on `sorry`), if the source uses `sorry`,
`admit`, `native_decide` or a new `axiom`, or if the checker misclassifies a word.

```
  bittersweet: oxymoron — bitter (bitter) opposes sweet (sweet)
  atom: not an oxymoron — a- (not) + -tom (cut)
```

Exit codes: 0 all words known, 1 an unknown word (reported on stderr),
2 no arguments. `lean` reserves `--help` for itself, so run without
arguments to see the usage text.

## What is proved and what is assumed

**Assumed** (data, not checkable by Lean): the `antonyms` list of opposite
senses, and the `lexicon` that splits each word into morphemes. If a word's
etymology is wrong there, its result is wrong too.

**Proved**, for every word, not just the ones in the lexicon:

| Theorem | Says |
|---|---|
| `isOxymoron_iff` | the executable checker returns `true` exactly when the word is an oxymoron |
| `opposed_symm`, `opposed_irrefl` | opposition is symmetric, and no sense opposes itself |
| `clash_needs_two_senses` | every clash involves two different senses |
| `single_morpheme_not_oxymoron` | a one-morpheme word is never an oxymoron |
| `uniform_not_oxymoron` | nor is a word whose morphemes all share one sense |
| `clash_of_same_members` | morpheme order and repetition don't matter |
| `clash_append` | joining two parts gives an oxymoron iff one part is one, or a morpheme of one opposes a morpheme of the other |

The per-word theorems (`bittersweet_oxymoron`, `atom_not`, ...) run the
verified checker on the assumed data. `cleave_not` follows from
`single_morpheme_not_oxymoron` without any computation. All proofs use only
Lean's core axioms (`propext`, `Quot.sound`); no `sorry`, no `native_decide`.

To add a word, append it to `lexicon` (and any new opposite pair to
`antonyms`), then add a theorem and a row to `lexicon_classified`.

## Origin

Reworked from a proof that modelled oxymoron, irony, contronym and
etymological drift together. That version did not compile (the predicates
were plain `def`s, so `decide` found no `Decidable` instance), and its
results were lookups in a hand-written table. This version keeps only the
oxymoron question and proves the checker correct.

Tested with Lean 4.15.0 (`lean-toolchain`). No Mathlib needed.
