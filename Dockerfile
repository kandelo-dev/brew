# Kandelo: build on the Kandelo CI base image instead of Ubuntu.
#
# The base image is a Kandelo machine in a Linux container: every program on
# PATH runs in a Kandelo guest, so each `RUN` below runs in Kandelo, as uid
# 1000. It already has what upstream installs with apt-get (git, curl, Ruby,
# the compiler, ...) and the guest user, and `/etc/homebrew/brew.env` names
# this fork and kandelo-dev/homebrew-core. Only `/usr/local` (Homebrew's prefix
# on Kandelo) and `/tmp` reach the next layer. See Automattic/kandelo
# docs/ci-base-image.md.
#
# Every gem group is installed except:
# - style and typecheck. Both need sorbet-static (style through
#   rubocop-sorbet and spoom), a prebuilt native Sorbet executable with no
#   wasm32 build, so Bundler cannot install them on Kandelo. test-bot skips
#   style here, and `brew style` and `brew typecheck` fail.
# - prof, until Kandelo's Ruby links mkmf's probes against its own API:
#   stackprof's extconf.rb requires Ruby functions that every `have_func`
#   probe currently fails to find there.
ARG base=ghcr.io/kandelo-dev/brew/kandelo-ci-base:main
# base is passed through by Docker.
# shellcheck disable=SC2154
FROM "${base}"

ENV HOMEBREW_PREFIX=/usr/local \
  HOMEBREW_CELLAR=/usr/local/Cellar \
  HOMEBREW_REPOSITORY=/usr/local/Homebrew \
  XDG_CACHE_HOME=/tmp/cache
WORKDIR /usr/local

ARG HOMEBREW_CORE_REVISION=origin/main

RUN --mount=type=cache,target=/tmp/homebrew-core,uid=1000,gid=1000,sharing=locked \
  # Clone the core tap into /tmp/homebrew-core or fetch latest changes if it exists
  git clone https://github.com/kandelo-dev/homebrew-core /tmp/homebrew-core || git -C /tmp/homebrew-core fetch origin main \
  && git -C /tmp/homebrew-core checkout --force -B main "${HOMEBREW_CORE_REVISION:-origin/main}" \
  && mkdir -p /usr/local/Homebrew/Library/Taps/homebrew/homebrew-core \
  && cp -R /tmp/homebrew-core /usr/local/Homebrew/Library/Taps/homebrew/

COPY --chown=1000:1000 . /usr/local/Homebrew

RUN --mount=type=cache,target=/tmp/cache,uid=1000,gid=1000 \
  mkdir -p \
  bin \
  etc \
  include \
  lib \
  opt \
  sbin \
  share \
  var/homebrew/linked \
  Cellar \
  && ln -s ../Homebrew/bin/brew bin/brew \
  && git -C Homebrew remote set-url origin https://github.com/kandelo-dev/brew \
  && git -C Homebrew fetch origin \
  && grep -q HOMEBREW_TEST_TIMEOUT_SECS Homebrew/Library/Homebrew/test.rb \
  && HOMEBREW_NO_ANALYTICS=1 HOMEBREW_NO_AUTO_UPDATE=1 brew tap --force homebrew/core \
  && HOMEBREW_DEVELOPER=1 brew install-bundler-gems \
    --groups="$(brew ruby -e 'puts (Utils::GemSetup.valid_gem_groups - %w[style typecheck prof]).join(",")')" \
  && brew cleanup \
  && { git -C Homebrew config --unset gc.auto; true; } \
  && { git -C Homebrew config --unset homebrew.devcmdrun; true; } \
  && touch .homebrewdocker
