# Development Plan — Gapless_ne (Gapless Neuro)

This plan tracks the iterative development of **Gapless_ne (Gapless Neuro)**, forked from **Gapless (G4Music) v4.6.2** (commit `697adc7`).

**Workflow rule:** Complete one iteration at a time → build & run `./build.sh test` → manual UI verification → fix any regressions → move to the next iteration.

---

## Accepted Design Decisions

- **Display Name:** `Gapless Neuro` (`Gapless_ne`)
- **Executable / Project Name:** `gapless_ne` (installed to `~/.local/bin/gapless_ne`, keeping upstream `g4music` untouched for side-by-side comparison)
- **Application ID (`app_id`):** `com.github.gapless_ne.GaplessNeuro` (isolated GSettings, D-Bus, MPRIS, and cache directories)
- **Version:** `4.6.2-ne.1`
- **App Icon:** Original green vinyl disc with a clean `ne` badge placed to the right of the center spindle on the green vinyl background for instant visual distinction.
- **Hamburger → `Playlists` Click Behavior:** Opens the selected playlist as a library/browse view **without** interrupting or starting playback; if something is already playing, it continues playing. Must also provide a clear way to return to the main library (`All Music` / `Playing`).
- **Default Save Location for New Playlists:** Save new `.m3u` playlists in the user's `Music` folder (`UserDirectory.MUSIC`); if unavailable or non-existent, fall back to the user's home directory (`Environment.get_home_dir ()`).
- **Per-Iteration Delivery:** After every completed iteration, create a git commit and run `./build.sh install` to deploy the release binary to `~/.local/bin/gapless_ne` with desktop launcher & icons.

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
- [x] `data/app.desktop.in`, `data/app.service.in`: update `Name=Gapless Neuro`, `Exec=@bindir@/gapless_ne %U` / `@bindir@/gapless_ne --gapplication-service`.
- [x] `data/app.gschema.xml`: update schema `path="/com/github/gapless_ne/GaplessNeuro/"` and `gettext-domain="gapless_ne"`.
- [x] `data/app.metainfo.xml.in`: update `<name>`, description, and add `<release version="4.6.2-ne.1" ...>` entry.
- [x] `src/gresource.xml` and `[GtkTemplate]` attributes: update GResource prefix to `/com/github/gapless_ne/GaplessNeuro`.
- [x] `data/icons/hicolor/scalable/apps/app.svg`: add clean `ne` badge to the right of center on the green vinyl background.

**Verification:**
- `./build.sh clean && ./build.sh test` (all 3 meson tests pass).
- `./build.sh run` launches **Gapless Neuro** with its own isolated GSettings and cache directory.

---

## Iteration 2 — Known Playlists Storage & Empty Playlist Support
**Goal:** Persist a list of known playlists in GSettings, load them reliably (even if stored outside `music-dir`), and support empty playlists without dropping them.

**Changes:**
1. `data/app.gschema.xml`: add `known-playlists` key (`type="as"`, default `[]`, summary `"Known playlist file URIs"`).
2. `src/utils/music-loader.vala` & `src/utils/music-library.vala`:
   - Allow loading valid empty playlist files (remove `uris.length > 0` rejection when the file is a valid playlist).
   - Add helper to load/register external playlists listed in `known-playlists` at startup so they appear in `MusicLibrary` even if outside `music-dir`.
   - Gracefully handle missing/moved playlist files (do not crash; allow removing stale entries).
3. `src/ui/store-panel.vala`:
   - Do not auto-pop an open `Playlist` stack page when its item count reaches 0 (`update_stack_pages`), so users can clear or create empty playlists safely.
4. `src/application.vala`:
   - Add `known_playlists` management methods: `remember_playlist (string uri)`, `forget_playlist (string uri)`, `get_known_playlists ()`, `delete_playlist_file_async (string uri)`.
   - Automatically remember any playlist when opened, created, saved, or loaded from CLI/drag-and-drop (**req 0.1**).

**Verification:**
- `./build.sh test` passes (especially `Validate schema file`).
- Open/create a playlist → verify its URI is stored in `known-playlists`.
- Restart app → playlist is still remembered and accessible even if empty or outside `music-dir`.

---

## Iteration 3 — Hamburger Menu `Playlists` Submenu & Switching (Req 0, 0.1, 0.2, 0.3)
**Goal:** Expose known playlists directly in the top-left hamburger menu (`primary_menu`) for fast switching, plus actions to forget or delete a playlist.

**Changes:**
1. `src/gtk/store-panel.ui` & `src/ui/store-panel.vala`:
   - Add a dynamic `Playlists` submenu in `primary_menu` populated from `known-playlists` (**req 0**).
   - Clicking a known playlist opens and switches to it (note: confirm whether clicking should open the view or also replace/play the queue).
   - Add **"Open Playlist File…"** item in the submenu so users can open any `.m3u`/`.pls` file from disk and automatically remember it (**req 0.1**).
   - Add **"Manage Known Playlists…"** (or per-playlist submenu / context menu items) providing:
     - **Remove from Known Playlists** (**req 0.2** — removes only from GSettings, keeps the file on disk).
     - **Delete Playlist File…** (**req 0.3** — confirmation dialog, moves only the `.m3u`/`.pls` file to Trash via `Portal.trash_file_async` / deletes only the playlist file without touching audio files, and removes it from `known-playlists` & `MusicLibrary`).
2. `src/action-handles.vala`:
   - Register actions for opening a known playlist, forgetting a known playlist, deleting a playlist file, and opening a playlist file via file chooser.
3. Also expose **Remove from Known Playlists** and **Delete Playlist File** in the playlist context menu (`create_menu_for_album` in `src/ui/music-widgets.vala`) and open playlist header bar.

**Verification:**
- `./build.sh test`.
- Open hamburger menu → `Playlists` lists all remembered playlists.
- Clicking a playlist switches to it; opening a new playlist adds it to the list.
- Removing from known list keeps the `.m3u` file on disk.
- Deleting a playlist removes only the `.m3u` file (audio files remain intact) and updates both the menu and library.

---

## Iteration 4 — `Ctrl+Click` (and `Shift+Click`) Multi-Selection (Req 1)
**Goal:** Enable natural desktop multi-selection of tracks/items in the library and playlists using `Ctrl+Click` (and `Shift+Click` for ranges).

**Changes:**
1. `src/ui/music-list.vala`:
   - Attach a `Gtk.GestureClick` (capture phase) on `_grid_view` / item widgets to detect `Gdk.ModifierType.CONTROL_MASK` (and `SHIFT_MASK`).
   - On `Ctrl+Click`:
     - Enter `multi_selection = true` automatically (even when `single_click_activate` is enabled).
     - Toggle selection state of the clicked item without triggering playback/activation.
   - On `Shift+Click`:
     - Select contiguous range from the last anchor item to the clicked item.
   - Add `Escape` key handler to cleanly exit `multi_selection` mode (prompting to save if modified).
   - Fix the 3-second auto-unselect timer so it never interferes with `Ctrl+Click` selection.

**Verification:**
- `./build.sh test`.
- `Ctrl+Click` on multiple songs in `Playing`, `Albums`, `Artists`, and `Playlists` toggles selection without playing.
- `Shift+Click` selects a range; `Escape` clears selection and exits selection mode.
- Regular single-click playback still works as before when `Ctrl` is not pressed.

---

## Iteration 5 — Create Playlist from Selection (Req 2)
**Goal:** Allow creating a new playlist directly from the selected tracks in one streamlined flow.

**Changes:**
1. `src/ui/music-list.vala`:
   - Add **"Create Playlist…"** button in `setup_selection_header_bar` and in the multi-selection context menu (`on_create_music_menu`).
2. `src/ui/dialogs.vala` / `src/application.vala`:
   - Add a clean **"New Playlist"** dialog (prompt for playlist name, optional folder/save-as choice defaulting to `music_folder` or a `Playlists` subfolder, sanitizing filename to `<name>.m3u`).
   - Save selected tracks to the new `.m3u` file, register it in `MusicLibrary`, and automatically add it to `known-playlists`.
   - Show a confirmation toast with a **"Show"** button to jump straight to the newly created playlist.

**Verification:**
- `./build.sh test`.
- Select tracks with `Ctrl+Click` → click **Create Playlist** → enter name → `.m3u` file is created, appears in `Playlists` tab and hamburger `Playlists` menu.

---

## Iteration 6 — Remove Selected Tracks from Playlist (Req 3)
**Goal:** Make removing selected tracks from an open playlist smooth, safe, and keyboard-accessible.

**Changes:**
1. `src/ui/music-list.vala`:
   - Ensure `Button.REMOVE` in the selection toolbar and multi-selection context menu is enabled only when `_editable` (playlist / playing queue) and disabled in read-only album/artist views.
   - Support pressing `Delete` key while in `multi_selection` on an editable playlist to remove selected tracks.
   - Never delete audio files on disk — only remove entries from the playlist model and mark `modified = true`.
   - Ensure removing tracks updates the playlist cleanly even when the last track is removed (relying on Iteration 2's empty-playlist support).
   - Ensure saving (`Ctrl+S` or switching away) persists the updated `.m3u` file and keeps `MusicLibrary` in sync.

**Verification:**
- `./build.sh test`.
- Open a playlist → `Ctrl+Click` several tracks → click Remove or press `Delete` → tracks disappear from playlist, audio files remain on disk, saving persists changes across restarts.

---

## Iteration 7 — Add Selected Tracks to a Known Playlist (Req 4)
**Goal:** Allow adding selected tracks directly to any known playlist with minimal friction.

**Changes:**
1. `src/ui/music-list.vala` & `src/ui/playlist-dialog.vala`:
   - Update `PlaylistDialog` to include all `known-playlists` (not just playlists found inside `music-dir`), with search and quick creation.
   - Add a **"Add to Known Playlist"** submenu inside the multi-selection context menu (and single-track context menu) listing known playlists directly for 1-click adding, alongside **"Add to Playlist…"** (dialog) for large lists.
2. `src/application.vala`:
   - Deduplicate tracks when appending to an existing playlist (already supported in `add_playlist_to_file_async`) and show an informative toast (e.g. `"Added 5 tracks to My Playlist"` or `"Already in playlist"`).
   - Ensure the target playlist is remembered in `known-playlists` and refreshed if currently open.

**Verification:**
- `./build.sh test`.
- Select tracks with `Ctrl+Click` → add to a known playlist via context menu or toolbar button → verify tracks are appended without duplicates and persisted in the `.m3u` file.

---

## Potential Gaps & Future Improvements to Discuss

Things intentionally flagged for discussion before or during implementation:
1. **Switching behavior in Hamburger → `Playlists`:** Should clicking a playlist in the hamburger menu:
   - *(A)* Open the playlist view (let user inspect/click a track to play), or
   - *(B)* Immediately load and replace the active playback queue and start playing?
2. **Default storage folder for newly created playlists:** Save `.m3u` files directly in `music_folder`, in `<music_folder>/Playlists/`, or ask via a Save dialog?
3. **Save Current Queue as Playlist:** Right now `Save List` only saves the internal `playing.m3u` cache. Adding **"Save Queue as Playlist…"** is a small, high-value addition.
4. **Playlist Playback Mode:** Currently clicking a track in a playlist inserts its tracks into the global `Playing` queue (`insert_after_current`). We can keep this or add a "Replace Queue & Play" action when switching playlists.
5. **Broken/Missing Tracks or Playlist Files:** When a known playlist file is moved or deleted externally, show a clear toast with an option to remove it from `known-playlists`.
