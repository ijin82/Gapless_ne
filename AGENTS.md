# AGENTS.md — Gapless_ne (Gapless Neuro)

This document defines the architecture, coding standards, and workflow rules for contributors and AI coding agents working on **Gapless_ne (Gapless Neuro)**, a fork of [Gapless (G4Music)](https://gitlab.gnome.org/neithern/g4music) v4.6.2.

---

## 1. Language & Documentation Policy

- **All code, identifiers, comments, UI source strings (`_("...")`), GSettings summaries, commit messages, and technical documentation in the repository MUST be written in English.**
- **`README.md` (English) and `README_ru.md` (Russian) are both first-class project documentation and MUST be kept in sync.** Any user-facing change to one README must be reflected in the other in the same change.
- **`README_ru.md` is the only place where Russian prose is allowed outside localization files (`po/*.po`).** Do not write Russian in code, comments, UI strings, GSettings summaries, other documentation, or commit messages.
- Localization belongs strictly in `po/*.po` files. Wrap every user-visible string in `_("...")` (in `.vala`) or set `translatable="yes"` (in `.ui`).
- Whenever you add a new `.vala` or `.ui` file containing translatable strings, register it in both `src/meson.build` and `po/POTFILES.in`.

---

## 2. Architecture & Module Boundaries

Keep changes cleanly separated along the existing module boundaries:

- **`src/utils/`** — Pure domain models (`Music`, `Album`, `Artist`, `Playlist`, `MusicLibrary`), playlist I/O (`playlist-file.vala`), caches (`tag-cache.vala`, `dir-cache.vala`, `cover-cache.vala`), `MusicLoader`, MPRIS, and XDG Portals.
  - **Rule:** Do NOT introduce GTK widget dependencies into `src/utils/`.
- **`src/ui/`** — GTK4 / Libadwaita widgets, views, and dialogs (`Window`, `StorePanel`, `MusicList`, `PlayPanel`, `PlaylistDialog`, `Dialogs`).
- **`src/gtk/`** — GTK `.ui` XML templates and `style.css` (all resources must be listed in `src/gresource.xml`).
- **`src/gst/`** — GStreamer playback (`gst-player.vala`), tag parsing, and peak calculation.
- **`src/application.vala` & `src/action-handles.vala`** — Application lifecycle, playback queue, GSettings bindings, `GAction` entries, and keyboard accelerators.
- **`data/app.gschema.xml`** — All persistent application settings.
  - **Rule:** Use GSettings for persistent configuration (including known playlists, UI state, preferences). Do NOT invent ad-hoc JSON/INI config files.

### Reuse Existing Playlist Infrastructure
Before adding new playlist helpers, reuse and extend the existing abstractions:
- `Playlist` and `MusicLibrary` in `src/utils/music-library.vala`
- `load_playlist_file`, `save_playlist_file`, `is_playlist_file` in `src/utils/playlist-file.vala`
- `to_playlist`, `merge_items_to_store`, `remove_items_from_store` in `src/utils/music-library.vala`
- `PlaylistDialog` in `src/ui/playlist-dialog.vala`
- `show_alert_dialog`, `show_save_file_dialog` in `src/ui/dialogs.vala`

---

## 3. Vala & GTK4 Coding Conventions

Follow the existing codebase style so new code blends seamlessly:

- **Namespace:** Everything lives under `namespace G4 { ... }`.
- **Formatting:**
  - 4 spaces for indentation (no tabs).
  - K&R brace style (`if (...) {`).
  - Space before opening parenthesis in declarations and calls: `public void do_something (string arg)`.
  - Private fields are prefixed with an underscore: `_app`, `_library`, `_music_queue`.
  - Keep methods concise and cohesive; avoid monolithic handlers.
- **Strict Null Safety:**
  - `meson.build` compiles with `--enable-experimental-non-null`.
  - Always declare nullable types explicitly (`Type?`), guard before dereferencing (`(!)` only after null check), and prefer null-coalescing (`??`) and safe navigation (`?.`).
  - **Pitfall:** Under `--enable-experimental-non-null`, comparing a nullable `string?` with a non-null `string` or string constant using `==` / `!=` compiles to a **C pointer comparison** instead of `g_strcmp0`. Always use `strcmp (a, b) == 0` when either operand is `string?`.
- **GTK / Adw Version Guards:**
  - Preserve existing preprocessor guards (`#if GTK_4_10`, `#if GTK_4_12`, `#if ADW_1_5`, `#if ADW_1_6`, `#if VALA_56_10`) when using version-specific APIs.
- **Threading & Async:**
  - Never block the GTK main loop with filesystem I/O or playlist parsing/saving. Use `run_async<T>` / `run_void_async` from `src/utils/async-task.vala` or GIO `*_async` APIs.
  - Perform all GTK widget mutations on the main thread (`Idle.add` / `run_idle_once`).
- **Widget & Signal Lifecycle:**
  - Disconnect application-level signal handlers when dialogs or dynamic views close (see `PlaylistDialog.closed ()`).
  - Avoid reference cycles in GTK4 event controllers and `DragSource` closures (follow the `find_ancestry_with_type` pattern in `src/ui/music-list.vala`).
- **Destructive Actions:**
  - Always distinguish clearly between *removing from a list / forgetting from config* vs. *deleting a file on disk*.
  - Deleting a playlist file MUST NEVER delete the audio files referenced inside it, and MUST ask for user confirmation (and prefer moving to Trash via `Portal.trash_file_async` or explicit file deletion with clear wording).

---

## 4. Build, Test & Verification Workflow

Use the repository build script `./build.sh`:

```bash
./build.sh build      # Configure (if needed) and compile debug build + local GSettings schema
./build.sh release    # Configure and compile release build
./build.sh test       # Compile and run Meson test suite (desktop, gschema, appstream)
./build.sh run        # Build and launch locally using compiled build/data GSettings schema
./build.sh install    # Build release and install locally into ~/.local (bin, desktop menu, icons, schemas)
./build.sh clean      # Remove the build/ directory
./package-release.sh  # Build release tarball + SHA-256 in dist/ (with install.sh)
```

### Mandatory Checks & Release Workflow After Every Iteration
1. **Automated Tests:** Write and maintain automated tests (in `tests/` via Meson `test(...)`) covering every iteration's non-GUI logic, data models, playlist I/O, GSettings persistence, and metadata wherever possible. Keep existing tests green and up to date as behavior evolves.
2. Code compiles cleanly with `./build.sh build` (zero Vala errors; do not introduce new Vala warnings).
3. `./build.sh test` passes all checks (`Validate desktop file`, `Validate schema file`, `Validate appstream file`, and all unit/integration tests in `tests/`).
4. If `data/app.gschema.xml` was modified, verify schema compilation and test locally.
5. Follow `DEV_PLAN.md` strictly: complete one iteration, run build/tests, verify behavior, fix any issues, and only then proceed to the next iteration.
6. **Keep documentation, `DEV_PLAN.md`, and `MANUAL_TESTS.md` up to date:**
   - Update `DEV_PLAN.md` checkboxes (`- [x]`) as tasks complete and record any added features, UX adjustments, or bug fixes under the relevant iteration.
   - Add manual verification checklist items for each iteration's UI/UX flows in `MANUAL_TESTS.md`.
   - Document user-facing features and notable fixes in `README.md` and `data/app.metainfo.xml.in` as appropriate.
7. **After completing each iteration:**
   - Create a clean git commit in English describing the iteration changes.
   - Immediately build and install the **release** build into the user's local system (`./build.sh install`, installing `~/.local/bin/gapless_ne`, local icons/schemas, and the desktop launcher) so the user can test right away alongside the original Gapless installation.

---

## 5. Versioning Policy (`MAJOR.MINOR.PATCH` / Git tags `vMAJOR.MINOR.PATCH`)

The project uses classic GitHub-style semantic versioning (`MAJOR.MINOR.PATCH` in metadata and `vMAJOR.MINOR.PATCH` for git tags, e.g. `5.0.20` / `v5.0.20`), **without** any `-ne` or `-pe` suffix.

- **Never bump the version automatically.** Regular fix/feature commits keep the current version untouched until the user explicitly commands a version bump (e.g. *"бамп"*, *"бамп версии"*, *"бамп фикс"*, *"минорный бамп"*, *"мажорный бамп"*).
- When the user commands a version bump:
  1. Review all changes since the latest git tag (`git log $(git describe --tags --abbrev=0)..HEAD`).
  2. Select the bump level (using the user's explicit level if specified, or inferring it from the changes since the previous tag):
     - **Major bump** (*мажорный бамп*): increment `MAJOR` and reset `MINOR.PATCH` to `0.0` (e.g., `5.0.20` → `6.0.0`) — breaking architectural or UX changes.
     - **Minor / Feature bump** (*минорный бамп* / фича): increment `MINOR` and reset `PATCH` to `0` (e.g., `5.0.20` → `5.1.0`) — new user-facing features.
     - **Patch / Fix bump** (*бамп фикс*): increment `PATCH` (e.g., `5.0.20` → `5.0.21`) — bug fixes, polish, and minor adjustments.
  3. Update:
     - `meson.build` (`version: 'MAJOR.MINOR.PATCH'`)
     - `data/app.metainfo.xml.in` (add one `<release version="MAJOR.MINOR.PATCH" date="...">` summarizing changes since the previous tag)
     - `tests/test-gapless-ne.vala` (identity version assertion)
     - `DEV_PLAN.md` (current version header)
  4. Run `./build.sh test`, create a clean commit in English, create the git tag `vMAJOR.MINOR.PATCH`, and run `./build.sh install`.

---

## 6. Release Notes Shortcut

- When the user says **"релизные заметки"** (release notes), prepare a concise (not overly detailed) list of notable user-facing changes **in English** since the previous release tag (or requested tag) and output it directly in the chat. Do **not** save it to any file.

---

## 7. Debugging Workflow (Temporary File Trace)

When a UI, D-Bus, or runtime bug is not immediately obvious — or if a first fix attempt fails, or the user asks to **"добавить отладку"** (add debugging):

1. **Do not commit** while investigating.
2. Add a temporary timestamped file logger appending to `/tmp/gapless_ne_debug.log` (captures traces even when launched from Nautilus / D-Bus without a terminal) at key entry points, branch decisions, and state transitions along the suspect flow.
3. Clear `/tmp/gapless_ne_debug.log`, install the instrumented binary (`./build.sh install`), and ask the user to reproduce the exact scenario.
4. Read `/tmp/gapless_ne_debug.log` to pinpoint the exact divergence; if Vala behavior looks unexpected, inspect the generated C code under `build/src/gapless_ne.p/`.
5. Once the root cause is fixed and verified by the user, **remove all temporary debug logging** and `/tmp/gapless_ne_debug.log`, run `./build.sh test`, commit cleanly, and run `./build.sh install`.
