#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_SCRIPT="${ROOT_DIR}/ssh-compat"
INSTALL_DIR="${HOME}/bin"
TARGET_SCRIPT="${INSTALL_DIR}/ssh-compat"
SHELL_RC="${HOME}/.zshrc"

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  COLOR_RESET=$'\033[0m'
  COLOR_GREEN=$'\033[32m'
  COLOR_BLUE=$'\033[34m'
  COLOR_CYAN=$'\033[36m'
else
  COLOR_RESET=""
  COLOR_GREEN=""
  COLOR_BLUE=""
  COLOR_CYAN=""
fi

print_ok() {
  printf '%b[ok]%b %s\n' "$COLOR_GREEN" "$COLOR_RESET" "$1"
}

print_note() {
  printf '%b[note]%b %s\n' "$COLOR_BLUE" "$COLOR_RESET" "$1"
}

print_use() {
  printf '%b[use]%b %s\n' "$COLOR_CYAN" "$COLOR_RESET" "$1"
}

if [[ ! -f "${SOURCE_SCRIPT}" ]]; then
  printf 'Source script not found: %s\n' "${SOURCE_SCRIPT}" >&2
  exit 1
fi

mkdir -p "${INSTALL_DIR}"
cp "${SOURCE_SCRIPT}" "${TARGET_SCRIPT}"
chmod +x "${TARGET_SCRIPT}"

path_line='export PATH="$HOME/bin:$PATH"'
if [[ -f "${SHELL_RC}" ]]; then
  if ! grep -Fqx "${path_line}" "${SHELL_RC}"; then
    printf '\n%s\n' "${path_line}" >> "${SHELL_RC}"
  fi
else
  printf '%s\n' "${path_line}" > "${SHELL_RC}"
fi

if [[ -e "${INSTALL_DIR}/ssh" ]]; then
  print_note "${INSTALL_DIR}/ssh already exists; install.sh did not create or modify it."
else
  print_ok "normal ssh unchanged"
fi

print_ok "installed ssh-compat -> ${TARGET_SCRIPT}"
print_note "reload shell if needed: source ${SHELL_RC}"
print_use "ssh-compat user@legacy-host"
