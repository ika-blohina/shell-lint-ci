# shell-lint-ci

A local shell lint pass for a dotfiles tree that has to work on machines with
no package manager and no network. `bin/lint-shell` finds the shell files in
this repo, runs a parser check on each one, and calls shellcheck only when it
is already installed.

## Why it exists

The CI image here is minimal: bash, coreutils, and little else guaranteed.
Rather than pulling shellcheck in at runtime, the entry script treats it as
an optional second opinion and always keeps the syntax pass.

## What it does

- walks the configured paths and collects `*.sh`, `*.bash`, and executable
  files whose first line points at bash or sh
- runs `bash -n` or `sh -n` depending on that shebang
- drops anything matching an exclude fragment before checking
- runs `shellcheck -S <severity>` when the binary is on `PATH`
- exits 0 when clean, 1 when findings were reported, 2 on bad usage

## Usage

```sh
bin/lint-shell
bin/lint-shell --config config/lint.json
bin/lint-shell -q bin lib tests
```

## Configuration

`config/lint.json` holds three keys: `paths`, `exclude`, and
`shellcheck_severity`. Paths resolve against the repository root unless they
start with a slash.

## Caveats

- shellcheck results depend on the version installed locally
- the exclude list is a plain substring match, not a glob
- findings go to stderr so stdout stays usable in pipelines

## Tests

```sh
bash tests/run-tests.sh
```
