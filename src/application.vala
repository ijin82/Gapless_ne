namespace G4 {

    public class Application : Adw.Application {
        private ActionHandles? _actions = null;
        private int _current_index = -1;
        private uint _current_list_size = 0;
        private Music? _current_music = null;
        private string _current_uri = "";
        private Gst.Sample? _current_cover = null;
        private bool _loading = false;
        private string _music_folder = "";
        private uint _mpris_id = 0;
        private MusicLoader _loader = new MusicLoader ();
        private Gtk.FilterListModel _current_list = new Gtk.FilterListModel (null, null);
        private ListStore _music_store = new ListStore (typeof (Music));
        private StringBuilder _next_uri = new StringBuilder ();
        private uint _playback_mode = PlaybackMode.NORMAL;
        private PlaybackOrder _playback_order = new PlaybackOrder ();
        private bool _advancing_playback = false;
        private GstPlayer _player = new GstPlayer ();
        private Settings _settings;
        private uint _sort_mode = SortMode.TITLE;
        private bool _store_external_changed = false;
        private Thumbnailer _thumbnailer = new Thumbnailer ();
        private Gtk.CssProvider _font_css_provider = new Gtk.CssProvider ();
        private Scrobbler? _scrobbler = null;
        private bool _window_inited = false;
        private bool _music_subfolders = true;

        public signal void index_changed (int index, uint size);
        public signal void known_playlists_changed ();
        public signal void music_changed (Music? music);
        public signal void music_cover_parsed (Music music, Gdk.Pixbuf? cover, string? cover_uri);
        public signal void music_library_changed (bool external);
        public signal void playlist_added (Playlist playlist);
        public signal void thumbnail_changed (Music music, Gdk.Paintable paintable);
        public string? scrobbler_error { get; set; default = null; }

        public Scrobbler? scrobbler {
            get { return _scrobbler; }
        }

        public Application () {
            Object (application_id: Config.APP_ID, flags: ApplicationFlags.HANDLES_OPEN);
        }

        public override void startup () {
            base.startup ();

            //  Must load tag cache after the app register (GLib init), to make sort works
            _loader.load_tag_cache ();

            _actions = new ActionHandles (this);

            _current_list.model = _music_store;
            _current_list.items_changed.connect (on_music_list_changed);
            _music_store.items_changed.connect (on_music_library_changed);
            _loader.loading_changed.connect ((loading) => _loading = loading);
            _loader.music_found.connect (on_music_found);
            _loader.music_lost.connect (on_music_lost);
            _loader.playlist_removed.connect ((uri) => forget_playlist (uri));

            _thumbnailer.cover_finder = _loader.cover_cache;
            _thumbnailer.tag_updated.connect (_loader.add_to_cache);

            _player.end_of_stream.connect (on_player_end);
            _player.error.connect (on_player_error);
            _player.next_uri_request.connect (on_player_next_uri_request);
            _player.next_uri_start.connect (on_player_next_uri_start);
            _player.state_changed.connect (on_player_state_changed);
            _player.position_updated.connect (on_player_position_updated);
            _player.tag_parsed.connect (on_player_tag_parsed);

            _mpris_id = Bus.own_name (BusType.SESSION,
                "org.mpris.MediaPlayer2." + application_id,
                BusNameOwnerFlags.NONE,
                on_bus_acquired,
                null, null
            );
            if (_mpris_id == 0)
                warning ("Initialize MPRIS session failed\n");

            var settings = _settings = new Settings (application_id); 
            settings.bind ("color-scheme", this, "color-scheme", SettingsBindFlags.DEFAULT);
            settings.bind ("music-dir", this, "music-folder", SettingsBindFlags.DEFAULT);
            settings.bind ("music-subfolders", this, "music-subfolders", SettingsBindFlags.DEFAULT);
            settings.bind ("sort-mode", this, "sort-mode", SettingsBindFlags.DEFAULT);
            settings.bind ("playback-mode", this, "playback-mode", SettingsBindFlags.DEFAULT);
            settings.bind ("monitor-changes", _loader, "monitor-changes", SettingsBindFlags.DEFAULT);
            settings.bind ("remote-thumbnail", _thumbnailer, "remote-thumbnail", SettingsBindFlags.DEFAULT);
            settings.bind ("gapless-playback", _player, "gapless", SettingsBindFlags.DEFAULT);
            settings.bind ("replay-gain", _player, "replay-gain", SettingsBindFlags.DEFAULT);
            settings.bind ("audio-sink", _player, "audio-sink", SettingsBindFlags.DEFAULT);
            settings.bind ("volume", _player, "volume", SettingsBindFlags.DEFAULT);

            var display = Gdk.Display.get_default ();
            if (display != null) {
                Gtk.StyleContext.add_provider_for_display ((!)display, _font_css_provider, Gtk.STYLE_PROVIDER_PRIORITY_USER);
            }
            settings.changed["title-font-size"].connect (update_font_css);
            settings.changed["artist-font-size"].connect (update_font_css);
            update_font_css ();

            var scrobbler = new Scrobbler (settings);
            _scrobbler = scrobbler;
            scrobbler.error_changed.connect ((message) => scrobbler_error = message);
            music_changed.connect (update_scrobbler);
        }

        private void update_font_css () {
            var title_pct = _settings.get_uint ("title-font-size").clamp (70, 200);
            var artist_pct = _settings.get_uint ("artist-font-size").clamp (60, 180);
            var css = ".title-leading { font-size: %u%%; } .title-secondly { font-size: %u%%; }".printf (title_pct, artist_pct);
#if GTK_4_12
            _font_css_provider.load_from_string (css);
#else
            _font_css_provider.load_from_data (css.data);
#endif
        }

        public override void activate () {
            base.activate ();

            var window = Window.get_default ();
            (window ?? new Window (this))?.present ();

            if (!_window_inited) {
                open ({}, "");
            }
        }

        public override void open (File[] files, string hint) {
            var window = Window.get_default ();
            var initial = !_window_inited;
            (window ?? new Window (this))?.present ();
            _window_inited = true;

            if (files.length > 0) {
                // Externally opened files always go to an unsaved NEW PLAYLIST.
                open_files_async.begin (files, -1, true, true, (obj, res) => {
                    open_files_async.end (res);
                    if (initial)
                        load_music_folder_async.begin ((obj, res)
                            => load_music_folder_async.end (res));
                });
            } else if (initial) {
                // Home always mirrors the configured music folder.
                load_music_folder_async.begin ((obj, res)
                    => load_music_folder_async.end (res));
            }
        }

        public override void shutdown () {
            _actions = null;
            _loader.save_tag_cache ();
            delete_cover_tmp_file_async.begin ((obj, res) => delete_cover_tmp_file_async.end (res));

            if (_mpris_id != 0) {
                Bus.unown_name (_mpris_id);
                _mpris_id = 0;
            }
            base.shutdown ();
        }

        public uint color_scheme {
            get {
                return (uint) style_manager.color_scheme;
            }
            set {
                var action = lookup_action (ACTION_SCHEME);
                (action as SimpleAction)?.set_state (value.to_string ());
                style_manager.color_scheme = (Adw.ColorScheme) value;
            }
        }

        public unowned Gst.Sample? current_cover {
            get {
                return _current_cover;
            }
        }

        public int current_item {
            get {
                return _current_index;
            }
            set {
                var count = _current_list.get_n_items ();
                if (value >= (int) count && count > 0) {
                    value = 0;
                }
                current_music = _current_list.get_item (value) as Music;
                _current_index = value;
                _current_list_size = _current_list.get_n_items ();
                if (!_advancing_playback) {
                    _playback_order.sync_manual_selection (_current_music?.uri);
                }
                index_changed (value, _current_list_size);
                update_next_item ();
            }
        }

        public Gtk.FilterListModel current_list {
            get {
                return _current_list;
            }
            set {
                if (_current_list != value) {
                    _current_list.items_changed.disconnect (on_music_list_changed);
                    _current_list = value;
                    _current_list.items_changed.connect (on_music_list_changed);
                    _playback_order.reset ();
                    update_current_item ();
                }
            }
        }

        public Music? current_music {
            get {
                return _current_music;
            }
            set {
                var playing = _current_music != null || _player.state == Gst.State.PLAYING;
                if (_current_music != value || value == null) {
                    _current_music = value;
                    music_changed (value);
                }
                var uri = value?.uri ?? "";
                if (_current_uri != uri) {
                    _current_cover = null;
                    _player.state = Gst.State.READY;
                    _player.uri = _current_uri = uri;
                    if (uri.length > 0)
                        _player.state = playing ? Gst.State.PLAYING : Gst.State.PAUSED;
                }
                _settings.set_string ("recent-music", uri);
            }
        }

        private Gtk.IconPaintable? _icon = null;

        public Gtk.IconPaintable? icon {
            get {
                if (_icon == null) {
                    var theme = Gtk.IconTheme.get_for_display (active_window.display);
                    _icon = theme.lookup_icon (application_id, null, _cover_size,
                        active_window.scale_factor, Gtk.TextDirection.NONE, Gtk.IconLookupFlags.FORCE_REGULAR);
                }
                return _icon;
            }
        }

        public MusicLoader loader {
            get {
                return _loader;
            }
        }

        public bool loading {
            get {
                return _loading;
            }
        }

        public string music_folder {
            get {
                if (_music_folder.length == 0) {
                    var path = ((string?) Environment.get_user_special_dir (UserDirectory.MUSIC)) ?? "Music";
                    _music_folder = File.new_build_filename (path).get_uri ();
                }
                return _music_folder;
            }
            set {
                if (_music_folder != value) {
                    _music_folder = value;
                    if (Window.get_default () != null)
                        reload_library ();
                }
            }
        }

        public bool music_subfolders {
            get {
                return _music_subfolders;
            }
            set {
                if (_music_subfolders != value) {
                    _music_subfolders = value;
                    if (Window.get_default () != null)
                        reload_library ();
                }
            }
        }

        public ListStore music_store {
            get {
                return _music_store;
            }
        }

        public string name {
            get {
                return _("Gapless Neuro");
            }
        }

        public GstPlayer player {
            get {
                return _player;
            }
        }

        public Settings settings {
            get {
                return _settings;
            }
        }

        public uint playback_mode {
            get {
                return _playback_mode;
            }
            set {
                var clamped = value <= PlaybackMode.MAX ? value : PlaybackMode.NORMAL;
                if (_playback_mode != clamped) {
                    _playback_mode = clamped;
                    if (clamped == PlaybackMode.SHUFFLE) {
                        _playback_order.sync_manual_selection (_current_music?.uri);
                    }
                    update_next_item ();
                    index_changed (_current_index, _current_list.get_n_items ());
                }
            }
        }

        public uint sort_mode {
            get {
                return _sort_mode;
            }
            set {
                var mode = normalize_sort_mode (value);
                if (value != mode)
                    _settings.set_uint ("sort-mode", mode);

                var action = lookup_action (ACTION_SORT);
                var state = new Variant.string (mode.to_string ());
                (action as SimpleAction)?.set_state (state);

                if (_sort_mode != mode) {
                    _sort_mode = mode;
                    sort_music_store ((ListStore) _music_store, mode);
                }
            }
        }

        public Thumbnailer thumbnailer {
            get {
                return _thumbnailer;
            }
        }

        public async bool add_playlist_to_file_async (Playlist playlist, bool append) {
            var file = File.new_for_uri (playlist.list_uri);
            var uris = new GenericArray<string> (1024);
            var saved = yield run_async <bool> (() => {
                string? title = null;
                var map = new GenericSet<string> (str_hash, str_equal);
                if (append) {
                    title = load_playlist_file (file, uris);
                    uris.foreach ((uri) => map.add (uri));
                }
                var existing = new HashTable<string, Music> (str_hash, str_equal);
                foreach (var music in playlist.items) {
                    var uri = music.uri;
                    existing[uri] = music;
                    if (!map.contains (uri))
                        uris.add (uri);
                }
                var ret = save_playlist_file (file, uris, title ?? playlist.title);
                if (ret) {
                    //  Replace items if loaded from existing file
                    playlist.clear ();
                    foreach (var uri in uris) {
                        var music = _loader.find_cache (uri) ?? (Music?) existing.lookup (uri);
                        if (music != null)
                            playlist.add_music ((!)music);
                    }
                    playlist.set_cover_uri ();
                    if (title != null)
                        playlist.set_title ((!)title);
                }
                return ret;
            });
            if (saved) {
                if (playlist.list_uri.length > 0)
                    remember_playlist (playlist.list_uri);
                playlist_added (_loader.library.add_playlist (playlist));
            } else {
                Window.get_default ()?.show_toast (_("Save playlist failed"));
            }
            return saved;
        }

        public string[] get_known_playlists () {
            return get_known_playlist_uris (_settings);
        }

        public bool remember_playlist (string uri) {
            var added = remember_known_playlist_uri (_settings, uri);
            if (added)
                known_playlists_changed ();
            return added;
        }

        public bool forget_playlist (string uri) {
            var removed = forget_known_playlist_uri (_settings, uri);
            var canonical = canonicalize_playlist_uri (uri);
            var lib_removed = _loader.library.remove_playlist (canonical);
            if (canonical != uri)
                lib_removed |= _loader.library.remove_playlist (uri);
            if (removed || lib_removed)
                known_playlists_changed ();
            return removed || lib_removed;
        }

        public async bool delete_playlist_file_async (string uri) {
            if (uri.length == 0)
                return false;

            var canonical = canonicalize_playlist_uri (uri);
            var deleted = false;
            var portal = _actions?.portal ?? new Portal ();
            try {
                deleted = yield portal.trash_file_async (uri);
            } catch (Error e) {
                Window.get_default ()?.show_toast (e.message);
            }
            if (deleted) {
                forget_playlist (uri);
                if (canonical != uri)
                    forget_playlist (canonical);
                yield _loader.on_file_removed (File.new_for_uri (uri));
            }
            return deleted;
        }

        public File get_default_playlist_dir () {
            return resolve_default_playlist_dir ();
        }

        public async bool open_known_playlist_async (string uri) {
            if (uri.length == 0)
                return false;

            var playlist = _loader.library.get_playlist (uri);
            if (playlist == null) {
                yield _loader.load_known_playlists_async ({ uri });
                playlist = _loader.library.get_playlist (uri);
            }
            if (playlist != null && File.new_for_uri (((!)playlist).list_uri).query_exists ()) {
                remember_playlist (uri);
                playlist_added ((!)playlist);
                Window.get_default ()?.open_page (build_library_uri ((!)playlist), false);
                return true;
            }
            // Stale remembered playlist: drop it from the list without a toast.
            forget_playlist (uri);
            return false;
        }

        public async bool open_playlist_file_async (File file) {
            var uri = file.get_uri ();
            return yield open_known_playlist_async (uri);
        }

        public async bool edit_tags_async (Music music, string title, string artist, string album, uint year) {
            var file = File.new_for_uri (music.uri);
            var path = file.get_path ();
            if (path == null || ((!)path).length == 0)
                return false;

            var saved = yield run_async<bool> (() => write_basic_tags ((! )path, title, artist, album, year), false, true);
            if (!saved)
                return false;

            try {
                var info = file.query_info (FileAttribute.TIME_MODIFIED, FileQueryInfoFlags.NONE);
                music.modified_time = info.get_modification_date_time ()?.to_unix () ?? music.modified_time;
            } catch (Error e) {
            }

            music.apply_basic_tags (title, artist, album, year);
            _loader.add_to_cache (music);
            Window.get_default ()?.refresh_music (music);
            if (music == _current_music)
                music_changed (music);
            return true;
        }

        public async uint edit_tag_field_bulk_async (GenericArray<Music> musics, TagField field, string value) {
            uint saved_count = 0;
            foreach (var music in musics) {
                var file = File.new_for_uri (music.uri);
                if (!file.is_native () || !is_mp3_file (file))
                    continue;
                var path = file.get_path ();
                if (path == null || ((! )path).length == 0)
                    continue;

                var saved = yield run_async<bool> (() => write_tag_field ((! )path, field, value), false, true);
                if (!saved)
                    continue;

                try {
                    var info = file.query_info (FileAttribute.TIME_MODIFIED, FileQueryInfoFlags.NONE);
                    music.modified_time = info.get_modification_date_time ()?.to_unix () ?? music.modified_time;
                } catch (Error e) {
                }

                var year = music.date / 400;
                if (field == TagField.ALBUM)
                    music.apply_basic_tags (music.title, music.artist, value, year);
                else
                    music.apply_basic_tags (music.title, value, music.album, year);

                _loader.add_to_cache (music);
                Window.get_default ()?.refresh_music (music);
                if (music == _current_music)
                    music_changed (music);
                saved_count++;
            }
            return saved_count;
        }

        private async bool apply_cover_payload_async (Music music, string path, CoverPayload payload) throws Error {
            var data = payload.data;
            var mime = payload.mime;
            var saved = yield run_async<bool> (() => TagCover.write_mp3_cover (path, data, data.length, mime), false, true);
            if (!saved)
                return false;

            var file = File.new_for_uri (music.uri);
            try {
                var info = file.query_info (FileAttribute.TIME_MODIFIED, FileQueryInfoFlags.NONE);
                music.modified_time = info.get_modification_date_time ()?.to_unix () ?? music.modified_time;
            } catch (Error e) {
            }

            music.has_cover = true;
            music.cover_uri = null;
            music.cover_key = @"$(music.uri)#cover-$(music.modified_time)";
            _loader.add_to_cache (music);
            Window.get_default ()?.refresh_music (music);
            if (music == _current_music)
                music_changed (music);
            return true;
        }

        public async bool change_cover_async (Music music, File image) throws Error {
            var file = File.new_for_uri (music.uri);
            var path = file.get_path ();
            if (path == null || ((! )path).length == 0)
                return false;

            string? error_message = null;
            var payload = yield run_async<CoverPayload?> (() => {
                try {
                    return create_cover_payload (image);
                } catch (Error e) {
                    error_message = e.message;
                    return null;
                }
            }, false, true);
            if (payload == null) {
                var message = error_message != null ? (!)error_message : _("Failed to change cover");
                throw new IOError.FAILED (message);
            }

            if (!yield apply_cover_payload_async (music, (!)path, (!)payload))
                throw new IOError.FAILED (_("Failed to change cover"));
            return true;
        }

        public async uint change_covers_bulk_async (GenericArray<Music> musics, File image) throws Error {
            var targets = collect_unique_mp3_musics (musics);
            if (targets.length == 0)
                return 0;

            string? error_message = null;
            var payload = yield run_async<CoverPayload?> (() => {
                try {
                    return create_cover_payload (image);
                } catch (Error e) {
                    error_message = e.message;
                    return null;
                }
            }, false, true);
            if (payload == null) {
                var message = error_message != null ? (!)error_message : _("Failed to change cover");
                throw new IOError.FAILED (message);
            }

            uint updated = 0;
            foreach (var music in targets) {
                var path = File.new_for_uri (music.uri).get_path ();
                if (path == null || ((! )path).length == 0)
                    continue;
                try {
                    if (yield apply_cover_payload_async (music, (!)path, (!)payload))
                        updated++;
                } catch (Error e) {
                }
            }
            return updated;
        }

        public async uint change_covers_random_folder_async (GenericArray<Music> musics, File folder) throws Error {
            var targets = collect_unique_mp3_musics (musics);
            if (targets.length == 0)
                return 0;

            GenericArray<File>? images = null;
            try {
                images = yield run_async<GenericArray<File>> (() => find_image_files (folder), false, true);
            } catch (Error e) {
                throw new IOError.FAILED (_("No images found in the selected folder"));
            }
            if (images == null || ((! )images).length == 0)
                throw new IOError.FAILED (_("No images found in the selected folder"));

            var image_list = (!)images;
            var order = shuffled_indices ((int) image_list.length);
            var next = 0;
            var payloads = new HashTable<string, CoverPayload> (str_hash, str_equal);
            uint updated = 0;

            foreach (var music in targets) {
                var path = File.new_for_uri (music.uri).get_path ();
                if (path == null || ((! )path).length == 0)
                    continue;

                var applied = false;
                for (uint attempt = 0; attempt < image_list.length; attempt++) {
                    if (next >= order.length) {
                        order = shuffled_indices ((int) image_list.length);
                        next = 0;
                    }
                    var image = image_list[order[next++]];
                    var key = image.get_path () ?? image.get_uri ();
                    CoverPayload? payload = payloads.lookup (key);
                    if (payload == null) {
                        try {
                            payload = create_cover_payload (image);
                            payloads[key] = (!)payload;
                        } catch (Error e) {
                            continue;
                        }
                    }
                    try {
                        if (yield apply_cover_payload_async (music, (!)path, (!)payload)) {
                            updated++;
                            applied = true;
                        }
                    } catch (Error e) {
                    }
                    if (applied)
                        break;
                }
            }
            return updated;
        }

        public async void load_music_folder_async () {
            var files = new File[] { File.new_for_uri (music_folder) };
            var musics = new GenericArray<Music> (4096);
            yield _loader.load_files_async (files, musics, false, false, _sort_mode, null, _music_subfolders);
            yield _loader.load_known_playlists_async (get_known_playlists ());
            known_playlists_changed ();
            _store_external_changed = true;
            _music_store.splice (0, _music_store.get_n_items (), (Object[]) musics.data);
            if (_current_music == null && _current_list.get_n_items () > 0) {
                current_item = 0;
            } else {
                update_current_item ();
            }
        }

        public async bool open_files_async (File[] files, uint position = -1, bool play_now = false, bool external = false) {
            var playlist = new Playlist ("");
            var loaded_playlists = new GenericArray<Playlist> (4);
            yield _loader.load_files_async (files, playlist.items, false, true, -1, loaded_playlists);
            uint external_playlists = 0;
            Playlist? single_external = null;
            foreach (var loaded in loaded_playlists) {
                var uri = canonicalize_playlist_uri (loaded.list_uri);
                if (uri.length > 0) {
                    remember_playlist (uri);
                    external_playlists++;
                    single_external = loaded;
                }
            }
            if (external_playlists == 1 && files.length == 1 && position == -1 && single_external != null) {
                var target = _loader.library.add_playlist ((!)single_external);
                playlist_added (target);
                var should_play = (play_now || _current_music == null) && target.length > 0;
                Window.get_default ()?.open_page (build_library_uri (target), should_play);
                return true;
            }
            if (external && position == -1) {
                if (playlist.length > 0) {
                    Window.get_default ()?.open_external_tracks (playlist.items, play_now || _current_music == null);
                    if (external_playlists > 1) {
                        var msg = ngettext ("Opened %u playlists (%u track)", "Opened %u playlists (%u tracks)", playlist.length)
                            .printf (external_playlists, playlist.length);
                        Window.get_default ()?.show_toast (msg);
                    }
                    return true;
                }
                return false;
            }
            return false;
        }

        public void play_next () {
            var count = _current_list.get_n_items ();
            if (count == 0)
                return;
            if (_playback_mode == PlaybackMode.REPEAT_ONE) {
                _player.seek (0);
                _player.play ();
                return;
            }
            // Manual Next wraps around even in NORMAL mode (REPEAT_ALL order),
            // unlike automatic end-of-stream playback, which stops in NORMAL mode.
            var mode = _playback_mode == PlaybackMode.SHUFFLE ? PlaybackMode.SHUFFLE : PlaybackMode.REPEAT_ALL;
            var next_idx = _playback_order.advance_next (_current_list, _current_index, mode);
            if (next_idx >= 0) {
                _advancing_playback = true;
                current_item = next_idx;
                _advancing_playback = false;
                _player.play ();
            }
        }

        public void play_pause() {
            _player.playing = !_player.playing;
        }

        public void play_previous () {
            var count = _current_list.get_n_items ();
            if (count == 0)
                return;
            if (_playback_mode == PlaybackMode.REPEAT_ONE) {
                _player.seek (0);
                _player.play ();
                return;
            }
            var mode = _playback_mode == PlaybackMode.SHUFFLE ? PlaybackMode.SHUFFLE : PlaybackMode.REPEAT_ALL;
            var prev_idx = _playback_order.advance_prev (_current_list, _current_index, mode);
            if (prev_idx >= 0) {
                if (prev_idx == _current_index) {
                    _player.seek (0);
                } else {
                    _advancing_playback = true;
                    current_item = prev_idx;
                    _advancing_playback = false;
                }
                _player.play ();
            }
        }

        private bool _reloading = false;

        public void reload_library () {
            if (!_loading && !_reloading) {
                _reloading = true;
                _loader.remove_all ();
                new DirCache (File.new_for_uri (music_folder)).delete ();
                load_music_folder_async.begin ((obj, res) => {
                    load_music_folder_async.end (res);
                    _reloading = false;
                });
            }
        }

        public void request_background () {
            var portal = _actions?.portal ?? new Portal ();
            portal.request_background_async.begin (_("Keep playing after window closed"),
                (obj, res) => portal.request_background_async.end (res));
        }

        public async bool rename_playlist_async (Playlist playlist, string title) {
            var file = File.new_for_uri (playlist.list_uri);
            var uris = new GenericArray<string> (playlist.length);
            playlist.items.foreach ((music) => uris.add (music.uri));
            var saved = yield run_async<bool> (() => save_playlist_file (file, uris, title));
            if (saved) {
                playlist.set_title (title);
                if (playlist.list_uri.length > 0)
                    remember_playlist (playlist.list_uri);
                playlist_added (_loader.library.add_playlist (playlist));
                known_playlists_changed ();
            }
            return saved;
        }

        public async bool create_playlist_from_selection_async (Playlist playlist) {
            var save_dir = get_default_playlist_dir ();
            var name = yield show_new_playlist_dialog (Window.get_default (), save_dir, "");
            if (name == null)
                return false;

            var title = ((!)name).strip ();
            if (title.length == 0)
                return false;

            var base_name = sanitize_playlist_filename (title);
            var file = save_dir.get_child (@"$base_name.m3u");
            if (file.query_exists ()) {
                var msg = _("Playlist file \"%s\" already exists. Overwrite it?").printf (file.get_basename () ?? "");
                var overwrite = yield show_alert_dialog (msg, Window.get_default ());
                if (!overwrite) {
                    file = build_unique_playlist_file (save_dir, title);
                    title = get_file_display_name (file);
                }
            }
            playlist.set_list_uri (file.get_uri ());
            playlist.set_title (title);
            _settings.set_string ("recent-playlist", playlist.list_uri);
            var saved = yield add_playlist_to_file_async (playlist, false);
            if (saved) {
                Window.get_default ()?.show_toast (
                    _("Created playlist \"%s\"").printf (playlist.title),
                    build_library_uri (playlist)
                );
            }
            return saved;
        }

        public async int append_playlist_to_uri_async (Playlist playlist, string target_uri) {
            if (target_uri.length == 0)
                return -1;

            playlist.set_list_uri (target_uri);
            var file = File.new_for_uri (target_uri);
            var uris = new GenericArray<string> (1024);
            uint added_count = 0;
            var saved = yield run_async<bool> (() => {
                var title = load_playlist_file (file, uris);
                added_count = playlist.items.length;
                foreach (var music in playlist.items)
                    uris.add (music.uri);
                var ret = save_playlist_file (file, uris, title ?? playlist.title);
                if (ret) {
                    playlist.clear ();
                    foreach (var uri in uris) {
                        var music = _loader.find_cache (uri);
                        if (music != null)
                            playlist.add_music ((!)music);
                    }
                    playlist.set_cover_uri ();
                    if (title != null)
                        playlist.set_title ((!)title);
                }
                return ret;
            });
            if (saved) {
                remember_playlist (target_uri);
                _settings.set_string ("recent-playlist", target_uri);
                var updated = _loader.library.add_playlist (playlist);
                playlist_added (updated);
                if (added_count > 0) {
                    var msg = ngettext ("Added %u track to \"%s\"", "Added %u tracks to \"%s\"", added_count)
                        .printf (added_count, updated.title);
                    Window.get_default ()?.show_toast (msg, build_library_uri (updated));
                }
                return (int) added_count;
            }
            Window.get_default ()?.show_toast (_("Save playlist failed"));
            return -1;
        }

        public async void show_add_playlist_dialog (Playlist playlist) {
            var dialog = new PlaylistDialog (this);
            var pls = yield dialog.choose (Window.get_default ());
            if (pls != null) {
                var list_uri = ((!)pls).list_uri;
                if (list_uri.length > 0) {
                    yield append_playlist_to_uri_async (playlist, list_uri);
                } else {
                    yield create_playlist_from_selection_async (playlist);
                }
            }
        }

        private File? _cover_tmp_file = null;

        private async void delete_cover_tmp_file_async () {
            try {
                if (_cover_tmp_file != null) {
                    yield ((!)_cover_tmp_file).delete_async ();
                    _cover_tmp_file = null;
                }
            } catch (Error e) {
            }
        }

        private int find_music_item_by_uri (string uri) {
            var music = _loader.find_cache (uri);
            if (music != null) {
                var index = find_item_in_model (_current_list, music, _current_index);
                if (index != -1)
                    return index;
            }
            var count = _current_list.get_n_items ();
            for (var i = 0; i < count; i++) {
                var m = (Music) _current_list.get_item (i);
                if (m.uri == uri)
                    return (int) i;
            }
            return -1;
        }

        private void on_bus_acquired (DBusConnection connection, string name) {
            try {
                connection.register_object ("/org/mpris/MediaPlayer2", new MprisPlayer (this, connection));
                connection.register_object ("/org/mpris/MediaPlayer2", new MprisRoot (this));
            } catch (Error e) {
                warning ("Register MPRIS failed: %s\n", e.message);
            }
        }

        private void on_music_found (GenericArray<Music> arr) {
            _store_external_changed = true;
            if (arr.length > 0) {
                _music_store.splice (_music_store.get_n_items (), 0, (Object[]) arr.data);
            } else {
                on_music_library_changed (0, 1, 1);
            }
        }

        private uint _pending_mic_handler = 0;
        private uint _pending_msc_handler = 0;

        private void on_music_list_changed (uint position, uint removed, uint added) {
            if (removed != 0 || added != 0) {
                if (_pending_mic_handler != 0)
                    Source.remove (_pending_mic_handler);
                _pending_mic_handler = run_idle_once (() => {
                    _pending_mic_handler = 0;
                    update_current_item ();
                }, Priority.LOW);
            }
        }

        private void on_music_library_changed (uint position, uint removed, uint added) {
            if (removed != 0 || added != 0) {
                if (_pending_msc_handler != 0)
                    Source.remove (_pending_msc_handler);
                _pending_msc_handler = run_idle_once (() => {
                    _pending_msc_handler = 0;
                    music_library_changed (_store_external_changed);
                    _store_external_changed = false;
                }, Priority.LOW);
            }
        }

        private void on_music_lost (GenericSet<Music> removed) {
            _store_external_changed = true;
            if (removed.length > 0) {
                var arr = new GenericArray<Music> (removed.length);
                removed.foreach ((music) => arr.add (music));
                remove_items_from_store (_music_store, arr);
            } else {
                on_music_library_changed (0, 1, 1);
            }
        }

        private void on_player_end () {
            if (_playback_mode == PlaybackMode.REPEAT_ONE) {
                _player.seek (0);
                _player.play ();
            } else {
                var next_idx = _playback_order.advance_next (_current_list, _current_index, _playback_mode);
                if (next_idx >= 0) {
                    _advancing_playback = true;
                    current_item = next_idx;
                    _advancing_playback = false;
                    _player.play ();
                } else {
                    // Normal mode reached the end of the list: stop cleanly
                    _player.state = Gst.State.PAUSED;
                    _player.seek (0);
                }
            }
        }

        private void on_player_error (Error err) {
            Window.get_default ()?.show_toast (err.message);
            if (!_player.gapless) {
                on_player_end ();
            }
        }

        private string? on_player_next_uri_request () {
            //  This is NOT called in main UI thread
            lock (_next_uri) {
                if (_playback_mode == PlaybackMode.REPEAT_ONE) {
                    return _current_uri;
                }
                if (_next_uri.len == 0) {
                    return null;
                }
                _current_uri = _next_uri.str;
                //  next_uri_start will be received soon later
                return _current_uri;
            }
        }

        private void on_player_next_uri_start () {
            //  Received after next_uri_request
            on_player_end ();
        }

        private uint _inhibit_id = 0;

        private void on_player_position_updated (Gst.ClockTime position) {
            update_scrobbler ();
        }

        private void update_scrobbler () {
            if (_scrobbler != null) {
                ((! )_scrobbler).update (_current_music, _player.position, _player.duration,
                    _player.state == Gst.State.PLAYING);
            }
        }

        public void scrobbler_settings_changed () {
            _scrobbler?.reload_settings ();
            scrobbler_error = null;
            if (_scrobbler != null && _current_music != null && _player.state == Gst.State.PLAYING) {
                ((! )_scrobbler).force_if_ready ((! )_current_music, _player.position, _player.duration);
            }
        }

        private void on_player_state_changed (Gst.State state) {
            update_scrobbler ();
            if (state == Gst.State.PLAYING && _inhibit_id == 0) {
                _inhibit_id = this.inhibit (Window.get_default (), Gtk.ApplicationInhibitFlags.SUSPEND, _("Keep playing"));
            } else if (state != Gst.State.PLAYING && _inhibit_id != 0) {
                this.uninhibit (_inhibit_id);
                _inhibit_id = 0;
            }
        }

        private int _cover_size = 360;

        private async void on_player_tag_parsed (string? u, Gst.TagList? tags) {
            var uri = u ?? "";
            if (_current_music != null && _current_uri == uri) {
                var music = _loader.find_cache (_current_uri) ?? (!)_current_music;
                if (music != _current_music) {
                    _current_music = music;
                    music_changed (music);
                } else if (music.has_unknown () && tags != null && music.from_gst_tags ((!)tags)) {
                    _loader.add_to_cache (music);
                    music_changed (music);
                }

                _current_cover = tags != null ? parse_image_from_tag_list ((!)tags) : null;
                if (_current_cover == null && u != null) {
                    _current_cover = yield run_async<Gst.Sample?> (() => {
                        var file = File.new_for_uri ((!)uri);
                        var t = parse_gst_tags (file);
                        return t != null ? parse_image_from_tag_list ((!)t) : null;
                    });
                }

                Gdk.Pixbuf? pixbuf = null;
                var image = _current_cover;
                if (_current_uri == uri) {
                    var size = _cover_size * _thumbnailer.scale_factor;
                    if (image != null) {
                        pixbuf = yield run_async<Gdk.Pixbuf?> (
                            () => load_clamp_pixbuf_from_sample ((!)image, size), true);
                    }
                    if (pixbuf == null) {
                        pixbuf = yield _thumbnailer.load_directly_async (music, size);
                    }
                }

                if (_current_uri == uri) {
                    var cover_uri = music.cover_uri;
                    if (cover_uri == null) {
                        var dir = File.new_build_filename (Environment.get_user_cache_dir (), application_id);
                        var name = Checksum.compute_for_string (ChecksumType.MD5, music.cover_key);
                        var file = dir.get_child (name);
                        cover_uri = file.get_uri ();
                        if (image != null) {
                            yield save_sample_to_file_async (file, (!)image);
                        } else {
                            var svg = _thumbnailer.create_music_text_svg (music);
                            yield save_text_to_file_async (file, svg);
                        }
                        if (strcmp (cover_uri, _cover_tmp_file?.get_uri ()) != 0) {
                            yield delete_cover_tmp_file_async ();
                            _cover_tmp_file = file;
                        }
                    }
                    if (_current_uri == uri) {
                        music_cover_parsed (music, pixbuf, cover_uri);
                    }
                }

                //  Update thumbnail cache if remote thumbnail not loaded
                if (pixbuf != null && !(_thumbnailer.find (music) is Gdk.Texture)) {
                    var minbuf = yield run_async<Gdk.Pixbuf?> (
                        () => create_clamp_pixbuf ((!)pixbuf, Thumbnailer.ICON_SIZE * _thumbnailer.scale_factor)
                    );
                    if (minbuf != null) {
                        var paintable = Gdk.Texture.for_pixbuf ((!)minbuf);
                        _thumbnailer.put (music, paintable, true, Thumbnailer.ICON_SIZE);
                        thumbnail_changed (music, paintable);
                    }
                }
            }
        }

        private void update_current_item () {
            var index = find_item_in_model (_current_list, _current_music, _current_index);
            if (index == -1 && _current_music != null) {
                unowned var uri = ((!)_current_music).uri;
                index = find_music_item_by_uri (uri);
                current_music = index != -1 ? _current_list.get_item (index) as Music : _loader.find_cache (uri);
            }
            var size = _current_list.get_n_items ();
            if (_current_index != index || _current_list_size != size) {
                _current_index = index;
                _current_list_size = size;
                index_changed (index, size);
            }
            update_next_item ();
        }

        private void update_next_item () {
            var next_idx = _playback_order.peek_next (_current_list, _current_index, _playback_mode);
            var next_music = next_idx >= 0 ? (Music?) _current_list.get_item (next_idx) : null;
            lock (_next_uri) {
                _next_uri.assign (next_music?.uri ?? "");
            }
        }
    }

    public async bool save_sample_to_file_async (File file, Gst.Sample sample) {
        var buffer = sample.get_buffer ();
        Gst.MapInfo? info = null;
        try {
            var stream = yield file.replace_async (null, false, FileCreateFlags.NONE);
            if (buffer?.map (out info, Gst.MapFlags.READ) ?? false) {
                return yield stream.write_all_async (info?.data, Priority.DEFAULT, null, null);
            }
        } catch (Error e) {
        } finally {
            if (info != null)
                buffer?.unmap ((!)info);
        }
        return false;
    }

    public async bool save_text_to_file_async (File file, string text) {
        try {
            var stream = yield file.replace_async (null, false, FileCreateFlags.NONE);
            unowned uint8[] data = (uint8[])text;
            var size = text.length;
            return yield stream.write_all_async (data[0:size], Priority.DEFAULT, null, null);
        } catch (Error e) {
        }
        return false;
    }
}
