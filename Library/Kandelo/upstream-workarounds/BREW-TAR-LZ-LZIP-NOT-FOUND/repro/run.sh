#!/usr/bin/env bash
# Does `brew` unpack a .tar.lz source when the system has no lzip?
# Needs Homebrew on Linux. Installs the lzip formula and two small formulae in a
# temporary tap, and removes the tap and the two formulae again.
set -uo pipefail

verdict()
{
  printf 'REPRO-VERDICT {"verdict": "%s", "details": "%s"}\n' "$1" "$2"
  exit 0
}

export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ENV_HINTS=1

[[ "$(uname -s)" == "Linux" ]] || verdict inconclusive "needs Linux: macOS's tar reads lzip archives itself"
[[ -x /usr/bin/lzip || -x /bin/lzip ]] && verdict inconclusive "the system has lzip, which hides the defect"

work="$(mktemp -d)"
tap="repro/tar-lz"
# shellcheck disable=SC2329 # the trap calls it
cleanup()
{
  brew uninstall --force repro-gz repro-lz >/dev/null 2>&1
  brew untap --force "${tap}" >/dev/null 2>&1
  rm -rf "${work}"
}
trap cleanup EXIT

brew install --quiet lzip >"${work}/lzip.log" 2>&1 || verdict inconclusive "cannot install the lzip formula"
mkdir "${work}/repro-1.0"
echo "hello" >"${work}/repro-1.0/hello"
tar -C "${work}" -cf "${work}/repro-1.0.tar" repro-1.0
gzip -c "${work}/repro-1.0.tar" >"${work}/repro-1.0.tar.gz"
"$(brew --prefix lzip)/bin/lzip" -c "${work}/repro-1.0.tar" >"${work}/repro-1.0.tar.lz"

brew tap-new --no-git "${tap}" >/dev/null 2>&1 || verdict inconclusive "cannot make a tap"
brew trust "${tap}" >/dev/null 2>&1
formula()
{ # <class> <name> <archive>
  cat >"$(brew --repository "${tap}")/Formula/$2.rb" <<EOS
class $1 < Formula
  desc "Reproduction"
  homepage "https://example.com"
  url "file://${work}/$3"
  version "1.0"
  sha256 "$(sha256sum "${work}/$3" | cut -d' ' -f1)"

  def install
    prefix.install "hello"
  end
end
EOS
}
formula ReproGz repro-gz repro-1.0.tar.gz
formula ReproLz repro-lz repro-1.0.tar.lz

# The same formula from a .tar.gz shows that the rest works.
brew install --build-from-source "${tap}/repro-gz" >"${work}/gz.log" 2>&1 || {
  cat "${work}/gz.log"
  verdict inconclusive "the .tar.gz control does not install"
}
if brew install --build-from-source "${tap}/repro-lz" >"${work}/lz.log" 2>&1
then
  verdict not-reproduced "the .tar.lz source unpacks"
fi
cat "${work}/lz.log"
if grep -q "lzip: Cannot exec" "${work}/lz.log"
then
  verdict reproduced "tar: lzip: Cannot exec: No such file or directory"
fi
verdict inconclusive "the .tar.lz formula failed for another reason"
