# Pin the warden home-assistant OCI image to the newest monthly (YYYY.M) tag on ghcr.io.
# Run from the repo: nix run .#update-home-assistant

set -euo pipefail

image=ghcr.io/home-assistant/home-assistant
module="$(git rev-parse --show-toplevel)/modules/hosts/warden/services/home-assistant.nix"

registry="https://${image%%/*}"
token=$(curl -fsS "$registry/token?scope=repository:${image#*/}:pull&service=${image%%/*}" | jq -r '.token // .access_token')

# tags are paginated 1000 at a time and the newest sit on the last page, so follow Link
headers=$(mktemp)
trap 'rm -f "$headers"' EXIT
tags=""
url="$registry/v2/${image#*/}/tags/list?n=1000"
while [[ -n $url ]]; do
  tags+=$(curl -fsS -D "$headers" -H "Authorization: Bearer $token" "$url" | jq -r '.tags[]')$'\n'
  url=$(sed -nE "s|^[Ll]ink: <([^>]+)>; rel=\"next\".*|$registry\1|p" "$headers")
done

latest=$(grep -E '^[0-9]{4}\.[0-9]+$' <<<"$tags" | sort -V | tail -n1)
current=$(sed -nE "s|.*${image}:([^\"]+)\".*|\1|p" "$module")
[[ -n $current ]] || {
  echo "no ${image} tag found in $module" >&2
  exit 1
}

sed -i -E "s|(${image}:)[^\"]+|\1$latest|" "$module"
echo "$module: $current -> $latest" >&2
echo "$latest"
