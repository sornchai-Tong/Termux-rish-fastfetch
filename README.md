# Termux rish Static Builder

Build `static-pie` Linux binaries (`fastfetch`, `htop`, `btop`) inside Termux `proot-distro` (Alpine Linux), deploy them to `/data/local/tmp/`, and create ready-to-use wrapper commands (`rfastfetch`, `rhtop`, `rbtop`) for **Shizuku (`rish`)**.

## Why?
In non-rooted Android devices, `rish` runs under the `shell` (UID 2000) context, which is restricted by SELinux from executing binaries inside Termux's private directory (`/data/data/com.termux/...`). Compiling static binaries in Alpine (`musl`) and moving them to `/data/local/tmp/` lets you run system monitoring tools with `shell` permissions seamlessly.

## Requirements
- **Termux** (from F-Droid / GitHub)
- **Shizuku** configured with working `rish`
- `proot-distro` with **Alpine Linux** installed:
  ```bash
  pkg install proot-distro
  proot-distro install alpine
