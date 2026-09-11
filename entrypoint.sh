#!/bin/bash
set -e

cd "${GITHUB_WORKSPACE}/${PKG_PATH}"

_repo_name="${GITHUB_REPOSITORY##*/}"
_pkg="${PKG_NAME:-${_repo_name#$REPO_PREFIX}}"
_dest="${DESTINATION:-ssh://aur@aur.archlinux.org/${_pkg}.git}"
_host=$(echo "$_dest" | sed -E 's#^[a-zA-Z0-9+.-]+://[^@/]*@?([^/:]+).*#\1#')

echo "::group::Set up SSH"
mkdir -p ~/.ssh
echo "$SSH_KEY" > ~/.ssh/aur
chmod 600 ~/.ssh/aur

if [ "$STRICT_HOST_CHECKING" = "true" ]; then
  _known_hosts=~/.ssh/known_hosts
  : > "$_known_hosts"
  while IFS= read -r _line; do
    case "$_line" in \#*|"") continue ;; esac
    _type=$(awk '{print $2}' <<< "$_line")
    _fp=$(ssh-keygen -lf /dev/stdin <<< "$_line" | awk '{print $2}')
    if grep -qF "$_fp" <<< "$KNOWN_FINGERPRINTS"; then
      echo "$_line" >> "$_known_hosts"
    else
      echo "::error::Unexpected SSH host key for ${_host}: ${_type} ${_fp}"
      exit 1
    fi
  done < <(ssh-keyscan -t rsa,ecdsa,ed25519 "$_host" 2>/dev/null)
  if [ ! -s "$_known_hosts" ]; then
    echo "::error::Failed to fetch any SSH host key for ${_host}"
    exit 1
  fi
  export GIT_SSH_COMMAND="ssh -i ~/.ssh/aur -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$_known_hosts"
else
  export GIT_SSH_COMMAND="ssh -i ~/.ssh/aur -o StrictHostKeyChecking=no"
fi
echo "::endgroup::"

echo "::group::Regenerate .SRCINFO"
chown -R builder .
su builder -c "makepkg --printsrcinfo" > .SRCINFO
echo "::endgroup::"

echo "::group::Push to AUR"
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
