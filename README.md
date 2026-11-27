<h1>
  <img alt="Project logo" src="data/icons/hicolor/scalable/apps/app.svg" width="56" align="absmiddle" />
  Gapless_ne (Gapless Neuro)
</h1>

Play your music elegantly — with extended playlist management.

> [!NOTE]
> **Gapless_ne (Gapless Neuro)** is a fork of the original [Gapless (G4Music)](https://gitlab.gnome.org/neithern/g4music) project, forked from **v4.6.2** (commit `697adc7`), with the goal of extending playlist management, multi-selection, and fast playlist switching.
>
> Special thanks to the author and all contributors of the original Gapless project for their tremendous work and for creating such an extraordinarily refined and aesthetically pleasing application.

<img src="data/images/window.png" width="1134"/>
<img src="data/images/albums.png" width="1134"/>
<img src="data/images/playing.png" width="462"/>
<img src="data/images/playlist.png" width="466"/>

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

## Installation (Prebuilt Release Archive)

If you downloaded a prebuilt release tarball (`gapless_ne-v*-linux-x86_64.tar.gz`) and do not want to compile anything:

```bash
tar -xzf gapless_ne-v*-linux-x86_64.tar.gz
cd gapless_ne-v*-linux-x86_64
./install.sh local     # Install for the current user (~/.local, no root)
# or:
sudo ./install.sh system   # Install system-wide (/usr)
```

### Runtime Dependencies (Prebuilt Binary)
No compilers, Meson, Vala, or `-devel`/`-dev` packages are required. You only need standard desktop runtime libraries (`x86_64`, `glibc >= 2.34`, `GTK >= 4.12`, `Libadwaita >= 1.6`), GStreamer audio plugins, and `glib-compile-schemas`:

- **ALT Linux:**
  ```bash
  sudo apt-get install libgtk4 libadwaita glib2 gstreamer1.0 gst-plugins-base1.0 gst-plugins-good1.0 gst-plugins-bad1.0 gst-plugins-ugly1.0 gst-libav
  ```
- **Ubuntu / Debian (24.04+ / Debian 13+):**
  ```bash
  sudo apt install libgtk-4-1 libadwaita-1-0 libglib2.0-bin gstreamer1.0-plugins-base gstreamer1.0-plugins-good gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly gstreamer1.0-libav
  ```
- **Fedora:**
  ```bash
  sudo dnf install gtk4 libadwaita glib2 gstreamer1 gstreamer1-plugins-base gstreamer1-plugins-good gstreamer1-plugins-bad-free
  ```
- **Arch Linux:**
  ```bash
  sudo pacman -S gtk4 libadwaita gstreamer gst-plugins-base gst-plugins-good gst-plugins-bad gst-plugins-ugly gst-libav
  ```

> [!TIP]
> On older distributions with GTK `< 4.12` or Libadwaita `< 1.6` (e.g. Ubuntu 22.04), build from source instead — compile-time version guards automatically adapt to older library versions.

## How to Build from Source

It is written in Vala, simple and clean code, with few third-party dependencies.

### Build Dependencies
In addition to the runtime libraries above, building from source requires `meson`, `ninja`, `valac`, a C compiler (`gcc`/`clang`), `gettext`, and development headers for GTK4, Libadwaita, and GStreamer (`gstreamer-1.0`, `gstreamer-tag-1.0`):

- **ALT Linux:**
  ```bash
  sudo apt-get install meson ninja-build vala gcc gettext-tools libgtk4-devel libadwaita-devel gstreamer1.0-devel gst-plugins-base1.0-devel
  ```
- **Ubuntu / Debian:**
  ```bash
  sudo apt install meson ninja-build valac gcc gettext libgtk-4-dev libadwaita-1-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev
  ```
- **Fedora:**
  ```bash
  sudo dnf install meson ninja-build vala gcc gettext gtk4-devel libadwaita-devel gstreamer1-devel gstreamer1-plugins-base-devel
  ```
- **Arch Linux:**
  ```bash
  sudo pacman -S meson ninja vala gcc gettext gtk4 libadwaita gstreamer gst-plugins-base-libs
  ```

### Build & Install Commands

1. Clone the repository.
2. Install the build dependencies listed above.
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

    ```bash
    meson setup build --buildtype=release
    meson install -C build
    ```
