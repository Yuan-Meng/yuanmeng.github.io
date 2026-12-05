#!/usr/bin/env bash
# Downloads the latest Hugo site from Yuan-Meng/yuan-meng.github.io (branch main)
# and builds it into site/public. Usage: scripts/netlify-build.sh <base-url> [extra hugo flags]
set -euo pipefail

base_url="${1:?usage: $0 <base-url> [hugo flags]}"
shift
base_url="${base_url%/}/"

# Install Hugo extended if the build image doesn't provide it.
hugo_version="${HUGO_VERSION:-0.138.0}"
if ! command -v hugo >/dev/null 2>&1 || ! hugo version | grep -q "v${hugo_version}"; then
  hugo_dir="${PWD}/.hugo-bin"
  if [[ ! -x "${hugo_dir}/hugo" ]]; then
    mkdir -p "${hugo_dir}"
    curl -sfL "https://github.com/gohugoio/hugo/releases/download/v${hugo_version}/hugo_extended_${hugo_version}_linux-amd64.tar.gz" \
      | tar -xz -C "${hugo_dir}" hugo
  fi
  export PATH="${hugo_dir}:${PATH}"
fi
hugo version

rm -rf site
mkdir -p site
curl -sfL "https://codeload.github.com/Yuan-Meng/yuan-meng.github.io/tar.gz/refs/heads/main" \
  | tar -xz -C site --strip-components=1

cd site
npm ci
# The download has no git history, so git info stays off.
HUGO_ENV=production HUGO_ENABLEGITINFO=false \
  hugo --gc --minify --baseURL "${base_url}" --destination public_netlify "$@"

# Posts link to each other with absolute https://www.yuan-meng.com/ URLs.
# Point them at this deployment so links work on preview URLs too.
export BASE_URL="${base_url}"
find public_netlify -type f \( -name '*.html' -o -name '*.xml' -o -name '*.json' \) \
  -exec perl -pi -e 's{https?://(?:www\.)?yuan-meng\.com/}{$ENV{BASE_URL}}g' {} +
