namespace G4 {

    public class Window : Adw.ApplicationWindow {
        private Adw.ToastOverlay _toast = new Adw.ToastOverlay ();
        private Leaflet _leaflet = new Leaflet ();
        private Gtk.ProgressBar _progress_bar = new Gtk.ProgressBar ();
        private PlayPanel _play_panel;
        private StorePanel _store_panel;
        private Gtk.ShortcutsWindow? _help_overlay = null;

        private int _blur_size = 512;
        private uint _bkgnd_blur = BlurMode.ALWAYS;
        private CrossFadePaintable _bkgnd_paintable = new CrossFadePaintable ();
        private Gdk.Paintable? _cover_paintable = null;

        public Window (Application app) {
            Object (application: app);

            this.icon_name = app.application_id;
            this.title = app.name;
            this.width_request = ContentWidth.MIN;
            this.close_request.connect (on_close_request);

            var overlay = new Gtk.Overlay ();
            this.content = overlay;
            overlay.child = _toast;
            _toast.child = _leaflet;

            ActionEntry[] action_entries = {
                { ACTION_ADD_FILES, add_files_to_list },
                { ACTION_BUTTON, button_command, "s" },
                { ACTION_REMOVE, remove_from_list, "s" },
                { ACTION_SEARCH, search_by, "as" },
                { ACTION_SELECT, start_select },
            };
            add_action_entries (action_entries, this);

            _progress_bar.hexpand = true;
            _progress_bar.pulse_step = 0.02;
            _progress_bar.sensitive = false;
            _progress_bar.visible = false;
            _progress_bar.add_css_class ("osd");
            overlay.add_overlay (_progress_bar);
            overlay.get_child_position.connect (on_overlay_child_position);
            app.loader.loading_changed.connect (on_loading_changed);

            _bkgnd_paintable.queue_draw.connect (this.queue_draw);

            _store_panel = new StorePanel (app, this, _leaflet);

            _play_panel = new PlayPanel (app, this, _leaflet);
            _play_panel.cover_changed.connect (on_cover_changed);

            _leaflet.content = _play_panel;
            _leaflet.sidebar = _store_panel;

            setup_drop_target ();
            setup_focus_controller ();
            setup_key_controller ();
            setup_help_overlay ();

            var settings = app.settings;
            settings.bind ("leaflet-mode", _leaflet, "visible-mode", SettingsBindFlags.DEFAULT);
            settings.bind ("maximized", this, "maximized", SettingsBindFlags.DEFAULT);
            settings.bind ("width", this, "default-width", SettingsBindFlags.DEFAULT);
            settings.bind ("height", this, "default-height", SettingsBindFlags.DEFAULT);
            settings.bind ("blur-mode", this, "blur-mode", SettingsBindFlags.DEFAULT);
        }

        public uint blur_mode {
            get {
                return _bkgnd_blur;
            }
            set {
                _bkgnd_blur = value;
                if (get_height () > 0)
                    update_background ();
            }
        }

        public bool focused_visible {
            get {
                return focus_visible;
            }
            set {
                if (!value)
                    focus_to_play_later ();
            }
        }

        public Gtk.Widget focused_widget {
            owned get {
                return focus_widget;
            }
            set {
                if (!(value is Gtk.Editable))
                    focus_to_play_later (2000);
            }
        }

        public override void snapshot (Gtk.Snapshot snapshot) {
            _bkgnd_paintable.snapshot (snapshot, get_width (), get_height ());
            base.snapshot (snapshot);
        }

        public void open_page (string uri, bool play_now = false) {
            _store_panel.open_page (uri, play_now);
            if (_leaflet.folded) {
                _leaflet.pop ();
            }
        }

        public void open_new_playlist () {
            _store_panel.open_new_playlist ();
            if (_leaflet.folded) {
                _leaflet.pop ();
            }
        }

        public void open_external_tracks (GenericArray<Music> items, bool play_now = true) {
            _store_panel.open_external_tracks (items, play_now);
            if (_leaflet.folded) {
                _leaflet.pop ();
            }
        }

        public void open_main_library () {
            _store_panel.open_main_library ();
            if (_leaflet.folded) {
                _leaflet.pop ();
            }
        }

        public void refresh_music (Music music) {
            _store_panel.refresh_music (music);
        }

        public void open_playing_page () {
            _store_panel.open_playing_page ();
            if (_leaflet.folded) {
                _leaflet.pop ();
            }
        }

        public void show_toast (string message, string? uri = null) {
            var toast = new Adw.Toast (message);
            if (uri != null) {
                toast.action_name = ACTION_APP + ACTION_SHOW_FILE;
                toast.action_target = new Variant.string ((!)uri);
                toast.button_label = _("Show");
            }
            _toast.add_toast (toast);
        }

        public void start_search (string text, uint mode = SearchMode.ANY) {
            _store_panel.start_search (text, mode);
            if (_leaflet.folded) {
                _leaflet.pop ();
            }
        }

        private void focus_to_play_later (int delay = 100) {
            run_timeout_once (delay, () => {
                if (!focus_visible && !(focus_widget is Gtk.Editable)) {
                    var button = find_button_by_action_name (_leaflet, ACTION_APP + ACTION_PLAY_PAUSE);
                    button?.grab_focus ();
                }
            });
        }

        private bool on_close_request () {
            var app = (Application) application;
            if (app.player.playing && app.settings.get_boolean ("play-background")) {
                app.request_background ();
                this.visible = false;
                return true;
            }
            if (_store_panel.save_if_modified (true, close)) {
                present ();
                return true;
            }
            return false;
        }

        private Adw.Animation? _fade_animation = null;

        private void on_cover_changed (Music? music, CrossFadePaintable cover) {
            var paintable = cover.paintable;
            while (paintable is BasePaintable) {
                paintable = (paintable as BasePaintable)?.paintable;
            }
            _cover_paintable = paintable;

            var app = (Application) application;
            var mini_cover = music != null ? (app.thumbnailer.find ((!)music) ?? _cover_paintable) : app.icon;
            _store_panel.set_mini_cover (mini_cover);
            update_background ();

            var target = new Adw.CallbackAnimationTarget ((value) => {
                _bkgnd_paintable.fade = value;
                cover.fade = value;
            });
            _fade_animation?.pause ();
            _fade_animation = new Adw.TimedAnimation (this, 1 - cover.fade, 0, 800, target);
            ((!)_fade_animation).done.connect (() => {
                _bkgnd_paintable.previous = null;
                cover.previous = null;
                _fade_animation = null;
            });
            _fade_animation?.play ();
        }

        private bool on_file_dropped (Value value, double x, double y) {
            var files = get_dropped_files (value);
            var app = (Application) application;
            app.open_files_async.begin (files, -1, app.current_music == null, true,
                (obj, res) => app.open_files_async.end (res));
            return true;
        }

        private bool _loading = false;
        private uint _tick_handler = 0;

        private void on_loading_changed (bool loading) {
            root.action_set_enabled (ACTION_APP + ACTION_RELOAD, !loading);

            _loading = loading;
            if (loading) {
                run_timeout_once (100, () => _progress_bar.visible = _loading);
            } else {
                _progress_bar.visible = _loading;
            }

            if (loading && _tick_handler == 0) {
                _tick_handler = add_tick_callback (on_loading_tick_callback);
            } else if (!loading && _tick_handler != 0) {
                remove_tick_callback (_tick_handler);
                _tick_handler = 0;
            }
        }

        private bool on_loading_tick_callback (Gtk.Widget widget, Gdk.FrameClock clock) {
            var app = (Application) application;
            var fraction = app.loader.loading_progress;
            if (fraction > 0)
                _progress_bar.fraction = fraction;
            else
                _progress_bar.pulse ();
            return true;
        }

        private bool on_overlay_child_position (Gtk.Widget widget, out Gdk.Rectangle rect) {
            rect = Gdk.Rectangle ();
            rect.x = rect.y = rect.width = rect.height = 0;
            if (widget == _progress_bar) {
                rect.y = _store_panel.header_bar.get_height ();
                rect.width = _store_panel.get_width ();
            }
            return true;
        }

        private void setup_drop_target () {
            //  Hack: when drag a folder from nautilus,
            //  the value is claimed as GdkFileList in accept(),
            //  but the value can't be convert as GdkFileList in drop(),
            //  so use STRING type to get the file/folder path.
            var target = new Gtk.DropTarget (Type.INVALID, Gdk.DragAction.COPY | Gdk.DragAction.LINK);
            target.set_gtypes ({ Type.STRING, typeof (Gdk.FileList) });
            target.accept.connect ((drop) => drop.formats.contain_gtype (typeof (Gdk.FileList))
                                && !drop.formats.contain_gtype (typeof (Playlist)));
#if GTK_4_10
            target.drop.connect (on_file_dropped);
#else
            target.on_drop.connect (on_file_dropped);
#endif
            this.content.add_controller (target);
        }

        private void setup_focus_controller () {
            var controller = new Gtk.EventControllerFocus ();
            controller.enter.connect (() => focused_visible = false);
            this.content.add_controller (controller);
            this.bind_property ("focus_visible", this, "focused_visible");
            this.bind_property ("focus_widget", this, "focused_widget");
        }

        private void setup_help_overlay () {
            var builder = new Gtk.Builder.from_resource ("/com/github/gapless_ne/GaplessNeuro/gtk/help-overlay.ui");
            var overlay = builder.get_object ("help_overlay") as Gtk.ShortcutsWindow;
            if (overlay != null) {
                _help_overlay = overlay;
                ((! )overlay).transient_for = this;
                ((! )overlay).hide_on_close = true;
            }
        }

        public void show_shortcuts () {
            _help_overlay?.present ();
        }

        private static uint to_latin_keyval (uint keyval, uint keycode) {
            if (keyval >= 0xFF00)
                return keyval;
            var display = Gdk.Display.get_default ();
            if (display != null) {
                uint fallback = Gdk.keyval_to_lower (keyval);
                // The active group may be Cyrillic or another non-Latin layout.
                // Search all configured groups for an ASCII mapping so shortcuts
                // keep working regardless of the current keyboard layout.
                for (var group = 0; group < 4; group++) {
                    uint translated = 0;
                    int effective_group = 0;
                    int level = 0;
                    Gdk.ModifierType consumed;
                    if (!((! )display).translate_key (keycode, 0, group,
                            out translated, out effective_group, out level, out consumed))
                        continue;
                    var lower = Gdk.keyval_to_lower (translated);
                    if (lower >= 0x20 && lower < 0x80)
                        return lower;
                    if (group == 0)
                        fallback = lower;
                }
                return fallback;
            }
            return Gdk.keyval_to_lower (keyval);
        }

        private void setup_key_controller () {
            var controller = new Gtk.EventControllerKey ();
            controller.propagation_phase = Gtk.PropagationPhase.CAPTURE;
            controller.key_pressed.connect ((keyval, keycode, state) => {
                var mods = state & Gtk.accelerator_get_default_mod_mask ();
                var ctrl = (mods & Gdk.ModifierType.CONTROL_MASK) != 0;
                var alt = (mods & Gdk.ModifierType.ALT_MASK) != 0;

                // Handle Escape before GridView/children can consume it.
                // Close one layer at a time: orange focus ring, then
                // multi-selection, then the open search field.
                if (keyval == Gdk.Key.Escape) {
                    var list = _store_panel.current_list;
                    if (list.hide_focus ())
                        return true;
                    if (list.multi_selection) {
                        list.cancel_multi_selection ();
                        return true;
                    }
                    if (_store_panel.close_search ())
                        return true;
                    if (!(focus_widget is Gtk.Editable))
                        return true;
                }
                if (mods == 0 && !(focus_widget is Gtk.Editable)
                        && (keyval == Gdk.Key.Up || keyval == Gdk.Key.Down
                        || keyval == Gdk.Key.Left || keyval == Gdk.Key.Right)) {
                    if (_store_panel.handle_focus_arrow (keyval))
                        return true;
                }
                if (mods == 0 && !(focus_widget is Gtk.Editable)
                        && (keyval == Gdk.Key.Return || keyval == Gdk.Key.KP_Enter)) {
                    if (_store_panel.activate_focused ())
                        return true;
                }

                if (mods == 0 && (keyval == Gdk.Key.space || keyval == Gdk.Key.KP_Space)) {
                    if (focus_widget is Gtk.Editable)
                        return false;
                    application.activate_action (ACTION_PLAY_PAUSE, null);
                    return true;
                }

                if (ctrl && !alt && (state & Gdk.ModifierType.SHIFT_MASK) == 0 && keyval == Gdk.Key.Tab) {
                    _store_panel.toggle_home_playlists ();
                    return true;
                }
                if (alt && !ctrl && keyval == Gdk.Key.Up) {
                    _store_panel.leave_playlist_page ();
                    return true;
                }

                if (!ctrl || alt)
                    return false;

                var shift = (mods & Gdk.ModifierType.SHIFT_MASK) != 0;
                var latin = to_latin_keyval (keyval, keycode);
                if (keyval == Gdk.Key.question || latin == Gdk.Key.question || latin == Gdk.Key.slash
                        || keyval == Gdk.Key.KP_Divide || latin == Gdk.Key.KP_Divide) {
                    application.activate_action (ACTION_SHOW_SHORTCUTS, null);
                    return true;
                }
                if (shift)
                    return false;

                switch (latin) {
                    case Gdk.Key.comma:
                        application.activate_action (ACTION_PREFS, null);
                        return true;
                    case Gdk.Key.p:
                        application.activate_action (ACTION_PLAY_PAUSE, null);
                        return true;
                    case Gdk.Key.r:
                        application.activate_action (ACTION_RELOAD, null);
                        return true;
                    case Gdk.Key.t:
                        application.activate_action (ACTION_SHOW_TAGS_CURRENT, null);
                        return true;
                    case Gdk.Key.q:
                        application.activate_action (ACTION_QUIT, null);
                        return true;
                    case Gdk.Key.Left:
                        if (!(focus_widget is Gtk.Editable)) {
                            application.activate_action (ACTION_PREV, null);
                            return true;
                        }
                        break;
                    case Gdk.Key.Right:
                        if (!(focus_widget is Gtk.Editable)) {
                            application.activate_action (ACTION_NEXT, null);
                            return true;
                        }
                        break;
                }
                return false;
            });
            ((Gtk.Widget) this).add_controller (controller);
        }

        private void add_files_to_list () {
            _store_panel.current_list.add_files_async.begin ((obj, res) => _store_panel.current_list.add_files_async.end (res));
        }

        private void button_command (SimpleAction action, Variant? parameter) {
            var name = parameter?.get_string ();
            if (name != null) {
                _store_panel.current_list.button_command ((!)name);
            }
        }

        private void remove_from_list (SimpleAction action, Variant? parameter) {
            var app = (Application) application;
            var uri = parameter?.get_string ();
            var music = uri != null ? app.loader.find_cache ((!)uri) : null;
            if (music != null) {
                _store_panel.remove_from_list ((!)music);
            }
        }

        private void search_by (SimpleAction action, Variant? parameter) {
            var strv = parameter?.get_strv ();
            if (strv != null && ((!)strv).length > 1) {
                var arr = (!)strv;
                var text = arr[0] + ":";
                var mode = SearchMode.ANY;
                parse_search_mode (ref text, ref mode);
                start_search (arr[1], mode);
            }
        }

        private void start_select () {
            _store_panel.current_list.multi_selection = true;
            if (_leaflet.folded) {
                _leaflet.pop ();
            }
        }

        private void update_background () {
            var paintable = _cover_paintable;
            if ((_bkgnd_blur == BlurMode.ALWAYS && paintable != null)
                || (_bkgnd_blur == BlurMode.ART_ONLY && paintable is Gdk.Texture)) {
                _bkgnd_paintable.paintable = create_blur_paintable (this,
                    (!)paintable, _blur_size, _blur_size * 0.2, 0.25);
            } else {
                _bkgnd_paintable.paintable = null;
            }
        }

        public static Window? get_default () {
            var app = GLib.Application.get_default () as Application;
            if (app == null)
                return null;
            var win = ((!)app).active_window as Window;
            if (win != null)
                return win;
            unowned var windows = ((!)app).get_windows ();
            return windows.length () > 0 ? windows.nth_data (0) as Window : (Window?) null;
        }
    }

    public Gtk.Button? find_button_by_action_name (Gtk.Widget widget, string action) {
        for (var child = widget.get_first_child (); child != null; child = child?.get_next_sibling ()) {
            if (!((!)child).is_drawable ()) {
                continue;
            } else if (child is Gtk.Button) {
                var button = (Gtk.Button) child;
                if (button.action_name == action)
                    return button;
            } else {
                var button = find_button_by_action_name ((!)child, action);
                if (button != null)
                    return button;
            }
        }
        return null;
    }

    public File[] get_dropped_files (Value value) {
        File[] files = {};
        var type = value.type ();
        if (type == Type.STRING) {
            var text = value.get_string ();
            var list = text.split_set ("\n");
            files = new File[list.length];
            var index = 0;
            foreach (var path in list) {
                files[index++] = File.new_for_path (path);
            }
        } else if (type == typeof (Gdk.FileList)) {
            var list = ((Gdk.FileList) value).get_files ();
            files = new File[list.length ()];
            var index = 0;
            foreach (var file in list) {
                files[index++] = file;
            }
        }
        return files;
    }
}
