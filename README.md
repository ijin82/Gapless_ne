<h1>
  <img alt="Project logo" src="data/icons/hicolor/scalable/apps/app.svg" width="56" align="absmiddle" />
  Gapless_ne (Gapless Neuro)
</h1>

**English** | [Русский](README_ru.md)

Play your music elegantly — with extended playlist management.

> [!NOTE]
> **Gapless_ne (Gapless Neuro)** is a fork of the original [Gapless (G4Music)](https://gitlab.gnome.org/neithern/g4music) ([GitHub](https://github.com/neithern/g4music)) project by [neithern](https://github.com/neithern), forked from **v4.6.2** (commit `697adc7`), with the goal of extending playlist management, multi-selection, and fast playlist switching.
>
> Special thanks to the original author [neithern](https://github.com/neithern) and all contributors of the original Gapless project for their tremendous work and for creating such an extraordinarily refined and aesthetically pleasing application.

<img src="data/images/home.png" width="1134" alt="Home: the configured music folder"/>
<img src="data/images/playlist.png" width="1134" alt="An opened playlist with two-column tracks"/>
<img src="data/images/playlist2.png" width="1134" alt="An opened playlist with two-column tracks"/>
<img src="data/images/playlists.png" width="1134" alt="Playlists overview with cover cards"/>

<p>
  <img src="data/images/home-narrow.png" width="392" alt="Narrow Home layout with keyboard focus"/>
  <img src="data/images/playback-narrow.png" width="392" alt="Narrow playback panel"/>
</p>

Gapless_ne (Gapless Neuro) is a lightweight GTK4/Libadwaita music player focused on large music collections and fast, effortless playlist management.

## A Different Way to Think About Your Music

Gapless_ne separates two ideas that most players mix together: **Home** is a live view of the music folder selected in *Load music from folder* — recursive by default, or limited to the files directly in that folder via **Include tracks from subfolders** — the whole library or just the part you keep there. **Playlists** are independent: they can reference files from any disk, in any number and configuration, and they are saved as ordinary `.m3u` / `.pls` files.

A useful way to picture it is a folder of **portable music** — the set you [synchronize with your phone](https://github.com/ijin82/apsu) (or even [synchronize with a USB flash drive](https://github.com/ijin82/walky)). Playlists can be assembled from files located anywhere, while Home represents the folder you actually sync; if you prefer, point Home at your entire collection instead. Home is therefore a real folder view, not a playback queue, and it always reflects what is on disk.

This model makes it practical to keep a curated portable selection, a huge home library, and playlists that borrow from both. Gapless_ne also includes bulk artist/album tag editing, bulk and random cover assignment, full playlist import, quick cover search for selected tracks, duplicate-friendly playlists with optional **Only Unique Tracks** cleanup, immediate auto-saving of playlist edits, and a deliberately keyboard-first navigation model.

Enjoy your music!

## Features

- **Gapless_ne extensions & improvements:**
  - Streamlined two-tab sidebar: **Home** (a live view of the folder selected in *Load music from folder*) and **Playlists** with a card-grid overview.
  - Home is a real folder view, not a queue: files dropped into the folder appear immediately, `Ctrl+R` rescans it, and startup always shows the current folder contents without restoring a previous queue. **Include tracks from subfolders** controls whether audio from nested folders is shown; nested folders are still scanned for playlist files.
  - Playlists are managed entirely on the Playlists tab; playlists stored inside the music folder stay playlists and their tracks are never mixed into Home. Remembered playlist files that no longer exist are dropped silently.
  - Reorder playlists on the Playlists tab by dragging cards; the order is persisted across restarts.
  - Unsaved `NEW PLAYLIST` workflow: create via right-click on empty space in the Playlists overview, add audio files via right-click `Add Files…`, and save on exit or discard cleanly.
  - Rename a new playlist directly in the title bar — pressing Enter opens the Save dialog prefilled with the typed name; existing playlists save automatically.
  - Externally opened audio files (file manager, CLI, or drag-and-drop) always open and append in an unsaved `NEW PLAYLIST` and start playing immediately without polluting Home; opening a `.m3u` / `.pls` playlist file remembers it, opens its playlist view, and starts playback.
  - Desktop multi-selection via `Ctrl+Click`, `Shift+Click` (range), `Ctrl+Shift+Click`, `Delete` to remove selected tracks from a playlist, and `Escape` to exit selection.
  - Create a new `.m3u` playlist from selected tracks (saved in `Music` or `$HOME`), append selected tracks to any playlist (repeated entries are allowed), and reorder tracks inside playlists via directional drag-and-drop with target-block highlighting.
  - **Export Playlist…** copies every local audio file of a saved playlist and a portable `.m3u8` into a folder chosen by the user (for example a USB drive). An empty destination receives the files directly; a non-empty one gets a playlist-named subfolder so existing content is not mixed or overwritten. Remote or missing tracks are skipped.
  - Existing playlists auto-save immediately after adding files, removing tracks, or drag-and-drop reordering; an unsaved `NEW PLAYLIST` still prompts before closing.
  - 4-state playback mode button: Normal (stop at end; manual Next still wraps to the first track), Repeat Playlist (loop forever), Shuffle Playlist (non-repeating random cycle with URI-based history — Previous/Next replay the exact shuffled order, then reshuffle forever), and Repeat Single Track.
  - Edit basic track tags (title, artist, album, year) for **MP3/ID3v2** files from the track context menu via TagLib; changes appear immediately and are written back to the file. Other formats stay read-only for now.
  - Bulk tag editing: with multiple tracks selected, **Change Album…** and **Change Artist…** update only that field for every selected MP3 while preserving the other tags and the embedded cover; non-MP3 tracks are skipped.
  - The playback panel hides the album line when the file has no album tag instead of displaying `Unknown Album`.
  - **Search Cover** submenu offers **Artist + Album** and **Artist + Title** queries, each with Google, Yandex, DuckDuckGo or Bing; the chosen image search opens in the default browser with a prefilled `<artist> <album|title> cover` query (missing tags fall back to the available ones).
  - Moving a track file to Trash asks for confirmation with its filename; removing it from a playlist stays immediate. Playlists allow repeated tracks; **Only Unique Tracks** removes duplicates while keeping the first occurrence and order.
  - **Change Cover…** for MP3: picks an image, crops the largest centered square, shrinks it to at most 320×320 (no upscaling), flattens transparency onto white and embeds it as a JPEG q90 ID3 APIC picture. Images smaller than 200×200 are rejected.
  - **Bulk Change Cover…** applies one selected image to all selected MP3 tracks; other formats are skipped.
  - **Random Covers from Folder…** assigns shuffled images from a chosen folder to selected MP3 tracks, reusing images only after exhausting the folder.
  - Optional scrobbling to a custom HTTP endpoint: choose `GET`, `POST (form)` or `POST (JSON)`, define arbitrary headers and fields, map them to track metadata, player name/version or a 320×320 JPEG cover, and see server errors directly in Preferences.
  - Live track title (`110%`) and artist (`100%`) font size settings in Preferences with one-click reset.
  - Layout-independent keyboard shortcuts, type-to-search, `Ctrl+Tab` to switch Home/Playlists and `Alt+Up` to leave a playlist; `Ctrl+?` / `Ctrl+/` opens Keyboard Shortcuts.
  - Keyboard-first focus: arrows move an explicit focus highlight, `Esc` hides it and remembers the exact position, the next arrow restores that position, and `Enter` activates the highlighted track or playlist. The highlight also fades automatically after 5 seconds of inactivity.
  - Single-click the Playing counter (e.g. `6/10`) in the header bar to jump to the active playing playlist and scroll to the current track; double-click to toggle compact mode.
  - Symlink-safe canonical URI deduplication and automatic parent-folder disambiguation for duplicate playlist names.
- Supports most music file types, Samba and any other remote protocols (depends on GIO and GStreamer).
- Fast loading and parsing thousands of music files in very few seconds, monitor local changes.
- Low memory usage for large music collection with album covers (embedded and external), no thumbnail caches to store.
- Sorts tracks by title or artist in Home only; playlist pages keep their file/manual order. Every track row consistently shows the title on top and the artist underneath. Full-text searching is still available (including `artist:`, `album:`, `title:` filters).
- Fluent adaptive user interface for different screens (Desktop, Tablet, Mobile).
- Gaussian blurred cover as background, follows GNOME light/dark mode.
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

> [!NOTE]
> Prefer extracting with `tar -xzf`. Some GUI archivers drop executable bits from files, so `./install.sh` itself may fail with "Permission denied". In that case run `bash install.sh local` (or `chmod +x install.sh` first). The installer always restores the executable bit on the bundled `bin/gapless_ne` before installing it.

### Runtime Dependencies (Prebuilt Binary)

No compilers, Meson, Vala, or `-devel`/`-dev` packages are required. You only need standard desktop runtime libraries (`x86_64`, `glibc >= 2.34`, `GTK >= 4.12`, `Libadwaita >= 1.6`), GStreamer audio plugins, and `glib-compile-schemas`:

- **ALT Linux:**

  ```bash
  sudo apt-get install libgtk4 libadwaita glib2 libtag libsoup3 gstreamer1.0 gst-plugins-base1.0 gst-plugins-good1.0 gst-plugins-bad1.0 gst-plugins-ugly1.0 gst-libav
  ```

- **Ubuntu / Debian (24.04+ / Debian 13+):**

  ```bash
  sudo apt install libgtk-4-1 libadwaita-1-0 libglib2.0-bin libtag1v5 libtagc0 libsoup-3.0-0 gstreamer1.0-plugins-base gstreamer1.0-plugins-good gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly gstreamer1.0-libav
  ```

- **Fedora:**

  ```bash
  sudo dnf install gtk4 libadwaita glib2 taglib libsoup3 gstreamer1 gstreamer1-plugins-base gstreamer1-plugins-good gstreamer1-plugins-bad-free
  ```

- **Arch Linux:**

  ```bash
  sudo pacman -S gtk4 libadwaita taglib libsoup3 gstreamer gst-plugins-base gst-plugins-good gst-plugins-bad gst-plugins-ugly gst-libav
  ```

> [!TIP]
> On older distributions with GTK `< 4.12` or Libadwaita `< 1.6` (e.g. Ubuntu 22.04), build from source instead — compile-time version guards automatically adapt to older library versions.

## How to Build from Source

It is written in Vala, simple and clean code, with few third-party dependencies.

### Build Dependencies
In addition to the runtime libraries above, building from source requires `meson`, `ninja`, `valac`, `pkg-config`, `gettext`, a C compiler (`gcc`/`clang`), **a C++ compiler**, and development headers for GTK4, Libadwaita, GStreamer (`gstreamer-1.0`, `gstreamer-tag-1.0`, `gstreamer-pbutils-1.0`), libsoup 3, and the TagLib C/C++ bindings (`taglib_c`, `taglib`). The C++ compiler is a separate package: installing the C compiler alone is not enough.

- **ALT Linux:**

  ```bash
  sudo apt-get install meson ninja-build vala pkg-config gcc gcc-c++ gettext-tools libgtk4-devel libadwaita-devel gstreamer1.0-devel gst-plugins1.0-devel libtag-devel
  ```

> [!IMPORTANT]
> ALT Linux has no `g++` package, and `gcc-c++` installs only versioned binaries (`g++-13`, `x86_64-alt-linux-g++`) without the unversioned `/usr/bin/g++` symlink that Meson looks for. `./build.sh` detects these names automatically; when running Meson directly, pass `CXX=x86_64-alt-linux-g++` (or `CXX=g++-13`).
>
> ALT also ships two conflicting TagLib development packages. Install `libtag-devel` (TagLib 1.x, provides `taglib_c-0` and `taglib-0`, which this project uses). Do **not** install `taglib-devel` (TagLib 2.x): it conflicts with `libtag-devel` and exposes only `taglib-2` / `taglib_c-2`, which the build does not look for yet.
- **Ubuntu / Debian:**

  ```bash
  sudo apt install meson ninja-build valac gcc g++ gettext libgtk-4-dev libadwaita-1-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev libsoup-3.0-dev libtag1-dev libtagc0-dev
  ```

- **Fedora:**

  ```bash
  sudo dnf install meson ninja-build vala gcc g++ gettext gtk4-devel libadwaita-devel gstreamer1-devel gstreamer1-plugins-base-devel libsoup3-devel taglib-devel
  ```

- **Arch Linux:**

  ```bash
  sudo pacman -S meson ninja vala gcc gettext gtk4 libadwaita gstreamer gst-plugins-base-libs libsoup3 taglib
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
    ./release.py           # Publish the release to GitHub, Gitea and Forgejo
    ./install.sh local     # Install from source or extracted release archive
    ```

   See [RELEASING.md](RELEASING.md) for release automation and token setup.

   Or run Meson directly:

    ```bash
    meson setup build --buildtype=release
    meson install -C build
    ```

### Build Troubleshooting

- **`ERROR: Unknown compiler(s): [['c++'], ['g++'], ...]`** — the C++ compiler is missing. On ALT Linux install `gcc-c++` (`sudo apt-get install gcc-c++`); `./build.sh` then picks up `g++-13` / `x86_64-alt-linux-g++` automatically. For a direct Meson invocation use `CXX=x86_64-alt-linux-g++ meson setup build`.
- **`Run-time dependency taglib_c-0 found: NO`** or **`taglib-0 found: NO`** — the TagLib development headers are missing or the wrong TagLib major version is installed. On ALT Linux install `libtag-devel` (not `taglib-devel`); on Debian/Ubuntu use `libtag1-dev libtagc0-dev`; on Fedora `taglib-devel`; on Arch `taglib`.
- **Verify the dependencies before building:**

  ```bash
  command -v g++ || command -v x86_64-alt-linux-g++ || command -v g++-13
  pkg-config --modversion gtk4 libadwaita-1 gstreamer-1.0 gstreamer-tag-1.0 taglib_c-0 taglib-0
  ```

  If `pkg-config` reports a missing module, install the corresponding `-devel` package listed above.
