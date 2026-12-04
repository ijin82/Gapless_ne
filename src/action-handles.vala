namespace G4 {

    public const string ACTION_APP = "app.";
    public const string ACTION_ABOUT = "about";
    public const string ACTION_PREFS = "preferences";
    public const string ACTION_DELETE_PLAYLIST = "delete-playlist";
    public const string ACTION_EXPORT_COVER = "export-cover";
    public const string ACTION_EXPORT_PLAYLIST = "export-playlist";
    public const string ACTION_CHANGE_COVER = "change-cover";
    public const string ACTION_EDIT_TAGS = "edit-tags";
    public const string ACTION_FORGET_PLAYLIST = "forget-playlist";
    public const string ACTION_NEW_PLAYLIST = "new-playlist";
    public const string ACTION_OPEN_PLAYLIST_FILE = "open-playlist-file";
    public const string ACTION_PLAY = "play";
    public const string ACTION_PLAY_PAUSE = "play-pause";
    public const string ACTION_PREV = "prev";
    public const string ACTION_NEXT = "next";
    public const string ACTION_RELOAD = "reload";
    public const string ACTION_REMOVE = "remove";
    public const string ACTION_SAVE_LIST = "save-list";
    public const string ACTION_SCHEME = "scheme";
    public const string ACTION_SHOW_FILE = "show-file";
    public const string ACTION_SHOW_TAGS = "show-tags";
    public const string ACTION_SHOW_TAGS_CURRENT = "show-cur-tags";
    public const string ACTION_SORT = "sort";
    public const string ACTION_SEARCH_COVER_GOOGLE = "search-cover-google";
    public const string ACTION_SEARCH_COVER_YANDEX = "search-cover-yandex";
    public const string ACTION_SEARCH_COVER_DUCKDUCKGO = "search-cover-duckduckgo";
    public const string ACTION_SEARCH_COVER_BING = "search-cover-bing";
    public const string ACTION_SEARCH_COVER_TITLE_GOOGLE = "search-cover-title-google";
    public const string ACTION_SEARCH_COVER_TITLE_YANDEX = "search-cover-title-yandex";
    public const string ACTION_SEARCH_COVER_TITLE_DUCKDUCKGO = "search-cover-title-duckduckgo";
    public const string ACTION_SEARCH_COVER_TITLE_BING = "search-cover-title-bing";
    public const string ACTION_TOGGLE_SORT = "toggle-sort";
    public const string ACTION_TRASH_FILE = "trash-file";
    public const string ACTION_QUIT = "quit";
    public const string ACTION_SHOW_SHORTCUTS = "show-shortcuts";

    public const string ACTION_WIN = "win.";
    public const string ACTION_ADD_FILES = "add-files";
    public const string ACTION_BUTTON = "button";
    public const string ACTION_SEARCH = "search";
    public const string ACTION_SELECT = "select";
    public const string ACTION_TOGGLE_SEARCH = "toggle-search";

    struct ActionShortKey {
        public unowned string name;
        public unowned string key;
    }

    public class ActionHandles : Object {
        private Application _app;
        private Portal _portal = new Portal ();

        public ActionHandles (Application app) {
            _app = app;

            ActionEntry[] action_entries = {
                { ACTION_ABOUT, () => show_about_dialog (_app) },
                { ACTION_DELETE_PLAYLIST, delete_playlist, "s" },
                { ACTION_CHANGE_COVER, change_cover, "s" },
                { ACTION_EDIT_TAGS, edit_tags, "s" },
                { ACTION_EXPORT_COVER, export_cover, "s" },
                { ACTION_EXPORT_PLAYLIST, export_playlist, "s" },
                { ACTION_FORGET_PLAYLIST, forget_playlist, "s" },
                { ACTION_NEW_PLAYLIST, () => Window.get_default ()?.open_new_playlist () },
                { ACTION_NEXT, () => _app.play_next () },
                { ACTION_OPEN_PLAYLIST_FILE, open_playlist_file },
                { ACTION_PLAY, play_item, "s" },
                { ACTION_PLAY_PAUSE, () => _app.play_pause () },
                { ACTION_PREV, () => _app.play_previous () },
                { ACTION_PREFS, show_preferences },
                { ACTION_RELOAD, () => _app.reload_library () },
                { ACTION_SHOW_SHORTCUTS, show_shortcuts },
                { ACTION_SEARCH_COVER_GOOGLE, search_cover, "s" },
                { ACTION_SEARCH_COVER_YANDEX, search_cover, "s" },
                { ACTION_SEARCH_COVER_DUCKDUCKGO, search_cover, "s" },
                { ACTION_SEARCH_COVER_BING, search_cover, "s" },
                { ACTION_SEARCH_COVER_TITLE_GOOGLE, search_cover, "s" },
                { ACTION_SEARCH_COVER_TITLE_YANDEX, search_cover, "s" },
                { ACTION_SEARCH_COVER_TITLE_DUCKDUCKGO, search_cover, "s" },
                { ACTION_SEARCH_COVER_TITLE_BING, search_cover, "s" },
                { ACTION_SCHEME, scheme, "s", "'0'" },
                { ACTION_SHOW_FILE, show_file, "s" },
                { ACTION_SHOW_TAGS, show_tags, "s" },
                { ACTION_SHOW_TAGS_CURRENT, show_tags },
                { ACTION_SORT, sort_by, "s", "'2'" },
                { ACTION_TOGGLE_SORT, toggle_sort },
                { ACTION_TRASH_FILE, trash_file, "s" },
                { ACTION_QUIT, () => _app.quit () }
            };
            app.add_action_entries (action_entries, this);

            ActionShortKey[] app_keys = {
                { ACTION_PREFS, "<primary>comma" },
                { ACTION_PLAY_PAUSE, "<primary>p" },
                { ACTION_PREV, "<primary>Left" },
                { ACTION_NEXT, "<primary>Right" },
                { ACTION_RELOAD, "<primary>r" },
                { ACTION_SHOW_TAGS_CURRENT, "<primary>t" },
                { ACTION_TOGGLE_SORT, "<primary>m" },
                { ACTION_QUIT, "<primary>q" }
            };
            foreach (var item in app_keys) {
                app.set_accels_for_action (ACTION_APP + item.name, {item.key});
            }

            ActionShortKey[] win_keys = {
                { ACTION_SAVE_LIST, "<primary>s" },
                { ACTION_TOGGLE_SEARCH, "<primary>f" },
            };
            foreach (var item in win_keys) {
                app.set_accels_for_action (ACTION_WIN + item.name, {item.key});
            }
            app.set_accels_for_action (ACTION_APP + ACTION_SHOW_SHORTCUTS, { "<primary>question", "<primary>slash" });
        }

        public Portal portal {
            get {
                return _portal;
            }
        }

        private async void _export_cover_async (Music music) {
            var cover = _app.current_cover;
            if (cover == null || music != _app.current_music) {
                var file = File.new_for_uri (music.uri);
                cover = yield run_async<Gst.Sample?> (() => {
                    var tags = parse_gst_tags (file);
                    return tags != null ? parse_image_from_tag_list ((!)tags) : null;
                });
            }
            if (cover != null) {
                var sample = (!)cover;
                var itype = sample.get_caps ()?.get_structure (0)?.get_name ();
                var pos = itype?.index_of_char ('/') ?? -1;
                var ext = itype?.substring (pos + 1) ?? "";
                var name = music.get_artist_and_title ().replace ("/", "&") + "." + ext;
                var filter = new Gtk.FileFilter ();
                filter.name = _("Image Files");
                filter.add_mime_type ("image/*");
                var initial = File.new_build_filename (name);
                var file = yield show_save_file_dialog (_app.active_window, initial, {filter});
                if (file != null) {
                    var saved = yield save_sample_to_file_async ((!)file, sample);
                    (_app.active_window as Window)?.show_toast (
                        saved ? _("Export cover successfully") : _("Export cover failed"), saved ? file?.get_uri () : (string?) null);
                }
            }
        }

        private void delete_playlist (SimpleAction action, Variant? parameter) {
            var uri = parameter?.get_string ();
            if (uri != null && ((!)uri).length > 0) {
                _delete_playlist_async.begin ((!)uri, (obj, res) => _delete_playlist_async.end (res));
            }
        }

        private async void _delete_playlist_async (string uri) {
            var playlist = _app.loader.library.get_playlist (uri);
            var title = playlist?.title ?? get_file_display_name (File.new_for_uri (uri));
            var msg = _("Move playlist file \"%s\" to Trash?\nAudio files inside this playlist will not be deleted.").printf (title);
            var confirmed = yield show_alert_dialog (msg, Window.get_default ());
            if (confirmed) {
                var deleted = yield _app.delete_playlist_file_async (uri);
                if (deleted)
                    Window.get_default ()?.show_toast (_("Playlist deleted"));
            }
        }

        private void export_playlist (SimpleAction action, Variant? parameter) {
            var uri = parameter?.get_string ();
            if (uri != null && ((! )uri).length > 0)
                _export_playlist_async.begin ((! )uri, (obj, res) => _export_playlist_async.end (res));
        }

        private async void _export_playlist_async (string uri) {
            var playlist = _app.loader.library.get_playlist (uri);
            if (playlist == null)
                return;

            var playlist_file = File.new_for_uri (((! )playlist).list_uri);
            var initial = playlist_file.get_parent () ?? File.new_for_uri (_app.music_folder);
            var folder = yield show_select_folder_dialog (_app.active_window, initial);
            if (folder == null)
                return;

            Window.get_default ()?.show_toast (_("Exporting playlist…"));
            var result = yield run_async<PlaylistExportResult> (
                () => export_playlist_files ((! )playlist, (! )folder), false, true);
            if (result.error != null) {
                Window.get_default ()?.show_toast ((! )result.error);
                return;
            }
            if (result.copied == 0) {
                Window.get_default ()?.show_toast (_("No files were exported"));
                return;
            }

            var msg = ngettext ("Exported %u track", "Exported %u tracks", result.copied).printf (result.copied);
            if (result.skipped > 0)
                msg += " " + _("%u skipped").printf (result.skipped);
            Window.get_default ()?.show_toast (msg, result.playlist_uri);
        }

        private void forget_playlist (SimpleAction action, Variant? parameter) {
            var uri = parameter?.get_string ();
            if (uri != null && _app.forget_playlist ((!)uri)) {
                Window.get_default ()?.show_toast (_("Removed from known playlists"));
            }
        }

        private void open_playlist_file () {
            _open_playlist_file_async.begin ((obj, res) => _open_playlist_file_async.end (res));
        }

        private async void _open_playlist_file_async () {
            var filter = create_playlist_file_filter ();
            var file = yield show_open_file_dialog (_app.active_window, _app.get_default_playlist_dir (), { filter });
            if (file != null) {
                yield _app.open_playlist_file_async ((!)file);
            }
        }

        private void export_cover (SimpleAction action, Variant? parameter) {
            var uri = parameter?.get_string ();
            var music = uri != null ? _app.loader.find_cache ((!)uri) : null;
            if (music != null)
                _export_cover_async.begin ((!)music, (obj, res) => _export_cover_async.end (res));
        }

        private void play_item (SimpleAction action, Variant? parameter) {
            var uri = parameter?.get_string ();
            if (uri != null) {
                Window.get_default ()?.open_page ((!)uri, true);
            }
        }

        private void scheme (SimpleAction action, Variant? state) {
            uint scheme = 0;
            if (uint.try_parse (state?.get_string () ?? "", out scheme))
                _app.settings.set_uint ("color-scheme", scheme);
        }

        private void show_file (SimpleAction action, Variant? parameter) {
            var uri = parameter?.get_string ();
            if (uri != null) {
                if (((!)uri).has_prefix (LIBRARY_SCHEME)) {
                    Window.get_default ()?.open_page ((!)uri, false);
                } else {
                    _portal.open_directory_async.begin ((!)uri, (obj, res) => {
                        try {
                            _portal.open_directory_async.end (res);
                        } catch (Error e) {
                            Window.get_default ()?.show_toast (e.message);
                        }
                    });
                }
            }
        }

        private void change_cover (SimpleAction action, Variant? parameter) {
            var uri = parameter?.get_string () ?? _app.current_music?.uri;
            if (uri == null || ((! )uri).length == 0)
                return;

            var file = File.new_for_uri ((! )uri);
            if (!file.is_native () || !is_mp3_file (file))
                return;

            var music = _app.loader.find_cache ((! )uri) ?? _app.current_music;
            if (music == null)
                return;
            var target = (!)music;
            if (strcmp (target.uri, (! )uri) != 0)
                return;

            _change_cover_async.begin (target, (obj, res) => _change_cover_async.end (res));
        }

        private async void _change_cover_async (Music music) {
            var image = yield show_open_file_dialog (Window.get_default (), null, { create_image_file_filter () });
            if (image == null)
                return;
            try {
                var saved = yield _app.change_cover_async (music, (! )image);
                if (saved)
                    Window.get_default ()?.show_toast (_("Cover saved"));
            } catch (Error e) {
                Window.get_default ()?.show_toast (e.message);
            }
        }

        private void edit_tags (SimpleAction action, Variant? parameter) {
            var uri = parameter?.get_string () ?? _app.current_music?.uri;
            if (uri == null || ((! )uri).length == 0)
                return;

            var file = File.new_for_uri ((! )uri);
            if (!file.is_native () || !is_mp3_file (file))
                return;

            var music = _app.loader.find_cache ((! )uri) ?? _app.current_music;
            if (music == null)
                return;
            var target = (!)music;
            if (strcmp (target.uri, (! )uri) != 0)
                return;

            var dialog = new TagEditorDialog (_app, target);
            dialog.present (Window.get_default ());
        }

        private void search_cover (SimpleAction action, Variant? parameter) {
            var uri = parameter?.get_string ();
            var music = uri != null ? _app.loader.find_cache ((! )uri) : _app.current_music;
            if (music == null)
                return;

            var engine = CoverSearchEngine.GOOGLE;
            if (action.name.has_suffix ("yandex"))
                engine = CoverSearchEngine.YANDEX;
            else if (action.name.has_suffix ("duckduckgo"))
                engine = CoverSearchEngine.DUCKDUCKGO;
            else if (action.name.has_suffix ("bing"))
                engine = CoverSearchEngine.BING;

            var mode = action.name.has_prefix ("search-cover-title-")
                ? CoverSearchMode.ARTIST_TITLE
                : CoverSearchMode.ARTIST_ALBUM;
            var url = build_cover_search_url ((! )music, engine, mode);
            try {
                AppInfo.launch_default_for_uri (url, null);
            } catch (Error e) {
                Window.get_default ()?.show_toast (e.message);
            }
        }

        private void show_tags (SimpleAction action, Variant? parameter) {
            var uri = parameter?.get_string () ?? _app.current_music?.uri;
            if (uri != null) {
                var tags = strcmp (_app.current_music?.uri, uri) == 0 ? _app.player.tag_list : (Gst.TagList?) null;
                var dialog = new TagListDialog ((!)uri, tags);
                dialog.present (Window.get_default ());
            }
        }

        private PreferencesWindow? _pref_window = null;

        private void show_preferences () {
            var win = _pref_window ?? new PreferencesWindow (_app);
            _pref_window = win;
            win.destroy_with_parent = true;
            win.modal = false;
            win.transient_for = _app.active_window;
            win.close_request.connect (() => {
                _pref_window = null;
                return false;
            });
            win.present ();
        }

        private void show_shortcuts () {
            Window.get_default ()?.show_shortcuts ();
        }

        private void sort_by (SimpleAction action, Variant? state) {
            unowned var value = state?.get_string () ?? "";
            int mode = (int) SortMode.DEFAULT;
            if (int.try_parse (value, out mode))
                _app.sort_mode = mode;
        }

        private void toggle_sort () {
            _app.sort_mode = _app.sort_mode == SortMode.TITLE ? SortMode.ARTIST : SortMode.TITLE;
        }

        private void trash_file (SimpleAction action, Variant? parameter) {
            var uri = parameter?.get_string ();
            if (uri == null)
                return;

            var file = File.new_for_uri ((! )uri);
            var name = file.get_basename () ?? ((! )uri);
            _trash_file_async.begin ((! )uri, name, (obj, res) => _trash_file_async.end (res));
        }

        private async void _trash_file_async (string uri, string name) {
            var confirmed = yield show_confirmation_dialog (
                _("Move to Trash?"),
                _("Move “%s” to Trash?").printf (name),
                _("Move to Trash"),
                Window.get_default ()
            );
            if (!confirmed)
                return;

            try {
                if (yield _portal.trash_file_async (uri)) {
                    yield _app.loader.on_file_removed (File.new_for_uri (uri));
                }
            } catch (Error e) {
                Window.get_default ()?.show_toast (e.message);
            }
        }
    }
}
