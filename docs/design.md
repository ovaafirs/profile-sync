# Design notes

## Purpose

Profile Sync is a local copier for a declared subset of dotfiles. It is intended for moving a shell profile between machines through a mounted directory or removable medium. The tool does not resolve remote sources and does not install packages.

## Invariants

- Every copied path is declared under `[include]` in the configuration.
- Every path is interpreted relative to the source root.
- The destination preserves the relative directory structure.
- Exclude patterns are checked against the declared relative path before copying.
- A dry run reports decisions without creating the destination.

## Configuration parsing

The parser reads one-line TOML arrays for the `paths` key in the `include` and `exclude` sections. It strips surrounding whitespace and quotes from each array item. This keeps the implementation small enough for shell review while covering the profile-whitelist use case.

## Failure modes

A missing include path is reported and causes exit status 1 after the remaining entries are processed. Argument errors and unreadable configuration files use exit status 2. Copy failures use the exit status of the underlying file utility because the caller runs with `set -e`.

## Testing

The test script builds a temporary source tree, checks file and directory copies, verifies exclusion and dry-run behavior, and confirms that missing paths produce the documented status. Tests use only Bash, coreutils, and the entry point itself.
