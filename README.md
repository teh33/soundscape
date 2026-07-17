# Soundscape

A small native macOS menu-bar soundstage for work and reading. Soundscape plays locally with no network access, accounts, or analytics.

## Sounds

- Procedural brown, pink, and white noise
- Recorded rain, ocean, and fireplace ambience

Recording sources, modifications, and per-file licenses are documented in [`Resources/Audio/LICENSE.md`](Resources/Audio/LICENSE.md). The repository's MIT license applies to the software only.

## Requirements

- macOS 14 or later
- Apple Command Line Tools with Swift 6 or later

## Build and install

```sh
Scripts/test.sh
Scripts/build-app.sh
cp -R dist/Soundscape.app /Applications/
open /Applications/Soundscape.app
```

The build is ad-hoc signed for local use. macOS may ask you to confirm opening a locally built app. A public distribution would need an Apple Developer ID signature and notarization, plus a fresh license review of bundled recordings.

## Use

Click the waveform in the menu bar. Choose a sound, then use **Play**, **Pause**, or **Stop**. Soundscape follows macOS system output volume. The chosen sound persists between launches.

The **Sleep Timer** can stop playback after 15 minutes, 30 minutes, or 1 hour. It counts elapsed time while playback is paused, can be replaced or cancelled, and resets whenever you stop playback.

**Start at Login** launches the menu-bar app in the stopped state. It never starts audio automatically. The option uses macOS's supported login-item service and works when Soundscape runs from a stable location such as `/Applications`. Registered items appear in **System Settings → General → Login Items**.

## Resource design

The three ambience files are approximately one-minute AAC recordings of about 1 MB each. `AVAudioPlayer` decodes only the selected recording and releases it on Stop or sound changes. Noise uses one fixed 16-second mono PCM buffer of about 2.7 MB. No playback path retains growing history.

## License

The Swift source and build scripts are available under the [MIT License](LICENSE). Bundled recordings retain their respective Creative Commons or public-domain terms; see [`Resources/Audio/LICENSE.md`](Resources/Audio/LICENSE.md).

## Verification

```sh
Scripts/test.sh       # deterministic noise DSP, recording mappings, persistence
Scripts/build-app.sh  # release app bundle, audio resources, local signature
```
