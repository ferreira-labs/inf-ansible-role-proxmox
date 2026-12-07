# Contributing

Delivered once by shr-foundation: this repository owns this file and can extend it.

## Set up

```bash
make setup          # tools from .tool-versions (mise) and the project dependencies
pre-commit install  # the same hooks the pull request runs
```

`make help` lists every target. Repository-specific targets live in `Makefile.local`.

## Change something

1. Open or pick an issue, then branch from `main`.
2. Commit with [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `chore:`).
   The release pull request and the changelog are built from them.
3. Run `make check` before pushing.
4. Open a pull request that closes the issue (`Closes #N`). Every check must pass and a person merges it.

## Shared files

Files that start with "Managed by shr-foundation" come from
[shr-foundation](https://github.com/ferreira-labs/shr-foundation). Change them there; a local edit is overwritten by
the next sync.
