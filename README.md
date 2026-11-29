# Mnemonica Trainer – iPhone and Android app

Learn a memorized deck such as Juan Tamariz's **Mnemonica**, as a native app built with
[Flutter](https://flutter.dev). It is the [Mnemonica web app](https://github.com/erencan-02/Mnemonica)
rewritten in Dart, with every mode and setting of the website.

**Download:** the latest iPhone (`.ipa`) and Android (`.apk`) builds are on the
[Releases page](../../releases/latest).

## What's in it

- **Modes:** Number → Card, Card → Number, Next Card, Distance, Survival, Speed Run (best times),
  Find All Four and Spot the Error, with progressive hints (colour, suit, rank).
- **Study pages** in the menu (swipe in from the left edge or tap ☰): the whole Stack, the Position
  Grid to turn cards over, Statistics with a heat map, and Flip cards to swipe through.
- **Settings** (gear): memorized deck (Mnemonica, Aronson, Si Stebbins, Eight Kings), answer style
  (multiple choice, typing, or voice), card range, timer, sound and vibration.
- Questions always fit the screen, settings and statistics are kept on the phone, and it works offline.

## Installing

**iPhone (from Windows, no Mac needed):**

1. Download `Mnemonica-x.y.z.ipa` from the [latest release](../../releases/latest).
2. Install iTunes and iCloud from apple.com (not the Microsoft Store versions) and
   [Sideloadly](https://sideloadly.io).
3. Connect the iPhone by USB, tap *Trust*, drag the `.ipa` into Sideloadly, enter your Apple ID and
   click *Start*.
4. On the iPhone: turn on *Settings → Privacy & Security → Developer Mode* (it restarts), then trust
   your Apple ID under *Settings → General → VPN & Device Management*.

With a free Apple ID the app must be re-signed every 7 days (run Sideloadly again; your data stays).

**Android:** download `Mnemonica-x.y.z.apk` from the [latest release](../../releases/latest) on the
phone and open it (allow installing from your browser when asked). Later versions install over it.

## Releases and versions

Builds happen on GitHub, on its Linux and Mac machines (`.github/workflows/release.yml`):

1. Commit to `main` with [Conventional Commits](https://www.conventionalcommits.org):
   `feat: add a mode` (new minor version), `fix: …` (new patch version),
   `feat!: …` (new major version). Other types (`docs:`, `chore:`, …) make no release.
2. [release-please](https://github.com/googleapis/release-please) keeps a *release pull request*
   open with the next version number (in `pubspec.yaml`) and the changelog (`CHANGELOG.md`).
3. Merge that pull request when you want to publish: it tags the version and creates the GitHub
   release, and the workflow attaches the iPhone and Android builds to it (about 10 minutes).

*Actions → Release → Run workflow* builds both apps without releasing, as downloadable artifacts.
`ci.yml` analyses and tests every push.

The Android release key is kept out of the repository: as repository secrets
(`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`)
for the cloud builds, and in `android/key.properties` (git-ignored) for local ones. Keep a backup of
the keystore: updates only install over a version signed with the same key.

## Development

Requires Flutter 3.50.1 (pinned in `pubspec.yaml`).

```bash
flutter pub get
flutter test                  # game logic tests
flutter run                   # on a connected phone, an emulator, or Chrome
flutter build apk --release   # Android APK (signed if android/key.properties exists)
```

```
lib/
  main.dart               app start
  src/core/               cards, positions, memorized stacks, choices, speech parsing (pure Dart)
  src/game/               game modes (data-driven), quiz state machine and scoring, settings, statistics
  src/state/              saved state (settings, statistics, best times), sound and vibration, voice
  src/ui/                 screens: menu, play, study pages, settings sheet, card widgets
assets/                   cards and sounds (made by tool/*.mjs from the web app's files), icon
```

**Adding a memorized deck:** add a `MemorizedStack` to `stacks` in `lib/src/core/stacks.dart`.
**Adding a mode:** add a `GameMode` to `modes` in `lib/src/game/modes.dart`; the menu, the quiz
and the statistics pick it up.

Card images are the public-domain SVG playing cards used by the web app. Stacks by Juan Tamariz
(Mnemonica) and Simon Aronson; Si Stebbins and Eight Kings are traditional.
