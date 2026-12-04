namespace G4 {

    private class ScrobblerMappingRow : Gtk.Box {
        public Gtk.Entry name_entry = new Gtk.Entry ();
        public Gtk.DropDown source_dropdown;
        public Gtk.Entry literal_entry = new Gtk.Entry ();
        public Gtk.Button remove_button = new Gtk.Button.from_icon_name ("list-remove-symbolic");
        private string[] _sources;

        public signal void remove_requested ();

        public ScrobblerMappingRow (string[] sources, string[] labels) {
            orientation = Gtk.Orientation.VERTICAL;
            spacing = 4;
            _sources = sources;

            var top = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
            name_entry.placeholder_text = _("Target name");
            name_entry.hexpand = true;
            name_entry.width_chars = 16;
            top.append (name_entry);

            source_dropdown = new Gtk.DropDown.from_strings (labels);
            source_dropdown.width_request = 170;
            top.append (source_dropdown);

            remove_button.add_css_class ("flat");
            remove_button.tooltip_text = _("Remove");
            remove_button.clicked.connect (() => remove_requested ());
            top.append (remove_button);
            append (top);

            literal_entry.placeholder_text = _("Value");
            literal_entry.hexpand = true;
            append (literal_entry);

            source_dropdown.notify["selected"].connect (() => {
                literal_entry.visible = source_dropdown.selected == 0;
            });
        }

        public string get_value () {
            var selected = source_dropdown.selected;
            if (selected == 0)
                return scrobbler_literal (literal_entry.text);
            if (selected - 1 < _sources.length)
                return scrobbler_variable (_sources[selected - 1]);
            return scrobbler_literal (literal_entry.text);
        }

        public void set_value (string name, string value) {
            name_entry.text = name;
            if (scrobbler_value_is_variable (value)) {
                var source = scrobbler_value_source (value);
                for (var i = 0; i < _sources.length; i++) {
                    if (strcmp (_sources[i], source) == 0) {
                        source_dropdown.selected = (uint) i + 1;
                        literal_entry.visible = false;
                        return;
                    }
                }
            }
            source_dropdown.selected = 0;
            literal_entry.text = scrobbler_value_literal_text (value);
            literal_entry.visible = true;
        }
    }

    public class ScrobblerDialog : Dialog {
        private Application _app;
        private Settings _settings;
        private Adw.SwitchRow _enabled_row = new Adw.SwitchRow ();
        private Adw.EntryRow _url_entry = new Adw.EntryRow ();
        private Adw.ComboRow _mode_row = new Adw.ComboRow ();
        private Gtk.Box _headers_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 4);
        private Gtk.Box _fields_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 4);
        private Gtk.Label _hint = new Gtk.Label (null);
        private Gtk.Label _status = new Gtk.Label (null);
        private GenericArray<ScrobblerMappingRow> _header_rows = new GenericArray<ScrobblerMappingRow> ();
        private GenericArray<ScrobblerMappingRow> _field_rows = new GenericArray<ScrobblerMappingRow> ();
        private string[] _header_sources = get_scrobbler_sources (false);
        private string[] _field_sources = get_scrobbler_sources (true);

        public ScrobblerDialog (Application app) {
            _app = app;
            _settings = app.settings;
            min_width = 720;
            min_height = 700;

            var content = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
            this.child = content;

            var header = new Gtk.HeaderBar ();
            header.show_title_buttons = false;
            header.title_widget = new Gtk.Label (_("Scrobbling"));
            header.add_css_class ("flat");

            var cancel = new Gtk.Button.with_label (_("Cancel"));
            cancel.clicked.connect (() => close ());
            header.pack_start (cancel);

            var save = new Gtk.Button.with_label (_("Save"));
            save.add_css_class ("suggested-action");
            save.clicked.connect (save_settings);
            header.pack_end (save);
            content.append (header);

            var page = new Adw.PreferencesPage ();

            var general = new Adw.PreferencesGroup ();
            general.title = _("General");
            _enabled_row.title = _("Enable scrobbling");
            _enabled_row.active = _settings.get_boolean ("scrobbler-enabled");
            general.add (_enabled_row);

            _url_entry.title = _("Endpoint URL");
            _url_entry.text = _settings.get_string ("scrobbler-url");
            general.add (_url_entry);

            _mode_row.title = _("Request mode");
            _mode_row.model = new Gtk.StringList ({ _("GET"), _("POST (form)"), _("POST (JSON)") });
            _mode_row.selected = mode_index (_settings.get_string ("scrobbler-mode"));
            _mode_row.notify["selected"].connect (() => update_mode_hint ());
            general.add (_mode_row);

            var hint_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
            _hint.add_css_class ("dim-label");
            _hint.wrap = true;
            _hint.margin_start = 12;
            _hint.margin_end = 12;
            _hint.margin_bottom = 6;
            hint_box.append (_hint);
            general.add (hint_box);
            page.add (general);

            var headers = new Adw.PreferencesGroup ();
            headers.title = _("Headers");
            headers.description = _("Name and value pairs sent as HTTP headers. Use a literal value or a track variable.");
            headers.add (_headers_box);
            var add_header = new Gtk.Button.with_label (_("Add Header"));
            add_header.halign = Gtk.Align.START;
            add_header.margin_top = 4;
            add_header.clicked.connect (() => add_row (true, "", ""));
            headers.add (add_header);
            page.add (headers);

            var fields = new Adw.PreferencesGroup ();
            fields.title = _("Fields");
            fields.description = _("Name and value pairs sent in the request. Every field can be a literal or a track variable.");
            fields.add (_fields_box);
            var add_field = new Gtk.Button.with_label (_("Add Field"));
            add_field.halign = Gtk.Align.START;
            add_field.margin_top = 4;
            add_field.clicked.connect (() => add_row (false, "", ""));
            fields.add (add_field);
            page.add (fields);

            var status_group = new Adw.PreferencesGroup ();
            _status.add_css_class ("error");
            _status.wrap = true;
            _status.halign = Gtk.Align.START;
            _status.margin_start = 12;
            _status.margin_end = 12;
            _status.margin_bottom = 8;
            status_group.add (_status);
            page.add (status_group);

            var scrolled = new Gtk.ScrolledWindow ();
            scrolled.vexpand = true;
            scrolled.hscrollbar_policy = Gtk.PolicyType.NEVER;
            scrolled.child = page;
            content.append (scrolled);

            load_rows ();
            _status.label = _app.scrobbler_error ?? "";
            if (_app.scrobbler != null) {
                ((! )_app.scrobbler).error_changed.connect ((message) => {
                    _status.label = message ?? "";
                });
            }
            update_mode_hint ();
        }

        private static uint mode_index (string mode) {
            if (strcmp (mode, ScrobblerMode.GET) == 0)
                return 0;
            if (strcmp (mode, ScrobblerMode.FORM) == 0)
                return 1;
            return 2;
        }

        private static string mode_value (uint index) {
            switch (index) {
                case 0: return ScrobblerMode.GET;
                case 1: return ScrobblerMode.FORM;
                default: return ScrobblerMode.JSON;
            }
        }

        private string source_label (string source) {
            switch (source) {
                case ScrobblerSource.TITLE: return _("Title");
                case ScrobblerSource.ARTIST: return _("Artist");
                case ScrobblerSource.ALBUM: return _("Album");
                case ScrobblerSource.YEAR: return _("Year");
                case ScrobblerSource.DURATION: return _("Duration");
                case ScrobblerSource.BITRATE: return _("Bitrate");
                case ScrobblerSource.SAMPLE_RATE: return _("Sample rate");
                case ScrobblerSource.COVER: return _("Cover");
                case ScrobblerSource.PLAYER: return _("Player");
                case ScrobblerSource.ARTIST_TITLE: return _("Artist + Title");
                default: return source;
            }
        }

        private string[] source_labels (string[] sources) {
            var labels = new string[sources.length + 1];
            labels[0] = _("Literal");
            for (var i = 0; i < sources.length; i++)
                labels[i + 1] = source_label (sources[i]);
            return labels;
        }

        private void add_row (bool header, string name, string value) {
            var sources = header ? _header_sources : _field_sources;
            var row = new ScrobblerMappingRow (sources, source_labels (sources));
            row.set_value (name, value);
            row.remove_requested.connect (() => {
                var box = header ? _headers_box : _fields_box;
                box.remove (row);
                var rows = header ? _header_rows : _field_rows;
                rows.remove (row);
            });
            (header ? _headers_box : _fields_box).append (row);
            (header ? _header_rows : _field_rows).add (row);
        }

        private void load_rows () {
            var header_names = _settings.get_strv ("scrobbler-header-names");
            var header_values = _settings.get_strv ("scrobbler-header-values");
            for (var i = 0; i < header_names.length; i++)
                add_row (true, header_names[i], i < header_values.length ? header_values[i] : "");

            var field_names = _settings.get_strv ("scrobbler-field-names");
            var field_values = _settings.get_strv ("scrobbler-field-values");
            for (var i = 0; i < field_names.length; i++)
                add_row (false, field_names[i], i < field_values.length ? field_values[i] : "");
        }

        private void update_mode_hint () {
            var get_mode = _mode_row.selected == 0;
            _hint.label = get_mode
                ? _("GET requests cannot include the cover image; a mapped cover is omitted.")
                : "";
            _hint.visible = get_mode;
        }

        private bool collect_rows (GenericArray<ScrobblerMappingRow> rows, out string[] names, out string[] values) {
            var result_names = new string[rows.length];
            var result_values = new string[rows.length];
            var seen = new GenericSet<string> (str_hash, str_equal);
            for (var i = 0; i < rows.length; i++) {
                var row = rows[i];
                var name = row.name_entry.text.strip ();
                if (name.length == 0) {
                    _status.label = _("Every header and field needs a name.");
                    return false;
                }
                if (seen.contains (name)) {
                    _status.label = _("Names must be unique: %s").printf (name);
                    return false;
                }
                seen.add (name);
                result_names[i] = name;
                result_values[i] = row.get_value ();
            }
            names = result_names;
            values = result_values;
            return true;
        }

        private void save_settings () {
            var url = _url_entry.text.strip ();
            if (url.length == 0 || !Uri.is_valid (url, UriFlags.NONE)) {
                _status.label = _("Enter a valid endpoint URL.");
                return;
            }

            string[] header_names = {};
            string[] header_values = {};
            string[] field_names = {};
            string[] field_values = {};
            if (!collect_rows (_header_rows, out header_names, out header_values)
                    || !collect_rows (_field_rows, out field_names, out field_values))
                return;

            _settings.set_boolean ("scrobbler-enabled", _enabled_row.active);
            _settings.set_string ("scrobbler-url", url);
            _settings.set_string ("scrobbler-mode", mode_value (_mode_row.selected));
            _settings.set_strv ("scrobbler-header-names", header_names);
            _settings.set_strv ("scrobbler-header-values", header_values);
            _settings.set_strv ("scrobbler-field-names", field_names);
            _settings.set_strv ("scrobbler-field-values", field_values);
            _app.scrobbler_settings_changed ();
            close ();
        }
    }
}
