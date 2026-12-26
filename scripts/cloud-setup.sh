#!/usr/bin/env bash
# The setup script of FOX DROP's cloud environment for Claude Code (workflow §7). Paste it whole
# into the environment's «Setup script» field at claude.ai/code: it runs there as root on Ubuntu
# 24.04 before a session starts, and the files it leaves are cached for the next sessions when it
# ends within about five minutes. It cannot read the repository, so the pins below repeat
# .node-version, .fvmrc and package.json: `foxdrop-start` refuses to go on when they differ.
# Network access «Limited» with the default domains is enough for it. Under «Allowed domains» a
# session also needs `cdn.playwright.dev` for the web apps' browser tests and
# `*.blob.core.windows.net`, GitHub's storage, for the pictures of `scripts/cloud-phone.mjs`.
#
# It leaves the command `foxdrop-start`, which each session runs once in its checkout.
set -euo pipefail

NODE=26.13.0
FLUTTER=3.47.9
PNPM=12.16.1
HOME_DIR=/opt/foxdrop

fetch() { curl --fail --silent --show-error --location --retry 3 "$1"; }

install_node() {
  mkdir -p "$HOME_DIR/node"
  fetch "https://nodejs.org/dist/v$NODE/node-v$NODE-linux-x64.tar.xz" |
    tar --extract --xz --strip-components=1 --directory "$HOME_DIR/node"
  PATH="$HOME_DIR/node/bin:$PATH" npm install --global --silent "pnpm@$PNPM"
}

install_flutter() {
  fetch "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_$FLUTTER-stable.tar.xz" |
    XZ_DEFAULTS=--threads=0 tar --extract --xz --no-same-owner --directory "$HOME_DIR"
  git config --system --add safe.directory "$HOME_DIR/flutter"
  "$HOME_DIR/flutter/bin/flutter" --version --suppress-analytics >/dev/null
  chmod --recursive a+rwX "$HOME_DIR/flutter" # Flutter writes into its own folder
}

mkdir -p "$HOME_DIR"
install_node &
node=$!
install_flutter &
flutter=$!
wait "$node"
wait "$flutter"

cat >/usr/local/bin/foxdrop-start <<'START'
#!/usr/bin/env bash
# Prepares this checkout for work: the pinned tools, Docker and the dependencies.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
export PATH="/opt/foxdrop/node/bin:/opt/foxdrop/flutter/bin:$PATH"

same() { # name, installed, asked for
  [ "$2" = "$3" ] && return
  echo "$1 is $2 in this environment and $3 in the repository: paste scripts/cloud-setup.sh into the environment's settings again" >&2
  exit 1
}
same Node "$(node --version)" "v$(cat .node-version)"
same pnpm "pnpm@$(cd / && pnpm --version)" "$(node -p 'require("./package.json").packageManager.split("+")[0]')"
same Flutter "$(node -p 'require("/opt/foxdrop/flutter/bin/cache/flutter.version.json").frameworkVersion')" \
  "$(node -p 'JSON.parse(require("fs").readFileSync(".fvmrc", "utf8")).flutter')"

mkdir -p .fvm
ln --symbolic --force --no-dereference /opt/foxdrop/flutter .fvm/flutter_sdk

if ! docker info >/dev/null 2>&1; then
  (dockerd >/tmp/dockerd.log 2>&1 &)
  for _ in $(seq 30); do
    docker info >/dev/null 2>&1 && break
    sleep 1
  done
fi
docker info >/dev/null 2>&1 ||
  echo "Docker did not start (/tmp/dockerd.log): the server's database tests cannot run here" >&2

pnpm install --frozen-lockfile
dart pub get
echo 'ready. The SessionStart hook puts the pinned tools on PATH; if `node --version` says otherwise:'
echo '  export PATH="/opt/foxdrop/node/bin:/opt/foxdrop/flutter/bin:$PATH"'
START
chmod +x /usr/local/bin/foxdrop-start
