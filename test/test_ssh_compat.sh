#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT_PATH="${ROOT_DIR}/ssh-compat"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

pass_count=0

assert_contains() {
  local haystack="$1"
  local needle="$2"
  local label="$3"

  if [[ "$haystack" != *"$needle"* ]]; then
    printf 'FAIL: %s\nExpected to find: %s\nActual output:\n%s\n' "$label" "$needle" "$haystack" >&2
    exit 1
  fi
}

assert_equals() {
  local actual="$1"
  local expected="$2"
  local label="$3"

  if [[ "$actual" != "$expected" ]]; then
    printf 'FAIL: %s\nExpected: %s\nActual: %s\n' "$label" "$expected" "$actual" >&2
    exit 1
  fi
}

run_case() {
  local name="$1"
  local mock_script="$2"
  local expected_status="$3"
  shift 3

  local mock_path="${TMP_DIR}/${name}_mock_ssh.sh"
  local stdout_file="${TMP_DIR}/${name}.stdout"
  local stderr_file="${TMP_DIR}/${name}.stderr"

  printf '%s\n' "$mock_script" > "$mock_path"
  chmod +x "$mock_path"

  set +e
  SSH_COMPAT_REAL_SSH="$mock_path" SSH_COMPAT_STATE_DIR="$TMP_DIR" \
    "$SCRIPT_PATH" "$@" >"$stdout_file" 2>"$stderr_file"
  local status=$?
  set -e

  assert_equals "$status" "$expected_status" "${name} exit status"

  CASE_STDOUT="$(cat "$stdout_file")"
  CASE_STDERR="$(cat "$stderr_file")"
}

run_case "kex_retry" '#!/usr/bin/env bash
set -euo pipefail
state_dir="${SSH_COMPAT_STATE_DIR}"
count_file="${state_dir}/kex_retry.count"
count=0
if [[ -f "${count_file}" ]]; then
  count="$(cat "${count_file}")"
fi
count=$((count + 1))
printf "%s" "${count}" > "${count_file}"
if [[ "${count}" -eq 1 ]]; then
  printf "Unable to negotiate with legacy.example port 22: no matching key exchange method found. Their offer: diffie-hellman-group1-sha1,diffie-hellman-group14-sha1\n" >&2
  exit 255
fi
for arg in "$@"; do
  if [[ "$arg" == "-oKexAlgorithms=+diffie-hellman-group1-sha1,diffie-hellman-group14-sha1" ]]; then
    printf "connected\n"
    exit 0
  fi
done
printf "missing compatibility flag\n" >&2
exit 9' 0 user@legacy.example

assert_contains "$CASE_STDOUT" "connected" "kex retry stdout"
assert_contains "$CASE_STDERR" "[ssh-compat] trying older kex..." "kex retry message"

run_case "hostkey_retry" '#!/usr/bin/env bash
set -euo pipefail
state_dir="${SSH_COMPAT_STATE_DIR}"
count_file="${state_dir}/hostkey_retry.count"
count=0
if [[ -f "${count_file}" ]]; then
  count="$(cat "${count_file}")"
fi
count=$((count + 1))
printf "%s" "${count}" > "${count_file}"
if [[ "${count}" -eq 1 ]]; then
  printf "Unable to negotiate with legacy.example port 22: no matching host key type found. Their offer: ssh-rsa,ssh-dss\n" >&2
  exit 255
fi
for arg in "$@"; do
  if [[ "$arg" == "-oHostKeyAlgorithms=+ssh-rsa,ssh-dss" ]]; then
    printf "connected-hostkey\n"
    exit 0
  fi
done
printf "missing host key flag\n" >&2
exit 9' 0 legacy.example

assert_contains "$CASE_STDOUT" "connected-hostkey" "hostkey retry stdout"

run_case "non_ssh_error" '#!/usr/bin/env bash
printf "ssh: Could not resolve hostname missing.example: Name or service not known\n" >&2
exit 255' 255 missing.example

assert_contains "$CASE_STDERR" "Could not resolve hostname" "non-ssh error passthrough"
if [[ "$CASE_STDERR" == *"[ssh-compat] trying "* ]]; then
  printf 'FAIL: non_ssh_error retried unexpectedly\n' >&2
  exit 1
fi

run_case "combined_retry" '#!/usr/bin/env bash
set -euo pipefail
state_dir="${SSH_COMPAT_STATE_DIR}"
count_file="${state_dir}/combined_retry.count"
count=0
if [[ -f "${count_file}" ]]; then
  count="$(cat "${count_file}")"
fi
count=$((count + 1))
printf "%s" "${count}" > "${count_file}"
if [[ "${count}" -eq 1 ]]; then
  printf "Unable to negotiate with legacy.example port 22: no matching key exchange method found. Their offer: diffie-hellman-group1-sha1\n" >&2
  printf "Unable to negotiate with legacy.example port 22: no matching host key type found. Their offer: ssh-rsa\n" >&2
  exit 255
fi
has_kex=0
has_hostkey=0
for arg in "$@"; do
  [[ "$arg" == "-oKexAlgorithms=+diffie-hellman-group1-sha1" ]] && has_kex=1
  [[ "$arg" == "-oHostKeyAlgorithms=+ssh-rsa" ]] && has_hostkey=1
done
if [[ "${has_kex}" -eq 1 && "${has_hostkey}" -eq 1 ]]; then
  printf "connected-both\n"
  exit 0
fi
printf "missing combined flags\n" >&2
exit 9' 0 legacy.example

assert_contains "$CASE_STDOUT" "connected-both" "combined retry stdout"

run_case "staged_retry" '#!/usr/bin/env bash
set -euo pipefail
state_dir="${SSH_COMPAT_STATE_DIR}"
count_file="${state_dir}/staged_retry.count"
count=0
if [[ -f "${count_file}" ]]; then
  count="$(cat "${count_file}")"
fi
count=$((count + 1))
printf "%s" "${count}" > "${count_file}"
if [[ "${count}" -eq 1 ]]; then
  printf "Unable to negotiate with legacy.example port 22: no matching key exchange method found. Their offer: diffie-hellman-group14-sha1,diffie-hellman-group1-sha1\n" >&2
  exit 255
fi
if [[ "${count}" -eq 2 ]]; then
  has_kex=0
  for arg in "$@"; do
    [[ "$arg" == "-oKexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1" ]] && has_kex=1
  done
  if [[ "${has_kex}" -ne 1 ]]; then
    printf "missing staged kex flag\n" >&2
    exit 9
  fi
  printf "Unable to negotiate with legacy.example port 22: no matching host key type found. Their offer: ssh-rsa\n" >&2
  exit 255
fi
has_kex=0
has_hostkey=0
for arg in "$@"; do
  [[ "$arg" == "-oKexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1" ]] && has_kex=1
  [[ "$arg" == "-oHostKeyAlgorithms=+ssh-rsa" ]] && has_hostkey=1
done
if [[ "${has_kex}" -eq 1 && "${has_hostkey}" -eq 1 ]]; then
  printf "connected-staged\n"
  exit 0
fi
printf "missing staged combined flags\n" >&2
exit 9' 0 legacy.example

assert_contains "$CASE_STDOUT" "connected-staged" "staged retry stdout"

printf 'All tests passed.\n'
