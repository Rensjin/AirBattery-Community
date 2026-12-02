#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

tag="${1:?Usage: bash scripts/package-release.sh vVERSION-community [blur|standard]}"
mode="${2:-blur}"
if [[ ! "$tag" =~ ^v([0-9]+\.[0-9]+\.[0-9]+)-community$ ]]; then
    echo "Expected a tag such as v1.7.10-community." >&2
    exit 1
fi
version="${BASH_REMATCH[1]}"
if [[ "$(git rev-parse "$tag^{commit}")" != "$(git rev-parse HEAD)" || -n "$(git status --porcelain)" ]]; then
    echo "Check out the release tag in a clean working tree first." >&2
    exit 1
fi

major="${version%%.*}"
remainder="${version#*.}"
minor="${remainder%%.*}"
patch="${remainder#*.}"
build_number="$((10#$major * 1000000 + 10#$minor * 1000 + 10#$patch))"
AIRBATTERY_VERSION="$version" AIRBATTERY_BUILD_NUMBER="$build_number" \
    AIRBATTERY_WIDGET_MODE="$mode" bash scripts/build-blur-experiment.sh

release="build/releases/$tag/$mode"
mkdir -p "$release"
stage="$(mktemp -d "${TMPDIR:-/tmp}/AirBattery-release.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
name="AirBattery-$version"
if [[ "$mode" == standard ]]; then name="$name-standard"; fi
cp "build/AirBattery-$version-$mode.zip" "$stage/$name.zip"
mkdir "$stage/image"
ditto -x -k "$stage/$name.zip" "$stage/image"
codesign --verify --deep --strict "$stage/image/AirBattery.app"
ln -s /Applications "$stage/image/Applications"
COPYFILE_DISABLE=1 tar -czf "$stage/$name.tar.gz" -C "$stage/image" AirBattery.app
hdiutil create -volname "$name" -srcfolder "$stage/image" -format UDZO "$stage/$name.dmg"
hdiutil verify "$stage/$name.dmg"
git archive --format=zip --prefix="AirBattery-$version/" --output="$stage/$name-source.zip" "$tag"
(
    cd "$stage"
    shasum -a 256 "$name.dmg" "$name.zip" "$name.tar.gz" "$name-source.zip" > SHA256SUMS.txt
    shasum -a 256 -c SHA256SUMS.txt
)
if [[ "$mode" == blur ]]; then
    python3 - "$tag" "$version" "$stage" <<'PYTHON'
from pathlib import Path
import re
import shutil
import sys

tag, version, staging = sys.argv[1:]
stage = Path(staging)
site = stage / "site"
shutil.copytree("site", site)
page = site / "index.html"
html = page.read_text()
repo = "https://github.com/Rensjin/AirBattery-Community"
base = f"{repo}/releases/download/{tag}/"
download_pattern = re.escape(repo) + r'/releases/download/[^/]+/(AirBattery-\d+\.\d+\.\d+\.(dmg|tar\.gz|zip)|[^"\s]+\.txt)'
html = re.sub(download_pattern, lambda m: base + (
    f"AirBattery-{version}.{m[2]}" if m[2] else "SHA256SUMS.txt"), html)
html = re.sub(r"https://github.com/Rensjin/AirBattery-Community/archive/refs/tags/[^\"\s]+", f"{base}AirBattery-{version}-source.zip", html)
html = re.sub(r"(下载 |<span>)(\d+\.\d+\.\d+)", lambda m: m[1] + version, html)
html = re.sub(r"下载 \d+\.\d+\.\d+ 及对应源码", f"下载 {version} 及对应源码", html)
for suffix in ("dmg", "zip", "tar.gz"):
    filename = f"AirBattery-{version}.{suffix}"
    size = (stage / filename).stat().st_size / 1024**2
    html, count = re.subn(
        r'(href="' + re.escape(base + filename) + r'"[^>]*>.*?)[0-9.]+ MB',
        lambda match: f"{match[1]}{size:.1f} MB", html, count=1, flags=re.S)
    if count != 1:
        raise SystemExit(f"Download link or size missing: {filename}")
page.write_text(html)
PYTHON
    mkdir -p "$release/site"
    cp -R "$stage/site/." "$release/site/"
fi
mv "$stage/$name.dmg" "$stage/$name.zip" "$stage/$name.tar.gz" "$stage/$name-source.zip" "$stage/SHA256SUMS.txt" "$release/"
printf 'Release tag: %s\nDownload base: https://github.com/Rensjin/AirBattery-Community/releases/download/%s/\n' "$tag" "$tag" > "$release/release-links.txt"
echo "Release files: $release"
