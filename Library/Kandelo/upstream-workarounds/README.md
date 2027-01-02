# Upstream workarounds

This fork changes Homebrew for two reasons. Most changes teach it about
Kandelo, and [homebrew-core's AGENTS.md][policy] lists them. The others work
around **defects in Homebrew itself**, which anyone can meet without
Kandelo. This directory lists those, one directory each, with the evidence,
so that they can be reported together later and dropped once Homebrew fixes
them.

It follows Kandelo's own registry, [`tests/runtime-workarounds`][kandelo],
which covers browsers, JavaScript engines and compilers.

[policy]: https://github.com/kandelo-dev/homebrew-core/blob/main/AGENTS.md
[kandelo]: https://github.com/Automattic/kandelo/tree/develop/tests/runtime-workarounds

**A person files the reports. Agents never open, comment on or vote on
issues and pull requests in Homebrew's repositories.** They prepare the
entry and its draft report.

## What goes where

| What is wrong | Where it is recorded |
|---|---|
| Homebrew (`brew`), on systems it supports | here |
| Homebrew doesn't know about Kandelo | "Agreed deviations" in homebrew-core's `AGENTS.md` |
| A program a formula builds | its patch in homebrew-core's `Patches/`, marked `# @suggest-upstream` |
| A browser, JavaScript engine or compiler | Kandelo's `tests/runtime-workarounds` |
| Kandelo | fixed in Kandelo |

## An entry

```
<ID>/
  entry.toml   the facts: status, versions checked, reports
  entry.md     the explanation and the draft report
  repro/       a script that shows the defect without Kandelo
```

The ID is upper case, hyphenated and starts with `BREW-`. Copy `_template/`
to start one.

Every line of code that exists because of an entry says so:

```ruby
# [UPSTREAM-WORKAROUND: <ID>] why this line exists
```

`git grep "UPSTREAM-WORKAROUND: "` finds them all.

| Status | Meaning |
|---|---|
| `suspected` | The fork works around it, but no script shows yet that Homebrew is at fault. |
| `confirmed` | The script reproduces it on Homebrew's own build, on a system Homebrew supports. |
| `reported` | A person filed it; `[[upstream]]` has the link. |
| `fixed-upstream` | A Homebrew release no longer has it. |
| `retired` | The workaround is gone from the code. The entry stays, so its history can be found. |

`git grep '^status = "confirmed"' Library/Kandelo` lists what is ready to
report.

## The reproduction

`repro/run.sh` uses only Homebrew's own `brew`, on a system Homebrew
supports, such as its `ghcr.io/homebrew/brew:main` image. It first checks a
case that should work, so that a failure can only mean the defect. Its last
line gives the verdict:

```
REPRO-VERDICT {"verdict": "reproduced", "details": "..."}
```

The verdict is `reproduced`, `not-reproduced`, or `inconclusive` when it
couldn't tell. To run one:

```sh
docker run --rm -v "$PWD/Library/Kandelo/upstream-workarounds/<ID>/repro:/repro:ro" \
  ghcr.io/homebrew/brew:main bash /repro/run.sh
```

## When the fork moves to a new Homebrew

Run each entry's script against the new version and add an `[[observed]]`
record. If the defect is gone, drop the workaround with the rebase and set
the status to `retired`.
