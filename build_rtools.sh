cat <<'EOF' > ~/build_rtools.sh
#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

# --- [0] หา path ของ rish ให้เจอก่อน ---
RISH="$(command -v rish || find "$HOME" "$PREFIX/bin" -maxdepth 3 -name rish -type f 2>/dev/null | head -n 1 || true)"
if [[ -z "${RISH}" || ! -f "${RISH}" ]]; then
  echo "ERROR: หาไฟล์ rish ไม่เจอ!"
  exit 1
fi
chmod +x "$RISH" 2>/dev/null || true
echo "=== เจอ rish ที่: ${RISH} ==="

# ฟังก์ชันช่วยย้ายไฟล์ -> เปิดสิทธิ์ -> เทสต์ -> สร้าง wrapper
deploy_tool() {
  local NAME="$1"
  local ALIAS_NAME="r${NAME}"
  local TMP_STAGE="/sdcard/${NAME}.tmp"
  local DEST="/data/local/tmp/${NAME}"
  local BIN_WRAPPER="$PREFIX/bin/${ALIAS_NAME}"

  echo "=== [${NAME}] ย้ายเข้า /data/local/tmp/ ผ่าน rish ==="
  ls -lh "$TMP_STAGE"
  "$RISH" -c "cp '${TMP_STAGE}' '${DEST}' && chmod 755 '${DEST}' && ls -la '${DEST}'"
  rm -f "$TMP_STAGE"

  echo "=== [${NAME}] สร้างคำสั่งลัด: ${ALIAS_NAME} ==="
  cat <<WRAP > "$BIN_WRAPPER"
#!/data/data/com.termux/files/usr/bin/bash
exec "${RISH}" -c "${DEST} \$*"
WRAP
  chmod 755 "$BIN_WRAPPER"
  echo "=== [${NAME}] พร้อมใช้งาน! เรียกด้วย: ${ALIAS_NAME} ==="
}

build_in_alpine() {
  local TARGET="$1"
  echo "=== [${TARGET}] เริ่มคอมไพล์แบบ static ใน Alpine PRoot ==="
  proot-distro login alpine -- bash -lc "
    set -euo pipefail
    apk update
    apk add --no-cache git make gcc g++ musl-dev linux-headers file bash

    case '${TARGET}' in
      fastfetch)
        apk add --no-cache cmake
        cd ~ && rm -rf fastfetch
        git clone --depth=1 https://github.com/fastfetch-cli/fastfetch.git
        cd fastfetch && mkdir -p build && cd build
        cmake .. -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_EXE_LINKER_FLAGS='-static'
        make -j\$(nproc) fastfetch
        file ./fastfetch | grep -E 'static|static-pie'
        cp ./fastfetch /sdcard/fastfetch.tmp
        ;;
      htop)
        apk add --no-cache autoconf automake libtool pkgconf ncurses-dev ncurses-static
        cd ~ && rm -rf htop
        git clone --depth=1 https://github.com/htop-dev/htop.git
        cd htop
        ./autogen.sh
        ./configure LDFLAGS='-static' --disable-unicode
        make -j\$(nproc)
        file ./htop | grep -E 'static|static-pie'
        cp ./htop /sdcard/htop.tmp
        ;;
      btop)
        cd ~ && rm -rf btop
        git clone --depth=1 https://github.com/aristocratos/btop.git
        cd btop
        make -j\$(nproc) STATIC=true
        file ./bin/btop | grep -E 'static|static-pie'
        cp ./bin/btop /sdcard/btop.tmp
        ;;
      *)
        echo 'ERROR: ไม่รู้จักตัวเลือก ${TARGET}'
        exit 1
        ;;
    esac
  "
}

TARGET="${1:-all}"
if [[ "$TARGET" == "all" ]]; then
  for t in fastfetch htop btop; do
    build_in_alpine "$t"
    deploy_tool "$t"
  done
else
  build_in_alpine "$TARGET"
  deploy_tool "$TARGET"
fi
EOF
chmod +x ~/build_rtools.sh
