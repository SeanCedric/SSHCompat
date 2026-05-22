# Testing

This folder is only for development and verification of `ssh-compat`.

You do not need anything in this folder for normal day-to-day use of:

```bash
ssh-compat user@legacy-host
```

## What is in here

- `test_ssh_compat.sh`: a Bash test script that simulates different `ssh` failure modes and checks that `ssh-compat` retries only when it should.

## What gets tested

- legacy key exchange negotiation failures
- legacy host key algorithm failures
- combined legacy algorithm failures
- normal non-negotiation failures that must not trigger a retry

## Run the tests

```bash
bash test/test_ssh_compat.sh
```

If everything is working, it prints:

```text
All tests passed.
```
