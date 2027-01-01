cat <<'EOF' > ~/build_rfastfetch.sh
#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

# --- ตั้งค่าตรงนี้ ---
REPO="https://github.com/fastfetch-cli/fastfetch.git"
NAME="fastfetch"
ALIAS_NAME="rfastfetch"
TMP_STAGE="/sdcard/${NAME}.tmp"
DEST="/data/local/tmp/${NAME}"
BIN_WRAPPER="$PREFIX/bin/${ALIAS_NAME}"

# --- [0/7] หา path ของ rish ให้เจอก่อน (ถ้าไม่เจอหยุดทันที!) ---
RISH="$(command -v rish || find "$HOME" "$PREFIX/bin" -maxdepth 3 -name rish -type f 2>/dev/null | head -n 1 || true)"
if [[ -z "${RISH}" || ! -f "${RISH}" ]]; then
  echo "ERROR: หาไฟล์ rish ไม่เจอ! ลองเช็กว่าเก็บ rish ไว้ที่ไหนแล้วส่ง path มาได้นะ"
  exit 1
fi
chmod +x "$RISH" 2>/dev/null || true
echo "=== [0/7] เจอ rish ที่: ${RISH} ==="

echo "=== [1/7] เข้า Alpine PRoot, ติดตั้งเครื่องมือ, โคลน และคอมไพล์แบบ static ==="
proot-distro login alpine -- bash -lc "
  set -euo pipefail
  apk update
  apk add --no-cache git cmake make gcc g++ musl-dev linux-headers file
  cd ~
  rm -rf '${NAME}'
  git clone --depth=1 '${REPO}' '${NAME}'
  cd '${NAME}'
  mkdir -p build && cd build
  cmake .. -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_EXE_LINKER_FLAGS='-static'
  make -j\$(nproc) '${NAME}'
  echo '--- เช็กชนิดไฟล์ ---'
  file './${NAME}' | grep -E 'static|static-pie'
  echo '--- ก๊อปออกมาพักที่ ${TMP_STAGE} ---'
  cp './${NAME}' '${TMP_STAGE}'
"

echo "=== [2/7] เช็กไฟล์พักใน Termux ==="
ls -lh "$TMP_STAGE"

echo "=== [3/7] ยัดไฟล์เข้า /data/local/tmp/ ผ่าน rish และเปิดสิทธิ์รัน ==="
"$RISH" -c "cp '${TMP_STAGE}' '${DEST}' && chmod 755 '${DEST}' && ls -la '${DEST}'"

echo "=== [4/7] ลบไฟล์พักชั่วคราว ==="
rm -f "$TMP_STAGE"

echo "=== [5/7] เทสต์รันผ่าน rish ==="
"$RISH" -c "'${DEST}'"

echo "=== [6/7] สร้างคำสั่งลัดแบบ executable ใน \$PREFIX/bin/${ALIAS_NAME} ==="
cat <<WRAP > "$BIN_WRAPPER"
#!/data/data/com.termux/files/usr/bin/bash
exec "${RISH}" -c "${DEST} \$*"
WRAP
chmod 755 "$BIN_WRAPPER"

echo "=== [7/7] สำเร็จ! ลองเรียกใช้ด้วยคำสั่ง: ${ALIAS_NAME} ==="
EOF
chmod +x ~/build_rfastfetch.sh
