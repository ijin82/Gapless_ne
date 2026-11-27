<img align="left" alt="Project logo" src="data/icons/hicolor/scalable/apps/app.svg" />

# Gapless_ne (Gapless Neuro)
Play your music elegantly — with extended playlist management.

> [!NOTE]
> **Gapless_ne (Gapless Neuro)** is a fork of the original [Gapless (G4Music)](https://gitlab.gnome.org/neithern/g4music) project, forked from **v4.6.2** (commit `697adc7`), with the goal of extending playlist management, multi-selection, and fast playlist switching.
>
> Special thanks to the author of the original project for their tremendous work and for creating such an extraordinarily refined and aesthetically pleasing application.

<img src="https://gitlab.gnome.org/neithern/screenshots/-/raw/main/g4music/window.png" width="1134"/>
<img src="https://gitlab.gnome.org/neithern/screenshots/-/raw/main/g4music/albums.png" width="1134"/>
<img src="https://gitlab.gnome.org/neithern/screenshots/-/raw/main/g4music/playing.png" width="462"/>
<img src="https://gitlab.gnome.org/neithern/screenshots/-/raw/main/g4music/playlist.png" width="466"/>

Gapless (AKA: G4Music) is a light weight music player written in GTK4, focuses on large music collection.

## Features
- **Gapless_ne playlist extensions:**
  - Known playlists list persisted in GSettings and accessible from the top-left hamburger menu (`Playlists`) for instant switching without interrupting playback, plus `Main Library` return.
  - Auto-remember opened/created playlists, open arbitrary `.m3u`/`.pls` files, forget from known list (keep file), or delete playlist file safely (never deletes audio files).
  - Desktop multi-selection via `Ctrl+Click`, `Shift+Click` (range), `Ctrl+Shift+Click`, and `Escape` to exit.
  - Create a new `.m3u` playlist from selected tracks (saved in `Music` or `$HOME`), remove selected tracks with `Delete` or toolbar button, and add selected tracks directly to any known playlist with deduplication.
  - Smart multi-file opening: mixed audio + playlist opens ignore playlists for the queue (while still remembering them), whereas opening multiple playlists merges them into one deduplicated playback list; symlink-safe canonical URI deduplication and automatic parent-folder disambiguation for duplicate playlist names.
  - 4-state playback mode button: Normal (stop at end), Repeat Playlist (loop forever), Shuffle Playlist (non-repeating random cycle, reshuffled forever), and Repeat Single Track.
- Supports most music file types, Samba and any other remote protocols (depends on GIO and GStreamer).
- Fast loading and parsing thousands of music files in very few seconds, monitor local changes.
- Low memory usage for large music collection with album covers (embedded and external), no thumbnail caches to store.
- Group and sorts by album/artist/title, shuffle list, full-text searching.
- Fluent adaptive user interface for different screen (Desktop, Tablet, Mobile).
- Gaussian blurred cover as background, follows GNOME light/dark mode.
- Supports creating and editing playlists, drag cover to change order or add to another playlist.
- Supports drag and drop with other apps.
- Supports audio peaks visualizer.
- Supports gapless playback.
- Supports normalizing volume with ReplayGain.
- Supports specified audio sink.
- Supports MPRIS control.

## FreeBSD Dependencies

```bash
pkg install vala meson libadwaita gstreamer1-plugins-all gettext gtk4
```

## How to build 
It is written in Vala, simple and clean code, with few third-party dependencies:

1. Clone the repository.
2. Install vala and development packages of gtk4, libadwaita, gstreamer.
3. Use the included build script:

    ```bash
    ./build.sh build       # Debug build
    ./build.sh test        # Run validation and unit tests
    ./build.sh run         # Build and run locally with local GSettings schemas
    ./build.sh install     # Release build and install into ~/.local
    ./package-release.sh   # Build release tarball + SHA-256 checksum in dist/
    ./install.sh local     # Install from source or extracted release archive
    ```

   Or run Meson directly:

    `meson setup build --buildtype=release`

    `meson install -C build`

## Change Log
Check the [release tags](https://gitlab.gnome.org/neithern/g4music/-/tags) for change log.
