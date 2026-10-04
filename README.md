# profile-sync

Profile Sync is a small whitelist-driven copier for shell profiles and related dotfiles. It reads a TOML configuration, resolves each declared path relative to a source root, and copies the result into a destination root. The design assumes a trusted local filesystem and avoids network access.

## Quick start

Run from a checkout:

```sh
./bin/dotsync --root "$HOME" --dest /mnt/usb/profile --config config/dotsync.toml
```

The command reports each path as it is processed:

```text
copied .bashrc
copied .profile
copied .gitconfig
copied .config/dotsync/settings.toml
```

A dry run prints the same path decisions without creating the destination:

```sh
./bin/dotsync --root "$HOME" --dest /mnt/usb/profile --dry-run
```

## Configuration model

The configuration file has two sections. `[include]` lists paths that are candidates for copying. `[exclude]` lists path patterns that are skipped even when an include entry matches.

```toml
[include]
paths = [".bashrc", ".profile", ".gitconfig", ".config/dotsync/settings.toml"]

[exclude]
paths = ["*.swp", ".config/dotsync/cache"]
```

Paths are relative to `--root` and are copied to the same relative location under `--dest`. Exclude matching is exact against the declared relative path, with shell glob support through `case`. A missing include path is reported on standard error and makes the command exit with status 1 after processing the remaining entries.

## Options

| Option | Meaning |
| --- | --- |
| `--root DIR` | Source root; defaults to `$HOME`. |
| `--dest DIR` | Destination root; required for a sync. |
| `--config FILE` | TOML file; defaults to `config/dotsync.toml`. |
| `--dry-run` | Print intended copies without writing. |
| `--list` | Print include paths and exit. |
| `--help` | Print usage and exit. |

Exit status is 0 when all declared paths are handled, 1 when at least one include path is missing, and 2 for argument or configuration errors.

## Project layout

- `bin/dotsync` parses arguments and dispatches to the library.
- `lib/dotsync_core.sh` implements TOML array extraction, exclusion checks, and copying.
- `config/dotsync.toml` is the default whitelist.
- `tests/run.sh` exercises copy, skip, dry-run, and list behavior.
- `docs/design.md` records the intended invariants and failure modes.

## Development

Run the test script from the repository root:

```sh
./tests/run.sh
```

The implementation uses Bash built-ins plus `cp`, `mkdir`, `tar`, `dirname`, and standard text utilities. It does not install packages or contact remote hosts.
