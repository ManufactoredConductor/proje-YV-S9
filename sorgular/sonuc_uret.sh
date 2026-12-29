#!/usr/bin/env bash
# Her sorguyu çalıştırır, ilk 10 satırını docs/sorgu_sonuclari.md dosyasına yazar.
# Kullanım (Git Bash): PGHOST=localhost PGUSER=postgres bash sorgular/sonuc_uret.sh spor_salonu
set -euo pipefail
cd "$(dirname "$0")/.."
export PGCLIENTENCODING=UTF8 PGTZ=Europe/Istanbul
cikti=docs/sorgu_sonuclari.md
{
  echo "# Ç7 · Sorgu sonuçları"
  echo
  echo "Bu dosyayı \`sorgular/sonuc_uret.sh\` üretir, elle düzenlenmez. Her sorgunun ilk 10 satırı gösterilir."
} > "$cikti"
for f in sorgular/Q*.sql; do
  satirlar=$(psql -X -q -v ON_ERROR_STOP=1 -P footer=off -P null='(null)' -d "$1" -f "$f" | sed '/^$/d')
  toplam=$(( $(wc -l <<< "$satirlar") - 2 ))
  {
    echo
    echo "## $(sed -n '1s/^-- \(Q[0-9]*\) İş sorusu: /\1 · /p' "$f")"
    echo
    sed -n '2,3s/^-- /- /p' "$f"
    echo "- Sorgu: \`$f\` · toplam $toplam satır"
    echo
    echo '```'
    head -n 12 <<< "$satirlar"
    echo '```'
  } >> "$cikti"
done
