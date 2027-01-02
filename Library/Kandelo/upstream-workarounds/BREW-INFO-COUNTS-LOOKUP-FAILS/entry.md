# BREW-INFO-COUNTS-LOOKUP-FAILS

Status: confirmed.

## Defect

`brew info <formula>` prints everything it knows, and then how often the
formula was installed. To find those counts it first downloads the list of
Homebrew's packages from formulae.brew.sh. When that download fails,
`brew info` ends in an error and exits with 1, although only the counts are
missing.

The code means to ignore such a failure: it rescues `ArgumentError`, with the
comment "Ignore failed API requests". But a failed download raises
`ErrorDuringExecution`.

It shows with homebrew/core as a Git checkout
(`HOMEBREW_NO_INSTALL_FROM_API`). Otherwise `brew` needs the same list for the
formula itself.

## Why Kandelo meets it

Kandelo reads formulae from Git only, and formulae.brew.sh has no list for it,
so the download always fails. Every `brew info` ended in an error.

## Workaround

`Utils::Analytics.formula_output` and `cask_output` ignore
`ErrorDuringExecution` too. Homebrew could take this as it is, with its spec.
On Kandelo each `brew info` still asks for the list once.

`HOMEBREW_NO_ANALYTICS` avoids the error too, but also stops usage reports.

## Evidence

`repro/run.sh` runs `brew info hello` with a proxy that refuses connections,
first with `HOMEBREW_NO_ANALYTICS`, which works, and then without. Results on
Homebrew's own images on aarch64 Linux, 2027-01-02:

| Homebrew | Result |
|---|---|
| 7.0.26 | reproduced |
| 7.0.26-8-g018350c | reproduced |
| 7.0.26-8-g018350c with this fix | not reproduced |

## Why this is not Kandelo's fault

The script runs in Homebrew's own Linux image and contains nothing of
Kandelo's. On Kandelo the download fails because the list doesn't exist there;
in the script, because there is no network.

## Draft report

Not filed.

**Title:** `brew info` fails offline with homebrew/core tapped: "Failure while
executing; curl"

**Steps:** run `brew tap --force homebrew/core`, then `repro/run.sh`.

**Expected:** `brew info` shows the formula without its install counts.

**Actual:** it shows the formula, then
``Error: Failure while executing; `curl …` exited with …``, and exits with 1.

**Suggested fix:** the lines tagged with this entry's ID in
`utils/analytics/output.rb`, and the spec
`test/utils/analytics/output_spec.rb`.

## Removal

`repro/run.sh` says `not-reproduced` on the version the fork is based on. Then
drop the tagged lines and the spec.
