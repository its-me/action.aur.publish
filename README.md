# AUR Package Publish

Custom Action for publishing AUR packages.

## Purpose

Pushes the contents of an AUR package repository to its corresponding package repository on the AUR (`aur.archlinux.org`). It sets up SSH access with a provided key, verifies the destination's SSH host key against known fingerprints, regenerates `.SRCINFO` from `PKGBUILD` (so a stale or forgotten `.SRCINFO` in the source repo never reaches the AUR), then syncs, commits, and pushes, deriving the package name and commit message automatically when not given explicitly.

## How it works

1. **Resolve the target** — the package name is `package-name`, or the calling repository's name with `repo-prefix` stripped (`aur.telegram-rs` → `telegram-rs`). The destination is `destination`, or `ssh://aur@aur.archlinux.org/<package-name>.git`.
2. **Set up SSH** — writes `ssh-key` to a key file. With `strict-host-checking` enabled, it scans the destination host's keys and accepts only those whose fingerprint appears in `known-fingerprints`; if any scanned key doesn't match, or no key can be fetched, the run fails before anything is pushed.
3. **Regenerate `.SRCINFO`** — runs `makepkg --printsrcinfo` as the unprivileged `builder` user and overwrites `.SRCINFO`.
4. **Push** — clones the destination, copies the package directory into it with `rsync` (excluding `.github`, `.git`, `LICENSE` and `README.md`, which belong to the GitHub repo, not the AUR package), and commits with `commit-message`, or `update to <pkgver>-<pkgrel>` when that's empty. If nothing changed, it exits successfully without committing.

Files are copied but never deleted, so a file removed from the GitHub repo has to be removed from the AUR repo by hand.

The action runs in a Docker container based on [`ghcr.io/its-me/archlinux:builder`](https://github.com/its-me/image.archlinux), so it needs a Linux runner (e.g. `ubuntu-latest`).

## Usage

```yaml
on:
  workflow_dispatch:
    inputs:
      commit_message:
        description: Commit message (optional)
        required: false

jobs:
  publish:
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@v7

      - uses: its-me/action.aur.publish@v0
        with:
          path: release
          ssh-key: ${{ secrets.AUR_SSH_KEY }}
          commit-message: ${{ github.event.inputs.commit_message }}
```

The public half of `ssh-key` must be registered in the AUR account that maintains the package (*My Account → SSH Public Key*).

## Inputs

| Input | Required | Default | Description |
|---|---|---|---|
| `ssh-key` | **yes** | — | SSH private key with push access to the destination, normally the AUR account's key. Pass it from a secret. |
| `path` | no | `.` | Directory containing the `PKGBUILD` to publish, relative to the repository root. Only needs to be set when the `PKGBUILD` lives in a subdirectory, e.g. a repo hosting more than one package. |
| `package-name` | no | repository name minus `repo-prefix` | AUR package name. Set it when the repository name doesn't follow the `<repo-prefix><package-name>` pattern. |
| `repo-prefix` | no | `aur.` | Prefix stripped from the calling repository's name to derive the default package name. |
| `destination` | no | `ssh://aur@aur.archlinux.org/<package-name>.git` | Git remote URL to push to. Only needs to be set to publish somewhere other than the AUR, e.g. a test repository. |
| `strict-host-checking` | no | `true` | Verify the destination's SSH host key against `known-fingerprints` before pushing. When `false`, any host key is accepted. |
| `known-fingerprints` | no | AUR's published fingerprints | Expected SSH host key fingerprints (`SHA256:…`) for the destination host, one per line. The defaults are the ed25519, ecdsa and rsa fingerprints published at https://aur.archlinux.org/. When publishing to a `destination` other than the AUR, either set this to that host's fingerprints or set `strict-host-checking: false`. |
| `commit-message` | no | `update to <pkgver>-<pkgrel>` | Commit message for the AUR commit. An empty string falls back to the default, so it's safe to pass an optional `workflow_dispatch` input straight through. |
| `git-user-name` | no | `github-actions[bot]` | Git author name for the AUR commit. |
| `git-user-email` | no | `github-actions[bot]@users.noreply.github.com` | Git author email for the AUR commit. |

## Outputs

None.

## Permissions

The job only needs `contents: read`; pushing goes over SSH with `ssh-key`, not with the GitHub token.

## License

[MIT](LICENSE)
