#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail
: "${PREFIX:=/data/data/com.termux/files/usr}"
export PATH="$PREFIX/bin:$PATH"
pkg update
pkg install -y git clang make python bc bison flex perl zip unzip rsync ccache file
printf '\nToolchain versions:\n'
git --version
clang --version | head -1
make --version | head -1
python --version
printf '\nWorkspace: %s/fogona-aosp-gki\n' "$HOME"
