#!/usr/bin/env bash
# Does `brew info` fail when it can't look up a formula's install counts?
# Needs Homebrew with homebrew/core as a Git checkout (`brew tap --force
# homebrew/core`), on any system. A proxy that refuses connections and an
# empty cache keep the lookup from succeeding.
set -uo pipefail

verdict()
{
  printf 'REPRO-VERDICT {"verdict": "%s", "details": "%s"}\n' "$1" "$2"
  exit 0
}

formula="${1:-hello}"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1 HOMEBREW_NO_INSTALL_FROM_API=1
export HOMEBREW_CACHE="${work}/cache"
export https_proxy="http://127.0.0.1:9" HTTPS_PROXY="http://127.0.0.1:9"

[[ -d "$(brew --repository homebrew/core)/Formula" ]] || verdict inconclusive "homebrew/core is not checked out"

# Without analytics, `brew info` doesn't look anything up.
if ! HOMEBREW_NO_ANALYTICS=1 brew info "${formula}" >"${work}/control.log" 2>&1
then
  cat "${work}/control.log"
  verdict inconclusive "brew info fails without the lookup too"
fi

if env -u HOMEBREW_NO_ANALYTICS -u HOMEBREW_NO_GITHUB_API brew info "${formula}" >"${work}/info.log" 2>&1
then
  verdict not-reproduced "brew info succeeds without the install counts"
fi
tail -n 5 "${work}/info.log"
if grep -q "internal/packages" "${work}/info.log"
then
  verdict reproduced "brew info fails when the install counts can't be looked up"
fi
verdict inconclusive "brew info failed for another reason"
