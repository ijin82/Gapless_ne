# Manual Testing Checklist — Gapless_ne (Gapless Neuro)

> **UI note (Iteration 17+):** the hamburger `Playlists` submenu, its `Main Library` item, and the Known Playlists management dialog were removed. The Home tab is the configured music folder; playlists are managed on the Playlists tab. Checklists for earlier iterations describe the UI as it was then.

Use this checklist to verify UI/UX behavior that cannot be fully covered by headless automated tests. Check off each item (`- [x]`) after verifying it on the installed release build (`~/.local/bin/gapless_ne`).

---

## Iteration 1 — Rebranding, Icon & Side-by-Side Installation
- [x] **Application menu launcher:** `Gapless NE` appears in the desktop application menu with the green vinyl icon carrying the **`ne`** badge to the right of the center spindle.
- [x] **No Desktop shortcut:** Installing via `./build.sh install` does NOT create a `.desktop` file on `~/Desktop`.
- [x] **Side-by-side coexistence:** Original `Gapless` (`g4music`) and `Gapless NE` (`gapless_ne`) can be installed and launched independently without overwriting each other's settings or playback state.
- [x] **About dialog:** Main Menu → *About* displays **Gapless Neuro**, version **`4.9.0-ne`**, website `https://gitea.wired-mind.ru/ijin82/Gapless_ne`, and the `ne` icon.
- [x] **Styling & shortcuts:** Dark/Light color scheme switching and *Keyboard Shortcuts* overlay work properly (verifying the updated GResource prefix).

---

## Iteration 2 — Known Playlists Storage & Empty Playlist Support
- [ ] **Auto-remember on open (req 0.1):** Opening any playlist from the *Playlists* tab records its URI in `known-playlists` (persists after restarting the app).
- [ ] **Auto-remember on save/create (req 0.1):** Creating or saving a playlist via *Add to Playlist…* → *New Playlist* automatically adds it to `known-playlists`.
- [ ] **Auto-remember on rename:** Renaming a playlist (clicking its title bar) keeps it in `known-playlists` and updates its displayed title in the menu.
- [ ] **Internal queue excluded:** The internal `playing.m3u` cache file NEVER appears in the known playlists list.
- [ ] **Empty playlist support:** Opening an empty `.m3u` file (or removing all tracks from an open playlist) keeps the playlist visible and open instead of closing the page or hiding it on restart.
- [ ] **External playlists (outside `Music`):** A known playlist saved in another folder (e.g., `$HOME` or `/tmp`) is still loaded and accessible after restarting the app.

---

## Iteration 3 — Hamburger `Playlists` Submenu, Switching & Management
- [ ] **Hamburger `Playlists` submenu (req 0):** Clicking the top-left hamburger menu shows **Playlists** at the top, containing:
  - *Main Library*
  - All remembered known playlists
  - *Open Playlist File…*
  - *Manage Known Playlists…*
- [ ] **Non-interrupting switching:** While a track is playing, open Hamburger → *Playlists* → click a playlist:
  - The playlist opens as a library/browse view.
  - Current playback continues uninterrupted (does NOT stop or auto-start the newly opened playlist).
- [ ] **Switching between multiple playlists:** Open one playlist, then switch to another via Hamburger → *Playlists* — the view switches cleanly to the newly chosen playlist.
- [ ] **Return to main library:** Open Hamburger → *Playlists* → *Main Library* — returns to the main library (`Playing`) without interrupting playback.
- [ ] **Open arbitrary playlist file (req 0.1):** Hamburger → *Playlists* → *Open Playlist File…* opens a file chooser (starting in `Music` or `$HOME`), loads the selected `.m3u`/`.pls`, opens it without interrupting playback, and remembers it in `Playlists`.
- [ ] **Forget known playlist (req 0.2):**
  - Via Hamburger → *Playlists* → *Manage Known Playlists…* → click **`-`** (*Remove from Known Playlists*), AND via playlist context menu → *Remove from Known Playlists*.
  - The playlist disappears from Hamburger → *Playlists*, the *Playlists* tab view (and closes if currently open), and the management dialog, while the `.m3u`/`.pls` file **remains on disk**.
- [ ] **Delete playlist file (req 0.3):**
  - Via *Manage Known Playlists…* → click Trash (*Delete Playlist File*), AND via playlist context menu → *Delete Playlist File…*.
  - A confirmation dialog explicitly states that audio files inside will not be deleted.
  - Canceling leaves everything untouched.
  - Confirming moves **only the playlist file** to Trash, removes it from `known-playlists` and the *Playlists* tab, and **keeps all audio files intact on disk**.
- [ ] **Missing file handling:** Move or delete a remembered `.m3u` file externally, then:
  - Clicking it in Hamburger → *Playlists* shows a `"Playlist file not found"` toast without crashing.
  - Opening *Manage Known Playlists…* marks it as `"File not found"` and allows removing it from the known list via **`-`**.

---

## Iteration 4 — `Ctrl+Click` / `Shift+Click` Multi-Selection (Req 1)
- [ ] **`Ctrl+Click` enters multi-selection without playing:** In *Playing*, *Albums*, *Artists*, or an open *Playlist*, hold `Ctrl` and click a track/item — multi-selection mode activates (selection toolbar appears with `1/N`) and playback is NOT triggered or interrupted.
- [ ] **`Ctrl+Click` toggles multiple items:** Continue `Ctrl+Click`ing additional items to select them (`2/N`, `3/N`...) and `Ctrl+Click` an already-selected item to deselect it.
- [ ] **No premature deselection:** After `Ctrl+Click`ing a single item, wait >3 seconds — the selection remains active (the 3-second auto-unselect timer does not clear it).
- [ ] **`Shift+Click` range selection:** `Ctrl+Click` item A, then `Shift+Click` item B (either below or above A) — all items between A and B inclusively are selected.
- [ ] **`Ctrl+Shift+Click` additive range:** Keep existing selection while adding another range with `Ctrl+Shift+Click`.
- [ ] **`Escape` exits selection mode:** Press `Escape` while in multi-selection mode — selection clears and the selection toolbar hides cleanly (prompting to save if an open playlist was modified).
- [ ] **Normal single-click unchanged:** Without holding `Ctrl`/`Shift`, clicking a track or album still plays/opens it immediately as before.

---

## Iteration 5 — Create Playlist from Selection (Req 2)
- [ ] **Create from selection toolbar:** Select 2+ tracks using `Ctrl+Click` (or `Shift+Click`) → click the **Create Playlist…** button (`folder-new-symbolic`) in the selection toolbar → enter a playlist name and press `Enter` (or click *Create*).
- [ ] **Create from right-click menu:** With 1+ tracks selected in multi-selection mode, right-click → **Create Playlist…** → enter a name and confirm.
- [ ] **Default save directory:** Verify the dialog shows your `Music` folder (or `$HOME` if `Music` does not exist) and saves `<name>.m3u` there.
- [ ] **Auto-registration & toast:** After creation, multi-selection mode exits cleanly, a toast `"Created playlist \"<name>\""` appears with a **Show** button, and the new playlist immediately appears in both the *Playlists* tab and Hamburger → *Playlists*.
- [ ] **Duplicate name safety:** Creating another playlist with the same name creates `<name> (2).m3u` without overwriting the existing file.

---

## Iteration 6 — Remove Selected Tracks from Playlist (Req 3)
- [ ] **Remove via toolbar button:** Open a playlist → select 2+ tracks with `Ctrl+Click` → click **Remove from Playlist** (`-`) in the selection toolbar → selected tracks disappear from the playlist, selection resets cleanly, and the unsaved indicator (`•`) appears.
- [ ] **Remove via `Delete` key:** In an open playlist with 1+ tracks selected, press `Delete` → selected tracks are removed from the playlist without deleting any audio files on disk.
- [ ] **Remove via context menu:** Right-click selected tracks in an open playlist → **Remove from Playlist** works identically.
- [ ] **Read-only views protected:** In *Albums* or *Artists* view, multi-selection toolbar and context menu do NOT show a Remove button/item, and pressing `Delete` does nothing.
- [ ] **Empty playlist & persistence:** Remove all remaining tracks from a playlist, press `Ctrl+S` (or confirm save when exiting/switching) → the empty playlist remains open, persists across restart, and all audio files remain intact on disk.
- [ ] **Safe save with active search:** Filter an open playlist via Search (`Ctrl+F`), remove a matching track, and save (`Ctrl+S`) → clear search and verify all non-matching tracks are still present in the playlist.

---

## Iteration 7 — Add Selected Tracks to a Known Playlist (Req 4)
- [ ] **1-click add via context menu:** Select 2+ tracks with `Ctrl+Click` → right-click → **Add to Known Playlist** → pick a known playlist → tracks are appended to that `.m3u` file, multi-selection exits cleanly, and a toast `"Added N tracks to \"<Playlist>\""` appears with a **Show** button.
- [ ] **Deduplication feedback:** Select the same tracks again and add them to the same playlist → no duplicates are written and the toast reports `"Already in \"<Playlist>\""`.
- [ ] **Add via toolbar `Add to Playlist…` dialog:** Select tracks → click *Add to Playlist* in the selection toolbar → all known playlists (including external ones outside `Music`) appear in `PlaylistDialog`; choosing one appends with deduplication and toast feedback; clicking *New Playlist* opens the quick name dialog.
- [ ] **Current playlist excluded from submenu:** When selecting tracks inside an already-open playlist, the **Add to Known Playlist** submenu does not offer adding the playlist's tracks back into itself.

---

## Iteration 8 — Smart Multi-File Open, Canonical URIs & Duplicate Name Disambiguation
- [ ] **Mixed open (audio + playlists):** Drag-and-drop (or open via CLI) a folder or selection containing both `.mp3`/`.flac` files AND `.m3u` playlist(s) → only the audio files are added to the playing queue (no duplicates from the `.m3u`), while the `.m3u` playlist(s) are still remembered in Hamburger → *Playlists*.
- [ ] **Multiple playlists-only open:** Drag-and-drop (or open via CLI) 2+ `.m3u`/`.pls` files (with no audio files) → their tracks merge into a single deduplicated playing queue, a toast `"Opened N playlists (M tracks)"` appears, and all opened playlists are remembered in `known-playlists`.
- [ ] **Symlink / alternate path deduplication:** Open the same `.m3u` file directly and via a symlink in another directory → it appears only once in Hamburger → *Playlists* and *Manage Known Playlists…*.
- [ ] **Duplicate playlist names disambiguation:** Remember two different `.m3u` files with the same title (e.g. `Rock/fav.m3u` and `Jazz/fav.m3u` both titled `Favorites`) → Hamburger → *Playlists* and *Add to Known Playlist* display `Favorites (Rock)` and `Favorites (Jazz)`, while uniquely named playlists show no path suffix.
- [ ] **Playlists switcher icon always opens playlists list:** Open a specific playlist (either via the *Playlists* tab or Hamburger → *Playlists*), then click the **Playlists** icon in the top (or bottom) navigation bar (both while inside the playlist and after visiting another tab) → it always returns to the root list of all playlists.

---

## Iteration 9 — 4-State Playback Modes & Non-Repeating Shuffle
- [ ] **Sort By menu cleaned:** Open the *Sort By* menu in the top bar — *Shuffle* is no longer listed (only Album, Artist, Artist/Album, Title, Recent).
- [ ] **4-state button cycle (left of Play Previous):** Clicking the playback mode button cycles through:
  1. **Normal Playback** — dimmed/inactive repeat icon (no dot). Playing to the end of the playlist stops playback cleanly.
  2. **Repeat Playlist** — active repeat icon (no dot). Playing past the last track loops back to the first track forever.
  3. **Shuffle Playlist** — active shuffle icon. Plays tracks in random order without repeating any track until all tracks in the list have been played, then reshuffles and continues forever; *Play Previous* goes back through the shuffle history.
  4. **Repeat Single Track** — active repeat-song icon (with dot/1). Loops the current track forever.
- [ ] **Persistence:** Selected playback mode is remembered across app restarts.

---

## Iteration 10 — Menu Cleanup, New Playlist & Add Files (`4.10.0-ne`)

- [ ] **Play Menu Cleanup:** Open a playlist and click the dropdown arrow on the **Play** button in the header — `Play at Next`, `Add to Queue`, and `Add to Playlist…` are gone.
- [ ] **Track Context Menu Cleanup:** Right-click a single unselected track — `Play at Next`, `Add to Queue`, and `Add to Playlist…` are gone.
- [ ] **Selection Add to Playlist Still Works:** Select 1+ tracks with `Ctrl+Click` / `Shift+Click` — `Add to Playlist` still works from both the selection toolbar and right-click menu (while `Play at Next` and `Add to Queue` are removed).
- [ ] **New Playlist from Hamburger Menu:** Open Hamburger → `Playlists` → **New Playlist** — an empty playlist named `NEW PLAYLIST` opens immediately without creating any file on disk.
- [ ] **Right-Click Add Files (New & Existing Playlist):** Right-click on the empty space inside `NEW PLAYLIST` or any existing playlist — a context menu with **Add Files…** appears, opens a multi-file chooser for supported audio files, and adds the chosen tracks to the playlist.
- [ ] **Unsaved Exit Prompt (Discard):** Leave `NEW PLAYLIST` (Back button, switching tabs, or closing window) → click **No** in the confirmation dialog — playlist is discarded without writing a file.
- [ ] **Unsaved Exit Prompt (Save):** Add files to `NEW PLAYLIST`, try to leave → click **Yes** → choose folder & filename in the Save File dialog — playlist is saved to disk and automatically appears in **Known Playlists** (hamburger menu and Playlists tab).

---

## Iteration 11 — Remove Artists & Albums Modes (`5.0.0-ne`)

- [ ] **Two-Tab Sidebar:** Only **Playing** and **Playlists** icons appear in the top/bottom switcher (no Artists or Albums tabs).
- [ ] **Sort By in Playlists:** Open any playlist — the **Sort By** button is visible and sorts the playlist tracks immediately.
- [ ] **Search by Artist/Album/Title:** Right-click a track → **Search Artist** / **Search Album** / **Search Title** — filters tracks in the list cleanly without switching to removed tabs.

---

## Iteration 12 — External File `NEW PLAYLIST`, Playing Counter & Playlist Lifecycle (`5.1.0`)

- [ ] **Open `.m3u` from File Manager:** Double-click a `.m3u` file in Nautilus (both cold start and while running) → opens the playlist view, remembers it in Known Playlists, and starts playing track 1.
- [ ] **Open `.mp3` from File Manager:** Open an `.mp3` file from Nautilus (cold start or while another playlist is playing) → opens an unsaved `NEW PLAYLIST`, starts playing it, and does NOT pollute Main Library; opening a 2nd/3rd `.mp3` appends them to the same `NEW PLAYLIST`.
- [ ] **Playing Counter Single vs. Double Click:** Play a track from a playlist → click Home (`🏠`) to view Main Library → single-click `6/10` ("Playing") → jumps back to the playing playlist and scrolls to the active track; double-click still toggles compact mode.
- [ ] **Deleted Playlist Auto-Cleanup:** Delete a playlist file (in-app or in Nautilus, including symlinked `Music` folder) → disappears immediately from Known Playlists and the hamburger **Playlists** submenu.
- [ ] **Right-Click `New Playlist`:** Open the Playlists overview → right-click empty space → click **New Playlist** → opens unsaved `NEW PLAYLIST`.

---

## Iteration 13 — Playlist Drag-and-Drop & Font Size Settings

- [ ] **Playlist-Only Drag-and-Drop:** Verify dragging tracks works ONLY inside playlists (disabled in Main Library and Playlists overview); no big outer border appears around the whole list, only a rounded accent border on the target track block.
- [ ] **Directional Reorder (3×3 grid & 1-col list):** Drag a track upward onto a higher track → lands **before** it; drag a track downward onto a lower or last track → lands **after** it; repeat 15+ times rapidly and verify highlighting stays accurate on every cell.
- [ ] **Font Size Settings & Reset:** Open **Preferences** → adjust **Track title font size (%)** and **Artist font size (%)** → verify instant live update in the main window, persistence across restarts, and one-click Reset (`↺`) returning to `110%` / `100%`.
- [ ] **Keyboard Shortcuts (`Ctrl+?`):** Verify `Delete` (Remove Selected Tracks) and `Escape` (Exit Multiple Select) appear under the Playlist group.

---

## Iteration 14 — Shuffle History, Auto-Save & Playing Badge (`5.3.0`)

- [ ] **Shuffle History (Previous):** Start Shuffle Playlist with 6+ tracks, play several, then click Previous repeatedly → tracks replay in the exact reverse shuffled order.
- [ ] **Shuffle History (Next):** After stepping back with Previous, click Next → forward history is replayed in order; a new random unplayed track is chosen only after the history is exhausted.
- [ ] **No Repeats per Cycle:** Let a full playlist play in Shuffle → every track plays once before any repeats; after the cycle it reshuffles and avoids an immediate back-to-back repeat.
- [ ] **Manual Selection:** Click a specific track while in Shuffle → a fresh cycle starts from that track without stale history.
- [ ] **Playlist Edits Preserve Cycle:** Add/remove/reorder tracks while shuffling → playback continues without resetting the queue; deleted tracks are skipped by Previous/Next.
- [ ] **Auto-Save Existing Playlists:** Add a file, remove a track, or reorder tracks in an existing playlist → the `.m3u` updates immediately with no confirmation prompt.
- [ ] **Unsaved `NEW PLAYLIST` Still Prompts:** Leaving an unsaved `NEW PLAYLIST` still asks to save or discard.
- [ ] **Playing Badge:** The playing badge in the cover's bottom-right corner is optically centered.
- [ ] **Manual Next in Normal Mode:** In Normal mode, pressing Next on the last track wraps to the first track; letting a track end naturally on the last track stops playback.
- [ ] **Single-Track Shuffle:** A one-track playlist in Shuffle mode keeps repeating that track.

---

## Iteration 15 — Installer, Build & Playlist Tags (`5.3.1`)

- [ ] **Permission-Dropping Extraction:** Extract the release archive with a GUI archiver that drops executable bits → `./install.sh` may fail with "Permission denied"; run `bash install.sh local` instead → installation succeeds and prints `Restoring executable permission on bin/gapless_ne`.
- [ ] **No nvm `PREFIX` Warning:** Run `./install.sh` with nvm loaded in the shell → the `nvm is not compatible with the "PREFIX" environment variable` message does not appear.
- [ ] **Failed Configure Recovery:** Make `meson setup` fail (e.g. temporarily move a dependency), then fix it and rerun `./build.sh install` → the half-initialized `build/` directory is wiped and reconfigured automatically.
- [ ] **Playlists Inside Music Folder:** Put a `.m3u` next to audio files in the music folder (including a symlinked `Music` folder) and restart → playlist rows show extracted artist/title, not file names.
- [ ] **Mixed Open Still Tagged:** Open audio files together with a `.m3u` → the playlist view shows tags for its tracks.
- [ ] **Remove File to Trash from Playlist:** Right-click a track inside a saved playlist → **Remove File to _Trash** → the track disappears from the playlist view immediately, the `.m3u` is auto-saved without it, and the same track is removed from any other open playlist that contained it.
- [ ] **Deleted Playlist Reload Is a No-Op:** Delete a remembered playlist file externally, then try to open it → no stale library entry is created.
- [ ] **Checks:** `./build.sh test` is green and `po/ru.po` has no fuzzy or untranslated messages.

---

## Iteration 16 — New Playlist Title Editing, Ctrl+S & Silent Cleanup

- [ ] **Inline title for `NEW PLAYLIST`:** Create a new playlist → click its title → the title becomes editable (like saved playlists) → type a name and press Enter → the Save File dialog opens with that name suggested; choosing a folder saves the playlist and the header shows the saved name.
- [ ] **Cancel title save:** Repeat the step above and cancel the Save dialog → the header keeps `NEW PLAYLIST` and no file is created.
- [ ] **Ctrl+S on empty new playlist:** Create `NEW PLAYLIST` without adding tracks → press `Ctrl+S` → the Save File dialog opens; saving creates a valid empty `.m3u` that appears on the Playlists tab.
- [ ] **Ctrl+S on existing playlist:** Edit an existing playlist (add/remove/reorder) → press `Ctrl+S` → no dialog is shown and the `.m3u` is saved immediately.
- [ ] **Silent missing-playlist cleanup:** Delete a remembered `.m3u` file externally, then try to open it from the Playlists tab → it disappears from the tab without an error toast.

---

## Iteration 17 — Home as Music Folder, Queue Removal & Playlists Tab Cleanup

- [ ] **Home shows the folder:** Start the app after playing a playlist → Home shows the configured music folder, not the previous queue or playlist.
- [ ] **Live folder:** Drop a new audio file into the music folder → it appears in Home; delete a file → it disappears.
- [ ] **Ctrl+R:** Add/remove files on disk, press `Ctrl+R` → Home reflects the current folder contents.
- [ ] **No playlist leakage:** A `.m3u` inside the music folder appears on the Playlists tab, and its tracks are not listed in Home.
- [ ] **Playlist playback is independent:** Play a playlist, then open Home → Home still shows the folder; playback continues.
- [ ] **Home label:** The tab with the house icon is labelled **Home** (translated), not Playing.
- [ ] **Hamburger cleanup:** The hamburger menu has no `Playlists` submenu and no `Main Library` item; no Known Playlists dialog is reachable.
- [ ] **Playlists overview menu:** Right-click empty space on the Playlists tab → both **New Playlist** and **Open Playlist File…** are available.
- [ ] **Ctrl+S on Home:** Press `Ctrl+S` while Home is visible → nothing happens (no save dialog, no error), since Home is a folder view and not a queue.
- [ ] **Playlist context menu after dialog removal:** Right-click a playlist on the Playlists tab → *Remove from Known Playlists* and *Delete Playlist File…* are still available and work.
- [ ] **External playlist persistence:** Open an external `.m3u`, restart the app → it is still listed on the Playlists tab (it does not need to be inside the music folder).
- [ ] **Playing counter jump:** Play a playlist, open Home, then single-click the header counter → the app jumps back to the playing playlist; Home still shows the folder afterwards.
- [ ] **Open Playlist File from the tab:** Right-click empty space on the Playlists tab → *Open Playlist File…* opens a chooser and the selected playlist appears on the tab.
- [ ] **Restart without resume:** Quit while a playlist is playing and start again → nothing is auto-restored; Home starts from the folder listing.

---

## Iteration 18 — Playlist Drag-and-Drop Reordering

- [ ] **Basic reorder:** On the Playlists tab, drag a playlist card onto another card → the dragged playlist takes that position and the rest shift accordingly.
- [ ] **Directional insertion:** Drag a card **down** onto a lower card → it lands **after** that card (e.g. A onto C → B, C, A, D). Drag a card **up** onto a higher card → it lands **before** it (e.g. D onto B → A, D, B, C).
- [ ] **Up and down in a grid:** Verify reordering works across multiple rows (drag up-left, up-right, down-left, down-right) and the target card gets an accent border.
- [ ] **Drop at the end:** Drag a card below the last row → it moves to the end of the list.
- [ ] **No-op drop:** Drag a card onto itself (or release without moving) → the order does not change.
- [ ] **Persistence:** Reorder playlists, switch to the Playlists tab, restart the app while that tab is active → the Playlists tab keeps the new order (not alphabetical).
- [ ] **New playlist position:** Create/save a new playlist → it is appended at the end without disturbing the existing order.
- [ ] **Deleted playlist:** Delete a playlist → it disappears and the remaining order is preserved; restart keeps it.
- [ ] **With search active:** Type a filter, reorder two visible cards → the order updates correctly and persists after clearing the search.
- [ ] **Track drags do not reorder playlists:** Drag selected tracks from a playlist page over the Playlists tab → playlists are not reordered.

---

## Iteration 19 — Manual Tag Editing

- [ ] **Open editor:** Right-click a local track → **Edit Tags** → a dialog opens with Title, Artist, Album and Year prefilled.
- [ ] **Save and immediate refresh:** Change all four fields → Save → the dialog closes, a “Tags saved” toast appears, and the track row/play panel update without restarting.
- [ ] **Persistence:** Restart the app → the edited tags are still shown.
- [ ] **Year only:** Set only the year → the other tags stay unchanged.
- [ ] **Clear fields:** Clear artist/album and save → the row shows unknown artist/album while the file tags are empty.
- [ ] **Invalid year:** Enter letters or a year above 9999 → an error appears and the dialog stays open.
- [ ] **Cancel:** Change fields and press Cancel → nothing is written.
- [ ] **Read-only file:** Try editing a read-only file → an error is shown.
- [ ] **MP3 only:** Edit Tags appears for `.mp3` / `.MP3` files and is absent for FLAC, M4A, OGG and other formats.
- [ ] **Remote/non-local track:** No Edit Tags entry is offered.
- [ ] **Currently playing track:** Edit the playing track and verify playback still works after saving (or note any problem).

---

## Iteration 20 — Search Cover via Browser & Context-Menu Cleanup

- [ ] **Old search items removed:** Right-click a track in Home or a playlist → no `Search Title`, `Search Album` or `Search Artist` items.
- [ ] **Search Cover submenu:** The context menu has `Search Cover` with Google, Yandex, DuckDuckGo and Bing.
- [ ] **Google/Yandex:** Choosing either opens the default browser on the corresponding image search with `artist album cover` in the query.
- [ ] **DuckDuckGo/Bing:** Choosing either opens the expected image search page.
- [ ] **Unknown tags fallback:** For a track without artist/album, the query falls back to the title + `cover`.
- [ ] **Playback panel search still works:** Click the title/artist/album in the playback panel → it filters the open playlist; from the Playlists overview it switches to Home and filters the folder. (Overlaps the older search checks.)

---

## Iteration 21 — MP3 Cover Editing

- [ ] **MP3 only:** `Change Cover…` appears for MP3 files and is absent for FLAC/M4A/OGG.
- [ ] **Automated fixture preview:** Run `./build.sh test` → open `build/cover-test-output/index.html` and verify originals vs processed covers (wide/tall/large/medium/exact/too-small, white transparency background).
- [ ] **Basic replace:** Right-click an MP3 → Change Cover… → pick a JPG/PNG → Save → the row and playback panel show the new cover immediately.
- [ ] **Persistence:** Restart → the new embedded cover is still shown.
- [ ] **Center crop:** Use a wide image → the visible cover is a centered square, not stretched.
- [ ] **Downscale:** Use an image larger than 320×320 → the stored cover is 320×320.
- [ ] **No upscale:** Use an image between 200×200 and 320×320 → it stays at its original size.
- [ ] **Too small:** Use an image smaller than 200×200 → an error is shown and the MP3 cover is unchanged.
- [ ] **Transparency:** Use a PNG with transparency → transparent areas become white in the stored JPEG.
- [ ] **Cancel:** Cancel the file chooser → the current cover is unchanged.
- [ ] **Invalid file:** Pick a non-image file → an error/dialog path does not corrupt the MP3.
- [ ] **Other tags survive:** After changing the cover, title/artist/album/year remain intact.

---

## Iteration 22 — Dead-Code Cleanup

- [ ] **Home has no Remove:** In Home, select one or more tracks → context/header has no `Remove from Queue`/`Remove`; Delete does not remove rows.
- [ ] **Home still trashes:** Right-click a Home track → `Remove File to Trash` is still available.
- [ ] **Playlist Remove works:** Open a playlist, select tracks → `Remove from Playlist` and Delete still work; save state updates.
- [ ] **No queue wording:** Search the UI for `Queue`; only unrelated GStreamer/GTK wording remains.

---

## Iteration 23 — Playlist Dedup and Reliable Auto-Save

- [ ] **Immediate save after Remove:** Open an existing playlist, select a track → Remove from Playlist → switch pages or restart immediately; the track is gone from the file.
- [ ] **Unique tracks:** Put the same file twice (or more) in a playlist → right-click a track → Only Unique Tracks → one copy remains in the first position; duplicates are gone.
- [ ] **Unique in multi-selection:** Select several tracks → context menu has Only Unique Tracks; it applies to the whole playlist.
- [ ] **Unique in empty-area menu:** Right-click empty space in a playlist → menu has Add Files… and Only Unique Tracks.
- [ ] **Escape exits multi-selection:** Enter multi-selection, press Esc → selection mode closes without using the mouse.
- [ ] **Unique persistence:** After deduplication, restart → duplicates stay removed.
- [ ] **No duplicates:** Running Only Unique Tracks on an already unique playlist does nothing and shows no misleading toast.
- [ ] **Order kept:** After deduplication, the original order of the first occurrences is preserved.
- [ ] **Add to Playlist order:** Open Add to Playlist → playlists are in the same order as the main Playlists screen.
- [ ] **Add to Playlist width:** The dialog is wide enough for four playlist cards in one row.

---

## Iteration 24 — Duplicate-Friendly Playlists, Add Files, Covers

- [ ] **Add Files in a track menu:** Open a long playlist, right-click a track → Add Files… → the file chooser opens and tracks are appended.
- [ ] **Duplicates via Add Files:** Add the same file twice → both entries remain in the playlist and after restart.
- [ ] **Duplicates via Add to Playlist:** Select the same tracks again and add to the target → repeats are appended.
- [ ] **Only Unique still cleans:** After intentional repeats, Only Unique Tracks keeps first occurrences and removes the rest.
- [ ] **No Add to Known Playlist:** Multi-selection menu has Add to Playlist but no Add to Known Playlist.
- [ ] **Covers on startup:** Open a playlist immediately after launch → the first visible rows show covers, not gray dots.
- [ ] **Covers after restart:** Repeat startup 2–3 times; covers still load without Ctrl+R.

---

## Iteration 25 — Trash Confirmation

- [ ] **Confirmation appears:** Right-click a track → Remove File to Trash → dialog shows the filename with Cancel and Move to Trash.
- [ ] **Cancel is safe:** Press Cancel or Esc → file stays, playlist unchanged.
- [ ] **Confirm trashes:** Press Move to Trash → file goes to Trash and disappears from lists/playlists.
- [ ] **Playlist removal is immediate:** Remove from Playlist does not show the confirmation dialog.
- [ ] **Default is Cancel:** Press Enter without choosing → the file is not deleted.

---

## Iteration 26 — Cover Search by Artist + Album or Artist + Title

- [ ] **Nested menu:** Right-click a track → Search Cover → submenus `Artist + Album` and `Artist + Title`, each with Google, Yandex, DuckDuckGo and Bing.
- [ ] **Artist + Album:** Choose Google/Yandex/DuckDuckGo/Bing → the browser opens an image search for `<artist> <album> cover`.
- [ ] **Artist + Title:** Choose any engine → the browser opens an image search for `<artist> <title> cover`.
- [ ] **Missing title fallback:** For a track without a title, `Artist + Title` falls back to `<artist> <album> cover`.
- [ ] **Missing artist fallback:** For a track without an artist, both modes search by the remaining tag(s) plus `cover`.
- [ ] **Other menu items intact:** Edit Tags, Change Cover…, Show Tags…, Show Music File and the playback-panel search still work.

---

## Iteration 27 — Bulk Change of Album / Artist Tags

- [ ] **Menu availability:** Select two or more MP3 tracks (Ctrl+Click / Shift+Click) → right-click → `Change Album…` and `Change Artist…` are present.
- [ ] **Change Album:** Select several MP3s → Change Album… → enter a value → Save → every selected track shows the new album; title, artist, year and cover are unchanged.
- [ ] **Change Artist:** Same with Change Artist… → only the artist changes in all selected tracks.
- [ ] **Empty value:** Clear the entry and Save → the tag becomes Unknown (empty) without touching the other fields.
- [ ] **Mixed selection:** Select MP3 + FLAC/OGG → the dialog hint says other formats are skipped and only MP3 files are updated.
- [ ] **Single selection in multi-mode:** Long-press / Ctrl+Click one track then right-click → the bulk items are available and update that track.
- [ ] **Playback panel refresh:** If one of the edited tracks is playing, its title/artist/album in the playback panel updates immediately after saving.
- [ ] **Persistence:** Restart the app → the bulk-edited tags are still shown.
- [ ] **Cancel:** Cancel closes the dialog without writing any file.
- [ ] **No MP3 selection:** Select only non-MP3 files → the bulk tag items are hidden.

---

## Iteration 28 — Title/Artist-Only Sorting and Uniform Rows

- [ ] **Menu reduced:** Open `Sort By` → only `Artist` and `Title` are present; no `Album`, `Artist/Album` or `Recent`.
- [ ] **Title display:** Open Home and any playlist → every track row shows the track title on the first line and the artist on the second.
- [ ] **No numbers:** No `1. `, `2. `, disc numbers or other prefixes appear in track titles in any sort mode.
- [ ] **Artist sort:** Choose `Artist` → tracks are grouped by artist, then title; rows still look like title/artist.
- [ ] **Title sort:** Choose `Title` → tracks are ordered by title; rows are visually identical in structure to Artist sort.
- [ ] **Ctrl+M:** Press `Ctrl+M` repeatedly → only Artist and Title alternate.
- [ ] **Legacy setting migration:** Launch once with `sort-mode=2` in dconf → the app starts in Title mode and rewrites the setting to `3`.
- [ ] **Persistence:** Choose Artist, restart → Artist mode is restored; choose Title, restart → Title mode is restored.

---

## Iteration 29 — Hide Unknown Album in the Playback Panel

- [ ] **No album tag:** Play an MP3 whose album tag is empty → the playback panel shows title and artist only, without `Unknown Album`.
- [ ] **Real album:** Play a track with an album tag → the album line is visible.
- [ ] **Track switch:** Switch between a track without an album and one with an album several times → the album line appears and disappears correctly without leftover spacing.
- [ ] **No current track:** Stop playback or start with an empty library → no empty/unknown album line appears.

---

## Iteration 31 — Export Playlist Files

- [ ] **Menu item:** Right-click a saved playlist on the Playlists tab → `Export Playlist…` is present.
- [ ] **Folder chooser:** Choosing a folder starts the export; cancelling writes nothing.
- [ ] **Empty destination:** Choose an empty folder → audio files and the `.m3u8` are written directly into it, with no extra subfolder.
- [ ] **Non-empty destination:** Choose a folder that already contains files or folders → a new `<Playlist title>` subfolder is created and receives the files; existing content stays untouched.
- [ ] **Existing subfolder:** Export into a folder where `<Playlist title>` already exists → the export goes to `<Playlist title> (2)`.
- [ ] **Portable playlist:** A `<Playlist title>.m3u8` is created next to the files and references them by relative path.
- [ ] **No overwrite:** If the destination already has `Ameno.mp3`, the export writes `Ameno (2).mp3` and leaves the original untouched.
- [ ] **Repeated tracks:** A playlist containing the same file twice exports it once but keeps both entries in the `.m3u8`.
- [ ] **Missing/remote tracks:** They are skipped; the toast reports how many tracks were exported and skipped.
- [ ] **Long export:** The window stays responsive while copying large files.

---

## Iteration 32 — Keyboard Shortcuts Dialog

- [ ] **Ctrl+/? opens:** Press `Ctrl+/` or `Ctrl+?` → the Keyboard Shortcuts window opens.
- [ ] **Menu opens:** Open the app menu → `Keyboard Shortcuts` → the same window opens.
- [ ] **Reopen:** Close the window with Esc or the close button, then open it again with `Ctrl+/` → it opens again.
- [ ] **Accelerators listed:** The window shows the key combinations next to every label, including `Ctrl+?` and `Ctrl+/` for opening this window.
- [ ] **No duplicate windows:** Pressing the shortcut twice does not stack multiple shortcut windows.
- [ ] **Russian layout:** Switch to the Russian layout and press `Ctrl+/` → the window still opens.
- [ ] **Keypad slash:** Press `Ctrl` + the keypad `/` key → the window opens.

---

## Iteration 33 — Space Play/Pause

- [ ] **Home:** Click a track to start playback, click empty space, press `Space` → pause; press again → resume.
- [ ] **Playlist page:** Repeat inside a playlist; `Space` works regardless of selection.
- [ ] **Focused button:** Click the Play/Pause button, press `Space` → toggles exactly once.
- [ ] **Search field:** Focus the search box and press `Space` → a space character is typed and playback does not change.
- [ ] **Playlist title edit:** Rename a playlist and press `Space` → space is typed, playback unchanged.
- [ ] **Ctrl+P:** Press `Ctrl+P` → playback toggles as before.
- [ ] **Shortcut list:** The Keyboard Shortcuts window shows both `Space` and `Ctrl+P` for Play/Pause.

---

## Iteration 26 — Bulk Covers, Sorting, Hotkeys

### Step 1 — Bulk cover from one image

- [ ] Select several MP3 tracks → context menu has Change Cover… next to Change Album/Artist.
- [ ] Choose one image → all selected MP3s get the same cover, one completion toast appears.
- [ ] Select a mix of MP3 and FLAC/M4A/OGG → only MP3 files change; no warning/toast about skipped formats.
- [ ] Select the same MP3 twice via a duplicated playlist → it is written once and does not fail.
- [ ] Existing covers are replaced without an extra confirmation.
- [ ] Covers update immediately in all open lists and after restart.

### Step 2 — Random covers from a folder

- [ ] Select several MP3 tracks → context menu has Random Covers from Folder….
- [ ] Choose a folder with images → every selected MP3 receives a cover; one completion toast appears.
- [ ] Images are used in random order and are reused only after all images have been used once.
- [ ] Non-MP3 selections and invalid image files are skipped silently.
- [ ] An empty/non-image folder shows an error and changes nothing.
- [ ] Covers update immediately in all open lists and after restart.

### Step 3 — Sorting only in Home

- [ ] Home shows the sort button and sorting still changes Home order.
- [ ] Playlists overview has no sort button.
- [ ] Open playlist has no sort button.
- [ ] Changing Home sort order does not reorder an open playlist or its saved file.
- [ ] Ctrl+M no longer changes sorting or appears in Keyboard Shortcuts.

### Step 4 — Hotkeys and help

- [ ] Start typing anywhere in the library → search opens and receives the text (type-to-search).
- [ ] Ctrl+F no longer opens search; Ctrl+S no longer saves; Ctrl+M no longer exists.
- [ ] Hamburger menu has no Save List entry and no Ctrl+S hint.
- [ ] Ctrl+Tab from Home → last Playlists view (playlist page or playlist list); Ctrl+Tab again → Home.
- [ ] Ctrl+Tab from a playlist page → Home; again → the same playlist.
- [ ] Alt+Up inside a playlist → playlist list; Alt+Up on Home/list does nothing.
- [ ] Keyboard Shortcuts lists Search by Typing, Multiple Selection (Ctrl+Click), Switch Home/Playlists, Leave Playlist, and no removed shortcuts.

### Step 5 — Final regression

- [ ] Bulk single cover and random-folder cover both still work after the shortcut changes.
- [ ] Home sorting works; playlist order is unchanged.
- [ ] Ctrl+Tab, Alt+Up, type-to-search, Ctrl+Click and Escape work together.
- [ ] Trash confirmation still appears; playlist removal is immediate.
- [ ] Start the app twice and open a playlist: covers and playlists remain correct.

### Step 6 — Focus after Ctrl+Tab / Alt+Up

- [ ] Ctrl+Tab to Home → focus ring on the first Home track.
- [ ] Ctrl+Tab to the playlists overview → focus ring on the first playlist card.
- [ ] Ctrl+Tab to an already opened playlist while it is playing → focus ring on the currently playing track.
- [ ] Ctrl+Tab to an opened playlist while nothing from it is playing → focus ring on its first track.
- [ ] Alt+Up from a playlist → focus ring on the playlist card that was left.

### Step 7 — Focus hiding and Home playback rules

- [ ] Playing from a playlist → Ctrl+Tab to Home → focus ring on the first Home track.
- [ ] Playing from Home → Ctrl+Tab to Home → focus ring on the current playing Home track.
- [ ] In Home, playlist or playlists overview, press Esc → focus ring disappears but the app stays in the same mode.
- [ ] Move focus with arrows to row 5 / column 3 → Esc → any arrow restores exactly row 5 / column 3, not the first item.
- [ ] After Esc, subsequent arrows move from the restored position in the visible view (Home, open playlist, or playlist list).
- [ ] Ctrl+Tab to a playlist playing from that playlist → focus ring on the current track; otherwise on its first track.
- [ ] Alt+Up from a playlist → focus ring on the playlist card that was left.

### Step 8 — Reset playlist focus on exit

- [ ] Open a playlist, move focus to a later track, then Alt+Up/back/menu → playlist list.
- [ ] Reopen the same playlist (even if it is playing) → focus is on the first track.
- [ ] The playlist list keeps its own focus position.
- [ ] Ctrl+Tab directly between Home and an open playlist (without visiting the list) still applies the playback-aware focus rules.

---

## Iteration 27 — Configurable Scrobbler

### Step 1 — Settings and dialog

- [ ] Preferences → Scrobbling → Configure… opens the dialog.
- [ ] The default preset shows the example URL, `X-Secret-Key` header, and `song_title` / `duration` fields.
- [ ] Add/remove headers and fields; literal and tag-variable values both work.
- [ ] GET mode shows the cover-image warning; cover is available only in fields.
- [ ] Duplicate or empty header/field names show a validation error.
- [ ] An invalid URL shows an error and the dialog stays open.
- [ ] Save, reopen the dialog, and verify all values are restored.

### Step 2 — Payload variables

- [ ] `./build.sh test` covers JSON escaping, numeric values, form/query encoding and GET cover omission.
- [ ] The cover variable is a 320×320 JPEG, base64-encoded without a data URI prefix.
- [ ] `player` reports `Gapless Neuro 5.9.1`, and `artist_title` is available for compatibility.

### Step 3–4 — HTTP, trigger and errors

- [ ] A test endpoint receives exactly one request after 20 seconds of continuous playback.
- [ ] Pausing resets the 20-second counter; resuming waits 20 seconds again.
- [ ] HTTP error status and body appear in the scrobbler dialog; changing/saving settings clears them.
- [ ] Three consecutive failures stop scrobbler attempts for the session.
- [ ] A successful request is not repeated until the track changes or restarts from the beginning.
- [ ] Repeat One sends once per new pass after 20 seconds, not on every position update.
- [ ] GET omits the cover field; POST form and POST JSON include it.
- [ ] JSON numeric fields (`year`, `duration`, `bitrate`, `sample_rate`) are unquoted numbers.

### Step 5 — Documentation and localization

- [ ] `README.md` and `README_ru.md` both describe scrobbling and the new libsoup/GStreamer pbutils dependencies.
- [ ] Scrobbler UI strings are translated in Russian; other locales fall back to English until translated.
- [ ] `./build.sh test` passes all validation and unit tests.

---

## Bug Fix — Context Menu Internal Scrollbar

- [ ] Right-click a track in an open playlist → the menu has no internal scrollbar; the wheel does not scroll menu items.
- [ ] Right-click a playlist card in the Playlists view → no internal scrollbar.
- [ ] Right-click the playback panel cover → no internal scrollbar.
- [ ] Repeat in a maximized window and in a narrow (unmaximized) window, with rows near the top, middle and bottom of the list.
- [ ] The menu still opens at the pointer, closes on an outside click, and its items work.

---

## Iteration 28 — Auto-hide Focus Ring

- [ ] Focus a track with the keyboard; the orange ring disappears after 5 seconds.
- [ ] While navigating with arrows, the ring stays visible and the timer restarts.
- [ ] After the ring disappears, `Esc`/an arrow restores the same remembered position.
- [ ] `Enter` after auto-hide activates the remembered track.

---

## Bug Fix — Layered Escape Priority

- [ ] Focus a track so the orange ring is visible, then `Esc` → only the ring disappears.
- [ ] With multi-selection active and the orange ring visible, first `Esc` hides the ring, second `Esc` exits multi-selection.
- [ ] With search open and multi-selection active, `Esc` first exits multi-selection, then closes search.
- [ ] If only search is open, one `Esc` closes it and clears the query.
- [ ] Search closes with `Esc` even when focus is on a track/card rather than inside the search entry.
- [ ] After closing search, typing starts a new search again.
- [ ] `Esc` in the search entry closes the search instead of leaving it open.
- [ ] Play a track from the current Home/playlist, open search, then press `Esc` → the view scrolls to the playing track and restores the orange focus ring.
- [ ] Open search in a view where the playing track is not present, then `Esc` → no unrelated track is focused; the view stays usable.

---

## Feature — Optional Direct-Only Music Folder

- [ ] Preferences → Library shows **Include tracks from subfolders**, enabled by default.
- [ ] With it enabled, Home includes audio from nested folders.
- [ ] Disable it → Home immediately reloads and contains only audio files directly in the selected folder.
- [ ] A playlist file in a nested folder is still available on the Playlists tab after disabling the option.
- [ ] Re-enable it → nested audio returns to Home after reload.
- [ ] Adding/removing a direct audio file in the music folder still updates Home when monitor-changes is enabled.
- [ ] Open a playlist that references nested audio → its tracks still load and play normally.
