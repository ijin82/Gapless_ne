# Development Plan — Gapless_ne (Gapless Neuro)

This plan tracks the iterative development of **Gapless_ne (Gapless Neuro)**, forked from **Gapless (G4Music) v4.6.2** (commit `697adc7`).

**Workflow rule:** Complete one iteration at a time → build & run `./build.sh test` → manual UI verification → fix any regressions → move to the next iteration.

---

## Accepted Design Decisions

- **Display Name / Launcher Name:** `Gapless Neuro` (`Gapless NE` in application menu launcher)
- **Executable / Project Name:** `gapless_ne` (installed to `~/.local/bin/gapless_ne`, keeping upstream `g4music` untouched for side-by-side comparison)
- **Application ID (`app_id`):** `com.github.gapless_ne.GaplessNeuro` (isolated GSettings, D-Bus, MPRIS, and cache directories)
- **Version:** `5.11.0` (forked from upstream `4.6.2`; classic SemVer `vMAJOR.MINOR.PATCH`, bumped only on explicit command)
- **App Icon:** Original green vinyl disc with a crisp dark `ne` mark centered inside the top-right light metallic tonearm pivot circle (`cx=116`, `cy=12`) for clean visual distinction.
- **Hamburger → `Playlists` Click Behavior:** Opens the selected playlist as a library/browse view **without** interrupting or starting playback; if something is already playing, it continues playing. Must also provide a clear way to return to the main library (`Main Library`).
- **Default Save Location for New Playlists:** Save new `.m3u` playlists in the user's `Music` folder (`UserDirectory.MUSIC`); if unavailable or non-existent, fall back to the user's home directory (`Environment.get_home_dir ()`).
- **Per-Iteration Delivery:** After every completed iteration, update `DEV_PLAN.md`, create a git commit, and run `./build.sh install` to deploy the release binary to `~/.local/bin/gapless_ne` with application-menu launcher & icons (no Desktop shortcut).

---

## Iteration Overview
- [x] **Iteration 0** — Foundation (`AGENTS.md`, `build.sh`, `README.md`, `DEV_PLAN.md`)
- [x] **Iteration 1** — Fork Rebranding, Isolated Identity & `ne` Icon (+ unit tests)
- [x] **Iteration 2** — Known Playlists Storage & Empty Playlist Support (+ unit tests)
- [x] **Iteration 3** — Hamburger Menu `Playlists` Submenu, Switching & Management (Req 0, 0.1, 0.2, 0.3) (+ unit tests & `MANUAL_TESTS.md`)
- [x] **Iteration 4** — `Ctrl+Click` / `Shift+Click` Multi-Selection (Req 1) (+ unit tests)
- [x] **Iteration 5** — Create Playlist from Selection (Req 2) (+ unit tests)
- [x] **Iteration 6** — Remove Selected Tracks from Playlist (Req 3) (+ unit tests)
- [x] **Iteration 7** — Add Selected Tracks to a Known Playlist (Req 4) (+ unit tests)
- [x] **Iteration 8** — Smart Multi-File Open, Canonical URI Dedup & Duplicate Name Disambiguation (+ unit tests)
- [x] **Iteration 9** — 4-State Playback Modes (Normal, Repeat Playlist, Non-Repeating Shuffle, Repeat One) & Sort Menu Cleanup (+ unit tests)
- [x] **Iteration 10** — Menu Cleanup, Unsaved `NEW PLAYLIST` Workflow & Right-Click `Add Files` (+ unit tests)
- [x] **Iteration 11 (`5.0.0`)** — Remove Artists & Albums Modes, UI/Icon Polish & Symlink-Safe Playlists (+ unit tests)
- [x] **Iteration 12 (`5.1.0`)** — External File `NEW PLAYLIST` Workflow, Playlist Lifecycle Fixes, Context Menus & Classic SemVer Policy (+ unit tests)
- [x] **Iteration 13 (`5.2.0`)** — Playlist-Only Directional Drag-and-Drop, Track/Artist Font Size Settings, Layout-Independent Shortcuts & Cleanup (+ unit tests)
- [x] **Iteration 14 (`5.3.0`)** — URI-Based Shuffle History, Auto-Save Existing Playlists & Playing Badge Polish (+ unit tests)
- [x] **Iteration 15 (`5.3.2`)** — Installer/Build Robustness, In-Folder Playlist Tag Parsing, Test & i18n Coverage (+ unit tests)
- [x] **Iteration 16** — New Playlist Title Editing, Ctrl+S Save & Silent Missing-Playlist Cleanup (+ manual tests)
- [x] **Iteration 17** — Home as Music Folder, Queue Removal, Playlists Tab Cleanup & Home Rename (+ manual tests)
- [x] **Iteration 18 (`5.5.0`)** — Playlist Drag-and-Drop Reordering with Persisted Order (+ unit tests)
- [x] **Iteration 19** — Manual Tag Editing (Title, Artist, Album, Year) via TagLib (+ unit test)
- [x] **Iteration 20** — Search Cover via Browser & Context-Menu Cleanup (+ unit test)
- [x] **Iteration 21** — MP3 Cover Editing with Center Crop/Resize via TagLib C++ Bridge (+ unit tests)
- [x] **Iteration 22** — Dead-Code Cleanup after Queue/Playlist Refactors (+ manual checks)
- [x] **Iteration 23** — Playlist Dedup and Reliable Auto-Save (+ unit test)
- [x] **Iteration 24** — Duplicate-Friendly Playlists, Add Files Everywhere, Thumbnail Broadcast (+ tests)
- [x] **Iteration 25** — Confirmation Before Moving Files to Trash
- [x] **Iteration 26** — Bulk Covers, Home-Only Sorting, Hotkey Cleanup
- [x] **Iteration 26** — Cover Search by Artist + Album or Artist + Title (+ unit test)
- [x] **Iteration 27** — Bulk Change of Album / Artist Tags for Multi-Selection (+ unit test)
- [x] **Iteration 28** — Title/Artist-Only Sorting and Uniform Track Rows (+ unit test)
- [x] **Iteration 29** — Hide Unknown Album in the Playback Panel (+ unit test)
- [x] **Iteration 30** — Dead-Code Cleanup after Sort-Mode Removal (no UI change)
- [x] **Iteration 31** — Export Playlist Files to a Chosen Folder (+ unit test)
- [x] **Iteration 32** — Fix Ctrl+/ Keyboard Shortcuts Dialog (+ manual check)
- [x] **Iteration 33** — Reliable Space Play/Pause Toggle (+ manual check)

---

## Iteration 0 — Foundation (Completed in Preparation)
- [x] Inspect codebase and verify Meson/Vala/GTK4/Adw/GStreamer build toolchain.
- [x] Create `AGENTS.md` with English-only policy, Vala/GTK4 conventions, and architectural boundaries.
- [x] Create `build.sh` helper script (`build`, `release`, `test`, `run`, `install`, `clean`).
- [x] Update `README.md` header with fork attribution and upstream base version (`v4.6.2`).
- [x] Create `DEV_PLAN.md`.

---

## Iteration 1 — Fork Rebranding & Isolated Identity (Completed)
**Goal:** Rename the fork to **Gapless_ne (Gapless Neuro)** with version `4.6.2-ne.1` and isolated `app_id`, ensuring clean builds and passing validation tests.

**Changes:**
- [x] `meson.build`: set project name `gapless_ne`, version `4.6.2-ne.1`, `app_id = 'com.github.gapless_ne.GaplessNeuro'`.
- [x] `src/application.vala`, `src/main.vala`: update app name to `_("Gapless Neuro")`.
- [x] `src/ui/dialogs.vala`: update About dialog credits.
- [x] `data/app.desktop.in`, `data/app.service.in`: update `Name=Gapless NE`, `Exec=@bindir@/gapless_ne %U` / `@bindir@/gapless_ne --gapplication-service` (install launcher in applications menu only, no Desktop shortcut).
- [x] `data/app.gschema.xml`: update schema `path="/com/github/gapless_ne/GaplessNeuro/"` and `gettext-domain="gapless_ne"`.
- [x] `data/app.metainfo.xml.in`: update `<name>`, description, and add `<release version="4.6.2-ne.1" ...>` entry.
- [x] `src/gresource.xml` and `[GtkTemplate]` attributes: update GResource prefix to `/com/github/gapless_ne/GaplessNeuro`.
- [x] `data/icons/hicolor/scalable/apps/app.svg`: add clean `ne` badge to the right of center on the green vinyl background (shifted 5px left to `x=76`).

**Verification:**
- `./build.sh clean && ./build.sh test` (all 3 meson tests pass).
- `./build.sh run` launches **Gapless Neuro** with its own isolated GSettings and cache directory.

---

## Iteration 2 — Known Playlists Storage & Empty Playlist Support (Completed)
**Goal:** Persist a list of known playlists in GSettings, load them reliably (even if stored outside `music-dir`), and support empty playlists without dropping them.

**Changes:**
- [x] `data/app.gschema.xml`: add `known-playlists` key (`type="as"`, default `[]`, summary `"Known playlist file URIs"`).
- [x] `src/utils/music-loader.vala`: allow loading valid empty playlists (`name != null`), add `load_known_playlists_async` to load known playlists stored outside `music-dir` and gracefully skip missing files.
- [x] `src/ui/store-panel.vala`: keep open `Playlist` stack pages even when track count is 0 (only pop if removed from library), and auto-remember playlists on open.
- [x] `src/application.vala`: add `known_playlists_changed` signal, `get_known_playlists`, `is_known_playlist`, `remember_playlist`, `forget_playlist`, `delete_playlist_file_async`, `get_default_playlist_dir`, and auto-remember on save/rename/open (**req 0.1**).

**Verification:**
- `./build.sh test` passes (especially `Validate schema file`).
- Open/create a playlist → verify its URI is stored in `known-playlists`.
- Restart app → playlist is still remembered and accessible even if empty or outside `music-dir`.

---

## Iteration 3 — Hamburger Menu `Playlists` Submenu & Switching (Req 0, 0.1, 0.2, 0.3) (Completed)
**Goal:** Expose known playlists directly in the top-left hamburger menu (`primary_menu`) for fast switching, plus actions to forget or delete a playlist.

**Changes:**
- [x] `src/gtk/store-panel.ui` & `src/ui/store-panel.vala`: add dynamic `Playlists` submenu in `primary_menu` with `Main Library`, known playlists list (opens playlist as library without interrupting playback), `Open Playlist File…`, and `Manage Known Playlists…`.
- [x] `src/ui/known-playlists-dialog.vala`: add `KnownPlaylistsDialog` to browse, forget (remove from config only, **req 0.2**), or delete playlist file with confirmation (moves only the playlist file to Trash, never deletes audio files, **req 0.3**).
- [x] `src/ui/dialogs.vala`: add `create_playlist_file_filter` and `show_open_file_dialog`.
- [x] `src/action-handles.vala` & `src/application.vala`: add `open-main-library`, `open-playlist`, `open-playlist-file`, `forget-playlist`, `delete-playlist`, and `manage-playlists` actions.
- [x] `src/ui/music-widgets.vala`: expose `Remove from Known Playlists` and `Delete Playlist File…` in the playlist context menu and open playlist header menu.

**Verification:**
- `./build.sh test`.
- Open hamburger menu → `Playlists` lists all remembered playlists.
- Clicking a playlist switches to it; opening a new playlist adds it to the list.
- Removing from known list keeps the `.m3u` file on disk.
- Deleting a playlist removes only the `.m3u` file (audio files remain intact) and updates both the menu and library.

---

## Iteration 4 — `Ctrl+Click` (and `Shift+Click`) Multi-Selection (Req 1) (Completed)
**Goal:** Enable natural desktop multi-selection of tracks/items in the library and playlists using `Ctrl+Click` (and `Shift+Click` for ranges).

**Changes:**
- [x] `src/utils/selection-utils.vala`: add pure `compute_modifier_selection` logic for `Ctrl+Click` toggle, `Shift+Click` range, and `Ctrl+Shift+Click` additive range.
- [x] `src/ui/music-list.vala`: attach capture-phase `Gtk.GestureClick` on list items to detect `CONTROL_MASK` and `SHIFT_MASK`, enter `multi_selection = true` automatically (even with `single_click_activate`), and toggle/range-select without triggering playback.
- [x] Add `Escape` key handler (`Gtk.EventControllerKey`) to cleanly exit `multi_selection` mode (prompting to save if modified).
- [x] Ensure the 3-second auto-unselect timer only runs when not in `multi_selection` mode.
- [x] Add unit test `/iter4/modifier_selection` in `tests/test-gapless-ne.vala` and checklist in `MANUAL_TESTS.md`.

**Verification:**
- `./build.sh test`.
- `Ctrl+Click` on multiple songs in `Playing`, `Albums`, `Artists`, and `Playlists` toggles selection without playing.
- `Shift+Click` selects a range; `Escape` clears selection and exits selection mode.
- Regular single-click playback still works as before when `Ctrl` is not pressed.

---

## Iteration 5 — Create Playlist from Selection (Req 2) (Completed)
**Goal:** Allow creating a new playlist directly from the selected tracks in one streamlined flow.

**Changes:**
- [x] `src/utils/known-playlists.vala`: add `sanitize_playlist_filename` and `build_unique_playlist_file` (avoids overwriting existing `.m3u` files).
- [x] `src/ui/dialogs.vala`: add `show_new_playlist_dialog` prompting for a playlist name and showing the target save directory (`Music` or `$HOME`).
- [x] `src/application.vala`: add `create_playlist_from_selection_async` saving selected tracks to `<name>.m3u`, registering in `MusicLibrary` and `known-playlists`, and showing a confirmation toast with a `"Show"` button.
- [x] `src/ui/music-list.vala`: add **Create Playlist…** button (`folder-new-symbolic`) to the selection toolbar and multi-selection context menu (`Button.CREATE`).
- [x] Add unit test `/iter5/create_playlist_from_selection` in `tests/test-gapless-ne.vala` and checklist in `MANUAL_TESTS.md`.

**Verification:**
- `./build.sh test`.
- Select tracks with `Ctrl+Click` → click **Create Playlist** → enter name → `.m3u` file is created, appears in `Playlists` tab and hamburger `Playlists` menu.

---

## Iteration 6 — Remove Selected Tracks from Playlist (Req 3) (Completed)
**Goal:** Make removing selected tracks from an open playlist smooth, safe, and keyboard-accessible.

**Changes:**
- [x] `src/ui/music-list.vala`: guard `Button.REMOVE` with `_editable`, clear selection & anchor after removal to prevent accidental shifted removals, and distinguish icon/label (`list-remove-symbolic`, *Remove from Playlist* / *Remove from Queue*) from destructive file deletion.
- [x] Support pressing `Delete` / `KP_Delete` while in `multi_selection` on an editable playlist to remove selected tracks without touching audio files on disk.
- [x] Add `get_store_as_playlist ()` and use it in `save_if_modified ()` so saving while a search filter is active never drops hidden tracks.
- [x] Verify removing the last track leaves the playlist open and saves cleanly as an empty playlist.
- [x] Add unit test `/iter6/remove_selected_tracks` in `tests/test-gapless-ne.vala` and checklist in `MANUAL_TESTS.md`.

**Verification:**
- `./build.sh test`.
- Open a playlist → `Ctrl+Click` several tracks → click Remove or press `Delete` → tracks disappear from playlist, audio files remain on disk, saving persists changes across restarts.

---

## Iteration 7 — Add Selected Tracks to a Known Playlist (Req 4) (Completed)
**Goal:** Allow adding selected tracks directly to any known playlist with minimal friction.

**Changes:**
- [x] `src/utils/known-playlists.vala`: add `append_unique_uris` with deduplication and added-track count.
- [x] `src/application.vala`: add `append_playlist_to_uri_async` (deduplicates tracks, updates `MusicLibrary` & open playlist view, remembers URI, shows `"Added N track(s) to \"<Playlist>\""` or `"Already in \"<Playlist>\""` toast), and route `PlaylistDialog` new-playlist creation through `create_playlist_from_selection_async`.
- [x] `src/ui/playlist-dialog.vala`: subscribe to `known_playlists_changed` (with clean disconnect on `closed ()`) so known playlists stay in sync.
- [x] `src/ui/music-list.vala`, `src/ui/window.vala`, `src/action-handles.vala`: add **Add to Known Playlist** submenu in the multi-selection context menu (`win.add-to-known`) for 1-click appending to any known playlist (excluding the currently open playlist).
- [x] Add unit test `/iter7/append_to_known_playlist_dedup` in `tests/test-gapless-ne.vala` and checklist in `MANUAL_TESTS.md`.

**Verification:**
- `./build.sh test`.
- Select tracks with `Ctrl+Click` → add to a known playlist via context menu or toolbar button → verify tracks are appended without duplicates and persisted in the `.m3u` file.

---

## Iteration 8 — Smart Multi-File Open, Canonical URI Dedup & Duplicate Name Disambiguation (Completed)
**Goal:** Handle mixed audio + playlist opening without cyclic/duplicate queue pollution, merge multiple opened playlists cleanly, deduplicate known playlists across symlinks/paths, and disambiguate identical playlist titles in menus.

**Changes:**
- [x] `src/utils/known-playlists.vala`: add `canonicalize_playlist_uri` (via `Posix.realpath`) for path/symlink deduplication in `known-playlists`, and `build_disambiguated_playlist_labels` to append minimal parent folder path (or filename) only when titles collide.
- [x] `src/utils/playlist-file.vala`: add `is_playlist_uri` and ignore nested playlist references inside `.m3u`/`.pls` files to prevent cycles.
- [x] `src/utils/music-loader.vala` & `src/application.vala`: when opening mixed audio + playlist files, skip playlists for the playback list while still registering & remembering them in `known-playlists`; when opening only playlist file(s), merge them into one deduplicated playback list with a summary toast for 2+ playlists.
- [x] `src/ui/store-panel.vala` & `src/ui/music-list.vala`: display disambiguated labels in Hamburger → `Playlists` and `Add to Known Playlist` submenus.
- [x] Add unit tests `/iter8/canonical_uri_and_symlink_dedup`, `/iter8/disambiguate_playlist_names`, `/iter8/mixed_vs_playlists_only_open` and update `MANUAL_TESTS.md`, `README.md`, `app.metainfo.xml.in` (`4.8.0-ne`).

---

## Iteration 9 — 4-State Playback Modes & Non-Repeating Shuffle (Completed)
**Goal:** Replace the single-loop toggle with a 4-state playback mode cycle (Normal, Repeat Playlist, Shuffle without repeats, Repeat Single Track) and remove Shuffle from the Sort By menu.

**Changes:**
- [x] `src/utils/playback-mode.vala`: add `PlaybackMode` (`NORMAL`, `REPEAT_ALL`, `SHUFFLE`, `REPEAT_ONE`) and `PlaybackOrder` Fisher-Yates shuffle deck (plays every track once per cycle with zero repeats, reshuffles forever avoiding back-to-back repeats across cycle boundaries, and supports `Previous` history).
- [x] `data/app.gschema.xml`: add persistent `playback-mode` key (`0..3`), narrow `sort-mode` range to `0..4`.
- [x] `src/application.vala` & `src/utils/mpris.vala`: integrate `playback_mode` and `PlaybackOrder` into gapless `next_uri_request`, `on_player_end` (stops cleanly at end in `NORMAL`), `play_next`, `play_previous`, and MPRIS `Shuffle` / `CanGoNext` / `CanGoPrevious`.
- [x] `src/ui/play-bar.vala`: convert repeat toggle into a 4-state cycling button (dimmed repeat icon for Normal, active repeat icon for Repeat Playlist, active shuffle icon for Shuffle, active repeat-song icon for Repeat Single Track).
- [x] `src/gtk/store-panel.ui` & `src/utils/music-library.vala`: remove Shuffle from the Sort By menu and `toggle_sort` cycle (`SortMode.MAX = 4`).
- [x] Add unit test `/iter9/playback_modes_and_shuffle_cycle` in `tests/test-gapless-ne.vala`, bump version to `4.9.0-ne`, and update `MANUAL_TESTS.md`, `README.md`, `po/ru.po`.

---

## Iteration 10 — Menu Cleanup, Unsaved `NEW PLAYLIST` Workflow & Right-Click `Add Files` (Completed)
**Goal:** Remove `Play at Next`, `Add to Queue` (and associated dead code), restrict `Add to Playlist` to selected tracks, add an unsaved `NEW PLAYLIST` workflow in the hamburger `Playlists` submenu with right-click `Add Files` on empty playlist space, and prompt to save on exit.

**Changes:**
- [x] `src/action-handles.vala`, `src/ui/music-widgets.vala`, `src/ui/music-list.vala`: remove `Play at Next` (`ACTION_PLAY_AT_NEXT`, `Button.INSERT`), `Add to Queue` (`ACTION_ADD_TO_QUEUE`, `Button.QUEUE`, `_has_add_to_queque`), and non-selection `Add to Playlist` (`ACTION_ADD_TO_PLAYLIST`, `parse_playlist_from_music_uri`); keep `Add to Playlist` strictly for multi-selected tracks.
- [x] `src/utils/known-playlists.vala` & `src/ui/dialogs.vala`: add `ensure_playlist_file_extension`, `create_audio_file_filter`, `create_all_files_filter`, and `show_open_files_dialog` (multi-file chooser).
- [x] `src/ui/store-panel.vala`, `src/ui/window.vala`, `src/ui/music-list.vala`: add `New Playlist` in Hamburger → `Playlists` opening an unsaved `NEW PLAYLIST` view (not written to disk), right-click `Add Files…` on empty space of new or existing playlists to add supported audio files from disk, and unsaved exit confirmation opening the Save File dialog and adding the saved playlist to `known-playlists`.
- [x] Add unit test `/iter10/new_playlist_extension_and_save` in `tests/test-gapless-ne.vala`, bump version to `4.10.0-ne`, and update `MANUAL_TESTS.md`, `data/app.metainfo.xml.in`, `po/ru.po`.

---

## Iteration 11 — Remove Artists & Albums Modes, UI/Icon Polish & Symlink-Safe Playlists (Completed)
**Goal:** Streamline the sidebar to Main Library (`Playing`) and `Playlists`, refine visual styling & app icon, and harden symlinked music directory playlist I/O.

**Changes:**
- [x] Removed Artists & Albums views, `Album`/`Artist` models, and related dead code; `Playlist` inherits directly from `Music`; enabled `Sort By` in playlists and removed `Random Play` / `SortMode.SHUFFLE`.
- [x] Enlarged list cover thumbnails (`51px` compact / `63px` normal), moved playing indicator to a high-contrast `.playing-badge` in the bottom-right corner of the cover, and moved the `ne` icon mark into the top-right tonearm pivot circle (`cx=116, cy=12`).
- [x] Added upstream Gapless attribution & links in About dialog (`⭐ Nanling (original Gapless)`, `⭐ Original Gapless Contributors`) and updated Website / Issues URLs to GitHub.
- [x] Fixed symlinked `Music` folder playlist saving/loading (`get_relative_path`, `load_playlist_file`, `parse_relative_uri`) + regression test `/iter11/symlink_music_dir_playlist_paths`.
- [x] Cleaned up track context menus (removed `Remove` from Main Library, renamed to `Remove from Playlist` and `Remove File to Trash`).

---

## Iteration 12 — External File `NEW PLAYLIST` Workflow, Playlist Lifecycle Fixes & Classic SemVer (Completed)
**Goal:** Fix external playlist/file launching, Playing counter navigation, library reload, deleted playlist cleanup, right-click playlist creation, and adopt classic GitHub-style SemVer.

**Changes:**
- [x] Fixed Vala `--enable-experimental-non-null` nullable `string? == string` pointer comparisons in `StorePanel.open_page ()` and `open_playing_page ()` (using `strcmp`), fixing both opening `.m3u` playlists from the file manager and single-clicking the Playing counter (`6/10`) to jump to the active playlist while keeping double-click compact toggle and Home → Main Library.
- [x] Fixed `Ctrl+R` (`reload_library ()`) to delete `DirCache` and replace `_music_queue` so restored/new files appear immediately.
- [x] Styled the `Ctrl+Click` hint on **Multiple Select** in the hamburger menu as a right-aligned dimmed accelerator label.
- [x] Automatically remove deleted playlist files (internal or external, including symlinked folders) from `known-playlists` and the hamburger `Playlists` menu (`canonicalize_playlist_uri` parent-dir fallback + `MusicLoader.playlist_removed` signal + unit test).
- [x] Added right-click **New Playlist** context menu on empty space in the Playlists overview (`MusicList.setup_empty_area_menu`).
- [x] Externally opened audio files (file manager, CLI, drag-and-drop) now always open and append in an unsaved `NEW PLAYLIST` and start playing immediately without polluting Main Library.
- [x] Adopted classic `MAJOR.MINOR.PATCH` / `vMAJOR.MINOR.PATCH` versioning (bumped only on explicit user command) and documented temporary `/tmp/gapless_ne_debug.log` debugging workflow in `AGENTS.md`.
- [x] Regenerated `po/gapless_ne.pot` and updated all 36 `po/*.po` language files.

---

## Iteration 13 — Playlist-Only Directional Drag-and-Drop, Track/Artist Font Size Settings & Cleanup (Completed)
**Goal:** Restrict track drag-and-drop to reordering within editable playlists with directional insertion and clean target-block highlighting, remove the legacy `grid-mode` toggle, and add live font size settings for track title and artist.

**Changes:**
- [x] `src/ui/music-list.vala` & `src/gtk/style.css`: restricted drag-and-drop strictly to editable playlists (`_editable && _music_node is Playlist`), replaced approximate cell math with exact `Gtk.Widget.pick ()` hit-testing, fixed `_binding_items` out-of-order `bind`/`unbind` corruption, implemented directional insertion (before target when dragging up, after target when dragging down), suppressed the outer `:drop(active)` outline, and drew a crisp 2px rounded accent border around only the target track block.
- [x] `src/gtk/preferences.ui`, `src/ui/preferences.vala`, `data/app.gschema.xml`, `src/ui/store-panel.vala`, `src/ui/music-list.vala`: removed legacy `grid-mode` setting (Playlists overview always uses card grid) and added live `title-font-size` (default `110%`) and `artist-font-size` (default `100%`) settings with one-click reset buttons (`edit-undo-symbolic`).
- [x] `src/application.vala`: added live `Gtk.CssProvider` (`STYLE_PROVIDER_PRIORITY_USER`) updating `.title-leading` and `.title-secondly` immediately on change.
- [x] `src/gtk/help-overlay.ui`, `src/gtk/style.css`, `src/ui/music-list.vala`: documented `Delete` / `Escape` playlist selection shortcuts in Keyboard Shortcuts, removed unused `tabbar` CSS rule and `_item_size` field, and refreshed all 36 `po/*.po` files.

---

---

## Iteration 14 — URI-Based Shuffle History, Auto-Save Existing Playlists & Playing Badge Polish (`5.3.0`) (Completed)
**Goal:** Make shuffled playback predictable by recording played URIs, replay them with Previous/Next, auto-save edited existing playlists without prompts, and optically center the playing badge.

**Changes:**
- [x] `src/utils/playback-mode.vala`: extended `PlaybackOrder` with a URI history and a played set — `advance_next` replays forward history after `advance_prev`, then picks a random unplayed track; `advance_prev` walks backward and skips deleted tracks; completing a cycle reshuffles while avoiding back-to-back repeats; manual track selection (`sync_manual_selection`) starts a fresh cycle; playlist add/remove/reorder edits are tolerated by resolving URIs at playback time.
- [x] `src/application.vala`: wired `PlaybackOrder` into manual Next/Previous, end-of-stream gapless transitions, and MPRIS; documented that manual Next wraps around in `NORMAL` mode (via `REPEAT_ALL` order) while automatic end-of-stream playback stops at the last track.
- [x] `src/ui/music-list.vala`: added `auto_save_if_existing_playlist` — existing playlists save immediately after adding files, removing tracks, and drag-and-drop reordering; unsaved `NEW PLAYLIST` still prompts.
- [x] `src/gtk/style.css`: increased left padding of the playing badge icon by 3px for optical centering.
- [x] Added unit tests `/playback/boundaries`, `/playback/shuffle_history`, `/playback/shuffle_peek_and_manual_selection`, `/playback/shuffle_deleted_and_invalid_index`, and documented manual shuffle/auto-save checks in `MANUAL_TESTS.md`.

**Verification:**
- `./build.sh test` (unit tests + desktop/schema validation).
- Shuffle: Previous replays the exact reversed history; Next replays forward history before choosing a random unplayed track; deleted tracks are skipped.
- Auto-save: editing an existing playlist persists immediately without a prompt; leaving an unsaved `NEW PLAYLIST` still asks to save.

---

## Iteration 15 — Installer/Build Robustness, In-Folder Playlist Tag Parsing, Test & i18n Coverage (`5.3.2`) (Completed)
**Goal:** Make source and prebuilt installation resilient to missing executable bits and stale build directories, fix playlist rows that showed file names instead of tags, and close the test/documentation/i18n gaps.

**Changes:**
- [x] `install.sh`: accept a prebuilt binary when the file exists but is not executable (GUI archivers drop the mode), restore the mode explicitly, and report it; run the source build with `GAPLESS_NE_PREFIX` instead of `PREFIX` to avoid clashing with nvm and other tools.
- [x] `build.sh`: recover from a half-initialized Meson directory (`build.ninja` missing) and re-run `meson configure` for release/install.
- [x] `src/utils/music-loader.vala`: parse tags for playlist items that are not merged into the playback list, so playlists discovered inside the music folder (or opened together with audio files) show artist/title instead of file names.
- [x] `README.md`: documented `gst-plugins1.0-devel` for ALT Linux and the executable-bit caveat for prebuilt archives.
- [x] Added regression tests `/playlist/items_inside_music_folder_tags`, `/iter12/deleted_playlist_signal`, `/iter13/playlist_order_roundtrip`, and `/iter13/font_settings_and_schema`; tests now write `TagCache` to `build/test-cache` (`XDG_CACHE_HOME`) instead of the user cache.
- [x] Hardened `PlaybackOrder` string comparisons with an explicit null-safe `uri_equal` helper.
- [x] `src/ui/music-list.vala`: removed tracks from open playlist pages (and their `.m3u` files) when the file is deleted outside the page via **Remove File to _Trash** or an external deletion, instead of leaving a dead entry.
- [x] `po/POTFILES.in`: registered `src/ui/mini-bar.vala` and `src/utils/music-library.vala`; regenerated `po/gapless_ne.pot` and all 36 `po/*.po` files, and translated the new `Untitled` string in `po/ru.po`.
- [x] Updated `DEV_PLAN.md`, `MANUAL_TESTS.md`, `README.md`, and `data/app.metainfo.xml.in`.

**Verification:**
- `./build.sh test` (`Validate desktop file`, `Validate schema file`, and unit tests).
- `./build.sh install` succeeds without nvm `PREFIX` warnings.
- Opening a playlist stored inside a symlinked `Music` folder shows extracted artist/title tags, not file names.
- Extracting a release archive with a permissions-dropping GUI archiver still installs via `./install.sh` or `bash install.sh`.

---

---

## Iteration 16 — New Playlist Title Editing, Ctrl+S Save & Silent Missing-Playlist Cleanup (Completed)
**Goal:** Let users name a new playlist in place and save it immediately (even when empty) without leaving the page, and remove remembered playlists whose files disappeared instead of showing an error.

**Changes:**
- [x] `src/ui/store-panel.vala`: enabled inline title editing for `NEW PLAYLIST`; committing the title opens the Save File dialog prefilled with the typed name. The Save action is now enabled for new playlists and refreshed when switching pages.
- [x] `src/ui/music-list.vala`: added `pending_save_name` so the typed title becomes the suggested `.m3u` filename; empty new playlists can be saved with `Ctrl+S`.
- [x] `src/application.vala`: `open_known_playlist_async` silently forgets a remembered playlist when its file no longer exists (the `Playlist file not found` toast is gone).
- [x] Updated `README.md`, `MANUAL_TESTS.md`, and the i18n template.

**Verification:**
- `./build.sh test`.
- `NEW PLAYLIST`: click the title, type a name, press Enter → Save File dialog with that name; `Ctrl+S` opens the same dialog; saving an empty playlist creates a valid `.m3u`.
- Opening a deleted remembered playlist removes it from Known Playlists silently.

---

---

## Iteration 17 — Home as Music Folder, Queue Removal, Playlists Tab Cleanup & Home Rename (Completed)
**Goal:** Make the Home tab a live view of the configured music folder, remove the user-visible playback queue and `playing.m3u` restore, and make the Playlists tab the only place for playlist management.

**Changes:**
- [x] `src/application.vala`: startup no longer restores `playing.m3u` or the recent queue — the folder is always scanned and replaces Home; `Ctrl+R` rescans the folder and replaces Home; `insert_to_queue`, `save_queue_to_file`, `list_modified`, and the `playing.m3u` helper were removed.
- [x] `src/ui/music-list.vala`: `MainMusicList` no longer writes the queue to `playing.m3u`; the Playlists overview empty-area menu now offers both **New Playlist** and **Open Playlist File…**.
- [x] `src/ui/store-panel.vala`: renamed the tab from **Playing** to **Home**; removed the hamburger `Playlists` submenu and the Known Playlists management dialog path.
- [x] `src/action-handles.vala`: removed the `manage-playlists`, `open-playlist`, and `open-main-library` actions; deleted `src/ui/known-playlists-dialog.vala`.
- [x] `po/`: added translations for `Home` in all 36 languages and refreshed the template after removing obsolete strings.

**Verification:**
- `./build.sh test`.
- Startup shows the music folder in Home, never a previous queue; `Ctrl+R` rescans; dropping a file into the folder makes it appear.
- Playing a playlist does not change Home contents; playlists inside the music folder appear on the Playlists tab and are not duplicated in Home.
- Hamburger has no Playlists submenu; the Playlists overview context menu has New Playlist and Open Playlist File.

---

---

## Iteration 18 — Playlist Drag-and-Drop Reordering with Persisted Order (`5.5.0`) (Completed)
**Goal:** Let users reorder the Playlists tab by dragging cards, like tracks inside a playlist, and keep that order across restarts.

**Changes:**
- [x] `data/app.gschema.xml`: added the `playlist-order` string-array setting for the Playlists tab order.
- [x] `src/utils/known-playlists.vala`: added `get_playlist_order`, `set_playlist_order`, and `sync_playlist_order` (preserve existing order, append new playlists, drop stale entries).
- [x] `src/utils/music-library.vala`: `overwrite_playlists_to` accepts an optional order and appends unknown playlists alphabetically; `move_item_in_store` centralizes the directional move logic.
- [x] `src/ui/music-list.vala`: added playlist card drag-and-drop with a dedicated `PlaylistDrag` payload, target highlight, filter-aware index mapping, directional insertion (dragging down drops after the target, dragging up drops before it), and a `playlists_reordered` signal.
- [x] `src/ui/store-panel.vala`: applies the stored order when filling the Playlists tab and saves the order after a drop or playlist add/remove.
- [x] Added unit tests `/iter18/playlist_order` and `/iter18/playlist_reorder_direction`.
- [x] Fixed `update_visible_stack` re-filling the Playlists tab with alphabetical order when it became visible, which discarded the saved order after restart.
- [x] Fixed the drop handler saving through `sync_playlist_order()` (which preserved the old order) instead of `set_playlist_order()`. After a drag the store order is now authoritative, while refresh still appends new playlists to the end.

**Verification:**
- `./build.sh test`.
- Drag a playlist card to a new position → the order changes and survives a restart.
- Dropping onto itself does nothing; dropping below the last row moves the card to the end.
- New playlists are appended; deleted playlists disappear without disturbing the rest.

---

---

## Iteration 19 — Manual Tag Editing (Title, Artist, Album, Year) via TagLib (Completed)
**Goal:** Allow fixing the basic track tags in-app and writing them back to the file.

**Changes:**
- [x] `meson.build`, `src/vapi/taglib_c-0.vapi`: added the TagLib C dependency (`taglib_c-0`) and vendored the matching Vala API name.
- [x] `src/utils/tag-writer.vala`: `write_basic_tags()` sets title/artist/album/year through TagLib, serialized with a mutex.
- [x] Tag editing is restricted to `.mp3` files (case-insensitive): `is_mp3_file()` gates both the context menu item and the action; other formats remain read-only.
- [x] `src/ui/tag-editor-dialog.vala`: added a dialog with Title/Artist/Album/Year entries, validation, Save/Cancel and error feedback.
- [x] `src/action-handles.vala`, `src/ui/music-widgets.vala`: added **Edit Tags** to the local-track context menu.
- [x] `src/application.vala`, `src/ui/music-list.vala`, `src/ui/store-panel.vala`, `src/ui/window.vala`: refresh the file mtime/tag cache, update `Music`, rebind visible rows and notify the play panel after saving.
- [x] Added unit tests `/iter19/tag_writing` and `/iter19/mp3_only` using `tests/data/sample.mp3` / `sample_cover.mp3`.
- [x] Refreshed `po/gapless_ne.pot` and translated the new dialog strings in all languages.

**Verification:**
- `./build.sh test`.
- Right-click a local track → **Edit Tags** → change fields → Save → the row updates immediately and the values persist after restart.
- Invalid year shows an error; unsupported/read-only files keep the dialog open with an error.

---

---

## Iteration 20 — Search Cover via Browser & Context-Menu Cleanup (Completed)
**Goal:** Replace the old in-app context-menu searches with a practical cover lookup that opens the user's browser, and keep the playback-panel search untouched.

**Changes:**
- [x] `src/utils/web-search.vala`: `build_cover_search_url()` builds encoded queries for Google, Yandex, DuckDuckGo and Bing.
- [x] `src/action-handles.vala`: added `search-cover-*` actions that open the default browser via `AppInfo.launch_default_for_uri()`.
- [x] `src/ui/music-widgets.vala`: added the **Search Cover** submenu and removed **Search Title / Search Album / Search Artist** from the track context menu.
- [x] Kept the playback-panel click search: it filters the currently open playlist, or the Home folder if no playlist is open.
- [x] Added unit test `/iter20/cover_search_url` and refreshed translations for the new label.

**Verification:**
- `./build.sh test`.
- Right-click a track → **Search Cover** → Google/Yandex/DuckDuckGo/Bing opens in the default browser with a prefilled query.
- The old Search items are gone from the context menu; clicking the title/artist/album on the playback panel still filters the library.

---

---

## Iteration 21 — MP3 Cover Editing with Center Crop/Resize via TagLib C++ Bridge (Completed)
**Goal:** Let users replace the embedded MP3 cover with a selected image, normalized to a centered square of at most 320×320.

**Changes:**
- [x] `src/gst/tag-cover.{h,cpp,vapi}`: C++ bridge that removes existing ID3v2 APIC frames and writes the new Front Cover picture via TagLib's C++ API.
- [x] `src/utils/image-utils.vala`: center-crop to the largest square, flatten transparency onto white, downscale only when larger than 320×320, encode JPEG q90, and reject source images smaller than 200×200.
- [x] `src/application.vala`: `change_cover_async()` loads/encodes the image, writes the APIC frame, refreshes the mtime/tag cache/`cover_key`, and reports validation errors to the UI.
- [x] `src/action-handles.vala`, `src/ui/music-widgets.vala`, `src/ui/dialogs.vala`: **Change Cover…** for MP3 with an image file filter.
- [x] `meson.build`: added the C++ language and TagLib C++ dependency (with `taglib`/`taglib-0` fallbacks).
- [x] Added unit tests `/iter21/cover_processing` and `/iter21/cover_writing`.
- [x] Added `/iter21/cover_fixtures`: generates `build/cover-test-output/` with original/processed images and `index.html` for visual verification.
- [x] Fixed center cropping to use `copy_area()` (the previous `composite()` offset did not move the source, producing left/top-aligned crops); the fixture test now asserts the centered accent stays in the middle.

**Verification:**
- `./build.sh test`.
- Change Cover on an MP3 → the row and play panel show the new cover immediately and after restart.
- Wide/tall images are center-cropped; images ≤320 are not upscaled; transparency is flattened onto white; images <200×200 are rejected with an error.
- Non-MP3 files do not offer the menu item.

---

---

## Iteration 22 — Dead-Code Cleanup after Queue/Playlist Refactors (Completed)
**Goal:** Remove leftovers from the removed playback-queue and old context-menu concepts.

**Changes:**
- [x] `src/ui/music-list.vala`: removed the Home "Remove from Queue" action, header button and Delete-key path. Removal now exists only for editable playlist pages; Home still offers Trash in the context menu.
- [x] Renamed `Application.music_queue`/`_music_queue` to `music_store`/`_music_store` to match the Home-as-folder model.
- [x] Removed unused `Music.get_date_string()`.
- [x] Refreshed POT/PO files; obsolete "Remove from Queue" strings are gone from the source.

**Verification:**
- `./build.sh test`.
- Home multi-selection shows Create/Add but no Remove; playlist pages still show Remove and respond to Delete.
- Trash remains available from the Home track context menu.

---

---

## Iteration 23 — Playlist Dedup and Reliable Auto-Save (Completed)
**Goal:** Allow cleaning duplicate tracks in a playlist and make edits persist immediately.

**Changes:**
- [x] `src/utils/music-library.vala`: `remove_duplicate_items_from_store()` keeps the first occurrence of each URI, preserves order and returns the removed count.
- [x] `src/ui/music-list.vala`: added **Only Unique Tracks** to the playlist track and multi-selection context menus; it updates the store, marks the playlist modified and saves immediately.
- [x] Added **Only Unique Tracks** to the playlist empty-area menu next to **Add Files…**.
- [x] Escape now exits multi-selection through a capture-phase key controller, even when the grid view would consume the key.
- [x] `PlaylistDialog` now uses the persisted playlist order and a minimum width of 860px so four playlist cells fit per row.
- [x] `src/ui/music-list.vala`: `save_if_modified()` now queues a follow-up save when one is already running and copies the saved playlist back into the page node, so quick edits are not lost.
- [x] Added unit test `/iter22/deduplicate_playlist`.

**Verification:**
- `./build.sh test`.
- Add duplicate tracks to a playlist → **Only Unique Tracks** keeps one copy of each URI in original order and persists after restart.
- Remove tracks → switch away and restart; the playlist file no longer contains them.

---

---

## Iteration 24 — Duplicate-Friendly Playlists, Add Files Everywhere, Thumbnail Broadcast (Completed)
**Goal:** Let a playlist contain intentional repeats, make Add Files reachable in long playlists, and eliminate missing startup covers.

**Changes:**
- [x] `Playlist.add_music()` no longer deduplicates by URI; `Add to Playlist`, `Add Files…` and playlist loading preserve repeated entries.
- [x] Removed the obsolete **Add to Known Playlist** submenu and its helpers.
- [x] Added **Add Files…** to the track and multi-selection context menus inside playlists, so long playlists do not need an empty area.
- [x] `Show` now explicitly syncs `current_list` with the opened playlist page.
- [x] `Thumbnailer` emits `thumbnail_loaded`; `StorePanel` refreshes covers in every open list. Concurrent thumbnail requests retry instead of leaving placeholder dots.
- [x] Added `/iter23/allow_duplicate_playlist_items`; updated the duplicate-subtitle test.

**Verification:**
- `./build.sh test`.
- Add the same file several times via Add Files / Add to Playlist; repeats are kept and persisted.
- Only Unique Tracks removes repeats.
- Opening a playlist right after startup shows all covers without Ctrl+R.

---

---

## Iteration 25 — Confirmation Before Moving Files to Trash (Completed)
**Goal:** Prevent accidental destructive file operations while keeping playlist removal quick.

**Changes:**
- [x] `src/ui/dialogs.vala`: added `show_confirmation_dialog()` with a cancel default and a destructive confirm response.
- [x] `src/action-handles.vala`: `Remove File to Trash` now asks `Move “<filename>” to Trash?` before calling the portal.
- [x] Playlist removal remains immediate and is intentionally not confirmed.
- [x] Translated the heading, body and confirm button.

**Verification:**
- `./build.sh test`.
- Cancel keeps the file; confirming moves it to Trash and removes its playlist entries.
- Remove from Playlist does not show a confirmation dialog.

---

## Iteration 26 — Cover Search by Artist + Album or Artist + Title (Completed)
**Goal:** Let the user choose which metadata is used for a cover search, then pick the image search engine.

**Changes:**
- [x] `src/utils/web-search.vala`: added `CoverSearchMode` and an optional mode argument to `build_cover_search_url()`; `ARTIST_TITLE` builds `<artist> <title> cover`, falling back to the album when the title is empty.
- [x] `src/action-handles.vala`: added `search-cover-title-*` actions alongside the existing `search-cover-*` actions; `search_cover()` selects both the engine and the query mode from the action name.
- [x] `src/ui/music-widgets.vala`: **Search Cover** now contains **Artist + Album** and **Artist + Title** submenus, each with Google, Yandex, DuckDuckGo and Bing.
- [x] Added `/iter26/cover_search_modes` covering both query modes, all engines, and missing title/artist fallbacks.
- [x] Updated `README.md` and `MANUAL_TESTS.md`.

**Verification:**
- `./build.sh test`.
- Right-click a track → **Search Cover** → **Artist + Album** / **Artist + Title** → choose an engine; the browser opens the matching query.
- Tracks without a title or artist fall back to the remaining tags.

---

---

## Iteration 27 — Bulk Change of Album / Artist Tags for Multi-Selection (Completed)
**Goal:** Let the user change the album or artist tag for every selected MP3 at once without touching the other tags.

**Changes:**
- [x] `src/utils/tag-writer.vala`: added `TagField` and `write_tag_field()`, which rewrites only the album or artist field through TagLib.
- [x] `src/application.vala`: added `edit_tag_field_bulk_async()`, applying the new value to all native MP3 tracks in the selection, refreshing caches, lists and the playback panel; non-MP3 files are skipped.
- [x] `src/ui/tag-editor-dialog.vala`: added `BulkTagEditorDialog` with a single entry, the selected-track count and save progress.
- [x] `src/ui/music-list.vala`: the multi-selection context menu now has **Change Album…** and **Change Artist…** when at least one MP3 is selected.
- [x] Added `/iter27/bulk_tag_fields` verifying that only the requested field changes and the rest of the tags survive.
- [x] Updated `README.md`, `MANUAL_TESTS.md` and the PO catalogs.

**Verification:**
- `./build.sh test`.
- Select several MP3 tracks → right-click → Change Album… / Change Artist… → enter a value → Save; only that tag changes in all files, covers and other tags remain.
- Mixed selection with FLAC/OGG: those files are skipped and the hint reports it.

---

---

## Iteration 28 — Title/Artist-Only Sorting and Uniform Track Rows (Completed)
**Goal:** Remove the confusing album/recent sort modes and the track-number prefixes they introduced, leaving only the two useful orders.

**Changes:**
- [x] `src/utils/music-library.vala`: `SortMode` now contains only `ARTIST` and `TITLE`; added `is_valid_sort_mode()` / `normalize_sort_mode()` so old saved values migrate to Title.
- [x] `src/utils/music.vala`: removed the unused album, artist/album, recent and insertion-order comparators.
- [x] `src/ui/music-widgets.vala`: `MusicEntry.set_titles()` always renders the title on top and the artist underneath, with no track-number prefixes.
- [x] `src/gtk/store-panel.ui`: the Sort By menu now has only **Artist** and **Title**.
- [x] `src/ui/store-panel.vala`: sort icon updates for the two remaining modes; factory recreation for text changes is no longer needed.
- [x] `src/action-handles.vala`: `Ctrl+M` toggles between Artist and Title only.
- [x] `data/app.gschema.xml`: `sort-mode` range narrowed to `1..3`, default `3` (Title); invalid legacy values are normalized on startup.
- [x] Added `/iter28/sort_modes` and refreshed PO catalogs.

**Verification:**
- `./build.sh test`.
- Open Home → Sort By → only Artist and Title; no album or recent modes.
- Tracks always show title first and artist second; no `1. `, `2. ` or similar prefixes.
- Old `sort-mode=2` setting switches to Title on the next launch.

---

---

## Iteration 29 — Hide Unknown Album in the Playback Panel (Completed)
**Goal:** Do not show the synthetic `Unknown Album` placeholder in the now-playing panel when the file has no album tag.

**Changes:**
- [x] `src/utils/music.vala`: added `has_known_album`, treating both an empty album and `UNKNOWN_ALBUM` as missing.
- [x] `src/ui/play-panel.vala`: the album label is hidden unless `has_known_album` is true, so the title/artist layout closes up cleanly.
- [x] `src/utils/web-search.vala`: reused `has_known_album` for cover search query construction.
- [x] Added `/iter29/known_album`.

**Verification:**
- `./build.sh test`.
- Play an MP3 without an album tag → the playback panel shows title and artist only, with no `Unknown Album` line.
- Play a track with a real album tag → the album line appears as before.

---

---

## Iteration 30 — Dead-Code Cleanup after Sort-Mode Removal (Completed)
**Goal:** Remove metadata and helpers that became unused after album/recent sorting was deleted.

**Changes:**
- [x] `src/utils/music.vala`: removed the unused `genre`, `track` and `disc` fields, their GStreamer tag updates and their tag-cache serialization; filename numeric-prefix stripping is preserved without storing a track number.
- [x] `src/utils/tag-cache.vala`: bumped `MAGIC` to `TAG4` so caches written with the old field layout are rebuilt instead of misread.
- [x] `src/utils/music.vala`: dropped the unnecessary `virtual` modifier from `get_abbreviation()` (no overrides exist).
- [x] `src/ui/music-list.vala`: removed the unused `node` / `node_uri` locals in `button_command()`.
- [x] Audited declarations, constants, signals and fields for remaining unreferenced symbols; only the MPRIS `raise()` export and the test-facing `is_known_playlist_uri()` remain intentionally unreferenced by application code.

**Verification:**
- `./build.sh clean && ./build.sh test`.
- Playback, tag editing, cover lookup and all existing unit tests still pass.

---

---

## Iteration 31 — Export Playlist Files to a Chosen Folder (Completed)
**Goal:** Copy every audio file of a saved playlist into a user-selected folder (USB drive, phone, etc.) without hunting for files on disk.

**Changes:**
- [x] `src/utils/playlist-file.vala`: added `PlaylistExportResult`, `build_unique_file()`, `build_unique_directory()` and `export_playlist_files()`; an empty destination receives files directly, a non-empty one gets a unique playlist-named subfolder, repeated source URIs share one copy, existing files get a `(2)` suffix, and a portable `.m3u8` is written next to the files.
- [x] `src/action-handles.vala`: added the `export-playlist` action with a folder chooser, background copy via `run_async`, and summary toast.
- [x] `src/ui/music-widgets.vala`: added **Export Playlist…** to the saved-playlist context menu; the playlist header split menu inherits it automatically.
- [x] `po/POTFILES.in`: registered `src/utils/playlist-file.vala` for the new user-visible strings.
- [x] Added `/iter31/playlist_export` covering collision-safe names, repeated source entries, missing files and the generated `.m3u8`.

**Verification:**
- `./build.sh test`.
- Right-click a saved playlist → **Export Playlist…** → choose a folder → files and a `.m3u8` appear in it.
- Existing files with the same names are not overwritten; repeated playlist entries share one exported file.
- Remote or missing tracks are skipped and reported in the toast.

---

---

## Iteration 32 — Fix Ctrl+/ Keyboard Shortcuts Dialog (Completed)
**Goal:** Make the shortcuts window actually open from `Ctrl+/`, `Ctrl+?` and the application menu.

**Root cause:** `src/gtk/help-overlay.ui` was embedded in GResource, but no `GtkShortcutsWindow` instance was ever loaded or attached to the window. The built-in `win.show-help-overlay` action therefore had nothing to display.

**Changes:**
- [x] `src/ui/window.vala`: load `help-overlay.ui`, keep one `Gtk.ShortcutsWindow`, set it transient for the main window, and hide (not destroy) it on close.
- [x] Replaced the built-in/undocumented action with an explicit `app.show-shortcuts` action that presents the loaded window.
- [x] `src/action-handles.vala`: registered `Ctrl+?` / `Ctrl+/` accelerators for the new action.
- [x] Updated the keyboard-shortcuts menu item to `app.show-shortcuts` and replaced action-name lookups inside `help-overlay.ui` with explicit accelerators, so GTK renders the key combinations even though the shortcuts window is presented standalone.
- [x] Removed reliance on the GTK 4.18-deprecated `set_help_overlay()` API.
- [x] `to_latin_keyval()` now searches all configured keyboard groups for an ASCII mapping, so shortcuts work when a Cyrillic layout is active.
- [x] `Ctrl+/` also accepts the keypad divide key (`KP_Divide`).
- [x] The shortcut path activates the application action without a redundant `app.` prefix, matching the working `Ctrl+,` path (`application.activate_action ("preferences")`).

**Verification:**
- `./build.sh test`.
- Press `Ctrl+/` or `Ctrl+?` → the Keyboard Shortcuts window opens with accelerators visible next to every label.
- Repeat with the Russian layout active and with the keypad `/` key.
- Menu → **Keyboard Shortcuts** → the same window opens.
- Close it and open it again from either entry point.

---

---

## Iteration 33 — Reliable Space Play/Pause Toggle (Completed)
**Goal:** Make `Space` toggle playback regardless of which widget currently has focus, while keeping it usable for typing.

**Root cause:** `Space` only worked when focus happened to be on a `Gtk.Button` (GTK activates the focused button with Space). After focus moved to a list or another widget, the key did nothing.

**Changes:**
- [x] `src/ui/window.vala`: capture plain `Space` / keypad `Space` at the window level and activate `app.play-pause`, unless the focused widget is a `Gtk.Editable` (search box, title editor, etc.).
- [x] `src/gtk/help-overlay.ui`: listed both `Space` and `Ctrl+P` for Play/Pause.

**Verification:**
- `./build.sh test`.
- Press `Space` with focus in Home, a playlist, the header bar or a card → playback toggles.
- Focus the search field or a playlist title entry and press `Space` → a space character is typed instead.
- `Ctrl+P` still toggles playback.

---

---

## Iteration 26 — Bulk Covers, Home-Only Sorting, Hotkey Cleanup (Completed)
**Goal:** Add bulk cover workflows, keep sorting exclusive to Home, and clean up shortcuts/help.

**Steps:**
- [x] **Step 1:** Bulk cover from one image in the multi-selection tag menu; skip non-MP3 silently; one completion toast; deduplicate repeated files; unit + manual tests.
- [x] **Step 2:** Random covers from a selected image folder; each selected MP3 gets an image, shuffled so images are reused only after exhaustion; unit + manual tests.
- [x] **Step 3:** Remove the sort control from playlist pages and the playlists overview; keep it only in Home. Remove `Ctrl+M` and its help entry.
- [x] **Step 4:** Remove `Ctrl+F` (add type-to-search mention), remove `Ctrl+S` shortcut, Save List action and hamburger entry; add `Ctrl+Click` help; add `Ctrl+Tab` Home ↔ last Playlists view; add `Alt+Up` playlist → playlist list.
- [x] **Step 5:** Documentation, manual test checklist, full regression run.
- [x] **Step 6:** After Ctrl+Tab/Alt+Up, focus Home first track, playlist current track (or first), playlist list first card, or the playlist card left via Alt+Up.
- [x] **Step 7:** Home focus follows playback source; Esc hides the focus ring and remembers the position per view; arrow keys restore it.
- [x] **Step 8:** Leaving a playlist for the playlist list resets that playlist’s saved focus, so the next open starts at the first track even if it is playing.

**Verification:**
- `./build.sh test`.
- Manual checks per step in `MANUAL_TESTS.md`.

---

## Iteration 27 — Configurable Scrobbler (Completed)
**Goal:** Add a configurable HTTP scrobbler with user-defined headers/fields.

**Steps:**
- [x] **Step 1:** Scrobbler GSettings model and dialog: enable, URL, request mode (`GET`, `POST form`, `POST JSON`), dynamic headers and fields with literal/tag-variable values, validation and inline error. Add unit coverage for value encoding.
- [x] **Step 2:** Payload builder: title/artist/album/year/duration/bitrate/sample rate/cover/player/artist_title variables, numeric JSON values, URL-encoded GET/query and form bodies, cover as 320×320 JPEG base64.
- [x] **Step 3:** HTTP client with 7 s timeout, 20 s continuous-play trigger, 3 attempts 5 s apart, per-track success and repeat detection; testable transport/state machine.
- [x] **Step 4:** Application integration, per-session failure stop, in-memory error surface, settings-change reset and manual local-server verification.
- [x] **Step 5:** Bilingual README, DEV_PLAN, MANUAL_TESTS and regression run.

**Verification:**
- `./build.sh test`.
- Manual checks per step in `MANUAL_TESTS.md`.

---

## Bug Fix — Context Menu Internal Scrollbar (Completed)
**Goal:** Remove the internal scrollbar that appeared inside right-click context menus.

**Root cause:** `Gtk.PopoverMenu` builds the separators between menu sections from a deferred idle (`g_idle_add_full (G_PRIORITY_DEFAULT)`). The app created the popover and called `popup()` in the same button-release handler, so GTK presented the popup before those separators existed. The popup surface ended up 13 px shorter than the final menu, and `Gtk.PopoverMenu`'s internal `GtkScrolledWindow` became scrollable once the sections were added; the popup was not presented again afterwards.

**Changes:**
- [x] `src/ui/music-widgets.vala`: added `popup_menu_popover()` and use it for the track and playlist context menus.
- [x] `src/ui/play-panel.vala` and `src/ui/music-list.vala`: use the same deferred popup for the remaining dynamically created menus.
- [x] Verified on Wayland and X11 that the popup allocation equals its natural size and the internal adjustment stays non-scrollable.

**Verification:**
- `./build.sh test`.
- Right-click a track, a playlist card and the playback panel in maximized and narrow windows → no internal scrollbar.

---

## Iteration 28 — Auto-hide Focus Ring (Completed)
**Goal:** Fade the custom focus highlight after a short idle period without losing the remembered position.

**Steps:**
- [x] **Step 1:** Hide the `focus-item` highlight after 5 seconds of inactivity; reset the timer on focus movement/click; keep arrow restoration and `Esc` behavior intact.

**Verification:**
- `./build.sh test`.
- Manual checks in `MANUAL_TESTS.md`.

---

---

## Bug Fix — Layered Escape Priority (Completed)
**Goal:** Make `Esc` close one layer at a time in a predictable order.

**Changes:**
- [x] `src/ui/music-list.vala`: `hide_focus()` now reports whether the orange focus ring was actually visible and cleared.
- [x] `src/ui/store-panel.vala`: added `close_search()` to deactivate the search bar and clear the query.
- [x] `src/ui/window.vala`: `Esc` now handles exactly one step per press: focus ring → multi-selection → open search.
- [x] `src/ui/store-panel.vala`: after closing search, focus and scroll to the currently playing track when it belongs to the current view.

**Verification:**
- `./build.sh test`.
- With the focus ring, multi-selection and search open together, each `Esc` removes one layer in that order.
- Search closes reliably even when focus is elsewhere in the window.
- Closing search while a track is playing in the current Home/playlist restores the focus ring and scrolls to that track.

---

---

## Feature — Optional Direct-Only Music Folder (Completed)
**Goal:** Let Home include only files directly in the selected music folder while keeping nested playlists available on the Playlists tab.

**Changes:**
- [x] `data/app.gschema.xml`: added boolean `music-subfolders` (default `true`) and persisted it.
- [x] `src/application.vala`: library reloads when the option changes and passes it to the folder scan.
- [x] `src/gtk/preferences.ui` / `src/ui/preferences.vala`: added **Include tracks from subfolders** with a note that nested folders are still scanned for playlists.
- [x] `src/utils/music-loader.vala` / `src/utils/dir-cache.vala`: propagate inclusion flags through the directory scan; nested music is skipped when disabled, nested playlists are still discovered, and only applicable directories are monitored.
- [x] Added `/iter2/loader_subfolder_flag` covering recursive and direct-only scans with a nested playlist.
- [x] Updated `README.md`, `README_ru.md` and AppStream metadata.

**Verification:**
- `./build.sh test`.
- Disable **Include tracks from subfolders** → Home shows only direct audio files; nested playlists remain on the Playlists tab.
- Re-enable it → nested audio returns to Home after the automatic reload.

---

## Future Improvements (Backlog)
- None currently.
