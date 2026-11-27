namespace G4 {

    public class KnownPlaylistsDialog : Dialog {
        private Application _app;
        private Gtk.ListBox _list_box = new Gtk.ListBox ();
        private Gtk.Label _empty_label = new Gtk.Label (_("No known playlists yet"));

        public KnownPlaylistsDialog (Application app) {
            _app = app;

            var content = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
            this.child = content;

            var header = new Gtk.HeaderBar ();
            header.title_widget = new Gtk.Label (_("Known Playlists"));
            header.add_css_class ("flat");
            content.append (header);

            var open_btn = new Gtk.Button.from_icon_name ("document-open-symbolic");
            open_btn.tooltip_text = _("Open Playlist File…");
            open_btn.clicked.connect (() => {
                _app.activate_action (ACTION_OPEN_PLAYLIST_FILE, null);
            });
            header.pack_start (open_btn);

            _empty_label.add_css_class ("dim-label");
            _empty_label.margin_top = 24;
            _empty_label.margin_bottom = 24;
            _empty_label.margin_start = 12;
            _empty_label.margin_end = 12;
            content.append (_empty_label);

            _list_box.selection_mode = Gtk.SelectionMode.NONE;
            _list_box.add_css_class ("boxed-list");
            _list_box.margin_top = 6;
            _list_box.margin_bottom = 12;
            _list_box.margin_start = 12;
            _list_box.margin_end = 12;

            var scroll = new Gtk.ScrolledWindow ();
            scroll.hscrollbar_policy = Gtk.PolicyType.NEVER;
            scroll.vscrollbar_policy = Gtk.PolicyType.AUTOMATIC;
            scroll.propagate_natural_height = true;
            scroll.vexpand = true;
            scroll.child = _list_box;
            content.append (scroll);

            _app.known_playlists_changed.connect (rebuild_list);
            _app.music_library_changed.connect (on_music_library_changed);
            rebuild_list ();
        }

        public override void closed () {
            _app.known_playlists_changed.disconnect (rebuild_list);
            _app.music_library_changed.disconnect (on_music_library_changed);
        }

        private void on_music_library_changed (bool external) {
            if (external)
                rebuild_list ();
        }

        private void rebuild_list () {
            Gtk.Widget? child = _list_box.get_first_child ();
            while (child != null) {
                var next = ((!)child).get_next_sibling ();
                _list_box.remove ((!)child);
                child = next;
            }

            var known = _app.get_known_playlists ();
            _empty_label.visible = known.length == 0;
            _list_box.visible = known.length > 0;

            var library = _app.loader.library;
            foreach (var uri in known) {
                var playlist_uri = uri;
                var file = File.new_for_uri (playlist_uri);
                var exists = file.query_exists ();
                var playlist = library.get_playlist (playlist_uri);
                var title = playlist?.title ?? get_file_display_name (file);
                var subtitle = exists ? (file.get_path () ?? playlist_uri) : _("File not found");

                var row = new Adw.ActionRow ();
                row.title = Markup.escape_text (title);
                row.subtitle = Markup.escape_text (subtitle);
                row.activatable = exists;
                if (exists) {
                    row.activated.connect (() => {
                        _app.open_known_playlist_async.begin (playlist_uri, (obj, res) => {
                            _app.open_known_playlist_async.end (res);
                        });
                        close ();
                    });
                }

                var forget_btn = new Gtk.Button.from_icon_name ("list-remove-symbolic");
                forget_btn.valign = Gtk.Align.CENTER;
                forget_btn.add_css_class ("flat");
                forget_btn.tooltip_text = _("Remove from Known Playlists");
                forget_btn.clicked.connect (() => {
                    _app.forget_playlist (playlist_uri);
                });
                row.add_suffix (forget_btn);

                var delete_btn = new Gtk.Button.from_icon_name ("user-trash-symbolic");
                delete_btn.valign = Gtk.Align.CENTER;
                delete_btn.add_css_class ("flat");
                delete_btn.tooltip_text = _("Delete Playlist File");
                delete_btn.sensitive = exists;
                delete_btn.clicked.connect (() => {
                    confirm_and_delete_playlist.begin (playlist_uri, title, (obj, res) => {
                        confirm_and_delete_playlist.end (res);
                    });
                });
                row.add_suffix (delete_btn);

                _list_box.append (row);
            }
        }

        private async void confirm_and_delete_playlist (string uri, string title) {
            var msg = _("Move playlist file \"%s\" to Trash?\nAudio files inside this playlist will not be deleted.").printf (title);
            var confirmed = yield show_alert_dialog (msg, Window.get_default ());
            if (confirmed) {
                var deleted = yield _app.delete_playlist_file_async (uri);
                if (deleted)
                    Window.get_default ()?.show_toast (_("Playlist deleted"));
            }
        }
    }
}
