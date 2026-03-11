# Implementation Details

## Overview

The tool is a stdin/stdout filter. Each line is independently parsed; lines
matching the functor-style lens pattern are rewritten, all others pass through
unchanged. The core logic is in `src/LensRewrite.hs`.

## Parsing Strategy

The parser (`lensParser`) matches this exact shape:

    name :: Functor f => (A -> f B) -> S -> f T

It uses `parseMaybe` — if parsing fails at any point, the original line is
returned unmodified. This means any line that doesn't exactly match (extra
constraints, wrong functor variable, extra arrows, etc.) is safely passed
through.

### Key parser: `collectUntil`

The workhorse is `collectUntil :: Parser a -> Parser String`, which collects
raw characters until an `end` parser matches at parenthesis nesting depth 0.
It tracks `()` and `[]` nesting so that `->` or `)` inside nested parens
don't terminate collection early. If depth goes negative (unmatched close
paren), it fails with `empty`.

This is used to extract each type fragment:
- `collectUntil (string "->")` — extracts A (inside the parens) and S
- `collectUntil (char ')')` — extracts B (the `f`-wrapped type inside parens)
- `collectUntil eof` — extracts T (the final `f`-wrapped type)

### Parenthesis normalization

Because `f` is applied to its argument, the source often has extra parens
around B and T that aren't present around A and S. For example:

    (Maybe Int -> f (Maybe Int)) -> Foo -> f Foo

Here A = `Maybe Int` but B = `(Maybe Int)` (parenthesized because it's the
argument to `f`). To compare them correctly:

- `stripParens` removes one layer of outer parens when they wrap the entire
  expression (verified by checking paren balance of the inner content).
- After stripping, A and B are compared for equality.

For output, `addParens` re-wraps multi-atom types (those with top-level
spaces) so the result is valid Haskell: `Lens' Foo Int` but
`Lens' (Bldg pid) (Maybe Int)`.

## What is NOT handled (by design)

These are intentionally passed through unchanged:

- Constraints other than exactly `Functor` (e.g., `Applicative`, multiple
  constraints)
- Functor variable names that don't match between the three positions
- Lines where `S` contains top-level `->` (function-typed subjects)
- Operator names (only alphanumeric identifiers are parsed)
- Multi-line type signatures

## Project Structure

    app/Main.hs          -- minimal: just `interact processFile`
    src/LensRewrite.hs   -- all parsing and rewriting logic
    test/Test.hs         -- hspec tests covering Lens', Lens, and passthrough
    rewrite.cabal        -- package config
    default.nix          -- nix build environment
