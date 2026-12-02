namespace G4 {

    public class TagEditorDialog : Dialog {
        private Application _app;
        private Music _music;
        private Adw.EntryRow _title_entry = new Adw.EntryRow ();
        private Adw.EntryRow _artist_entry = new Adw.EntryRow ();
        private Adw.EntryRow _album_entry = new Adw.EntryRow ();
        private Adw.EntryRow _year_entry = new Adw.EntryRow ();
        private Gtk.Label _status = new Gtk.Label (null);
        private Gtk.Button _save_btn = new Gtk.Button.with_label (_("Save"));
        private Gtk.Spinner _spinner = new Gtk.Spinner ();

        public TagEditorDialog (Application app, Music music) {
            _app = app;
            _music = music;

            var content = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
            this.child = content;

            var header = new Gtk.HeaderBar ();
            header.show_title_buttons = false;
            header.title_widget = new Gtk.Label (_("Edit Tags"));
            header.add_css_class ("flat");

            var cancel_btn = new Gtk.Button.with_label (_("Cancel"));
            cancel_btn.clicked.connect (() => close ());
            header.pack_start (cancel_btn);

            _save_btn.add_css_class ("suggested-action");
            _save_btn.clicked.connect (save);
            header.pack_end (_save_btn);

            _spinner.margin_start = 6;
            header.pack_start (_spinner);
            content.append (header);

            _title_entry.title = _("Title");
            _title_entry.text = music.title;
            _artist_entry.title = _("Artist");
            _artist_entry.text = strcmp (music.artist, UNKNOWN_ARTIST) == 0 ? "" : music.artist;
            _album_entry.title = _("Album");
            _album_entry.text = strcmp (music.album, UNKNOWN_ALBUM) == 0 ? "" : music.album;
            _year_entry.title = _("Year");
            var year = music.date / 400;
            if (year > 0)
                _year_entry.text = year.to_string ();

            var group = new Adw.PreferencesGroup ();
            group.add (_title_entry);
            group.add (_artist_entry);
            group.add (_album_entry);
            group.add (_year_entry);

            var page = new Adw.PreferencesPage ();
            page.add (group);

            var box = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
            box.append (page);
            _status.add_css_class ("dim-label");
            _status.margin_start = 12;
            _status.margin_end = 12;
            _status.margin_bottom = 12;
            box.append (_status);
            content.append (box);
        }

        private void save () {
            var title = _title_entry.text.strip ();
            var artist = _artist_entry.text.strip ();
            var album = _album_entry.text.strip ();
            uint year = 0;
            var year_text = _year_entry.text.strip ();
            if (year_text.length > 0) {
                if (!uint.try_parse (year_text, out year, null, 10) || year > 9999) {
                    _status.label = _("Invalid year");
                    return;
                }
            }

            _status.label = "";
            _save_btn.sensitive = false;
            _spinner.start ();
            _app.edit_tags_async.begin (_music, title, artist, album, year, (obj, res) => {
                var saved = _app.edit_tags_async.end (res);
                _spinner.stop ();
                _save_btn.sensitive = true;
                if (saved) {
                    close ();
                    Window.get_default ()?.show_toast (_("Tags saved"));
                } else {
                    _status.label = _("Failed to save tags");
                }
            });
        }
    }

    public class BulkTagEditorDialog : Dialog {
        private Application _app;
        private TagField _field;
        private GenericArray<Music> _musics = new GenericArray<Music> ();
        private Adw.EntryRow _entry = new Adw.EntryRow ();
        private Gtk.Label _status = new Gtk.Label (null);
        private Gtk.Button _save_btn = new Gtk.Button.with_label (_("Save"));
        private Gtk.Spinner _spinner = new Gtk.Spinner ();

        public BulkTagEditorDialog (Application app, GenericArray<Music> musics, TagField field) {
            _app = app;
            _field = field;
            foreach (var music in musics)
                _musics.add (music);

            var is_album = field == TagField.ALBUM;
            var content = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
            this.child = content;

            var header = new Gtk.HeaderBar ();
            header.show_title_buttons = false;
            header.title_widget = new Gtk.Label (is_album ? _("Change Album") : _("Change Artist"));
            header.add_css_class ("flat");

            var cancel_btn = new Gtk.Button.with_label (_("Cancel"));
            cancel_btn.clicked.connect (() => close ());
            header.pack_start (cancel_btn);

            _save_btn.add_css_class ("suggested-action");
            _save_btn.clicked.connect (save);
            header.pack_end (_save_btn);

            _spinner.margin_start = 6;
            header.pack_start (_spinner);
            content.append (header);

            _entry.title = is_album ? _("Album") : _("Artist");

            var group = new Adw.PreferencesGroup ();
            group.add (_entry);

            var page = new Adw.PreferencesPage ();
            page.add (group);

            var box = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
            box.append (page);

            var mp3_count = count_mp3 ();
            _save_btn.sensitive = mp3_count > 0;

            var hint_text = ngettext ("%u MP3 track will be updated", "%u MP3 tracks will be updated", mp3_count)
                .printf (mp3_count);
            if (mp3_count < _musics.length)
                hint_text += " " + _("Other formats are skipped.");
            var hint = new Gtk.Label (hint_text);
            hint.add_css_class ("dim-label");
            hint.wrap = true;
            hint.halign = Gtk.Align.START;
            hint.margin_start = 12;
            hint.margin_end = 12;
            box.append (hint);

            _status.add_css_class ("dim-label");
            _status.margin_start = 12;
            _status.margin_end = 12;
            _status.margin_bottom = 12;
            box.append (_status);
            content.append (box);
        }

        private uint count_mp3 () {
            uint count = 0;
            foreach (var music in _musics) {
                var file = File.new_for_uri (music.uri);
                if (file.is_native () && is_mp3_file (file))
                    count++;
            }
            return count;
        }

        private void save () {
            var value = _entry.text.strip ();

            _status.label = "";
            _save_btn.sensitive = false;
            _spinner.start ();
            _app.edit_tag_field_bulk_async.begin (_musics, _field, value, (obj, res) => {
                var updated = _app.edit_tag_field_bulk_async.end (res);
                _spinner.stop ();
                _save_btn.sensitive = true;
                if (updated == 0) {
                    _status.label = _("Failed to save tags");
                    return;
                }
                close ();
                var msg = ngettext ("Updated %u track", "Updated %u tracks", updated).printf (updated);
                Window.get_default ()?.show_toast (msg);
            });
        }
    }
}
