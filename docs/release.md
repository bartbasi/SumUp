# Releasing SumUp

Everything needed to put SumUp on Google Play, or to share the APK directly.

| | |
|---|---|
| App name | SumUp (store title "SumUp: Number Merge Puzzle") |
| Package (app ID) | `io.github.bartbasi.sumup`. It can never change once the app is on Play. |
| Version | `version/code=2`, `version/name="2.0.0"` in **both** presets in `export_presets.cfg`, and `config/version="2.0.0"` in `project.godot` |
| Android | 7.0 and newer (min SDK 24, target SDK 36), arm64-v8a and armeabi-v7a |
| Permissions | none |
| Network, ads, analytics, accounts | none. The game never goes online. The Buy me a coffee button only hands a fixed address to the phone's browser. |
| Data stored | the saved run, records and settings, on the phone only. They are not backed up and are deleted on uninstall. |

## 1. The upload key, and its backup

The upload key lives outside the repo, in `%APPDATA%\Godot\keystores\`:

- `sumup-release.keystore` (PKCS12, alias `sumup`; the key password is the store password)
- `sumup-release-password.txt` (one line: `password: ` followed by the password)

Copy **both** files somewhere safe and private, such as a password manager or private cloud storage. Never the repo, never email. Every update on Play must be signed with this key, and so must every APK shared directly: a phone refuses an update signed with another key. With Play App Signing (below), Google can reset a lost upload key after a support request. A lost key for directly shared APKs cannot be recovered: everyone would have to uninstall and lose their saved game.

Certificate SHA-256:
`28:15:15:44:49:C9:7A:84:DC:BA:C8:D8:9D:B4:43:E4:17:71:4B:5B:68:8C:F9:5B:03:F7:3B:A2:DA:24:4B:99`

Never put the keystore, its password or the password file in the repo. `.gitignore` refuses keystore files, and the build reads the password only from the file above.

## 2. Build

From the repo root, in Git Bash:

```bash
bash scripts/build_release.sh
```

It writes:

- `build/sumup.aab`, the Android App Bundle you upload to Play. It is a Gradle build, from the `Android AAB` preset.
- `build/sumup.apk`, a signed APK to share directly, from the `Android` preset.

What the script does:

- Reads the password from the password file and hands the key to Godot only through the environment variables `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD`, for that one build. It never prints the password, and nothing secret is written into the project.
- Stops if the presets' package name or version name differ from `io.github.bartbasi.sumup` and the version in `project.godot`.
- Unzips the Android build template from `%APPDATA%\Godot\export_templates\4.7.2.stable\android_source.zip` into `android/build` when it is missing, and writes `4.7.2.stable` into `android/.build_version`. `android/` and `build/` are gitignored.
- Shows Godot's output only after checking that it does not hold the password.
- Checks both files: package, version, target SDK, not debuggable, no permissions, the license files inside, nothing from tests, tools or docs, and the signature against the certificate above. Last, it checks that no file in `build/` or `android/` holds the password.

The first Gradle build downloads Gradle and its Android plugin, so it needs the internet and takes several minutes. Later builds take a few minutes. It also needs a few GB free on C:.

The debug build (`scripts/build.sh`) is unchanged and still signs with the debug key.

## 3. Version rule

For every upload to Play, raise `version/code` by 1 in both `[preset.0.options]` and `[preset.1.options]`. Play refuses a version code it has already seen. Set `version/name` in both presets and `config/version` in `project.godot` to the same new name, such as `1.0.1`. About and Settings show the project version, and the script refuses to build when the three disagree.

## 4. Check a build

The script runs these checks itself. To run them by hand:

```bash
C:/Android/Sdk/build-tools/36.1.0/aapt2.exe dump badging build/sumup.apk | head -5
C:/Android/Sdk/build-tools/36.1.0/aapt2.exe dump permissions build/sumup.apk
C:/Android/Sdk/build-tools/36.1.0/apksigner.bat verify --print-certs build/sumup.apk
jarsigner -verify build/sumup.aab
keytool -printcert -jarfile build/sumup.aab
```

The badging must show `package: name='io.github.bartbasi.sumup'`, the version, `targetSdkVersion:'36'` and no `application-debuggable` line. The permissions list must be empty. The signer's SHA-256 must match the certificate above.

The bundle's manifest is stored in protobuf form, which `aapt2` reads only inside a zip laid out like a proto APK. The script makes one in a temp folder from `base/manifest/AndroidManifest.xml` and `base/resources.pb`, then runs `aapt2 dump badging` on it.

Before every release, also check the APK's contents against the Android library credits in NOTICE, README and About (CLAUDE.md, 2026-10-23).

## 5. Share the APK directly

Send `build/sumup.apk`. On the phone, open it, then allow installing from that app (Files, Chrome, Gmail and so on) when asked. Play Protect may warn that it does not know the app; "Install anyway" is fine for your own build.

A debug build installed with `adb` is signed with the debug key, so the release APK will not install over it. Uninstall the debug copy first; that deletes its saved game. Copies built before 2026-11-06 use the old package `com.bartbasi.sumup` and count as a different app, so they stay installed next to the new one.

## 6. Google Play

### One-time setup

1. SumUp goes on **Play, Inc.'s organization account** (<https://play.google.com/console/signup>, a one-time fee). An organization account needs the company's **DUNS number**. No Play Console work until it arrives. Google checks the organization, which can take a few days.
2. New *personal* accounts must run a closed test before going public; organization accounts do not. Check the current rule in the Console.
3. Create the app: name **SumUp: Number Merge Puzzle**, default language English (United States), **Game**, **Free** (a free app can never become paid), then accept the declarations.

### Play App Signing

Play keeps the key that signs what phones download, and `sumup-release.keystore` becomes the **upload key**. On the first upload, accept the default, "Let Google manage and protect your app signing key". Nothing else is needed: the `.aab` is already signed with the upload key.

### Upload

1. **Internal testing first.** Testing > Internal testing > Create new release > upload `build/sumup.aab` > release notes, for example "First release." > Review release > Start rollout. Add testers by email, install from the opt-in link and play a few runs on a real phone.
2. **Then Production.** Production > Create new release > add the same `.aab` from the library, or a newer one > release notes > Review release > Start rollout. The first production release goes through Google's review, which can take several days.

### Store listing, App content and countries

Everything to paste in is in [store/listing.md](store/listing.md): the listing text, category, contact email, privacy policy URL, and the answers for Data safety, Ads, Advertising ID, App access, the content rating questionnaire and target audience. The privacy policy is [store/privacy-policy.md](store/privacy-policy.md), published at https://bartbasi.github.io/SumUp/privacy/. The images are in [store/graphics/](store/graphics/): the 512 x 512 icon, the 1024 x 500 feature graphic and eight phone screenshots, numbered in the order to upload them.
