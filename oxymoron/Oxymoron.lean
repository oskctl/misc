/-!
# Is a word an oxymoron?

A word is an *oxymoron* when two of its morphemes carry opposite senses:
"bitter" + "sweet", "piano" (soft) + "forte" (loud), and "oxymoron" itself,
from Greek *oxys* (sharp) + *moros* (dull).

The file has two layers, and it is worth being clear about which is which:

* **Assumptions (the lexicon).** Which senses are opposites (`antonyms`) and
  how each word splits into morphemes (`lexicon`). These are claims about
  language. Lean cannot check them; they are data you vouch for.
* **Theorems.** Everything proved here holds for *every* word you could add
  to the lexicon: the checker is correct, the opposition relation is
  symmetric and irreflexive, a one-morpheme word is never an oxymoron, and so
  on. The per-word results at the end then follow by running the verified
  checker on the assumed data.

Run it:  `lean --run Oxymoron.lean bittersweet atom`
-/

namespace Oxymoron

/-! ## Assumptions -/

/-- The senses morphemes can carry. -/
inductive Sense where
  | bitter | sweet
  | sharp | dull
  | soft | loud
  | out | follow | agent
  | split
  | negation | cut
  deriving DecidableEq, Repr

def Sense.name : Sense → String
  | .bitter => "bitter"     | .sweet => "sweet"
  | .sharp => "sharp"       | .dull => "dull"
  | .soft => "soft"         | .loud => "loud"
  | .out => "out"           | .follow => "follow"
  | .agent => "agent"       | .split => "split"
  | .negation => "not"      | .cut => "cut"

/-- ASSUMPTION: the pairs of senses that are opposites. Each pair is listed
once; `Opposed` below adds the reverse direction, so symmetry is guaranteed by
construction rather than by remembering to write both orders. -/
def antonyms : List (Sense × Sense) :=
  [(.bitter, .sweet), (.sharp, .dull), (.soft, .loud)]

structure Morpheme where
  text  : String
  sense : Sense
  deriving DecidableEq, Repr

structure Word where
  spelling  : String
  morphemes : List Morpheme

/-- ASSUMPTION: how each word splits into morphemes, by etymology. -/
def lexicon : List Word := [
  ⟨"bittersweet", [⟨"bitter", .bitter⟩, ⟨"sweet", .sweet⟩]⟩,
  ⟨"oxymoron",    [⟨"oxy-", .sharp⟩, ⟨"-moron", .dull⟩]⟩,
  ⟨"pianoforte",  [⟨"piano", .soft⟩, ⟨"forte", .loud⟩]⟩,
  ⟨"executive",   [⟨"ex-", .out⟩, ⟨"-secu-", .follow⟩, ⟨"-ive", .agent⟩]⟩,
  ⟨"cleave",      [⟨"cleave", .split⟩]⟩,
  ⟨"atom",        [⟨"a-", .negation⟩, ⟨"-tom", .cut⟩]⟩
]

/-! ## Definitions -/

/-- Two senses are opposed if either order appears in `antonyms`. -/
def Opposed (a b : Sense) : Prop := (a, b) ∈ antonyms ∨ (b, a) ∈ antonyms

instance (a b : Sense) : Decidable (Opposed a b) := by
  unfold Opposed; infer_instance

/-- Some two morphemes in the list carry opposed senses. -/
def Clash (ms : List Morpheme) : Prop :=
  ∃ m₁ ∈ ms, ∃ m₂ ∈ ms, Opposed m₁.sense m₂.sense

/-- The property being decided. -/
def IsOxymoron (w : Word) : Prop := Clash w.morphemes

/-! ## Properties of the opposition relation -/

theorem opposed_symm {a b : Sense} : Opposed a b ↔ Opposed b a := Or.comm

/-- No sense is listed as its own opposite. Checked over the finite list. -/
theorem antonyms_distinct : ∀ p ∈ antonyms, p.1 ≠ p.2 := by decide

theorem opposed_irrefl (a : Sense) : ¬ Opposed a a := by
  rintro (h | h) <;> exact antonyms_distinct _ h rfl

/-! ## The checker, and its correctness proof -/

/-- The executable test: does any pair of morphemes clash? -/
def clashes (ms : List Morpheme) : Bool :=
  ms.any fun m₁ => ms.any fun m₂ => decide (Opposed m₁.sense m₂.sense)

def isOxymoron (w : Word) : Bool := clashes w.morphemes

/-- The checker answers `true` exactly when the word is an oxymoron:
sound (no false positives) and complete (no false negatives). -/
theorem clashes_iff (ms : List Morpheme) : clashes ms = true ↔ Clash ms := by
  simp [clashes, Clash, List.any_eq_true]

theorem isOxymoron_iff (w : Word) : isOxymoron w = true ↔ IsOxymoron w :=
  clashes_iff w.morphemes

/-- `decide` on `IsOxymoron` runs the verified checker. -/
instance (w : Word) : Decidable (IsOxymoron w) :=
  decidable_of_iff _ (isOxymoron_iff w)

/-! ## General theorems: true of every word -/

/-- A clash always involves two morphemes with different senses. -/
theorem clash_needs_two_senses {ms : List Morpheme} (h : Clash ms) :
    ∃ m₁ ∈ ms, ∃ m₂ ∈ ms, m₁.sense ≠ m₂.sense := by
  obtain ⟨m₁, h₁, m₂, h₂, hop⟩ := h
  refine ⟨m₁, h₁, m₂, h₂, fun heq => opposed_irrefl m₂.sense ?_⟩
  rwa [heq] at hop

/-- A word made of one morpheme is never an oxymoron. -/
theorem single_morpheme_not_oxymoron (w : Word) (m : Morpheme)
    (h : w.morphemes = [m]) : ¬ IsOxymoron w := by
  intro hw
  obtain ⟨a, ha, b, hb, hne⟩ := clash_needs_two_senses hw
  rw [h, List.mem_singleton] at ha hb
  subst ha; subst hb
  exact hne rfl

/-- A word whose morphemes all share one sense is never an oxymoron. -/
theorem uniform_not_oxymoron (w : Word) (s : Sense)
    (h : ∀ m ∈ w.morphemes, m.sense = s) : ¬ IsOxymoron w := by
  intro hw
  obtain ⟨a, ha, b, hb, hne⟩ := clash_needs_two_senses hw
  exact hne ((h a ha).trans (h b hb).symm)

/-- Only which morphemes appear matters, not their order or repetition. -/
theorem clash_of_same_members {xs ys : List Morpheme}
    (h : ∀ m, m ∈ xs ↔ m ∈ ys) : Clash xs ↔ Clash ys := by
  constructor
  · rintro ⟨a, ha, b, hb, hop⟩; exact ⟨a, (h a).1 ha, b, (h b).1 hb, hop⟩
  · rintro ⟨a, ha, b, hb, hop⟩; exact ⟨a, (h a).2 ha, b, (h b).2 hb, hop⟩

/-- Adding morphemes can create an oxymoron but never remove one. -/
theorem clash_append_left {xs : List Morpheme} (ys : List Morpheme)
    (h : Clash xs) : Clash (xs ++ ys) := by
  obtain ⟨a, ha, b, hb, hop⟩ := h
  exact ⟨a, List.mem_append_left _ ha, b, List.mem_append_left _ hb, hop⟩

/-- Joining two parts gives an oxymoron exactly when one part already is
one, or a morpheme of one part opposes a morpheme of the other. -/
theorem clash_append (xs ys : List Morpheme) :
    Clash (xs ++ ys) ↔ Clash xs ∨ Clash ys ∨
      ∃ x ∈ xs, ∃ y ∈ ys, Opposed x.sense y.sense := by
  constructor
  · rintro ⟨a, ha, b, hb, hop⟩
    rw [List.mem_append] at ha hb
    rcases ha with ha | ha <;> rcases hb with hb | hb
    · exact .inl ⟨a, ha, b, hb, hop⟩
    · exact .inr (.inr ⟨a, ha, b, hb, hop⟩)
    · exact .inr (.inr ⟨b, hb, a, ha, opposed_symm.1 hop⟩)
    · exact .inr (.inl ⟨a, ha, b, hb, hop⟩)
  · rintro (h | h | ⟨x, hx, y, hy, hop⟩)
    · exact clash_append_left ys h
    · obtain ⟨a, ha, b, hb, hop⟩ := h
      exact ⟨a, List.mem_append_right _ ha, b, List.mem_append_right _ hb, hop⟩
    · exact ⟨x, List.mem_append_left _ hx, y, List.mem_append_right _ hy, hop⟩

/-! ## Results for the lexicon -/

def lookup (s : String) : Option Word := lexicon.find? (·.spelling == s)

/-- Proves `IsOxymoron` (or its negation) for a lexicon entry by spelling. -/
macro "lexicon_word" s:str : term => `((lookup $s).get (by decide))

theorem bittersweet_oxymoron : IsOxymoron (lexicon_word "bittersweet") := by decide
theorem oxymoron_oxymoron    : IsOxymoron (lexicon_word "oxymoron")    := by decide
theorem pianoforte_oxymoron  : IsOxymoron (lexicon_word "pianoforte")  := by decide
theorem executive_not        : ¬ IsOxymoron (lexicon_word "executive") := by decide
theorem atom_not             : ¬ IsOxymoron (lexicon_word "atom")      := by decide

/-- "cleave" needs no computation: it follows from the general theorem. -/
theorem cleave_not : ¬ IsOxymoron (lexicon_word "cleave") :=
  single_morpheme_not_oxymoron _ ⟨"cleave", .split⟩ rfl

/-- Every word in the lexicon gets an answer, and it matches the list. -/
theorem lexicon_classified :
    lexicon.map (fun w => (w.spelling, isOxymoron w)) =
      [("bittersweet", true), ("oxymoron", true), ("pianoforte", true),
       ("executive", false), ("cleave", false), ("atom", false)] := by
  decide

/-! ## Command line -/

def firstClash (ms : List Morpheme) : Option (Morpheme × Morpheme) :=
  ms.findSome? fun a =>
    (ms.find? fun b => decide (Opposed a.sense b.sense)).map (a, ·)

def describe (m : Morpheme) : String := s!"{m.text} ({m.sense.name})"

def usage : String :=
  "Usage: lean --run Oxymoron.lean WORD [WORD ...]\n\n" ++
  "Says whether each word is an oxymoron, using the verified checker.\n" ++
  "Known words: " ++ ", ".intercalate (lexicon.map (·.spelling))

def main (args : List String) : IO UInt32 := do
  if args.isEmpty || args.any (· ∈ ["-h", "--help"]) then
    IO.println usage
    return (if args.isEmpty then 2 else 0)
  let mut status : UInt32 := 0
  for s in args do
    match lookup s.toLower with
    | none =>
      IO.eprintln s!"  {s}: not in the lexicon (known: {", ".intercalate (lexicon.map (·.spelling))})"
      status := 1
    | some w =>
      match firstClash w.morphemes with
      | some (a, b) => IO.println s!"  {w.spelling}: oxymoron — {describe a} opposes {describe b}"
      | none =>
        let parts := " + ".intercalate (w.morphemes.map describe)
        IO.println s!"  {w.spelling}: not an oxymoron — {parts}"
  return status

end Oxymoron

def main := Oxymoron.main
