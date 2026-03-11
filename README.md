# rewrite

A filter that rewrites functor-style lens type signatures into `Lens`/`Lens'`
form.

## Usage

    ghci> :browse MyModule
    :q

    sed -z 's/\n  */ /g' browse-output.txt | nix-shell --run "cabal run rewrite"

The tool reads from stdin and writes to stdout. Each line is processed
independently — lines matching the functor lens pattern are rewritten, all
others pass through unchanged.

**Important:** Type signatures must be on a single line. GHCi's `:browse`
command wraps long signatures across multiple lines (continuation lines are
indented with spaces). Use `sed -z 's/\n  */ /g'` to join them before piping
to the tool.

## Example

Input:

    bldgWorker :: Functor f => (Maybe (Meeple pid Worker) -> f (Maybe (Meeple pid Worker))) -> Bldg pid -> f (Bldg pid)

Output:

    bldgWorker :: Lens' (Bldg pid) (Maybe (Meeple pid Worker))

Monomorphic signatures (where `a == b` and `s == t`) use `Lens'`.
Polymorphic signatures use `Lens s t a b`.

## Building

Requires Nix.

    nix-shell --run "cabal build"
    nix-shell --run "cabal test"
