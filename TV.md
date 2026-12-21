# HomeBuster 1.4.0 • Center screen

Select either screen face or its frame, even while a title is playing. Choose Music, Music Videos, Movies or Images. Double-click a cover or press Return to play the selection in the store. The two faces show the same content. Music shows album art or a title card. Images use the screen without automatically opening fullscreen. Press F for fullscreen and Escape to return.

Press N or click Next in the TV menu. A queued selection takes priority. If no queue exists, manual Next advances through the current shelf and wraps to its beginning. Use Play all to advance automatically.

Existing libraries are reclassified on opening without editing your media or requiring a rescan. HomeBuster recognizes music video labels in filenames, titles, genres and folder names, including MV, M⧸V, fan cams and OST folders. In a folder of at least 12 videos where more than half carry music-video markers, it also groups unmarked videos with them unless the folder is named Movies or Films. In mixed collections check for false positives.

Use Move to Movies or Move to Music Videos under the selected cover to correct a title permanently. These changes are stored in the local catalog and take priority on refresh. Import jukebox explicitly treats a folder as music videos. Import folder detects categories. Original files remain in place.

Use T to sit facing the screen, C to change camera and Space to pause or resume. The wall jukebox continues to use the same playback session. Local playback depends on AVFoundation codec support.

Run `bash tests/television.sh` from the source directory to generate local fixtures and exercise both TV faces. Requires ffmpeg, a desktop session and Xcode for a fresh build.
