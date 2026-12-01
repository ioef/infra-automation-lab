#!/usr/bin/env bash
set -euo pipefail

readonly ubuntu_release=resolute
readonly docker_index_url=https://download.docker.com/linux/ubuntu/dists/resolute/stable/binary-amd64/Packages.gz
docker_index=$(mktemp)
trap 'rm -f "$docker_index"' EXIT

for package in ca-certificates curl git python3-debian; do
  version=$(curl -fsSL "https://packages.ubuntu.com/$ubuntu_release/$package" |
    awk -F '[()]' '/<h1>Package:/ { split($2, parts, " "); print parts[1] }')
  printf '%-24s %s\n' "$package" "$version"
done

curl -fsSL "$docker_index_url" | gzip -dc > "$docker_index"

for package in docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin; do
  version=$(awk -v package="$package" '
    BEGIN { RS = ""; FS = "\n" }
    {
      name = version = ""
      for (i = 1; i <= NF; i++) {
        if (substr($i, 1, 9) == "Package: ") name = substr($i, 10)
        if (substr($i, 1, 9) == "Version: ") version = substr($i, 10)
      }
      if (name == package) print version
    }' "$docker_index" | sort -V | tail -n 1)
  printf '%-24s %s\n' "$package" "$version"
done
