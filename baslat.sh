#!/usr/bin/env bash
# Yedi Büyük Günah başlatıcı: oyunu açar.
#   ./baslat.sh           oyunu başlat
#   ./baslat.sh --editor  projeyi Godot editöründe aç
#   ./baslat.sh --test    mantık testlerini çalıştır
set -e
cd "$(dirname "$(readlink -f "$0")")"

GODOT="${GODOT:-$(command -v godot || command -v godot4 || true)}"
[ -z "$GODOT" ] && [ -x "$HOME/.local/bin/godot" ] && GODOT="$HOME/.local/bin/godot"
if [ -z "$GODOT" ]; then
	echo "Godot bulunamadı. Kur ya da GODOT=/yol/godot ./baslat.sh şeklinde çalıştır." >&2
	exit 1
fi

# İlk çalıştırmada kaynakları içe aktar (.godot klasörü yoksa)
if [ ! -d .godot ]; then
	echo "İlk kurulum: proje içe aktarılıyor..."
	"$GODOT" --headless --path . --import --quit >/dev/null 2>&1 || true
fi

case "${1:-}" in
	--editor) exec "$GODOT" --path . --editor ;;
	--test)   exec "$GODOT" --headless --path . -s tests/run_tests.gd ;;
	*)        exec "$GODOT" --path . "$@" ;;
esac
