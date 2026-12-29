#!/usr/bin/env bash
# Her raporu çalıştırır, ilk 10 satırını modul/rapor_sonuclari.md dosyasına yazar.
# Kullanım (Git Bash): PGHOST=localhost PGUSER=postgres bash modul/sonuc_uret.sh spor_salonu
set -euo pipefail
cd "$(dirname "$0")/.."
export PGCLIENTENCODING=UTF8 PGTZ=Europe/Istanbul
cikti=modul/rapor_sonuclari.md
{
  echo "# M5 · Rapor sonuçları"
  echo
  echo "Bu dosyayı \`modul/sonuc_uret.sh\` üretir, elle düzenlenmez. Her raporun ilk 10 satırı gösterilir."
} > "$cikti"
for f in modul/R*.sql; do
  satirlar=$(psql -X -q -v ON_ERROR_STOP=1 -P footer=off -P null='(null)' -d "$1" -f "$f" | sed '/^$/d')
  toplam=$(( $(wc -l <<< "$satirlar") - 2 ))
  {
    echo
    echo "## $(sed -n '1s/^-- \(R[0-9]*\) İş sorusu: /\1 · /p' "$f")"
    echo
    sed -n '2s/^-- /- /p' "$f"
    echo "- Dosya: \`$f\` · toplam $toplam satır"
    echo
    echo '```'
    head -n 12 <<< "$satirlar"
    echo '```'
  } >> "$cikti"
done
