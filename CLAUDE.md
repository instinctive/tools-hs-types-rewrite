# CLAUDE.md

## The Problem

A stdin/stdout filter that rewrites functor-style lens type signatures into
`Lens s t a b` or `Lens' s a` (when monomorphic). Non-matching lines pass
through unchanged.

For example:

    bldgWorker :: Functor f => (Maybe (Meeple pid Worker) -> f (Maybe (Meeple pid Worker))) -> Bldg pid -> f (Bldg pid)

becomes:

    bldgWorker :: Lens' (Bldg pid) (Maybe (Meeple pid Worker))

## Build Environment

This project uses Nix. All build/test commands must be run as:

    nix-shell --run "<command>"

For example:

    nix-shell --run "cabal build"
    nix-shell --run "cabal test"

## Project Structure

- `src/LensRewrite.hs` — all parsing and rewriting logic (single module)
- `app/Main.hs` — minimal entry point (`interact processFile`)
- `test/Test.hs` — hspec test suite
- `docs/implementation.md` — detailed implementation notes

## Key Design Decisions

- Only the exact `Functor f => (A -> f B) -> S -> f T` pattern is matched;
  anything else passes through unchanged (fails the `parseMaybe` and returns
  the original line).
- Types are compared as strings after stripping one layer of outer parens
  (needed because `f (Foo bar)` wraps its argument in parens but the
  corresponding unwrapped type `Foo bar` appears elsewhere in the signature).
- The `collectUntil` parser tracks `()`/`[]` nesting depth so that `->` and
  `)` inside nested parens don't terminate collection early.
