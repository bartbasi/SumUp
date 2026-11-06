#!/usr/bin/env bash
# Builds the signed release of SumUp:
#   build/sumup.aab   the Android App Bundle to upload to Google Play
#   build/sumup.apk   a signed APK to share directly (GitHub Releases)
# then checks both. See docs/release.md.
#
# Run from any folder, in Git Bash:
#   scripts/build_release.sh
#
# The upload key lives outside the repo, in %APPDATA%\Godot\keystores:
#   sumup-release.keystore           (PKCS12, alias sumup)
#   sumup-release-password.txt       (one line: "password: <the password>")
# The store password and the key password are the same. The script reads the
# password from that file and hands the key to Godot only through Godot's own
# environment variables, for this build only. It never prints the password and
# writes nothing secret into the project.
#
# Godot 4.7.2 must be on PATH as "godot", or set the GODOT environment variable
# to the full path of the Godot exe. The Android SDK and the JDK come from
# Godot's Editor Settings (see README.md).

set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

godot="${GODOT:-godot}"
want_version="4.7.2.stable"
package="io.github.bartbasi.sumup"
expected_cert="28:15:15:44:49:C9:7A:84:DC:BA:C8:D8:9D:B4:43:E4:17:71:4B:5B:68:8C:F9:5B:03:F7:3B:A2:DA:24:4B:99"
keys="${APPDATA:?APPDATA is not set}/Godot/keystores"
keystore="$keys/sumup-release.keystore"
password_file="$keys/sumup-release-password.txt"
sdk="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-C:/Android/Sdk}}"
apk="build/sumup.apk"
aab="build/sumup.aab"

fail() { echo "FAILED: $*" >&2; exit 1; }

# The key.
[ -f "$keystore" ] || fail "no release key at $keystore (see docs/release.md)"
[ -f "$password_file" ] || fail "no password file at $password_file (see docs/release.md)"
password="$(sed -n 's/^password: //p' "$password_file" | tr -d '\r' | head -n 1)"
[ -n "$password" ] || fail "no 'password: ' line in $password_file"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="sumup"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$password"

# Counts the files under the given paths that hold the password. The password
# goes to grep through a pipe, never on a command line, and is never printed.
password_hits() {
	local hits
	hits="$(printf '%s\n' "$password" | grep -rlaF -f - "$@" 2>/dev/null | wc -l || true)"
	echo "$hits"
}

# Godot.
command -v "$godot" > /dev/null 2>&1 || fail "Godot was not found as '$godot'. Install Godot $want_version or set GODOT."
version="$(timeout 60 "$godot" --version | tr -d '\r' | tail -n 1)"
case "$version" in
	"$want_version"*) echo "Godot $version" ;;
	*) fail "this project needs Godot $want_version, but '$godot' is version '$version'" ;;
esac

# Every Android preset carries the package name and the version the game shows.
project_version="$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)"
[ -n "$project_version" ] || fail "project.godot sets no application/config/version"
while IFS= read -r line; do
	[ "$line" = "version/name=\"$project_version\"" ] || fail "export_presets.cfg has $line, but project.godot has version $project_version"
done < <(grep '^version/name=' export_presets.cfg)
while IFS= read -r line; do
	[ "$line" = "package/unique_name=\"$package\"" ] || fail "export_presets.cfg has $line, not $package"
done < <(grep '^package/unique_name=' export_presets.cfg)
grep -q '^name="Android AAB"$' export_presets.cfg || fail "export_presets.cfg has no \"Android AAB\" preset"

# The build output and the Gradle build template stay out of git.
git check-ignore -q android/ || fail ".gitignore does not ignore android/"
git check-ignore -q build/ || fail ".gitignore does not ignore build/"

# The Gradle build template (needed for the AAB) is not kept in git. Unpack it
# from the export templates when it is missing or from another Godot version.
build_tag="4.7.2.stable"
if [ ! -f android/build/build.gradle ] || [ "$(cat android/.build_version 2>/dev/null || true)" != "$build_tag" ]; then
	source_zip="$APPDATA/Godot/export_templates/$build_tag/android_source.zip"
	[ -f "$source_zip" ] || fail "the Android build template is missing: $source_zip"
	echo "Unpacking the Android build template into android/build..."
	rm -rf android/build
	mkdir -p android/build
	unzip -q "$source_zip" -d android/build
	printf '%s' "$build_tag" > android/.build_version
	touch android/build/.gdignore
fi
# Godot waits for Gradle to close its output, and a Gradle background daemon
# keeps it open, so run Gradle without the daemon. This edits the unpacked,
# ignored template, not a tracked file.
grep -q '^org.gradle.daemon=false' android/build/gradle.properties || printf '\norg.gradle.daemon=false\n' >> android/build/gradle.properties

mkdir -p build
rm -f "$apk" "$aab" "$apk.idsig"
log="$(mktemp)"
trap 'rm -f "$log"' EXIT

# Runs Godot with its output in the log. The log is shown only once it is
# known not to hold the password.
run_godot() {
	local status=0
	timeout 1800 "$godot" --headless --path . "$@" > "$log" 2>&1 || status=$?
	if [ "$(password_hits "$log")" != "0" ]; then
		fail "Godot's output held the password, so it is not shown"
	fi
	cat "$log"
	return "$status"
}

echo "Importing the project..."
run_godot --import || fail "the import failed"
if grep -qE '^(SCRIPT )?ERROR' "$log"; then fail "the import reported errors"; fi

echo "Exporting the signed APK..."
run_godot --export-release "Android" "$apk" || fail "the APK export failed"
[ -s "$apk" ] || fail "$apk was not made"

echo "Exporting the signed AAB (Gradle, this takes a few minutes)..."
run_godot --export-release "Android AAB" "$aab" || fail "the AAB export failed"
[ -s "$aab" ] || fail "$aab was not made"

# Checks.
build_tools="$(ls -d "$sdk"/build-tools/* | sort -V | tail -n 1)"
aapt2="$build_tools/aapt2.exe"; [ -e "$aapt2" ] || aapt2="$build_tools/aapt2"
apksigner="$build_tools/apksigner.bat"; [ -e "$apksigner" ] || apksigner="$build_tools/apksigner"

echo
for out in "$apk" "$aab"; do echo "$(stat -c %s "$out") bytes  $out"; done

echo
badging="$("$aapt2" dump badging "$apk")"
echo "$badging" | grep -E "^package:|^minSdkVersion|^targetSdkVersion|^application-label:|^native-code"
echo "$badging" | grep -q "^package: name='$package' versionCode='[0-9]*' versionName='$project_version'" || fail "the APK's package or version is wrong"
if echo "$badging" | grep -q "application-debuggable"; then fail "the APK is debuggable"; fi
echo "APK debuggable: no"
perms="$("$aapt2" dump permissions "$apk" | tail -n +2 | grep -v '^$' || true)"
[ -z "$perms" ] || fail "the APK asks for permissions: $perms"
echo "APK permissions: none"

# The AAB's manifest is in protobuf form. aapt2 reads it once it sits at the
# root of a zip next to resources.pb, the layout of a proto APK.
proto_dir="$(mktemp -d)"
unzip -q "$aab" "base/manifest/AndroidManifest.xml" "base/resources.pb" -d "$proto_dir"
mv "$proto_dir/base/manifest/AndroidManifest.xml" "$proto_dir/AndroidManifest.xml"
mv "$proto_dir/base/resources.pb" "$proto_dir/resources.pb"
(cd "$proto_dir" && jar cfM base.zip AndroidManifest.xml resources.pb)
aab_badging="$("$aapt2" dump badging "$proto_dir/base.zip")"
rm -rf "$proto_dir"
echo "$aab_badging" | grep -E "^package:|^minSdkVersion|^targetSdkVersion"
echo "$aab_badging" | grep -q "^package: name='$package' versionCode='[0-9]*' versionName='$project_version'" || fail "the AAB's package or version is wrong"
if echo "$aab_badging" | grep -q "application-debuggable"; then fail "the AAB is debuggable"; fi
echo "AAB debuggable: no"
if echo "$aab_badging" | grep -qE "^uses-permission"; then fail "the AAB asks for permissions"; fi
echo "AAB permissions: none"

# What ships: the license files, and nothing from tests, tools or docs.
for out in "$apk" "$aab"; do
	names="$(unzip -Z1 "$out")"
	for need in COPYING NOTICE src/design/fonts/OFL.txt; do
		echo "$names" | grep -qE "(^|/)assets/$need\$" || fail "$out has no $need"
	done
	# launcher/main_192.png is the project icon, so it ships as a plain file
	# (README, "What the export contains"). The other launcher PNGs must not.
	bad="$(echo "$names" | grep -vE '(^|/)assets/launcher/main_192[.]png$' | grep -E '(^|/)assets/(tests|tools|docs|launcher|build|android)/|[.]keystore$|[.]jks$|password' || true)"
	[ -z "$bad" ] || fail "$out holds files that must not ship: $bad"
done
echo "Both hold COPYING, NOTICE and OFL.txt, and nothing from tests, tools or docs"

# Signatures: both signed with the upload key.
echo
want="$(echo "$expected_cert" | tr -d ':' | tr 'A-F' 'a-f')"
certs="$("$apksigner" verify --print-certs "$apk" | tr -d '\r')"
echo "$certs" | grep -E "certificate DN|certificate SHA-256"
got="$(echo "$certs" | sed -n 's/^Signer #1 certificate SHA-256 digest: //p')"
[ "$got" = "$want" ] || fail "the APK is not signed with the SumUp upload key"
echo "APK signature: verified, upload key"
jarsigner -verify "$aab" | grep -q "jar verified" || fail "the AAB signature does not verify"
aab_cert="$(keytool -printcert -jarfile "$aab" | tr -d '\r' | sed -n 's/^[[:space:]]*SHA256: //p' | head -n 1)"
[ "$aab_cert" = "$expected_cert" ] || fail "the AAB is not signed with the SumUp upload key"
echo "AAB signature: verified, upload key"

# The password is nowhere in the output or the Gradle build folder.
hits="$(password_hits build android)"
[ "$hits" = "0" ] || fail "$hits files in build/ or android/ hold the password"
echo "Password found in build/ or android/: 0 files"

echo
echo "Release built: $aab (upload to Google Play) and $apk (share directly)."
