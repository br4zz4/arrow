#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
version="v0.0.0-test"
tarball="$root/dist/arrow-$version.tar.gz"
tmp="$(mktemp -d)"

cleanup() {
  rm -rf "$tmp" "$root/dist"
}
trap cleanup EXIT

fail() {
  echo "dist.test: FAIL: $*" >&2
  exit 1
}

# arrange
cd "$root"

# act
make dist VERSION="$version" || fail "make dist VERSION=$version falhou"

# assert
[ -f "$tarball" ] || fail "tarball ausente: $tarball"
tar -xzf "$tarball" -C "$tmp"

[ -f "$tmp/bin/arrow" ] || fail "bin/arrow ausente"
[ -x "$tmp/bin/arrow" ] || fail "bin/arrow não executável"
[ "$(stat -c '%a' "$tmp/bin/arrow" 2>/dev/null || stat -f '%Lp' "$tmp/bin/arrow")" = "755" ] || fail "bin/arrow não é 0755"

[ -L "$tmp/bin/arw" ] || fail "bin/arw não é symlink"
[ "$(readlink "$tmp/bin/arw")" = "arrow" ] || fail "bin/arw não aponta para 'arrow'"

kind="$(file -b "$tmp/bin/arrow")"
case "$kind" in
  *ELF*|*Mach-O*) fail "bin/arrow é binário compilado: $kind" ;;
esac

[ "$(head -n1 "$tmp/bin/arrow")" = "#!/usr/bin/env bash" ] || fail "shebang incorreto"

outside="$(tar -tzf "$tarball" | grep -v '^bin/' || true)"
[ -z "$outside" ] || fail "entradas fora de bin/: $outside"

echo "dist.test: OK"
