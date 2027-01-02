# BREW-TAR-LZ-LZIP-NOT-FOUND

Status: confirmed.

## Defect

On Linux, `brew install --build-from-source` can't unpack a source archive
that ends in `.tar.lz`:

```
tar: lzip: Cannot exec: No such file or directory
```

GNU `tar` runs the `lzip` program to read such an archive. Homebrew installs
its `lzip` formula for this, but the formula isn't on the `PATH` that `tar`
gets. For `.tar.xz` and `.tar.bz2`, Homebrew therefore unpacks the archive
with its own formula first and gives `tar` the result. Commit e24b590d5d
(2027-01-01) made `.tar.lz` a kind of `tar` archive, as those are, without
adding that step. 7.0.26 is the first release with it.

macOS isn't affected: its `tar` reads lzip archives itself.

## Why Kandelo meets it

Kandelo's `tar` is GNU `tar` too. The `ed` and `make` formulae didn't build.

## Workaround

`UnpackStrategy::Tar` unpacks a `.tar.lz` with Homebrew's `lzip` first, as it
does for xz and bzip2, unless the system has an `lzip`. This is the fix
Homebrew could take as it is, with its spec. It costs nothing.

## Evidence

`repro/run.sh` installs the same small formula from a `.tar.gz`, which works,
and from a `.tar.lz`, which fails. Results on Homebrew's own images on
aarch64 Linux, 2027-01-02:

| Homebrew | Result |
|---|---|
| 7.0.26 | reproduced |
| 7.0.26-8-g018350c | reproduced |
| 7.0.26-8-g018350c with this fix | not reproduced |

## Why this is not Kandelo's fault

The script runs in Homebrew's own Linux image and contains nothing of
Kandelo's.

## Draft report

Not filed.

**Title:** `.tar.lz` sources fail to unpack on Linux: "lzip: Cannot exec"

**Steps:** run `repro/run.sh` in `ghcr.io/homebrew/brew:main`, or
`brew install --build-from-source ed`.

**Expected:** the archive unpacks with the `lzip` formula Homebrew installed.

**Actual:** `tar: lzip: Cannot exec: No such file or directory`.

**Cause:** since e24b590d5d, `UnpackStrategy::Tar` handles `.tar.lz`, but its
`decompressor` has no case for lzip, so `tar` looks for `lzip` on a `PATH`
that lacks it.

**Suggested fix:** the lines tagged with this entry's ID in
`unpack_strategy/tar.rb`, with `DependencyCollector.tar_needs_lzip_dependency?`
and the spec beside it.

## Removal

Homebrew unpacks a `.tar.lz` on Linux again: `repro/run.sh` says
`not-reproduced` on the version the fork is based on. Then drop the tagged
line, `tar_needs_lzip_dependency?` and its spec.
