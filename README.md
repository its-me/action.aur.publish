# AUR Publish

Custom Action for publishing AUR packages.

## Purpose

Pushes the contents of an AUR package repository to its corresponding package repository on the AUR (`aur.archlinux.org`). It sets up SSH access with a provided key, then syncs, commits, and pushes the `PKGBUILD` and related files, deriving the package name and commit message automatically when not given explicitly.

## Usage

```yaml
- uses: its-me/action.aur.publish@v0
  with:
    ssh-key: ${{ secrets.AUR_SSH_KEY }}
    commit-message: ${{ github.event.inputs.commit_message }}
```

## License

[MIT](LICENSE)
