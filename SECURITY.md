# Security and privacy

## Local data

The catalog contains file paths and metadata. The cover cache contains artwork and media thumbnails. Preferences may include folder paths, poster assignments, playlist entries, a display name and appearance settings. Keep these locations private.

- Catalog under `~/Library/Application Support/HomeBusterStore/`
- Artwork under `~/Library/Caches/HomeBusterStore/`
- macOS preferences in the `local.homebuster.store` domain

The app indexes media in place. Local playback needs no account. Import only trusted files. Do not publish a real user's library, preferences, logs, screenshots, keys or signing material. Use synthetic files for examples.

## Nearby sessions

Visibility starts off. Enabling it advertises the chosen display name and browses for nearby visitors. Only invite or accept people you trust. Multipeer Connectivity requires encryption, but display names are unverified. A connected session sends avatar movement and appearance to visitors. Chat goes to all connected visitors. Enabling playback sharing sends the current title, playback position and play state to connected peers, including peers who do not follow it. A title can reveal a filename. The app does not send the media file. Switch visibility off to disconnect. Closing the controls alone keeps the session active.

## Verify a build

```sh
codesign --verify --deep --strict /Applications/HomeBuster.app
codesign -dv --verbose=4 /Applications/HomeBuster.app
```

Ad hoc signing checks integrity without authenticating a publisher. This build has no Developer ID notarization. Compare archive checksums with a trusted copy or build from reviewed source. Leave system security protections enabled.

## Reporting

Report vulnerabilities privately to the owner through an agreed confidential channel. No public reporting address has been designated. Share the version, macOS release and reproduction steps using synthetic data. Omit personal media, raw logs, credentials and device identifiers.
