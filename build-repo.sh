#!/usr/bin/env bash
# build-repo.sh — يعيد بناء فهارس مستودع MARK OS (Packages / Packages.gz / Release)
#
# الاستخدام:
#   ./build-repo.sh
#
# بياخد أي ملف .deb موجود في جذر المستودع أو في pool/main/،
# وبيبني dists/stable/main/binary-amd64/Packages و Packages.gz و Release.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

SUITE="stable"
COMP="main"
ARCH="amd64"
POOL="pool/$COMP"
IDX="dists/$SUITE/$COMP/binary-$ARCH"

mkdir -p "$POOL" "$IDX"
: > .nojekyll   # يمنع GitHub Pages من تشغيل Jekyll على الملفات

# 1) أي .deb اتحط في الجذر بيتنقل لـ pool/main/
shopt -s nullglob
for f in "$ROOT"/*.deb; do
  base="$(basename "$f")"
  if [ -e "$POOL/$base" ]; then
    echo "  = $base موجود في pool/main بالفعل - مسحت النسخة المكررة من الجذر"
    rm -f "$f"
  else
    echo "  > نقل $base إلى pool/main/"
    mv "$f" "$POOL/$base"
  fi
done

# 2) فهرس Packages
if ! command -v dpkg-scanpackages >/dev/null 2>&1; then
  echo "خطأ: محتاج dpkg-dev (فيه dpkg-scanpackages). على دبيان/أوبونتو: sudo apt install dpkg-dev" >&2
  exit 1
fi

dpkg-scanpackages --multiversion "$POOL" /dev/null > "$IDX/Packages"
gzip -9c "$IDX/Packages" > "$IDX/Packages.gz"

# 3) ملف Release (بدون توقيع GPG - بنستخدم [trusted=yes] في سطر المستودع)
REL="dists/$SUITE/Release"
{
  echo "Origin: MARK OS"
  echo "Label: MARK OS"
  echo "Suite: $SUITE"
  echo "Codename: $SUITE"
  echo "Date: $(date -Ru)"
  echo "Architectures: $ARCH"
  echo "Components: $COMP"
  echo "Description: MARK OS updates (Mark, Sahm, MARK Store, MARK Guard)"
  for alg in MD5Sum SHA1 SHA256; do
    echo "$alg:"
    for f in Packages Packages.gz; do
      case "$alg" in
        MD5Sum) h=$(md5sum    "$IDX/$f" | cut -d' ' -f1) ;;
        SHA1)   h=$(sha1sum   "$IDX/$f" | cut -d' ' -f1) ;;
        SHA256) h=$(sha256sum "$IDX/$f" | cut -d' ' -f1) ;;
      esac
      printf " %s %s %s\n" "$h" "$(stat -c%s "$IDX/$f")" "$COMP/binary-$ARCH/$f"
    done
  done
} > "$REL"

n=$(grep -c '^Package: ' "$IDX/Packages" || true)
echo
echo "تم. الحزم في الفهرس: $n"
grep '^Package: \|^Version: ' "$IDX/Packages" | paste - - | sed 's/^/  /'
