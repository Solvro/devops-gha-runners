#!/bin/bash
set -xeuo pipefail

# fetch release
CURL_EXTRA=()
if [[ -f "/run/secrets/github-token" ]]
then
  CURL_EXTRA+=("-H" "Authorization: Bearer `cat /run/secrets/github-token`")
fi
curl --fail -o /tmp/release.json "${CURL_EXTRA[@]}" "https://api.github.com/repos/actions/runner/releases/tags/$RUNNER_VERSION"
jq '.assets | map(select(.name | startswith("actions-runner-linux-x64-")))[0] | {hash: .digest | ltrimstr("sha256:"), url: .browser_download_url}' /tmp/release.json > /tmp/asset.json
RUNNER_HASH="`jq -r '.hash' /tmp/asset.json`"
RUNNER_URL="`jq -r '.url' /tmp/asset.json`"

curl -Lo /tmp/runner.tar.gz "$RUNNER_URL"
echo "$RUNNER_HASH  /tmp/runner.tar.gz" | sha256sum -c

# extract
mkdir -p /opt/gha
cd /opt/gha
tar -xf /tmp/runner.tar.gz
cp /ctx/entrypoint.sh /entrypoint.sh
cp /ctx/pre_job.sh /pre_job.sh

# create user
groupadd -g 1000 runner
useradd -u 1000 -g 1000 -s /bin/bash -d /runner runner
mkdir /runner
chown runner:runner /runner
chown -R runner:runner /opt/gha
echo "runner ALL=(ALL:ALL) NOPASSWD: ALL" > /etc/sudoers.d/runner
