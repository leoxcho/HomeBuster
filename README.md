<div align="center">

<img src="docs/images/logo.png" width="160" alt="HomeBuster Logo">

# HomeBuster

**Your Media. Your Store. Your World.**

![Version](https://img.shields.io/badge/Version-1.4.0-blue)
![Platform](https://img.shields.io/badge/Platform-macOS-black)
![Architecture](https://img.shields.io/badge/Architecture-Apple_Silicon-lightgrey)
![Release](https://img.shields.io/badge/Release-Stable-green)

An immersive, walkable 3D media store for your local media collection.

</div>

## Inside HomeBuster

<img src="docs/images/store.png" width="100%" alt="HomeBuster Virtual Store">

### Movie Collection

<img src="docs/images/movies.png" width="100%" alt="HomeBuster Movie Collection">

## Overview

Browse movies, music, music videos and photos in a walkable 3D media store. HomeBuster indexes files in place and plays them locally. You can use the store offline. Nearby social sessions are optional.

## Requirements

- Apple Silicon Mac running macOS 14 or later. The reference configuration is an M4 Mac mini with 16 GB unified memory.
- A mounted drive containing media supported by AVFoundation or ImageIO. Recognition during scanning does not guarantee playback of every codec.
- To compile, install Xcode with the macOS SDK and Swift compiler. FFmpeg with libx264 is required only for the media tests.

## Install a packaged build

1. Verify the archive against the release SHA-256 checksums from a trusted source. Use `shasum -a 256` followed by the archive filename.
2. Open the disk image or extract the ZIP. Quit any running copy before installing. Keep a backup of the previous app and catalog.
3. Copy HomeBuster.app to Applications. Open it from there. This build is ad hoc signed. macOS may block a downloaded copy. See [Security](SECURITY.md) for signature checks and limitations.

## Compile from source

From the repository root, run the following commands. The first builds the standalone ARM64 bundle. The second verifies its signature. The optional third step installs to `/Applications/HomeBuster.app` and refuses to overwrite an existing installation.

```sh
./build.sh
codesign --verify --deep --strict HomeBuster.app
./install.sh
```

To run in place, use `open HomeBuster.app`. The application identifier is `local.homebuster.store`. Keep this identifier to retain existing preferences. The icon generator is available via `swift tools/Icon.swift`.

## Your first visit

Controls open over the store. Escape closes them. Choose Use separate windows to detach them. Switch back at the front desk with Use in-store UI. File selection and invitation confirmation use system dialogs. Quality mode uses 4× antialiasing. Display-linked updates target 60 Hz.

Press I or click the front desk TV. Import folder indexes local media from a folder, including one on a mounted external drive. Use Import jukebox for music video folders. Keep drives mounted during playback. Choose a previously imported folder and press Refresh to rescan it. No originals are changed. Empty shelves show sample illustrations. Small libraries repeat across display slots.

Walk with WASD, drag to look, or click carpet to follow a route. Arrow keys rotate the camera. C switches perspective. E interacts at center. B visits the storefront, then click to enter. H displays help. G switches quality and statistics. Gamepad sticks control walking and looking, A selects.

Click a case or use 1 for movies, 2 for music, 3 for photos or 4 for music videos. Search, select sorting and use Stock shelf to change physical stock. Double-click a title to play it. Queue adds to the temporary playlist. Play queue starts playback. N advances and Space toggles playback. F enlarges the player. See [Center screen](TV.md) for video categories and playback. Use Control-Command-F for macOS fullscreen and Escape to return to the store. Start a slideshow from the gallery. P opens the [private lounge](Social.md).

## Decorating the walls

Click any of the 15 indoor poster faces. The front desk selects that frame. Choose a photo or video. Select All frames to replace every assignment. Choosing several files cycles them across the walls. Reset restores the blue house design. View opens an assigned file in the player. Video posters loop silently, separate from main playback. Pause videos freezes all poster loops. Importing a photo collection does not change posters. Stock shelf in Gallery explicitly assigns the current selection and following images to walls.

## Seating and outfits

Click the rear sofa or press T. Movement stands you up. C toggles third person, including when seated. Click stairs, walk toward their entrance or use U. Click a shirt upstairs or press R for a character preview and nine outfit controls. Upstairs counters open the social lounge, music and gallery browsers. Nearby multiplayer instructions are in Social.md.

## Browsing

Use the wheel, sideways scroll, cover clicks or arrows to browse. Return plays the current cover. Use the playlist menu to create and manage local favorites. Stock shelf rotates a filtered selection onto the physical cases for this session. The front desk also controls graphics, room lighting, walking speed, camera, volume, poster playback, queue and social settings.

## Implementation

AppKit manages the native window, keyboard and on-demand panels. SceneKit provides a Metal scene graph, hit testing, frustum culling and shared screen materials. A fresh AVPlayerItemVideoOutput supplies each track’s frames to both TV faces and the jukebox.

Store.swift is the asset generator and reusable scene library. It builds room modules, cases, illustrations, ticket textures, furniture and signage at launch. Static geometry is flattened by interaction group. Individual media planes remain addressable. Navigation.swift uses a 20 cm grid and expanded collision bounds. Library.swift stores metadata in ~/Library/Application Support/HomeBusterStore/Library.plist and JPEGs in ~/Library/Caches/HomeBusterStore/Covers. The database is created on import. The artwork cache uses a 48 MiB memory budget in addition to active scene textures. Disk cache is unbounded. Supported codecs depend on macOS.

## Validation

Run the scripts from the repository root in an active Mac desktop session. The TV test uses a separate diagnostic build and generated test media. Do not include local captures or logs in a release.

```sh
bash tests/navigation.sh
bash tests/social.sh
bash tests/library.sh
bash tests/television.sh
```

See the [validation checklist](Progress.md), [release notes](CHANGELOG.md) and [privacy and security guidance](SECURITY.md).

## Licensing

Licensing and redistribution terms await owner approval. No license is granted by this release preparation.
