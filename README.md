# ssh-compat

Retry legacy SSH servers without replacing normal `ssh`.

Created by SeanCedric.

Repo: [SeanCedric/SSHCompat](https://github.com/SeanCedric/SSHCompat)

## Install

```bash
bash install.sh
```

This installs `ssh-compat` to `~/bin/ssh-compat`.
It does not replace your normal `ssh`.

## Use

Try normal SSH first:

```bash
ssh user@host
```

If you get a negotiation error, retry with:

```bash
ssh-compat user@host
```

`ssh-compat`:
- retries when `ssh` fails on old key exchange or host key algorithms
- uses the server's offered algorithms automatically
- can save the working fix to `~/.ssh/config`

Non-SSH errors are passed through unchanged.

## Test

```bash
bash test/test_ssh_compat.sh
```

## Help

```bash
ssh-compat --help
```
