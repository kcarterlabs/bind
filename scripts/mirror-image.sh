#!/usr/bin/env bash
# Copy the image CI pushed to ECR into the Forgejo registry too, so there is a
# copy on the LAN. Run from this machine: GitHub's runners can't reach Forgejo.
#
#   scripts/mirror-image.sh [tag]     # default: this checkout's code-<hash>
#
# Log in to Forgejo once (a token with write:package as the password):
#   docker login git.kcarterlabs.tech -u kenny
# The name, not the NAS's address: Forgejo sends every registry client to
# git.kcarterlabs.tech for its login token, whichever address it used.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

tag=${1:-$(scripts/image-tag.sh)}
src=${MIRROR_SRC:-856817629634.dkr.ecr.us-west-2.amazonaws.com/kcarterlabs/bind}
dst=${MIRROR_DST:-git.kcarterlabs.tech/kenny/bind}

if [[ $src == *.amazonaws.com/* ]]; then
  aws ecr get-login-password --region us-west-2 \
    | docker login --username AWS --password-stdin "${src%%/*}" >/dev/null
fi
docker pull --quiet "$src:$tag" >/dev/null
docker tag "$src:$tag" "$dst:$tag"
trap 'docker rmi "$dst:$tag" >/dev/null 2>&1 || true' EXIT
docker push --quiet "$dst:$tag" >/dev/null || {
  echo "push to $dst failed. Not logged in? docker login ${dst%%/*} -u kenny" >&2
  exit 1
}
echo "$dst:$tag is in the Forgejo registry"
