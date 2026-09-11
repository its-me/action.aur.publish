# AUR Publish

Custom Action for publishing AUR packages.

## Purpose

Pushes the contents of an AUR package repository to its corresponding package repository on the AUR (`aur.archlinux.org`). It sets up SSH access with a provided key, verifies the destination's SSH host key against known fingerprints, regenerates `.SRCINFO` from `PKGBUILD` (so a stale or forgotten `.SRCINFO` in the source repo never reaches the AUR), then syncs, commits, and pushes, deriving the package name and commit message automatically when not given explicitly.

## Usage

```yaml
- uses: its-me/action.aur.publish@v0
  with:
    path: release
    ssh-key: ${{ secrets.AUR_SSH_KEY }}
    commit-message: ${{ github.event.inputs.commit_message }}
```

`path` defaults to `.` and only needs to be set when the `PKGBUILD` lives in a subdirectory, e.g. a repo hosting more than one package.

`package-name` defaults to the calling repository's name with `repo-prefix` (default `aur.`) stripped, e.g. `aur.telegram-rs` resolves to `telegram-rs`.

`destination` defaults to the AUR SSH URL for the resolved package name (`ssh://aur@aur.archlinux.org/<package-name>.git`) and only needs to be set to publish somewhere else, e.g. a fake remote for local testing.

`strict-host-checking` (default `true`) scans the destination host's real SSH key and rejects it unless its fingerprint matches one listed in `known-fingerprints`, which defaults to the fingerprints published at https://aur.archlinux.org/. When publishing to a `destination` other than the real AUR, either set `known-fingerprints` to that host's fingerprints or set `strict-host-checking: false`.

## License

[MIT](LICENSE)
