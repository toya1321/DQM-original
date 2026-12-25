#!/usr/bin/env bash
set -euo pipefail

project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
build_dir=$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/kirieda-ios.XXXXXX")
trap 'rm -rf -- "$build_dir"' EXIT

godot_version=4.7.2
release="${godot_version}-stable"
release_url="https://github.com/godotengine/godot-builds/releases/download/${release}"
templates="$HOME/Library/Application Support/Godot/export_templates/${godot_version}.stable"
export_dir="$build_dir/export"
derived_dir="$build_dir/derived"
package_dir="$build_dir/package"

xcodebuild -version
mkdir -p "$templates" "$export_dir" "$package_dir/Payload" "$project_dir/dist"

curl --fail --location --retry 3 "$release_url/Godot_v${release}_macos.universal.zip" -o "$build_dir/godot.zip"
ditto -x -k "$build_dir/godot.zip" "$build_dir"
godot="$build_dir/Godot.app/Contents/MacOS/Godot"
"$godot" --version

if [[ ! -s "$templates/ios.zip" ]]; then
    curl --fail --location --retry 3 "$release_url/Godot_v${release}_export_templates.tpz" -o "$build_dir/templates.tpz"
    unzip -j "$build_dir/templates.tpz" 'templates/ios.zip' -d "$templates"
fi

python3 "$project_dir/ci/fetch_models.py"

"$godot" --headless --path "$project_dir" --editor --import
"$godot" --headless --path "$project_dir" --export-release iOS "$export_dir/Kirieda.ipa"

xcodebuild -project "$export_dir/Kirieda.xcodeproj" -scheme Kirieda -configuration Release \
    -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath "$derived_dir" \
    ARCHS=arm64 CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_IDENTITY= DEVELOPMENT_TEAM= build

app="$derived_dir/Build/Products/Release-iphoneos/Kirieda.app"
executable=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Info.plist")
bundle_id=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist")
[[ "$bundle_id" == com.toya1321.kirieda ]]
lipo "$app/$executable" -verify_arch arm64
test -s "$app/Kirieda.pck"
LC_ALL=C grep -a -q 'data/catalog.json' "$app/Kirieda.pck"

ditto "$app" "$package_dir/Payload/Kirieda.app"
ipa="$project_dir/dist/DQM_Original.ipa"
ditto -c -k --keepParent "$package_dir/Payload" "$ipa"
unzip -tq "$ipa"
du -h "$ipa"
