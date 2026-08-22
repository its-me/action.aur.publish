#!/bin/bash
set -e

cd "${GITHUB_WORKSPACE}/${PKG_PATH}"

echo "::group::Set up SSH"
mkdir -p ~/.ssh
echo "$SSH_KEY" > ~/.ssh/aur
chmod 600 ~/.ssh/aur
export GIT_SSH_COMMAND="ssh -i ~/.ssh/aur -o StrictHostKeyChecking=no"
echo "::endgroup::"

echo "::group::Regenerate .SRCINFO"
chown -R builder .
su builder -c "makepkg --printsrcinfo" > .SRCINFO
echo "::endgroup::"

echo "::group::Push to AUR"
_repo_name="${GITHUB_REPOSITORY##*/}"
_pkg="${PKG_NAME:-${_repo_name#aur.}}"
_dest="${DESTINATION:-ssh://aur@aur.archlinux.org/${_pkg}.git}"
git config --global user.name "$GIT_USER_NAME"
git config --global user.email "$GIT_USER_EMAIL"
git clone "$_dest" ~/aur
rsync -rv --exclude='.github' --exclude='.git' --exclude='LICENSE' --exclude='README.md' . ~/aur/
cd ~/aur
git add .
if git diff --staged --quiet; then
  echo "AUR is already up to date"
  echo "::endgroup::"
  exit 0
fi
_ver=$(grep '^pkgver=' PKGBUILD | cut -d= -f2)
_rel=$(grep '^pkgrel=' PKGBUILD | cut -d= -f2)
git commit -m "${COMMIT_MSG:-update to ${_ver}-${_rel}}"
git push
echo "::endgroup::"
