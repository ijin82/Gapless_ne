namespace G4 {

    private string make_temp_dir (string prefix) {
        try {
            return DirUtils.make_tmp (prefix + "-XXXXXX");
        } catch (Error e) {
            error ("Failed to create temp dir: %s", e.message);
        }
    }

    private void remove_dir_recursive (File dir) {
        try {
            var enumerator = dir.enumerate_children (FileAttribute.STANDARD_NAME + "," + FileAttribute.STANDARD_TYPE, FileQueryInfoFlags.NONE);
            FileInfo? info;
            while ((info = enumerator.next_file ()) != null) {
                var child = dir.get_child (((!)info).get_name ());
                if (((!)info).get_file_type () == FileType.DIRECTORY)
                    remove_dir_recursive (child);
                else
                    child.delete ();
            }
            dir.delete ();
        } catch (Error e) {
        }
    }

    private void write_dummy_file (File file, string content = "dummy") {
        try {
            var os = file.replace (null, false, FileCreateFlags.NONE);
            os.write (content.data);
            os.close ();
        } catch (Error e) {
            error ("Failed to write dummy file %s: %s", file.get_path () ?? "", e.message);
        }
    }

    // --- Iteration 1: Fork Rebranding, Identity & Icon ---

    private void test_iter1_identity () {
        assert_cmpstr (Config.APP_ID, CompareOperator.EQ, "com.github.gapless_ne.GaplessNeuro");
        assert_cmpstr (Config.CODE_NAME, CompareOperator.EQ, "gapless_ne");
        assert_cmpstr (Config.VERSION, CompareOperator.EQ, "5.10.3");
    }

    private void test_iter1_gschema () {
        var source = SettingsSchemaSource.get_default ();
        assert_nonnull (source);
        var schema = ((!)source).lookup (Config.APP_ID, true);
        assert_nonnull (schema);
        assert_true (((!)schema).has_key ("known-playlists"));
        assert_true (((!)schema).has_key ("playlist-order"));
        assert_true (((!)schema).has_key ("playback-mode"));
        assert_true (((!)schema).has_key ("title-font-size"));
        assert_true (((!)schema).has_key ("artist-font-size"));

        var settings = new Settings (Config.APP_ID);
        assert_cmpuint (settings.get_uint ("title-font-size"), CompareOperator.EQ, 110);
        assert_cmpuint (settings.get_uint ("artist-font-size"), CompareOperator.EQ, 100);
        var known = get_known_playlist_uris (settings);
        assert_cmpuint (known.length, CompareOperator.EQ, 0);
        assert_cmpuint (settings.get_uint ("playback-mode"), CompareOperator.EQ, PlaybackMode.NORMAL);
        assert_true (settings.get_boolean ("music-subfolders"));
    }

    private void test_iter1_icon_badge () {
        var src_dir = Environment.get_variable ("GAPLESS_NE_SRC_DIR");
        assert_nonnull (src_dir);
        var icon_path = Path.build_filename ((!)src_dir, "data", "icons", "hicolor", "scalable", "apps", "app.svg");
        string contents = "";
        try {
            FileUtils.get_contents (icon_path, out contents);
        } catch (Error e) {
            error ("Failed to read icon SVG: %s", e.message);
        }
        assert_true (contents.contains ("id=\"ne-badge\""));
        assert_true (contents.contains ("x=\"116\""));
        assert_true (contents.contains (">ne</text>"));
    }

    // --- Iteration 2: Known Playlists Storage & Empty Playlist Support ---

    private void test_iter2_playlist_io_m3u_and_empty () {
        var tmp = make_temp_dir ("gapless-ne-m3u");
        var dir = File.new_for_path (tmp);

        var track1 = dir.get_child ("song1.mp3");
        var track2 = dir.get_child ("song2.flac");
        write_dummy_file (track1);
        write_dummy_file (track2);

        // Save and load non-empty M3U
        var m3u_file = dir.get_child ("favorites.m3u");
        var out_uris = new GenericArray<string> (2);
        out_uris.add (track1.get_uri ());
        out_uris.add (track2.get_uri ());
        assert_true (save_playlist_file (m3u_file, out_uris, "My Favorites"));

        var loaded_uris = new GenericArray<string> (4);
        var title = load_playlist_file (m3u_file, loaded_uris);
        assert_cmpstr (title, CompareOperator.EQ, "My Favorites");
        assert_cmpuint (loaded_uris.length, CompareOperator.EQ, 2);
        assert_cmpstr (loaded_uris[0], CompareOperator.EQ, track1.get_uri ());
        assert_cmpstr (loaded_uris[1], CompareOperator.EQ, track2.get_uri ());

        // Save and load empty M3U
        var empty_m3u = dir.get_child ("empty.m3u");
        var empty_uris = new GenericArray<string> (0);
        assert_true (save_playlist_file (empty_m3u, empty_uris, "Empty List"));

        var loaded_empty = new GenericArray<string> (4);
        var empty_title = load_playlist_file (empty_m3u, loaded_empty);
        assert_cmpstr (empty_title, CompareOperator.EQ, "Empty List");
        assert_cmpuint (loaded_empty.length, CompareOperator.EQ, 0);

        // Missing file returns null
        var missing = dir.get_child ("does-not-exist.m3u");
        var loaded_missing = new GenericArray<string> (4);
        assert_null (load_playlist_file (missing, loaded_missing));

        remove_dir_recursive (dir);
    }

    private void test_iter2_playlist_io_pls_and_empty () {
        var tmp = make_temp_dir ("gapless-ne-pls");
        var dir = File.new_for_path (tmp);

        var track = dir.get_child ("track.ogg");
        write_dummy_file (track);

        // Non-empty PLS
        var pls_file = dir.get_child ("radio.pls");
        var out_uris = new GenericArray<string> (1);
        out_uris.add (track.get_uri ());
        assert_true (save_playlist_file (pls_file, out_uris, "Chill PLS"));

        var loaded_uris = new GenericArray<string> (4);
        var title = load_playlist_file (pls_file, loaded_uris);
        assert_cmpstr (title, CompareOperator.EQ, "Chill PLS");
        assert_cmpuint (loaded_uris.length, CompareOperator.EQ, 1);
        assert_cmpstr (loaded_uris[0], CompareOperator.EQ, track.get_uri ());

        // Empty PLS
        var empty_pls = dir.get_child ("empty.pls");
        var empty_uris = new GenericArray<string> (0);
        assert_true (save_playlist_file (empty_pls, empty_uris, "Empty PLS"));

        var loaded_empty = new GenericArray<string> (4);
        var empty_title = load_playlist_file (empty_pls, loaded_empty);
        assert_cmpstr (empty_title, CompareOperator.EQ, "Empty PLS");
        assert_cmpuint (loaded_empty.length, CompareOperator.EQ, 0);

        remove_dir_recursive (dir);
    }

    private void test_iter2_known_playlists_settings () {
        var settings = new Settings (Config.APP_ID);
        settings.set_strv ("known-playlists", {});

        var playing_uri = "file:///tmp/cache/playing.m3u";
        var uri1 = "file:///tmp/music/rock.m3u";
        var uri2 = "file:///tmp/other/jazz.m3u";

        // Ignore empty and internal playing.m3u
        assert_false (remember_known_playlist_uri (settings, "", playing_uri));
        assert_false (remember_known_playlist_uri (settings, playing_uri, playing_uri));
        assert_cmpuint (get_known_playlist_uris (settings).length, CompareOperator.EQ, 0);

        // Remember and deduplicate
        assert_true (remember_known_playlist_uri (settings, uri1, playing_uri));
        assert_false (remember_known_playlist_uri (settings, uri1, playing_uri));
        assert_true (remember_known_playlist_uri (settings, uri2, playing_uri));

        assert_true (is_known_playlist_uri (settings, uri1));
        assert_true (is_known_playlist_uri (settings, uri2));
        assert_cmpuint (get_known_playlist_uris (settings).length, CompareOperator.EQ, 2);

        // Forget removes only the targeted URI
        assert_true (forget_known_playlist_uri (settings, uri1));
        assert_false (forget_known_playlist_uri (settings, uri1));
        assert_false (is_known_playlist_uri (settings, uri1));
        assert_true (is_known_playlist_uri (settings, uri2));
        assert_cmpuint (get_known_playlist_uris (settings).length, CompareOperator.EQ, 1);

        // Default playlist dir always resolves to an existing directory
        var default_dir = resolve_default_playlist_dir ();
        assert_true (default_dir.query_exists ());
    }

    private void test_iter2_loader_subfolder_flag () {
        var tmp = make_temp_dir ("gapless-ne-subfolders");
        var root = File.new_for_path (tmp);
        var sub = root.get_child ("nested");
        try {
            sub.make_directory ();
        } catch (Error e) {
            error ("Failed to create nested dir: %s", e.message);
        }
        var root_song = root.get_child ("root.mp3");
        var nested_song = sub.get_child ("nested.mp3");
        write_dummy_file (root_song);
        write_dummy_file (nested_song);
        var playlist_file = sub.get_child ("inside.m3u");
        var uris = new GenericArray<string> (1);
        uris.add (nested_song.get_uri ());
        assert_true (save_playlist_file (playlist_file, uris, "Inside"));

        // Recursive scan (default) includes both levels.
        var recursive_loader = new MusicLoader ();
        recursive_loader.load_tag_cache ();
        var recursive_musics = new GenericArray<Music> (4);
        var loop = new MainLoop ();
        recursive_loader.load_files_async.begin (new File[] { root }, recursive_musics, false, false, -1, null, true, (obj, res) => {
            recursive_loader.load_files_async.end (res);
            loop.quit ();
        });
        loop.run ();
        assert_cmpuint (recursive_musics.length, CompareOperator.EQ, 2);

        // Direct-only scan keeps root tracks but still discovers nested playlists.
        var direct_loader = new MusicLoader ();
        direct_loader.load_tag_cache ();
        var direct_musics = new GenericArray<Music> (4);
        loop = new MainLoop ();
        direct_loader.load_files_async.begin (new File[] { root }, direct_musics, false, false, -1, null, false, (obj, res) => {
            direct_loader.load_files_async.end (res);
            loop.quit ();
        });
        loop.run ();
        assert_cmpuint (direct_musics.length, CompareOperator.EQ, 1);
        assert_cmpstr (direct_musics[0].uri, CompareOperator.EQ, root_song.get_uri ());
        var loaded_playlist = direct_loader.library.get_playlist (canonicalize_playlist_uri (playlist_file.get_uri ()));
        assert_nonnull (loaded_playlist);
        assert_cmpuint (((! )loaded_playlist).length, CompareOperator.EQ, 1);

        remove_dir_recursive (root);
    }

    private void test_iter2_loader_empty_and_external () {
        var tmp_music = make_temp_dir ("gapless-ne-music");
        var tmp_ext = make_temp_dir ("gapless-ne-ext");
        var music_dir = File.new_for_path (tmp_music);
        var ext_dir = File.new_for_path (tmp_ext);

        // Empty playlist inside music_dir
        var empty_m3u = music_dir.get_child ("empty_inside.m3u");
        assert_true (save_playlist_file (empty_m3u, new GenericArray<string> (0), "Empty Inside"));

        // External playlist outside music_dir
        var ext_m3u = ext_dir.get_child ("external.m3u");
        assert_true (save_playlist_file (ext_m3u, new GenericArray<string> (0), "External List"));

        var missing_uri = ext_dir.get_child ("missing.m3u").get_uri ();

        var loader = new MusicLoader ();
        loader.load_tag_cache ();
        var loop = new MainLoop ();
        uint loaded_known = 0;

        var musics = new GenericArray<Music> (16);
        loader.load_files_async.begin ({ music_dir }, musics, false, false, -1, null, true, (obj, res) => {
            loader.load_files_async.end (res);
            loader.load_known_playlists_async.begin ({ ext_m3u.get_uri (), missing_uri }, (obj2, res2) => {
                loaded_known = loader.load_known_playlists_async.end (res2);
                loop.quit ();
            });
        });
        loop.run ();

        // Empty playlist inside music_dir was loaded
        var p_inside = loader.library.get_playlist (empty_m3u.get_uri ());
        assert_nonnull (p_inside);
        assert_cmpstr (((!)p_inside).title, CompareOperator.EQ, "Empty Inside");
        assert_cmpuint (((!)p_inside).length, CompareOperator.EQ, 0);

        // External playlist was loaded; missing one was skipped cleanly
        assert_cmpuint (loaded_known, CompareOperator.EQ, 1);
        var p_ext = loader.library.get_playlist (ext_m3u.get_uri ());
        assert_nonnull (p_ext);
        assert_cmpstr (((!)p_ext).title, CompareOperator.EQ, "External List");
        assert_null (loader.library.get_playlist (missing_uri));

        remove_dir_recursive (music_dir);
        remove_dir_recursive (ext_dir);
    }

    // --- Iteration 3: Forget vs Delete Playlist Safety & Library Sync ---

    private void test_iter3_forget_and_delete_safety () {
        var tmp = make_temp_dir ("gapless-ne-del");
        var dir = File.new_for_path (tmp);

        var audio_file = dir.get_child ("keep_me.mp3");
        write_dummy_file (audio_file, "audio-bytes");

        var m3u_file = dir.get_child ("removable.m3u");
        var uris = new GenericArray<string> (1);
        uris.add (audio_file.get_uri ());
        assert_true (save_playlist_file (m3u_file, uris, "Removable"));

        var settings = new Settings (Config.APP_ID);
        settings.set_strv ("known-playlists", {});
        var m3u_uri = m3u_file.get_uri ();
        assert_true (remember_known_playlist_uri (settings, m3u_uri));

        // Req 0.2: Forget removes from config and library/UI list, keeps file on disk
        var lib_check = new MusicLibrary ();
        lib_check.add_playlist (new Playlist ("Removable", canonicalize_playlist_uri (m3u_uri)));
        var ui_store = new ListStore (typeof (Music));
        lib_check.overwrite_playlists_to (ui_store);
        assert_cmpuint (ui_store.get_n_items (), CompareOperator.EQ, 1);

        assert_true (forget_known_playlist_uri (settings, m3u_uri));
        assert_true (lib_check.remove_playlist (canonicalize_playlist_uri (m3u_uri)));
        lib_check.overwrite_playlists_to (ui_store);
        assert_cmpuint (ui_store.get_n_items (), CompareOperator.EQ, 0);
        assert_false (is_known_playlist_uri (settings, m3u_uri));
        assert_true (m3u_file.query_exists ());
        assert_true (audio_file.query_exists ());

        // Load into library, then simulate deleting ONLY the playlist file (Req 0.3)
        assert_true (remember_known_playlist_uri (settings, m3u_uri));
        var loader = new MusicLoader ();
        loader.load_tag_cache ();
        var loop = new MainLoop ();
        loader.load_known_playlists_async.begin ({ m3u_uri }, (obj, res) => {
            loader.load_known_playlists_async.end (res);
            assert_nonnull (loader.library.get_playlist (m3u_uri));
            try {
                m3u_file.delete ();
            } catch (Error e) {
                error ("Failed to delete test playlist file: %s", e.message);
            }
            forget_known_playlist_uri (settings, m3u_uri);
            loader.on_file_removed.begin (m3u_file, (obj2, res2) => {
                loader.on_file_removed.end (res2);
                loop.quit ();
            });
        });
        loop.run ();

        // Playlist removed from library and config, playlist file gone, audio file intact!
        assert_null (loader.library.get_playlist (m3u_uri));
        assert_false (is_known_playlist_uri (settings, m3u_uri));
        assert_false (m3u_file.query_exists ());
        assert_true (audio_file.query_exists ());

        remove_dir_recursive (dir);
    }

    private void test_iter3_library_playlist_sync () {
        var library = new MusicLibrary ();
        var p1 = new Playlist ("First", "file:///tmp/a.m3u");
        var m1 = new Music ("file:///tmp/1.mp3", "1.mp3", 100);
        p1.add_music (m1);
        library.add_playlist (p1);
        assert_cmpuint (library.playlist_count, CompareOperator.EQ, 1);

        // Updating existing playlist URI merges/replaces content in place
        var p1_updated = new Playlist ("First Renamed", "file:///tmp/a.m3u");
        var ret = library.add_playlist (p1_updated);
        assert_true (ret == p1);
        assert_cmpstr (p1.title, CompareOperator.EQ, "First Renamed");
        assert_cmpuint (p1.length, CompareOperator.EQ, 0);

        // Overwrite to ListStore sorts by title
        var p2 = new Playlist ("Alpha", "file:///tmp/b.m3u");
        library.add_playlist (p2);
        var store = new ListStore (typeof (Music));
        library.overwrite_playlists_to (store);
        assert_cmpuint (store.get_n_items (), CompareOperator.EQ, 2);
        assert_cmpstr (((Playlist) store.get_item (0)).title, CompareOperator.EQ, "Alpha");
        assert_cmpstr (((Playlist) store.get_item (1)).title, CompareOperator.EQ, "First Renamed");

        assert_true (library.remove_playlist ("file:///tmp/a.m3u"));
        assert_cmpuint (library.playlist_count, CompareOperator.EQ, 1);
    }

    // --- Iteration 4: Ctrl+Click & Shift+Click Multi-Selection ---

    private void test_iter4_modifier_selection () {
        int anchor = -1;

        // No modifier -> NONE
        var c0 = compute_modifier_selection (2, 10, false, false, ref anchor);
        assert_true (c0.op == SelectionOp.NONE);
        assert_cmpint (anchor, CompareOperator.EQ, -1);

        // Out of bounds -> NONE
        var coob = compute_modifier_selection (10, 10, true, false, ref anchor);
        assert_true (coob.op == SelectionOp.NONE);

        // Ctrl+Click toggles item and sets anchor
        var c1 = compute_modifier_selection (2, 10, true, false, ref anchor);
        assert_true (c1.op == SelectionOp.TOGGLE);
        assert_cmpuint (c1.start, CompareOperator.EQ, 2);
        assert_cmpuint (c1.count, CompareOperator.EQ, 1);
        assert_cmpint (anchor, CompareOperator.EQ, 2);

        // Shift+Click selects inclusive range [2..5] (4 items) and replaces selection
        var c2 = compute_modifier_selection (5, 10, false, true, ref anchor);
        assert_true (c2.op == SelectionOp.RANGE_REPLACE);
        assert_cmpuint (c2.start, CompareOperator.EQ, 2);
        assert_cmpuint (c2.count, CompareOperator.EQ, 4);
        assert_cmpint (anchor, CompareOperator.EQ, 2);

        // Reverse Shift+Click (anchor=2, pos=0) selects [0..2] (3 items)
        var c3 = compute_modifier_selection (0, 10, false, true, ref anchor);
        assert_true (c3.op == SelectionOp.RANGE_REPLACE);
        assert_cmpuint (c3.start, CompareOperator.EQ, 0);
        assert_cmpuint (c3.count, CompareOperator.EQ, 3);

        // Ctrl+Shift+Click adds range [2..7] (6 items) without clearing prior selection
        var c4 = compute_modifier_selection (7, 10, true, true, ref anchor);
        assert_true (c4.op == SelectionOp.RANGE_ADD);
        assert_cmpuint (c4.start, CompareOperator.EQ, 2);
        assert_cmpuint (c4.count, CompareOperator.EQ, 6);

        // Shift+Click without anchor falls back to TOGGLE and sets anchor
        anchor = -1;
        var c5 = compute_modifier_selection (4, 10, false, true, ref anchor);
        assert_true (c5.op == SelectionOp.TOGGLE);
        assert_cmpuint (c5.start, CompareOperator.EQ, 4);
        assert_cmpint (anchor, CompareOperator.EQ, 4);
    }

    // --- Iteration 5: Create Playlist from Selection ---

    private void test_iter5_create_playlist_from_selection () {
        // Filename sanitization
        assert_cmpstr (sanitize_playlist_filename ("  My Road Trip  "), CompareOperator.EQ, "My Road Trip");
        assert_cmpstr (sanitize_playlist_filename ("Rock/Pop:2026?*"), CompareOperator.EQ, "Rock_Pop_2026__");
        assert_cmpstr (sanitize_playlist_filename ("   "), CompareOperator.EQ, "Untitled");
        assert_cmpstr (sanitize_playlist_filename (".."), CompareOperator.EQ, "Untitled");
        assert_cmpstr (sanitize_playlist_filename ("Любимые треки"), CompareOperator.EQ, "Любимые треки");

        // Unique filename generation & saving selected tracks
        var tmp = make_temp_dir ("gapless-ne-create");
        var dir = File.new_for_path (tmp);

        var t1 = dir.get_child ("alpha.mp3");
        var t2 = dir.get_child ("beta.flac");
        write_dummy_file (t1);
        write_dummy_file (t2);

        var m1 = new Music (t1.get_uri (), "alpha.mp3", 10);
        var m2 = new Music (t2.get_uri (), "beta.flac", 20);
        var selected = to_playlist ({ m1, m2 }, "Road Trip");
        assert_cmpuint (selected.length, CompareOperator.EQ, 2);

        var file1 = build_unique_playlist_file (dir, "Road Trip");
        assert_cmpstr (file1.get_basename (), CompareOperator.EQ, "Road Trip.m3u");

        var uris = new GenericArray<string> (2);
        selected.items.foreach ((m) => uris.add (m.uri));
        assert_true (save_playlist_file (file1, uris, "Road Trip"));

        // Second playlist with the same name gets a unique suffix instead of overwriting
        var file2 = build_unique_playlist_file (dir, "Road Trip");
        assert_cmpstr (file2.get_basename (), CompareOperator.EQ, "Road Trip (2).m3u");
        assert_true (save_playlist_file (file2, uris, "Road Trip"));

        var file3 = build_unique_playlist_file (dir, "Road Trip");
        assert_cmpstr (file3.get_basename (), CompareOperator.EQ, "Road Trip (3).m3u");

        // Verify saved playlist loads back intact and is remembered in GSettings
        var loaded = new GenericArray<string> (4);
        var loaded_title = load_playlist_file (file1, loaded);
        assert_cmpstr (loaded_title, CompareOperator.EQ, "Road Trip");
        assert_cmpuint (loaded.length, CompareOperator.EQ, 2);
        assert_cmpstr (loaded[0], CompareOperator.EQ, t1.get_uri ());
        assert_cmpstr (loaded[1], CompareOperator.EQ, t2.get_uri ());

        var settings = new Settings (Config.APP_ID);
        settings.set_strv ("known-playlists", {});
        assert_true (remember_known_playlist_uri (settings, file1.get_uri ()));
        assert_true (is_known_playlist_uri (settings, file1.get_uri ()));

        remove_dir_recursive (dir);
    }

    // --- Iteration 6: Remove Selected Tracks from Playlist ---

    private void test_iter6_remove_selected_tracks () {
        var tmp = make_temp_dir ("gapless-ne-remove");
        var dir = File.new_for_path (tmp);

        var f1 = dir.get_child ("track1.mp3");
        var f2 = dir.get_child ("track2.mp3");
        var f3 = dir.get_child ("track3.mp3");
        write_dummy_file (f1);
        write_dummy_file (f2);
        write_dummy_file (f3);

        var m1 = new Music (f1.get_uri (), "track1.mp3", 1);
        var m2 = new Music (f2.get_uri (), "track2.mp3", 2);
        var m3 = new Music (f3.get_uri (), "track3.mp3", 3);

        var m3u_file = dir.get_child ("workout.m3u");
        var playlist = new Playlist ("Workout", m3u_file.get_uri ());
        playlist.add_music (m1);
        playlist.add_music (m2);
        playlist.add_music (m3);

        var store = new ListStore (typeof (Music));
        playlist.overwrite_to (store);
        assert_cmpuint (store.get_n_items (), CompareOperator.EQ, 3);

        // Remove 2 selected tracks from store
        var to_remove = new GenericArray<Music> (2);
        to_remove.add (m1);
        to_remove.add (m3);
        var removed = remove_items_from_store (store, to_remove);
        assert_cmpint (removed, CompareOperator.EQ, 2);
        assert_cmpuint (store.get_n_items (), CompareOperator.EQ, 1);
        assert_true (store.get_item (0) == m2);

        // Persist updated playlist and verify audio files remain on disk
        var remain_uris = new GenericArray<string> (1);
        remain_uris.add (((Music) store.get_item (0)).uri);
        assert_true (save_playlist_file (m3u_file, remain_uris, "Workout"));

        var reloaded = new GenericArray<string> (4);
        var title = load_playlist_file (m3u_file, reloaded);
        assert_cmpstr (title, CompareOperator.EQ, "Workout");
        assert_cmpuint (reloaded.length, CompareOperator.EQ, 1);
        assert_cmpstr (reloaded[0], CompareOperator.EQ, f2.get_uri ());
        assert_true (f1.query_exists ());
        assert_true (f2.query_exists ());
        assert_true (f3.query_exists ());

        // Remove the last remaining track -> empty playlist persists cleanly, audio intact
        var last_remove = new GenericArray<Music> (1);
        last_remove.add (m2);
        assert_cmpint (remove_items_from_store (store, last_remove), CompareOperator.EQ, 1);
        assert_cmpuint (store.get_n_items (), CompareOperator.EQ, 0);
        assert_true (save_playlist_file (m3u_file, new GenericArray<string> (0), "Workout"));

        var reloaded_empty = new GenericArray<string> (4);
        assert_cmpstr (load_playlist_file (m3u_file, reloaded_empty), CompareOperator.EQ, "Workout");
        assert_cmpuint (reloaded_empty.length, CompareOperator.EQ, 0);
        assert_true (f2.query_exists ());

        remove_dir_recursive (dir);
    }

    private void test_iter8_canonical_uri_and_symlink_dedup () {
        var tmp = make_temp_dir ("gapless-ne-canon");
        var dir = File.new_for_path (tmp);
        var sub = dir.get_child ("sub");
        try {
            sub.make_directory ();
        } catch (Error e) {
            error ("mkdir failed: %s", e.message);
        }

        var real_m3u = dir.get_child ("mix.m3u");
        assert_true (save_playlist_file (real_m3u, new GenericArray<string> (0), "Mix"));

        var link_path = Path.build_filename (sub.get_path () ?? "", "mix_link.m3u");
        assert_cmpint (FileUtils.symlink (real_m3u.get_path () ?? "", link_path), CompareOperator.EQ, 0);
        var link_uri = File.new_for_path (link_path).get_uri ();
        var real_uri = real_m3u.get_uri ();

        assert_cmpstr (canonicalize_playlist_uri (link_uri), CompareOperator.EQ, canonicalize_playlist_uri (real_uri));

        var settings = new Settings (Config.APP_ID);
        settings.set_strv ("known-playlists", {});
        assert_true (remember_known_playlist_uri (settings, real_uri));
        // Remembering the same physical file via symlink must be deduplicated
        assert_false (remember_known_playlist_uri (settings, link_uri));
        assert_cmpuint (get_known_playlist_uris (settings).length, CompareOperator.EQ, 1);
        assert_true (is_known_playlist_uri (settings, link_uri));
        // Forgetting via symlink removes the canonical entry
        assert_true (forget_known_playlist_uri (settings, link_uri));
        assert_cmpuint (get_known_playlist_uris (settings).length, CompareOperator.EQ, 0);

        remove_dir_recursive (dir);
    }

    private void test_iter8_duplicate_playlist_subtitles () {
        string[] uris = {
            "file:///home/u/Music/chill.m3u",
            "file:///home/u/Music/Rock/fav.m3u",
            "file:///home/u/Music/Jazz/fav.m3u",
            "file:///mnt/a/Pop/top.m3u",
            "file:///mnt/b/Pop/top.m3u",
            "file:///home/u/same/a.m3u",
            "file:///home/u/same/b.m3u",
            "file:///home/u/Music/SKWLKR.m3u",
            "file:///home/u/Music/SKWLKR%20(2).m3u",
        };
        var titles = new HashTable<string, string> (str_hash, str_equal);
        titles[uris[0]] = "Chill";
        titles[uris[1]] = "Favorites";
        titles[uris[2]] = "Favorites";
        titles[uris[3]] = "Top";
        titles[uris[4]] = "Top";
        titles[uris[5]] = "Mix";
        titles[uris[6]] = "Mix";
        titles[uris[7]] = "SKWLKR";
        titles[uris[8]] = "SKWLKR";

        var dup_subs = build_duplicate_playlist_subtitles (uris, titles);
        assert_null ((string?) dup_subs.lookup (uris[0]));
        assert_cmpstr ((string?) dup_subs.lookup (uris[1]), CompareOperator.EQ, "Rock/fav.m3u");
        assert_cmpstr ((string?) dup_subs.lookup (uris[2]), CompareOperator.EQ, "Jazz/fav.m3u");
        assert_cmpstr ((string?) dup_subs.lookup (uris[7]), CompareOperator.EQ, "Music/SKWLKR.m3u");
        assert_cmpstr ((string?) dup_subs.lookup (uris[8]), CompareOperator.EQ, "Music/SKWLKR (2).m3u");
    }

    private void test_iter8_mixed_vs_playlists_only_open () {
        var tmp = make_temp_dir ("gapless-ne-open");
        var dir = File.new_for_path (tmp);

        var s1 = dir.get_child ("s1.mp3");
        var s2 = dir.get_child ("s2.mp3");
        var s3 = dir.get_child ("s3.mp3");
        write_dummy_file (s1);
        write_dummy_file (s2);
        write_dummy_file (s3);

        // Parser ignores nested playlist links to prevent cycles
        var nested_m3u = dir.get_child ("nested.m3u");
        write_dummy_file (nested_m3u, "#EXTM3U\n#PLAYLIST:Nested\ns1.mp3\nother.m3u\ncycle.pls\n");
        var parsed_uris = new GenericArray<string> (4);
        assert_cmpstr (load_playlist_file (nested_m3u, parsed_uris), CompareOperator.EQ, "Nested");
        assert_cmpuint (parsed_uris.length, CompareOperator.EQ, 1);
        assert_cmpstr (parsed_uris[0], CompareOperator.EQ, s1.get_uri ());

        // Create two playlists sharing s2.mp3
        var p1_file = dir.get_child ("p1.m3u");
        var p1_uris = new GenericArray<string> (2);
        p1_uris.add (s1.get_uri ());
        p1_uris.add (s2.get_uri ());
        assert_true (save_playlist_file (p1_file, p1_uris, "P1"));

        var p2_file = dir.get_child ("p2.m3u");
        var p2_uris = new GenericArray<string> (2);
        p2_uris.add (s2.get_uri ());
        p2_uris.add (s3.get_uri ());
        assert_true (save_playlist_file (p2_file, p2_uris, "P2"));

        // Case A: Mixed open (audio file s1.mp3 + p2.m3u) -> p2.m3u ignored for playback list, but registered in loaded_playlists
        var loader1 = new MusicLoader ();
        loader1.load_tag_cache ();
        var loop1 = new MainLoop ();
        var mixed_musics = new GenericArray<Music> (8);
        var mixed_playlists = new GenericArray<Playlist> (4);
        loader1.load_files_async.begin ({ s1, p2_file }, mixed_musics, false, true, -1, mixed_playlists, true, (obj, res) => {
            loader1.load_files_async.end (res);
            loop1.quit ();
        });
        loop1.run ();

        assert_cmpuint (mixed_musics.length, CompareOperator.EQ, 1);
        assert_cmpstr (mixed_musics[0].uri, CompareOperator.EQ, s1.get_uri ());
        assert_cmpuint (mixed_playlists.length, CompareOperator.EQ, 1);
        assert_nonnull (loader1.library.get_playlist (canonicalize_playlist_uri (p2_file.get_uri ())));

        // Case B: Playlists-only open (p1.m3u + p2.m3u) -> merged into 3 unique tracks [s1, s2, s3]
        var loader2 = new MusicLoader ();
        loader2.load_tag_cache ();
        var loop2 = new MainLoop ();
        var merged_musics = new GenericArray<Music> (8);
        var opened_playlists = new GenericArray<Playlist> (4);
        loader2.load_files_async.begin ({ p1_file, p2_file }, merged_musics, false, true, -1, opened_playlists, true, (obj, res) => {
            loader2.load_files_async.end (res);
            loop2.quit ();
        });
        loop2.run ();

        assert_cmpuint (opened_playlists.length, CompareOperator.EQ, 2);
        assert_cmpuint (merged_musics.length, CompareOperator.EQ, 3);
        assert_cmpstr (merged_musics[0].uri, CompareOperator.EQ, s1.get_uri ());
        assert_cmpstr (merged_musics[1].uri, CompareOperator.EQ, s2.get_uri ());
        assert_cmpstr (merged_musics[2].uri, CompareOperator.EQ, s3.get_uri ());

        remove_dir_recursive (dir);
    }

    // --- Iteration 9: 4-State Playback Modes & Non-Repeating Shuffle ---

    private ListStore make_music_store (uint count) {
        var store = new ListStore (typeof (Music));
        for (uint i = 0; i < count; i++) {
            store.append (new Music (@"file:///tmp/track_$i.mp3", @"Track $i", 0));
        }
        return store;
    }

    private void test_iter9_playback_modes_and_shuffle_cycle () {
        var order = new PlaybackOrder ();
        var small = make_music_store (3);

        // NORMAL: 0 -> 1 -> 2 -> -1 (stop at end)
        assert_cmpint (order.peek_next (small, 0, PlaybackMode.NORMAL), CompareOperator.EQ, 1);
        assert_cmpint (order.advance_next (small, 0, PlaybackMode.NORMAL), CompareOperator.EQ, 1);
        assert_cmpint (order.advance_next (small, 1, PlaybackMode.NORMAL), CompareOperator.EQ, 2);
        assert_cmpint (order.peek_next (small, 2, PlaybackMode.NORMAL), CompareOperator.EQ, -1);
        assert_cmpint (order.advance_next (small, 2, PlaybackMode.NORMAL), CompareOperator.EQ, -1);

        // REPEAT_ALL: loops 0 -> 1 -> 2 -> 0 forever, prev wraps 0 -> 2
        assert_cmpint (order.advance_next (small, 2, PlaybackMode.REPEAT_ALL), CompareOperator.EQ, 0);
        assert_cmpint (order.advance_prev (small, 0, PlaybackMode.REPEAT_ALL), CompareOperator.EQ, 2);

        // REPEAT_ONE: always stays on current track (both Next and Prev)
        assert_cmpint (order.peek_next (small, 1, PlaybackMode.REPEAT_ONE), CompareOperator.EQ, 1);
        assert_cmpint (order.advance_next (small, 1, PlaybackMode.REPEAT_ONE), CompareOperator.EQ, 1);
        assert_cmpint (order.advance_prev (small, 1, PlaybackMode.REPEAT_ONE), CompareOperator.EQ, 1);

        // SHUFFLE: 10 tracks across 3 full cycles -> zero repeats within each cycle,
        // Prev walks back through exact played order, Next replays forward history before picking new unplayed tracks
        uint n = 10;
        var store = make_music_store (n);
        order.reset ();
        int cur = 3;
        order.sync_manual_selection (((Music) store.get_item ((uint) cur)).uri);

        for (int cycle = 0; cycle < 3; cycle++) {
            var seen = new GenericSet<int> (direct_hash, direct_equal);
            var history = new GenericArray<int> (n);
            seen.add (cur);
            history.add (cur);

            for (uint step = 1; step < n; step++) {
                var peeked = order.peek_next (store, cur, PlaybackMode.SHUFFLE);
                var next = order.advance_next (store, cur, PlaybackMode.SHUFFLE);
                assert_cmpint (next, CompareOperator.EQ, peeked);
                assert_true (next >= 0 && next < (int) n);
                assert_false (seen.contains (next));
                seen.add (next);
                history.add (next);
                cur = next;

                // Mid-cycle: step backward 2 tracks and forward 2 tracks -> must replay exact history!
                if (step == 4) {
                    var b1 = order.advance_prev (store, cur, PlaybackMode.SHUFFLE);
                    assert_cmpint (b1, CompareOperator.EQ, history[3]);
                    var b2 = order.advance_prev (store, b1, PlaybackMode.SHUFFLE);
                    assert_cmpint (b2, CompareOperator.EQ, history[2]);
                    assert_cmpint (order.peek_next (store, b2, PlaybackMode.SHUFFLE), CompareOperator.EQ, history[3]);
                    var f1 = order.advance_next (store, b2, PlaybackMode.SHUFFLE);
                    assert_cmpint (f1, CompareOperator.EQ, history[3]);
                    var f2 = order.advance_next (store, f1, PlaybackMode.SHUFFLE);
                    assert_cmpint (f2, CompareOperator.EQ, history[4]);
                    cur = f2;
                }
            }
            assert_cmpuint (seen.length, CompareOperator.EQ, n);

            // Transition into the next reshuffled cycle must not repeat `cur` immediately
            var next_cycle_first = order.advance_next (store, cur, PlaybackMode.SHUFFLE);
            assert_true (next_cycle_first >= 0 && next_cycle_first < (int) n);
            assert_cmpint (next_cycle_first, CompareOperator.NE, cur);
            cur = next_cycle_first;
        }

        // Edge case 1: Manual track selection resets shuffle iteration and starts fresh from the chosen track
        order.sync_manual_selection (((Music) store.get_item (5)).uri);
        assert_cmpint (order.advance_prev (store, 5, PlaybackMode.SHUFFLE), CompareOperator.EQ, 5);

        // Edge case 2: Deleting a track from history skips it cleanly on Prev/Next, adding a track includes it in current cycle
        var dyn = make_music_store (4);
        order.reset ();
        var u0 = ((Music) dyn.get_item (0)).uri;
        order.sync_manual_selection (u0);
        var idx1 = order.advance_next (dyn, 0, PlaybackMode.SHUFFLE);
        var u1 = ((Music) dyn.get_item ((uint) idx1)).uri;
        var idx2 = order.advance_next (dyn, idx1, PlaybackMode.SHUFFLE);
        var u2 = ((Music) dyn.get_item ((uint) idx2)).uri;

        // Delete track u1 from playlist -> Prev from u2 must skip deleted u1 and land on u0!
        for (uint i = 0; i < dyn.get_n_items (); i++) {
            if (((Music) dyn.get_item (i)).uri == u1) {
                dyn.remove (i);
                break;
            }
        }
        int u2_pos = -1;
        for (uint i = 0; i < dyn.get_n_items (); i++) {
            if (((Music) dyn.get_item (i)).uri == u2)
                u2_pos = (int) i;
        }
        var prev_after_del = order.advance_prev (dyn, u2_pos, PlaybackMode.SHUFFLE);
        assert_cmpstr (((Music) dyn.get_item ((uint) prev_after_del)).uri, CompareOperator.EQ, u0);

        // Next from u0 must skip deleted u1 and land back on u2!
        var next_after_del = order.advance_next (dyn, prev_after_del, PlaybackMode.SHUFFLE);
        assert_cmpstr (((Music) dyn.get_item ((uint) next_after_del)).uri, CompareOperator.EQ, u2);

        // Empty playlist stops cleanly (-1)
        dyn.remove_all ();
        assert_cmpint (order.advance_next (dyn, -1, PlaybackMode.SHUFFLE), CompareOperator.EQ, -1);
        assert_cmpint (order.advance_prev (dyn, -1, PlaybackMode.SHUFFLE), CompareOperator.EQ, -1);
    }

    // --- Iteration 10: New Playlist, Add Files & Menu Cleanup ---

    private void test_iter10_new_playlist_extension_and_save () {
        var tmp = make_temp_dir ("gapless-ne-iter10");
        var dir = File.new_for_path (tmp);

        var no_ext = dir.get_child ("MyMix");
        var with_ext = ensure_playlist_file_extension (no_ext);
        assert_cmpstr (with_ext.get_basename (), CompareOperator.EQ, "MyMix.m3u");

        var m3u_file = dir.get_child ("Keep.m3u");
        assert_cmpstr (ensure_playlist_file_extension (m3u_file).get_basename (), CompareOperator.EQ, "Keep.m3u");

        var m3u8_file = dir.get_child ("Keep.m3u8");
        assert_cmpstr (ensure_playlist_file_extension (m3u8_file).get_basename (), CompareOperator.EQ, "Keep.m3u8");

        var pls_file = dir.get_child ("Keep.pls");
        assert_cmpstr (ensure_playlist_file_extension (pls_file).get_basename (), CompareOperator.EQ, "Keep.pls");

        var upper_file = dir.get_child ("UPPER.M3U");
        assert_cmpstr (ensure_playlist_file_extension (upper_file).get_basename (), CompareOperator.EQ, "UPPER.M3U");

        // Save new playlist and remember it in GSettings
        var track = dir.get_child ("song.mp3");
        write_dummy_file (track);
        var uris = new GenericArray<string> (1);
        uris.add (track.get_uri ());
        assert_true (save_playlist_file (with_ext, uris, get_file_display_name (with_ext)));
        assert_true (with_ext.query_exists ());

        var settings = new Settings (Config.APP_ID);
        var saved_uri = canonicalize_playlist_uri (with_ext.get_uri ());
        assert_true (remember_known_playlist_uri (settings, saved_uri));
        assert_true (is_known_playlist_uri (settings, saved_uri));

        remove_dir_recursive (dir);
    }

    private void test_iter11_symlink_music_dir_playlist_paths () {
        var tmp = make_temp_dir ("gapless-ne-symlink-pls");
        var root_dir = File.new_for_path (tmp);
        var real_dir = root_dir.get_child ("nested").get_child ("pub_mp3");
        try {
            real_dir.make_directory_with_parents ();
            var symlink_music = root_dir.get_child ("Music");
            symlink_music.make_symbolic_link (real_dir.get_path () ?? "");

            var real_song = real_dir.get_child ("track.mp3");
            write_dummy_file (real_song);
            var sym_song = symlink_music.get_child ("track.mp3");

            // 1. Saving a playlist in real_dir referencing track via symlink_music writes clean relative path "track.mp3"
            var pls_real = real_dir.get_child ("Pokesh.m3u");
            var uris = new GenericArray<string> (1);
            uris.add (sym_song.get_uri ());
            assert_true (save_playlist_file (pls_real, uris, "Pokesh"));

            uint8[] bytes;
            pls_real.load_contents (null, out bytes, null);
            var text = (string) bytes;
            assert_true ("track.mp3" in text);
            assert_false ("../" in text);

            // 2. Loading a legacy playlist containing "../../Music/track.mp3" through the symlink Music/Pokesh.m3u still resolves track.mp3
            write_dummy_file (pls_real, "#EXTM3U\n#PLAYLIST:Pokesh\n../../Music/track.mp3\n");
            var pls_via_sym = symlink_music.get_child ("Pokesh.m3u");
            var loaded = new GenericArray<string> (2);
            var title = load_playlist_file (pls_via_sym, loaded);
            assert_cmpstr (title, CompareOperator.EQ, "Pokesh");
            assert_cmpuint (loaded.length, CompareOperator.EQ, 1);
            assert_true (File.new_for_uri (loaded[0]).query_exists ());

            // 3. Deleting a playlist file in a symlinked folder still canonicalizes and forgets it from known-playlists
            var settings = new Settings (Config.APP_ID);
            settings.set_strv ("known-playlists", {});
            assert_true (remember_known_playlist_uri (settings, pls_via_sym.get_uri ()));
            pls_real.delete ();
            assert_cmpstr (canonicalize_playlist_uri (pls_via_sym.get_uri ()), CompareOperator.EQ, pls_real.get_uri ());
            assert_true (forget_known_playlist_uri (settings, pls_via_sym.get_uri ()));
            assert_cmpuint (get_known_playlist_uris (settings).length, CompareOperator.EQ, 0);
        } catch (Error e) {
            error ("Symlink playlist test failed: %s", e.message);
        }
        remove_dir_recursive (root_dir);
    }

    // --- Regression: playlists located inside the music folder must get tags ---

    private void test_playlist_items_inside_music_folder_tags () {
        var tmp = make_temp_dir ("gapless-ne-pls-tags");
        var root_dir = File.new_for_path (tmp);
        try {
            // "Artist - Title.mp3" lets the filename fallback produce deterministic
            // artist/title values even if GStreamer cannot parse the dummy content.
            var song = root_dir.get_child ("Artist - Title.mp3");
            write_dummy_file (song);

            var pls = root_dir.get_child ("Inside.m3u");
            var uris = new GenericArray<string> (1);
            uris.add (song.get_uri ());
            assert_true (save_playlist_file (pls, uris, "Inside"));

            var loader = new MusicLoader ();
            loader.load_tag_cache ();

            var musics = new GenericArray<Music> (8);
            var loop = new MainLoop ();
            var loaded = false;
            loader.load_files_async.begin (new File[] { root_dir }, musics, false, false, -1, null, true, (obj, res) => {
                loader.load_files_async.end (res);
                // merge_lists == false: the playlist is registered in the library
                // without its items being merged into `musics`.
                var playlist = loader.library.get_playlist (canonicalize_playlist_uri (pls.get_uri ()));
                assert_nonnull (playlist);
                assert_cmpuint (((!)playlist).items.length, CompareOperator.EQ, 1);
                var music = ((!)playlist).items[0];
                assert_cmpstr (music.artist, CompareOperator.EQ, "Artist");
                assert_cmpstr (music.title, CompareOperator.EQ, "Title");
                loaded = true;
                loop.quit ();
            });
            var timeout_id = Timeout.add_seconds (15, () => {
                loop.quit ();
                return false;
            });
            loop.run ();
            Source.remove (timeout_id);
            assert_true (loaded);
        } catch (Error e) {
            error ("Playlist tags inside music folder test failed: %s", e.message);
        }
        remove_dir_recursive (root_dir);
    }

    // --- Iteration 12: deleted playlist cleanup ---

    private void test_iter12_deleted_playlist_signal () {
        var tmp = make_temp_dir ("gapless-ne-deleted-signal");
        var dir = File.new_for_path (tmp);
        var song = dir.get_child ("song.mp3");
        write_dummy_file (song);
        var pls = dir.get_child ("Gone.m3u");
        var uris = new GenericArray<string> (1);
        uris.add (song.get_uri ());
        assert_true (save_playlist_file (pls, uris, "Gone"));

        var loader = new MusicLoader ();
        loader.load_tag_cache ();
        var loop = new MainLoop ();
        string removed_uri = "";
        loader.playlist_removed.connect ((uri) => removed_uri = uri);

        var musics = new GenericArray<Music> (8);
        loader.load_files_async.begin ({ dir }, musics, false, false, -1, null, true, (obj, res) => {
            loader.load_files_async.end (res);
            assert_nonnull (loader.library.get_playlist (canonicalize_playlist_uri (pls.get_uri ())));
            try {
                pls.delete ();
            } catch (Error e) {
                error ("Failed to delete test playlist file: %s", e.message);
            }
            loader.on_file_removed.begin (pls, (obj2, res2) => {
                loader.on_file_removed.end (res2);
                loop.quit ();
            });
        });
        loop.run ();

        var canonical = canonicalize_playlist_uri (pls.get_uri ());
        assert_cmpstr (removed_uri, CompareOperator.EQ, canonical);
        assert_null (loader.library.get_playlist (canonical));

        // Reloading a deleted playlist file is a clean no-op.
        var loop2 = new MainLoop ();
        uint reloaded = 1;
        loader.load_known_playlists_async.begin ({ canonical }, (obj, res) => {
            reloaded = loader.load_known_playlists_async.end (res);
            loop2.quit ();
        });
        loop2.run ();
        assert_cmpuint (reloaded, CompareOperator.EQ, 0);
        assert_null (loader.library.get_playlist (canonical));

        remove_dir_recursive (dir);
    }

    // --- Iteration 13: playlist order and font size settings ---

    private void test_iter13_playlist_order_roundtrip () {
        var tmp = make_temp_dir ("gapless-ne-order");
        var dir = File.new_for_path (tmp);
        var uris = new GenericArray<string> (4);
        for (var i = 0; i < 4; i++) {
            var file = dir.get_child (@"track-$i.mp3");
            write_dummy_file (file);
            uris.add (file.get_uri ());
        }

        // Represents the order produced by directional drag-and-drop reordering.
        var ordered = new GenericArray<string> (4);
        ordered.add (uris[3]);
        ordered.add (uris[1]);
        ordered.add (uris[0]);
        ordered.add (uris[2]);

        var pls = dir.get_child ("Ordered.m3u");
        assert_true (save_playlist_file (pls, ordered, "Ordered"));

        var loaded = new GenericArray<string> (4);
        assert_cmpstr (load_playlist_file (pls, loaded), CompareOperator.EQ, "Ordered");
        assert_cmpuint (loaded.length, CompareOperator.EQ, 4);
        for (var i = 0; i < 4; i++) {
            assert_cmpstr (loaded[i], CompareOperator.EQ, ordered[i]);
        }

        remove_dir_recursive (dir);
    }

    private void test_iter13_font_settings_and_schema () {
        var source = SettingsSchemaSource.get_default ();
        assert_nonnull (source);
        var schema = ((!)source).lookup (Config.APP_ID, true);
        assert_nonnull (schema);
        assert_false (((!)schema).has_key ("grid-mode"));

        var settings = new Settings (Config.APP_ID);
        settings.set_uint ("title-font-size", 150);
        settings.set_uint ("artist-font-size", 130);
        assert_cmpuint (settings.get_uint ("title-font-size"), CompareOperator.EQ, 150);
        assert_cmpuint (settings.get_uint ("artist-font-size"), CompareOperator.EQ, 130);

        settings.reset ("title-font-size");
        settings.reset ("artist-font-size");
        assert_cmpuint (settings.get_uint ("title-font-size"), CompareOperator.EQ, 110);
        assert_cmpuint (settings.get_uint ("artist-font-size"), CompareOperator.EQ, 100);
    }

    // --- PlaybackOrder: shuffle history, boundaries and null safety ---

    private ListStore make_playback_store (out GenericArray<Music> musics, uint count = 6) {
        var store = new ListStore (typeof (Music));
        musics = new GenericArray<Music> (count);
        for (uint i = 0; i < count; i++) {
            var music = new Music.titled (@"Track $i", @"file:///track-$i.mp3");
            musics.add (music);
            store.append (music);
        }
        return store;
    }

    private void assert_store_music (ListStore store, int index, Music expected) {
        assert_true (index >= 0 && index < (int) store.get_n_items ());
        assert_cmpstr (((Music) store.get_item ((uint) index)).uri, CompareOperator.EQ, expected.uri);
    }

    private void test_playback_boundaries () {
        GenericArray<Music> musics;
        var store = make_playback_store (out musics, 6);
        var order = new PlaybackOrder ();

        assert_cmpint (order.advance_next (store, 5, PlaybackMode.NORMAL), CompareOperator.EQ, -1);
        assert_cmpint (order.advance_next (store, 0, PlaybackMode.NORMAL), CompareOperator.EQ, 1);
        assert_cmpint (order.advance_prev (store, 0, PlaybackMode.NORMAL), CompareOperator.EQ, 0);
        assert_cmpint (order.advance_prev (store, 5, PlaybackMode.NORMAL), CompareOperator.EQ, 4);
        assert_cmpint (order.advance_next (store, 5, PlaybackMode.REPEAT_ONE), CompareOperator.EQ, 5);

        // Manual Next in NORMAL mode uses the REPEAT_ALL order and wraps around,
        // while automatic end-of-stream playback stops at the last track.
        assert_cmpint (order.advance_next (store, 5, PlaybackMode.REPEAT_ALL), CompareOperator.EQ, 0);

        var empty = new ListStore (typeof (Music));
        assert_cmpint (order.advance_next (empty, 0, PlaybackMode.SHUFFLE), CompareOperator.EQ, -1);
        assert_cmpint (order.peek_next (empty, 0, PlaybackMode.NORMAL), CompareOperator.EQ, -1);
    }

    private void test_playback_shuffle_history () {
        GenericArray<Music> musics;
        var store = make_playback_store (out musics, 6);
        var order = new PlaybackOrder ();

        var seq = new GenericArray<int> (6);
        seq.add (0);
        var pos = 0;
        for (var i = 1; i < 6; i++) {
            pos = order.advance_next (store, pos, PlaybackMode.SHUFFLE);
            assert_cmpint (pos, CompareOperator.GE, 0);
            assert_cmpint (pos, CompareOperator.NE, seq[seq.length - 1]);
            seq.add (pos);
        }

        var seen = new bool[6];
        for (var i = 0; i < seq.length; i++) {
            var index = seq[i];
            assert_false (seen[index]);
            seen[index] = true;
        }

        // Previous walks backward through the shuffle history.
        for (var i = 5; i > 0; i--) {
            pos = order.advance_prev (store, pos, PlaybackMode.SHUFFLE);
            assert_cmpint (pos, CompareOperator.EQ, seq[i - 1]);
        }

        // Next replays the forward history before picking anything new.
        for (var i = 1; i < 6; i++) {
            pos = order.advance_next (store, pos, PlaybackMode.SHUFFLE);
            assert_cmpint (pos, CompareOperator.EQ, seq[i]);
        }

        // A full cycle is done: the next call reshuffles instead of stopping.
        var next = order.advance_next (store, pos, PlaybackMode.SHUFFLE);
        assert_true (next >= 0 && next < 6);
        assert_cmpint (next, CompareOperator.NE, seq[5]);
    }

    private void test_playback_shuffle_peek_and_manual_selection () {
        GenericArray<Music> musics;
        var store = make_playback_store (out musics, 8);
        var order = new PlaybackOrder ();

        // Peek must be stable and match the following advance.
        var peek = order.peek_next (store, 0, PlaybackMode.SHUFFLE);
        assert_cmpint (order.peek_next (store, 0, PlaybackMode.SHUFFLE), CompareOperator.EQ, peek);
        assert_cmpint (order.advance_next (store, 0, PlaybackMode.SHUFFLE), CompareOperator.EQ, peek);

        // Manual selection starts a fresh shuffle cycle from the chosen track.
        order.sync_manual_selection (musics[3].uri);
        assert_cmpint (order.advance_prev (store, 3, PlaybackMode.SHUFFLE), CompareOperator.EQ, 3);
        order.sync_manual_selection (musics[3].uri);
        var next = order.advance_next (store, 3, PlaybackMode.SHUFFLE);
        assert_true (next >= 0 && next < 8);
        assert_cmpint (next, CompareOperator.NE, 3);

        // Null manual selection and a reset order still operate safely.
        order.sync_manual_selection (null);
        assert_cmpint (order.advance_prev (store, 4, PlaybackMode.SHUFFLE), CompareOperator.EQ, 4);
        order.reset ();
        assert_cmpint (order.advance_prev (store, 4, PlaybackMode.SHUFFLE), CompareOperator.EQ, 4);
    }

    private void test_playback_shuffle_deleted_and_invalid_index () {
        GenericArray<Music> musics;
        var store = make_playback_store (out musics, 6);
        var order = new PlaybackOrder ();

        // An invalid starting index must not crash and must return a real track.
        var pos = order.advance_next (store, -1, PlaybackMode.SHUFFLE);
        assert_true (pos >= 0 && pos < 6);

        var seq = new GenericArray<int> (6);
        seq.add (pos);
        for (var i = 1; i < 6; i++) {
            pos = order.advance_next (store, pos, PlaybackMode.SHUFFLE);
            seq.add (pos);
        }

        // Delete a track from the middle of the recorded history.
        var deleted = musics[seq[2]];
        uint del_index = 0;
        assert_true (store.find (deleted, out del_index));
        store.remove (del_index);

        uint current = 0;
        assert_true (store.find (musics[seq[5]], out current));
        pos = (int) current;

        // Previous skips the deleted track: seq[4] -> seq[3] -> seq[1].
        pos = order.advance_prev (store, pos, PlaybackMode.SHUFFLE);
        assert_store_music (store, pos, musics[seq[4]]);
        pos = order.advance_prev (store, pos, PlaybackMode.SHUFFLE);
        assert_store_music (store, pos, musics[seq[3]]);
        pos = order.advance_prev (store, pos, PlaybackMode.SHUFFLE);
        assert_store_music (store, pos, musics[seq[1]]);

        // An out-of-range current index is also handled safely.
        var recovered = order.advance_next (store, 999, PlaybackMode.SHUFFLE);
        assert_true (recovered >= 0 && recovered < 5);
    }

    // --- Iteration 18: persisted playlist order ---

    private void test_iter18_playlist_order () {
        var settings = new Settings (Config.APP_ID);
        settings.set_strv ("playlist-order", {});

        string[] a = { "file:///a.m3u" };
        string[] b = { "file:///b.m3u" };
        string[] c = { "file:///c.m3u" };
        string[] d = { "file:///d.m3u" };

        sync_playlist_order (settings, { a[0], b[0], c[0] });
        assert_cmpuint (get_playlist_order (settings).length, CompareOperator.EQ, 3);

        // Existing order is preserved, newly seen playlists are appended.
        set_playlist_order (settings, { c[0], a[0] });
        sync_playlist_order (settings, { a[0], b[0], c[0] });
        var order = get_playlist_order (settings);
        assert_cmpuint (order.length, CompareOperator.EQ, 3);
        assert_cmpstr (order[0], CompareOperator.EQ, c[0]);
        assert_cmpstr (order[1], CompareOperator.EQ, a[0]);
        assert_cmpstr (order[2], CompareOperator.EQ, b[0]);

        // Stale entries are dropped.
        sync_playlist_order (settings, { c[0], b[0] });
        order = get_playlist_order (settings);
        assert_cmpuint (order.length, CompareOperator.EQ, 2);
        assert_cmpstr (order[0], CompareOperator.EQ, c[0]);
        assert_cmpstr (order[1], CompareOperator.EQ, b[0]);

        // MusicLibrary applies the stored order and appends unknown playlists.
        var library = new MusicLibrary ();
        library.add_playlist (new Playlist ("A", a[0]));
        library.add_playlist (new Playlist ("B", b[0]));
        library.add_playlist (new Playlist ("C", c[0]));
        library.add_playlist (new Playlist ("D", d[0]));
        set_playlist_order (settings, { c[0], a[0], b[0] });
        var store = new ListStore (typeof (Music));
        library.overwrite_playlists_to (store, get_playlist_order (settings));
        assert_cmpuint (store.get_n_items (), CompareOperator.EQ, 4);
        assert_cmpstr (((Playlist) store.get_item (0)).list_uri, CompareOperator.EQ, c[0]);
        assert_cmpstr (((Playlist) store.get_item (1)).list_uri, CompareOperator.EQ, a[0]);
        assert_cmpstr (((Playlist) store.get_item (2)).list_uri, CompareOperator.EQ, b[0]);
        assert_cmpstr (((Playlist) store.get_item (3)).list_uri, CompareOperator.EQ, d[0]);

        settings.reset ("playlist-order");
    }


    // --- Iteration 18: directional playlist reordering ---

    private string store_order (ListStore store) {
        var sb = new StringBuilder ();
        for (uint i = 0; i < store.get_n_items (); i++) {
            if (i > 0)
                sb.append (",");
            sb.append (((Music) store.get_item (i)).title);
        }
        return sb.str;
    }

    private ListStore make_order_store () {
        var store = new ListStore (typeof (Music));
        foreach (var title in new string[] { "A", "B", "C", "D" }) {
            store.append (new Music.titled (title, @"file:///$title.m3u"));
        }
        return store;
    }

    private void test_iter18_playlist_reorder_direction () {
        var store = make_order_store ();

        // Moving down lands after the target: A onto C -> B,C,A,D.
        assert_true (move_item_in_store (store, 0, 2));
        assert_cmpstr (store_order (store), CompareOperator.EQ, "B,C,A,D");

        // Moving up lands before the target: D onto B -> A,D,B,C.
        store = make_order_store ();
        assert_true (move_item_in_store (store, 3, 1));
        assert_cmpstr (store_order (store), CompareOperator.EQ, "A,D,B,C");

        // No-op when the source and target are the same.
        assert_false (move_item_in_store (store, 2, 2));
        assert_cmpstr (store_order (store), CompareOperator.EQ, "A,D,B,C");

        // Moving to the last position appends.
        store = make_order_store ();
        assert_true (move_item_in_store (store, 0, 3));
        assert_cmpstr (store_order (store), CompareOperator.EQ, "B,C,D,A");
    }

    // --- Iteration 19: manual tag writing ---

    private void test_iter19_tag_writing () {
        var src_dir = Environment.get_variable ("GAPLESS_NE_SRC_DIR");
        assert_nonnull (src_dir);
        var source = File.new_for_path (Path.build_filename ((! )src_dir, "tests", "data", "sample.mp3"));
        assert_true (source.query_exists ());
        var source_cover = File.new_for_path (Path.build_filename ((! )src_dir, "tests", "data", "sample_cover.mp3"));
        assert_true (source_cover.query_exists ());

        var tmp = make_temp_dir ("gapless-ne-tags");
        var dest = File.new_for_path (tmp).get_child ("sample.mp3");
        try {
            source.copy (dest, FileCopyFlags.OVERWRITE, null, null);
        } catch (Error e) {
            error ("Failed to copy tag fixture: %s", e.message);
        }

        assert_true (write_basic_tags (dest.get_path () ?? "", "My Title", "My Artist", "My Album", 2024));

        var music = new Music (dest.get_uri (), "sample.mp3", 0);
        music.parse_tags ();
        assert_cmpstr (music.title, CompareOperator.EQ, "My Title");
        assert_cmpstr (music.artist, CompareOperator.EQ, "My Artist");
        assert_cmpstr (music.album, CompareOperator.EQ, "My Album");
        assert_cmpuint (music.date / 400, CompareOperator.EQ, 2024);

        // Cyrillic tags and an existing embedded cover must survive a write.
        var cover_dest = File.new_for_path (tmp).get_child ("sample_cover.mp3");
        try {
            source_cover.copy (cover_dest, FileCopyFlags.OVERWRITE, null, null);
        } catch (Error e) {
            error ("Failed to copy cover fixture: %s", e.message);
        }
        assert_true (write_basic_tags (cover_dest.get_path () ?? "", "Название", "Исполнитель", "Альбом", 2025));
        var cover_music = new Music (cover_dest.get_uri (), "sample_cover.mp3", 0);
        cover_music.parse_tags ();
        assert_cmpstr (cover_music.title, CompareOperator.EQ, "Название");
        assert_cmpstr (cover_music.artist, CompareOperator.EQ, "Исполнитель");
        assert_cmpstr (cover_music.album, CompareOperator.EQ, "Альбом");
        assert_cmpuint (cover_music.date / 400, CompareOperator.EQ, 2025);
        assert_true (cover_music.has_cover);
        var cover_tags = parse_gst_tags (cover_dest);
        assert_nonnull (cover_tags);
        assert_nonnull (parse_image_from_tag_list ((! )cover_tags));

        remove_dir_recursive (File.new_for_path (tmp));
    }


    private void test_iter19_mp3_only () {
        assert_true (is_mp3_file (File.new_for_path ("/tmp/song.mp3")));
        assert_true (is_mp3_file (File.new_for_path ("/tmp/SONG.MP3")));
        assert_false (is_mp3_file (File.new_for_path ("/tmp/song.flac")));
        assert_false (is_mp3_file (File.new_for_path ("/tmp/song.m4a")));
        assert_false (is_mp3_file (File.new_for_path ("/tmp/song.ogg")));
        assert_false (is_mp3_file (File.new_for_path ("/tmp/song.mp3.txt")));
    }

    // --- Iteration 27: bulk tag field writing ---

    private void test_iter27_bulk_tag_fields () {
        var src_dir = Environment.get_variable ("GAPLESS_NE_SRC_DIR");
        assert_nonnull (src_dir);
        var source = File.new_for_path (Path.build_filename ((! )src_dir, "tests", "data", "sample.mp3"));
        assert_true (source.query_exists ());

        var tmp = make_temp_dir ("gapless-ne-bulk-tags");
        var dest = File.new_for_path (tmp).get_child ("sample.mp3");
        try {
            source.copy (dest, FileCopyFlags.OVERWRITE, null, null);
        } catch (Error e) {
            error ("Failed to copy tag fixture: %s", e.message);
        }

        var path = dest.get_path () ?? "";
        assert_true (write_basic_tags (path, "My Title", "My Artist", "My Album", 2024));
        assert_true (write_tag_field (path, TagField.ARTIST, "Bulk Artist"));

        var music = new Music (dest.get_uri (), "sample.mp3", 0);
        music.parse_tags ();
        assert_cmpstr (music.title, CompareOperator.EQ, "My Title");
        assert_cmpstr (music.artist, CompareOperator.EQ, "Bulk Artist");
        assert_cmpstr (music.album, CompareOperator.EQ, "My Album");
        assert_cmpuint (music.date / 400, CompareOperator.EQ, 2024);

        assert_true (write_tag_field (path, TagField.ALBUM, "Bulk Album"));
        var changed = new Music (dest.get_uri (), "sample.mp3", 0);
        changed.parse_tags ();
        assert_cmpstr (changed.title, CompareOperator.EQ, "My Title");
        assert_cmpstr (changed.artist, CompareOperator.EQ, "Bulk Artist");
        assert_cmpstr (changed.album, CompareOperator.EQ, "Bulk Album");
        assert_cmpuint (changed.date / 400, CompareOperator.EQ, 2024);

        remove_dir_recursive (File.new_for_path (tmp));
    }

    // --- Iteration 20: cover search URLs ---

    private void test_iter20_cover_search_url () {
        var music = new Music.titled ("Song", "file:///song.mp3");
        music.artist = "Artist";
        music.album = "Album";
        var google = build_cover_search_url (music, CoverSearchEngine.GOOGLE);
        assert_true (google.has_prefix ("https://www.google.com/search?tbm=isch&q="));
        assert_true ("Artist%20Album%20cover" in google);
        assert_true (build_cover_search_url (music, CoverSearchEngine.YANDEX).has_prefix ("https://yandex.ru/images/search?text="));
        assert_true (build_cover_search_url (music, CoverSearchEngine.DUCKDUCKGO).has_prefix ("https://duckduckgo.com/?q="));
        assert_true (build_cover_search_url (music, CoverSearchEngine.BING).has_prefix ("https://www.bing.com/images/search?q="));

        var unknown = new Music.titled ("Song", "file:///unknown.mp3");
        var fallback = build_cover_search_url (unknown, CoverSearchEngine.GOOGLE);
        assert_true ("Song%20cover" in fallback);
        assert_false ("Unknown" in fallback);
    }

    // --- Iteration 21: cover image processing and embedding ---

    private void test_iter21_cover_processing () {
        var opaque = new Gdk.Pixbuf (Gdk.Colorspace.RGB, false, 8, 400, 300);
        opaque.fill (0xffffffffu);
        var square = center_crop_square (opaque);
        assert_cmpint (square.get_width (), CompareOperator.EQ, 300);
        assert_cmpint (square.get_height (), CompareOperator.EQ, 300);

        var large = new Gdk.Pixbuf (Gdk.Colorspace.RGB, false, 8, 800, 800);
        large.fill (0xffffffffu);
        var small = center_crop_square (large);
        assert_cmpint (small.get_width (), CompareOperator.EQ, 320);
        assert_cmpint (small.get_height (), CompareOperator.EQ, 320);

        var tiny = new Gdk.Pixbuf (Gdk.Colorspace.RGB, false, 8, 100, 50);
        tiny.fill (0xffffffffu);
        var tiny_square = center_crop_square (tiny);
        assert_cmpint (tiny_square.get_width (), CompareOperator.EQ, 50);
        assert_cmpint (tiny_square.get_height (), CompareOperator.EQ, 50);

        var alpha = new Gdk.Pixbuf (Gdk.Colorspace.RGB, true, 8, 100, 100);
        alpha.fill (0xffffffffu);
        var flattened = center_crop_square (alpha);
        assert_false (flattened.get_has_alpha ());
        string mime;
        try {
            pixbuf_to_cover_bytes (flattened, out mime);
        } catch (Error e) {
            error ("Failed to encode flattened cover: %s", e.message);
        }
        assert_cmpstr (mime, CompareOperator.EQ, "image/jpeg");
        assert_cmpint (COVER_MIN_SIZE, CompareOperator.EQ, 200);

        var src_dir = Environment.get_variable ("GAPLESS_NE_SRC_DIR");
        assert_nonnull (src_dir);
        var cover_file = File.new_for_path (Path.build_filename ((! )src_dir, "tests", "data", "cover.png"));
        var rejected = false;
        try {
            create_cover_payload (cover_file);
        } catch (Error e) {
            rejected = true;
        }
        assert_true (rejected);
    }

    private void test_iter21_cover_writing () {
        var src_dir = Environment.get_variable ("GAPLESS_NE_SRC_DIR");
        assert_nonnull (src_dir);
        var source = File.new_for_path (Path.build_filename ((! )src_dir, "tests", "data", "sample.mp3"));
        var cover = File.new_for_path (Path.build_filename ((! )src_dir, "tests", "data", "cover.png"));
        assert_true (source.query_exists ());
        assert_true (cover.query_exists ());

        var tmp = make_temp_dir ("gapless-ne-cover");
        var dest = File.new_for_path (tmp).get_child ("cover.mp3");
        try {
            source.copy (dest, FileCopyFlags.OVERWRITE, null, null);
        } catch (Error e) {
            error ("Failed to copy cover fixture: %s", e.message);
        }

        uint8[] cover_data;
        try {
            cover.load_contents (null, out cover_data, null);
        } catch (Error e) {
            error ("Failed to read cover fixture: %s", e.message);
        }
        assert_true (TagCover.write_mp3_cover (dest.get_path () ?? "", cover_data, cover_data.length, "image/png"));

        var tags = parse_gst_tags (dest);
        assert_nonnull (tags);
        assert_nonnull (parse_image_from_tag_list ((! )tags));

        remove_dir_recursive (File.new_for_path (tmp));
    }

    private void write_test_bytes (File file, uint8[] data) {
        try {
            var stream = file.replace (null, false, FileCreateFlags.NONE);
            size_t written = 0;
            stream.write_all (data, out written);
            stream.close ();
        } catch (Error e) {
            error ("Failed to write %s: %s", file.get_path () ?? "", e.message);
        }
    }

    private Gdk.Pixbuf make_fixture_pixbuf (int width, int height, bool alpha, uint32 color) {
        var pixbuf = new Gdk.Pixbuf (Gdk.Colorspace.RGB, alpha, 8, width, height);
        pixbuf.fill (color);
        var side = int.min (width, height) / 2;
        if (!alpha && side > 0) {
            var accent = new Gdk.Pixbuf (Gdk.Colorspace.RGB, false, 8, side, side);
            accent.fill (0xff222222u);
            accent.copy_area (0, 0, side, side, pixbuf, (width - side) / 2, (height - side) / 2);
        }
        return pixbuf;
    }

    private void test_iter21_cover_fixtures () {
        var out_path = Environment.get_variable ("GAPLESS_NE_TEST_OUTPUT") ?? "/tmp/gapless_ne_cover_test";
        var out_dir = File.new_for_path (out_path);
        if (out_dir.query_exists ())
            remove_dir_recursive (out_dir);
        try {
            out_dir.make_directory_with_parents ();
        } catch (Error e) {
            error ("Failed to create cover test output: %s", e.message);
        }

        var html = new StringBuilder ();
        html.append ("<!doctype html><meta charset='utf-8'><title>Cover pipeline</title>");
        html.append ("<style>body{font-family:sans-serif;background:#222;color:#eee}figure{display:inline-block;background:#333;padding:8px;margin:8px;vertical-align:top}img{image-rendering:auto;max-width:360px;max-height:360px}figcaption{max-width:360px}</style>");
        html.append ("<h1>Cover pipeline</h1><p>Original → processed (center crop, white background, max 320, no upscale).</p>");

        var cases = new GenericArray<string> ();
        cases.add ("wide-600x300");
        cases.add ("tall-300x800");
        cases.add ("large-800x600");
        cases.add ("medium-250x250");
        cases.add ("exact-200x200");
        cases.add ("too-small-100x100");

        foreach (var name in cases) {
            int width = 0, height = 0;
            bool alpha = false;
            if (name == "wide-600x300") { width = 600; height = 300; }
            else if (name == "tall-300x800") { width = 300; height = 800; }
            else if (name == "large-800x600") { width = 800; height = 600; }
            else if (name == "medium-250x250") { width = 250; height = 250; }
            else if (name == "exact-200x200") { width = 200; height = 200; }
            else { width = 100; height = 100; }
            alpha = name == "medium-250x250";

            var source = make_fixture_pixbuf (width, height, alpha, alpha ? 0x00000000u : 0xff336699u);
            if (alpha) {
                var red = new Gdk.Pixbuf (Gdk.Colorspace.RGB, true, 8, 100, 100);
                red.fill (0xcc2222ffu);
                red.copy_area (0, 0, 100, 100, source, (width - 100) / 2, (height - 100) / 2);
            }

            var original_path = out_dir.get_child (name + ".png");
            try {
                source.savev (original_path.get_path () ?? "", "png", null, null);
            } catch (Error e) {
                error ("Failed to save %s: %s", name, e.message);
            }

            string processed_name = "";
            string description = @"$(width)×$(height)";
            var min_side = int.min (width, height);
            if (min_side < COVER_MIN_SIZE) {
                description += " — rejected (< 200×200)";
            } else {
                var square = center_crop_square (source);
                string mime;
                uint8[] data;
                try {
                    data = pixbuf_to_cover_bytes (square, out mime);
                } catch (Error e) {
                    error ("Failed to encode %s: %s", name, e.message);
                }
                processed_name = name + ".jpg";
                write_test_bytes (out_dir.get_child (processed_name), data);
                description += @" → $(square.get_width ())×$(square.get_height ()), $(mime)";
                assert_cmpstr (mime, CompareOperator.EQ, "image/jpeg");
                assert_true (square.get_width () <= 320 && square.get_height () <= 320);
                assert_false (square.get_has_alpha ());
                if (min_side > 320) {
                    assert_cmpint (square.get_width (), CompareOperator.EQ, 320);
                } else {
                    assert_cmpint (square.get_width (), CompareOperator.EQ, min_side);
                }
                if (!alpha) {
                    // The dark accent square must stay in the center: this catches
                    // a crop that accidentally starts at the left/top edge.
                    var pixels = square.get_pixels_with_length ();
                    var channels = square.get_n_channels ();
                    var stride = square.get_rowstride ();
                    var center = (square.get_height () / 2) * stride + (square.get_width () / 2) * channels;
                    assert_true (pixels.length > center);
                    assert_cmpint (pixels[center], CompareOperator.EQ, 0xff);
                    assert_cmpint (pixels[center + 1], CompareOperator.EQ, 0x22);
                    assert_cmpint (pixels[center + 2], CompareOperator.EQ, 0x22);
                }
            }

            var original_name = original_path.get_basename () ?? "";
            html.append (@"<figure><img src='$original_name'><br>");
            if (processed_name.length > 0)
                html.append (@"<img src='$processed_name'>");
            html.append (@"<figcaption>$name<br>$description</figcaption></figure>");
        }

        // Verify that transparent areas become white.
        var transparent = make_fixture_pixbuf (400, 200, true, 0x00000000u);
        var flat = center_crop_square (transparent);
        var pixels = flat.get_pixels_with_length ();
        assert_true (pixels.length >= 3);
        assert_true (pixels[0] == 255 && pixels[1] == 255 && pixels[2] == 255);

        try {
            FileUtils.set_contents (out_dir.get_child ("index.html").get_path () ?? "", html.str);
        } catch (Error e) {
            error ("Failed to write cover index: %s", e.message);
        }
    }

    private void test_iter22_deduplicate_playlist () {
        var store = new ListStore (typeof (Music));
        var a = new Music.titled ("A", "file:///a.mp3");
        var b = new Music.titled ("B", "file:///b.mp3");
        var c = new Music.titled ("C", "file:///c.mp3");
        store.append (a);
        store.append (b);
        store.append (a);
        store.append (c);
        store.append (b);

        assert_cmpuint (remove_duplicate_items_from_store (store), CompareOperator.EQ, 2);
        assert_cmpuint (store.get_n_items (), CompareOperator.EQ, 3);
        assert_cmpstr (((Music) store.get_item (0)).uri, CompareOperator.EQ, "file:///a.mp3");
        assert_cmpstr (((Music) store.get_item (1)).uri, CompareOperator.EQ, "file:///b.mp3");
        assert_cmpstr (((Music) store.get_item (2)).uri, CompareOperator.EQ, "file:///c.mp3");
        assert_cmpuint (remove_duplicate_items_from_store (store), CompareOperator.EQ, 0);
    }

    private void test_iter23_allow_duplicate_playlist_items () {
        var playlist = new Playlist ("Duplicates", "file:///tmp/dup.m3u");
        var music = new Music.titled ("Song", "file:///tmp/song.mp3");
        assert_true (playlist.add_music (music));
        assert_true (playlist.add_music (music));
        assert_true (playlist.add_music (music));
        assert_cmpuint (playlist.length, CompareOperator.EQ, 3);
        assert_true (playlist.items[0] == music && playlist.items[1] == music && playlist.items[2] == music);
    }

    // --- Iteration 26: artist + album and artist + title cover searches ---

    private void test_iter26_cover_search_modes () {
        var music = new Music.titled ("Song", "file:///song.mp3");
        music.artist = "Artist";
        music.album = "Album";

        var album_url = build_cover_search_url (music, CoverSearchEngine.GOOGLE, CoverSearchMode.ARTIST_ALBUM);
        assert_true ("Artist%20Album%20cover" in album_url);

        var title_url = build_cover_search_url (music, CoverSearchEngine.GOOGLE, CoverSearchMode.ARTIST_TITLE);
        assert_true ("Artist%20Song%20cover" in title_url);
        assert_false ("Album" in title_url);
        assert_true (build_cover_search_url (music, CoverSearchEngine.YANDEX, CoverSearchMode.ARTIST_TITLE)
            .has_prefix ("https://yandex.ru/images/search?text="));
        assert_true (build_cover_search_url (music, CoverSearchEngine.DUCKDUCKGO, CoverSearchMode.ARTIST_TITLE)
            .has_prefix ("https://duckduckgo.com/?q="));
        assert_true (build_cover_search_url (music, CoverSearchEngine.BING, CoverSearchMode.ARTIST_TITLE)
            .has_prefix ("https://www.bing.com/images/search?q="));

        var no_title = new Music.titled ("", "file:///no-title.mp3");
        no_title.artist = "Artist";
        no_title.album = "Album";
        assert_true ("Artist%20Album%20cover" in build_cover_search_url (no_title, CoverSearchEngine.GOOGLE, CoverSearchMode.ARTIST_TITLE));

        var no_artist = new Music.titled ("Song", "file:///no-artist.mp3");
        no_artist.album = "Album";
        assert_true ("Song%20cover" in build_cover_search_url (no_artist, CoverSearchEngine.GOOGLE, CoverSearchMode.ARTIST_TITLE));
    }

    // --- Iteration 28: title/artist-only sorting ---

    private void test_iter28_sort_modes () {
        assert_cmpuint (normalize_sort_mode (0), CompareOperator.EQ, SortMode.TITLE);
        assert_cmpuint (normalize_sort_mode (SortMode.ARTIST), CompareOperator.EQ, SortMode.ARTIST);
        assert_cmpuint (normalize_sort_mode (2), CompareOperator.EQ, SortMode.TITLE);
        assert_cmpuint (normalize_sort_mode (SortMode.TITLE), CompareOperator.EQ, SortMode.TITLE);
        assert_cmpuint (normalize_sort_mode (4), CompareOperator.EQ, SortMode.TITLE);

        var a = new Music.titled ("B", "file:///b.mp3");
        a.apply_basic_tags ("B", "Z Artist", "", 0);
        var b = new Music.titled ("A", "file:///a.mp3");
        b.apply_basic_tags ("A", "Y Artist", "", 0);
        var musics = new GenericArray<Music> ();
        musics.add (a);
        musics.add (b);

        sort_music_array (musics, SortMode.TITLE);
        assert_cmpstr (musics[0].title, CompareOperator.EQ, "A");
        sort_music_array (musics, SortMode.ARTIST);
        assert_cmpstr (musics[0].artist, CompareOperator.EQ, "Y Artist");

        var settings = new Settings (Config.APP_ID);
        assert_cmpuint (settings.get_uint ("sort-mode"), CompareOperator.EQ, SortMode.TITLE);
    }

    // --- Iteration 29: known album helper for the play panel ---

    private void test_iter29_known_album () {
        var music = new Music.titled ("Song", "file:///song.mp3");
        music.apply_basic_tags ("Song", "Artist", "", 0);
        assert_false (music.has_known_album);

        music.album = UNKNOWN_ALBUM;
        assert_false (music.has_known_album);

        music.album = "Real Album";
        assert_true (music.has_known_album);
    }

    // --- Iteration 31: playlist export ---

    private void test_iter31_playlist_export () {
        var tmp = make_temp_dir ("gapless-ne-export");
        var root = File.new_for_path (tmp);
        var source1 = root.get_child ("source1");
        var source2 = root.get_child ("source2");
        var direct_dest = root.get_child ("direct");
        var parent_dest = root.get_child ("parent");
        var existing_dest = root.get_child ("existing");
        try {
            source1.make_directory ();
            source2.make_directory ();
            direct_dest.make_directory ();
            parent_dest.make_directory ();
            existing_dest.make_directory ();
        } catch (Error e) {
            error ("Failed to make export dirs: %s", e.message);
        }

        var a1 = source1.get_child ("Ameno.mp3");
        var a2 = source2.get_child ("Ameno.mp3");
        var b = source2.get_child ("Numb.mp3");
        var missing = source1.get_child ("Missing.mp3");
        write_dummy_file (a1, "audio-a1");
        write_dummy_file (a2, "audio-a2");
        write_dummy_file (b, "audio-b");

        var playlist = new Playlist ("Road Trip", "file:///tmp/road-trip.m3u");
        assert_true (playlist.add_music (new Music.titled ("Ameno", a1.get_uri ())));
        assert_true (playlist.add_music (new Music.titled ("Ameno 2", a2.get_uri ())));
        assert_true (playlist.add_music (new Music.titled ("Numb", b.get_uri ())));
        // Repeated source entries share one exported file.
        assert_true (playlist.add_music (new Music.titled ("Ameno again", a1.get_uri ())));
        assert_true (playlist.add_music (new Music.titled ("Gone", missing.get_uri ())));

        // Empty folder: files go directly into it.
        var result = export_playlist_files (playlist, direct_dest);
        assert_cmpuint (result.copied, CompareOperator.EQ, 3);
        assert_cmpuint (result.skipped, CompareOperator.EQ, 1);
        assert_nonnull (result.playlist_uri);
        assert_false (direct_dest.get_child ("Road Trip").query_exists ());
        assert_true (direct_dest.get_child ("Ameno.mp3").query_exists ());
        assert_true (direct_dest.get_child ("Ameno (2).mp3").query_exists ());
        assert_true (direct_dest.get_child ("Numb.mp3").query_exists ());

        var exported_playlist = File.new_for_uri ((! )result.playlist_uri);
        assert_true (exported_playlist.query_exists ());
        string playlist_text = "";
        try {
            FileUtils.get_contents (exported_playlist.get_path () ?? "", out playlist_text);
        } catch (Error e) {
            error ("Failed to read exported playlist: %s", e.message);
        }
        assert_true ("Ameno (2).mp3" in playlist_text);
        assert_true ("Numb.mp3" in playlist_text);
        assert_false ("Missing.mp3" in playlist_text);

        // Non-empty folder: a new playlist-named subfolder is created.
        var keep = parent_dest.get_child ("existing.txt");
        write_dummy_file (keep, "keep-me");
        var parent_result = export_playlist_files (playlist, parent_dest);
        assert_cmpuint (parent_result.copied, CompareOperator.EQ, 3);
        var export_dir = parent_dest.get_child ("Road Trip");
        assert_true (export_dir.query_exists ());
        assert_true (export_dir.get_child ("Ameno.mp3").query_exists ());
        assert_true (export_dir.get_child ("Numb.mp3").query_exists ());
        assert_true (export_dir.get_child ("Road Trip.m3u8").query_exists ());
        string existing_content = "";
        try {
            FileUtils.get_contents (keep.get_path () ?? "", out existing_content);
        } catch (Error e) {
            error ("Failed to read pre-existing export file: %s", e.message);
        }
        assert_cmpstr (existing_content, CompareOperator.EQ, "keep-me");

        // An existing subfolder with the same name gets a (2) suffix.
        try {
            existing_dest.get_child ("Road Trip").make_directory ();
        } catch (Error e) {
            error ("Failed to create existing export subfolder: %s", e.message);
        }
        var existing_result = export_playlist_files (playlist, existing_dest);
        assert_nonnull (existing_result.playlist_uri);
        assert_true (existing_dest.get_child ("Road Trip (2)").query_exists ());

        remove_dir_recursive (root);
    }

    private void test_iter26_unique_mp3_selection () {
        var a = new Music.titled ("A", "file:///tmp/a.mp3");
        var a_dup = new Music.titled ("A again", "file:///tmp/a.mp3");
        var flac = new Music.titled ("B", "file:///tmp/b.flac");
        var b = new Music.titled ("C", "file:///tmp/c.MP3");
        var musics = new GenericArray<Music> ();
        musics.add (a);
        musics.add (a_dup);
        musics.add (flac);
        musics.add (b);

        var result = collect_unique_mp3_musics (musics);
        assert_cmpuint (result.length, CompareOperator.EQ, 2);
        assert_cmpstr (result[0].uri, CompareOperator.EQ, "file:///tmp/a.mp3");
        assert_cmpstr (result[1].uri, CompareOperator.EQ, "file:///tmp/c.MP3");
    }

    private void test_iter26_shuffled_indices () {
        var empty = shuffled_indices (0);
        assert_cmpuint (empty.length, CompareOperator.EQ, 0);
        var one = shuffled_indices (1);
        assert_cmpuint (one.length, CompareOperator.EQ, 1);
        assert_cmpint (one[0], CompareOperator.EQ, 0);
        var many = shuffled_indices (20);
        assert_cmpuint (many.length, CompareOperator.EQ, 20);
        var seen = new bool[20];
        foreach (var index in many) {
            assert_cmpint (index, CompareOperator.GE, 0);
            assert_cmpint (index, CompareOperator.LT, 20);
            assert_false (seen[index]);
            seen[index] = true;
        }
    }

    private void test_scrobbler_value_encoding () {
        assert_true (scrobbler_value_is_variable (scrobbler_variable (ScrobblerSource.ARTIST_TITLE)));
        assert_cmpstr (scrobbler_value_source (scrobbler_variable (ScrobblerSource.DURATION)), CompareOperator.EQ, ScrobblerSource.DURATION);
        assert_cmpstr (scrobbler_value_literal_text (scrobbler_literal ("hello: world")), CompareOperator.EQ, "hello: world");
        assert_false (scrobbler_value_is_variable (scrobbler_literal ("var:title")));

        var headers = get_scrobbler_sources (false);
        var fields = get_scrobbler_sources (true);
        var header_has_cover = false;
        var field_has_cover = false;
        var field_has_player = false;
        foreach (var source in headers) {
            if (strcmp (source, ScrobblerSource.COVER) == 0)
                header_has_cover = true;
        }
        foreach (var source in fields) {
            if (strcmp (source, ScrobblerSource.COVER) == 0)
                field_has_cover = true;
            if (strcmp (source, ScrobblerSource.PLAYER) == 0)
                field_has_player = true;
        }
        assert_false (header_has_cover);
        assert_true (field_has_cover);
        assert_true (field_has_player);
    }

    private void test_scrobbler_payload () {
        var variables = new HashTable<string, string> (str_hash, str_equal);
        variables["title"] = "A \"B\"\nC";
        variables["duration"] = "123";
        variables["year"] = "2024";
        variables["cover"] = "QUJD";
        string[] names = { "title", "duration", "year", "literal", "cover" };
        string[] values = { "var:title", "var:duration", "var:year", "lit:123", "var:cover" };
        var pairs = build_scrobbler_pairs (names, values, variables);
        var json = build_scrobbler_json (pairs);
        assert_cmpstr (json, CompareOperator.EQ,
            "{\"title\":\"A \\\"B\\\"\\nC\",\"duration\":123,\"year\":2024,\"literal\":\"123\",\"cover\":\"QUJD\"}");
        var form = build_scrobbler_form (pairs);
        assert_true (form.contains ("title=A%20%22B%22%0AC"));
        assert_true (form.contains ("duration=123"));
        assert_true (form.contains ("literal=123"));
        var query = build_scrobbler_query (pairs);
        assert_false (query.contains ("cover="));
        assert_true (query.contains ("title=A%20%22B%22%0AC"));

        var unicode_variables = new HashTable<string, string> (str_hash, str_equal);
        unicode_variables["artist_title"] = "Faygx — 3AM";
        string[] unicode_names = { "song_title" };
        string[] unicode_values = { "var:artist_title" };
        var unicode_json = build_scrobbler_json (build_scrobbler_pairs (unicode_names, unicode_values, unicode_variables));
        assert_cmpstr (unicode_json, CompareOperator.EQ, "{\"song_title\":\"Faygx — 3AM\"}");
    }

    private void test_scrobbler_tracker () {
        var tracker = new ScrobblerTracker ();
        tracker.enabled = true;
        assert_false (tracker.update ("a", true, 0, 100, 0));
        assert_false (tracker.update ("a", true, 10, 100, 10 * 1000000));
        assert_true (tracker.update ("a", true, 20, 100, 20 * 1000000));
        tracker.on_success ();
        assert_true (tracker.sent);
        assert_false (tracker.update ("a", true, 21, 100, 21 * 1000000));
        assert_false (tracker.update ("a", true, 0, 100, 22 * 1000000));
        assert_false (tracker.update ("a", true, 1, 100, 23 * 1000000));
        assert_false (tracker.sent);
        assert_true (tracker.update ("a", true, 20, 100, 43 * 1000000));

        var failing = new ScrobblerTracker ();
        failing.enabled = true;
        assert_false (failing.update ("b", true, 0, 100, 0));
        assert_true (failing.update ("b", true, 20, 100, 20 * 1000000));
        failing.on_failure (20 * 1000000);
        assert_true (failing.update ("b", true, 25, 100, 25 * 1000000));
        failing.on_failure (25 * 1000000);
        assert_true (failing.update ("b", true, 30, 100, 30 * 1000000));
        failing.on_failure (30 * 1000000);
        assert_true (failing.failed);
        assert_false (failing.update ("b", true, 60, 100, 60 * 1000000));

        var paused = new ScrobblerTracker ();
        paused.enabled = true;
        assert_false (paused.update ("c", true, 0, 100, 0));
        assert_false (paused.update ("c", false, 10, 100, 10 * 1000000));
        assert_false (paused.update ("c", true, 11, 100, 11 * 1000000));
        assert_false (paused.update ("c", true, 30, 100, 30 * 1000000));
        assert_true (paused.update ("c", true, 31, 100, 31 * 1000000));

        var short_track = new ScrobblerTracker ();
        short_track.enabled = true;
        assert_false (short_track.update ("d", true, 0, 10, 0));
        assert_false (short_track.update ("d", true, 20, 10, 20 * 1000000));
    }

    public static int main (string[] args) {
        Test.init (ref args);
        Gst.init (ref args);

        Test.add_func ("/iter1/identity", test_iter1_identity);
        Test.add_func ("/iter1/gschema", test_iter1_gschema);
        Test.add_func ("/iter1/icon_badge", test_iter1_icon_badge);

        Test.add_func ("/iter2/playlist_io_m3u_and_empty", test_iter2_playlist_io_m3u_and_empty);
        Test.add_func ("/iter2/playlist_io_pls_and_empty", test_iter2_playlist_io_pls_and_empty);
        Test.add_func ("/iter2/known_playlists_settings", test_iter2_known_playlists_settings);
        Test.add_func ("/iter2/loader_empty_and_external", test_iter2_loader_empty_and_external);
        Test.add_func ("/iter2/loader_subfolder_flag", test_iter2_loader_subfolder_flag);

        Test.add_func ("/iter3/forget_and_delete_safety", test_iter3_forget_and_delete_safety);
        Test.add_func ("/iter3/library_playlist_sync", test_iter3_library_playlist_sync);

        Test.add_func ("/iter4/modifier_selection", test_iter4_modifier_selection);

        Test.add_func ("/iter5/create_playlist_from_selection", test_iter5_create_playlist_from_selection);

        Test.add_func ("/iter6/remove_selected_tracks", test_iter6_remove_selected_tracks);


        Test.add_func ("/iter8/canonical_uri_and_symlink_dedup", test_iter8_canonical_uri_and_symlink_dedup);
        Test.add_func ("/iter8/duplicate_playlist_subtitles", test_iter8_duplicate_playlist_subtitles);
        Test.add_func ("/iter8/mixed_vs_playlists_only_open", test_iter8_mixed_vs_playlists_only_open);

        Test.add_func ("/iter9/playback_modes_and_shuffle_cycle", test_iter9_playback_modes_and_shuffle_cycle);

        Test.add_func ("/iter10/new_playlist_extension_and_save", test_iter10_new_playlist_extension_and_save);
        Test.add_func ("/iter11/symlink_music_dir_playlist_paths", test_iter11_symlink_music_dir_playlist_paths);
        Test.add_func ("/playlist/items_inside_music_folder_tags", test_playlist_items_inside_music_folder_tags);
        Test.add_func ("/iter12/deleted_playlist_signal", test_iter12_deleted_playlist_signal);
        Test.add_func ("/iter13/playlist_order_roundtrip", test_iter13_playlist_order_roundtrip);
        Test.add_func ("/iter13/font_settings_and_schema", test_iter13_font_settings_and_schema);
        Test.add_func ("/iter18/playlist_order", test_iter18_playlist_order);
        Test.add_func ("/iter18/playlist_reorder_direction", test_iter18_playlist_reorder_direction);
        Test.add_func ("/iter19/tag_writing", test_iter19_tag_writing);
        Test.add_func ("/iter19/mp3_only", test_iter19_mp3_only);
        Test.add_func ("/iter20/cover_search_url", test_iter20_cover_search_url);
        Test.add_func ("/iter21/cover_processing", test_iter21_cover_processing);
        Test.add_func ("/iter21/cover_writing", test_iter21_cover_writing);
        Test.add_func ("/iter21/cover_fixtures", test_iter21_cover_fixtures);
        Test.add_func ("/iter22/deduplicate_playlist", test_iter22_deduplicate_playlist);
        Test.add_func ("/iter23/allow_duplicate_playlist_items", test_iter23_allow_duplicate_playlist_items);
        Test.add_func ("/iter26/unique_mp3_selection", test_iter26_unique_mp3_selection);
        Test.add_func ("/iter27/scrobbler_value_encoding", test_scrobbler_value_encoding);
        Test.add_func ("/iter27/scrobbler_payload", test_scrobbler_payload);
        Test.add_func ("/iter27/scrobbler_tracker", test_scrobbler_tracker);
        Test.add_func ("/iter26/shuffled_indices", test_iter26_shuffled_indices);
        Test.add_func ("/iter26/cover_search_modes", test_iter26_cover_search_modes);
        Test.add_func ("/iter27/bulk_tag_fields", test_iter27_bulk_tag_fields);
        Test.add_func ("/iter28/sort_modes", test_iter28_sort_modes);
        Test.add_func ("/iter29/known_album", test_iter29_known_album);
        Test.add_func ("/iter31/playlist_export", test_iter31_playlist_export);
        Test.add_func ("/playback/boundaries", test_playback_boundaries);
        Test.add_func ("/playback/shuffle_history", test_playback_shuffle_history);
        Test.add_func ("/playback/shuffle_peek_and_manual_selection", test_playback_shuffle_peek_and_manual_selection);
        Test.add_func ("/playback/shuffle_deleted_and_invalid_index", test_playback_shuffle_deleted_and_invalid_index);

        return Test.run ();
    }
}
