namespace G4 {

    namespace SearchMode {
        public const uint ANY = 0;
        public const uint ALBUM = 1;
        public const uint ARTIST = 2;
        public const uint TITLE = 3;
    }

    [GtkTemplate (ui = "/com/github/gapless_ne/GaplessNeuro/gtk/store-panel.ui")]
    public class StorePanel : Gtk.Box, SizeWatcher {
        [GtkChild]
        public unowned Gtk.HeaderBar header_bar;
        [GtkChild]
        public unowned Gtk.Label indicator;
        [GtkChild]
        private unowned Gtk.MenuButton sort_btn;
        [GtkChild]
        private unowned Gtk.ToggleButton search_btn;
        [GtkChild]
        private unowned Gtk.SearchBar search_bar;
        [GtkChild]
        private unowned Gtk.SearchEntry search_entry;
        [GtkChild]
        private unowned Gtk.MenuButton menu_btn;
        [GtkChild]
        private unowned Gtk.Stack stack_view;

        private HashTable<string, string> _playlist_subtitles = new HashTable<string, string> (str_hash, str_equal);

        private Stack _playlist_stack = new Stack ();
        private MiniBar _mini_bar = new MiniBar ();
        private Gtk.StackSwitcher _switcher_top = new Gtk.StackSwitcher ();
        private Gtk.StackSwitcher _switcher_btm = new Gtk.StackSwitcher ();

        private Application _app;
        private MusicList _current_list;
        private MainMusicList _main_list;
        private MusicList _playlist_list;
        private MusicLibrary _library;
        private string? _library_uri = null;
        private Gdk.Paintable _loading_paintable;
        private uint _search_mode = SearchMode.ANY;
        private string _search_text = "";
        private bool _size_allocated = false;
        private uint _sort_mode = -1;
        private bool _playlists_changed = false;

        public StorePanel (Application app, Window win, Leaflet leaflet) {
            _app = app;
            _library = app.loader.library;
            margin_bottom = 6;

            var thumbnailer = app.thumbnailer;
            thumbnailer.thumbnail_loaded.connect (on_thumbnail_changed);
            thumbnailer.pango_context = get_pango_context ();
            thumbnailer.scale_factor = this.scale_factor;
            _loading_paintable = thumbnailer.create_simple_text_paintable ("...", Thumbnailer.ICON_SIZE);

            search_btn.toggled.connect (on_search_btn_toggled);
            search_bar.key_capture_widget = win.content;
            search_entry.search_changed.connect (on_search_text_changed);

            _main_list = create_main_music_list ();
            _main_list.data_store = _app.music_store;
            _app.current_list = _main_list.filter_model;
            _current_list = _main_list;
            stack_view.add_titled (_main_list, PageName.PLAYING, _("Home")).icon_name = "user-home-symbolic";

            _playlist_list = create_playlist_list ();
            _playlist_stack.add (_playlist_list, PageName.PLAYLIST);
            _playlist_stack.bind_property ("visible-child", this, "visible-child");
            stack_view.add_titled (_playlist_stack.widget, PageName.PLAYLIST, _("Playlists")).icon_name = "view-list-symbolic";

            stack_view.transition_type = Gtk.StackTransitionType.SLIDE_LEFT_RIGHT;
            stack_view.bind_property ("visible-child", this, "visible-child");

            var mini_revealer = new Gtk.Revealer ();
            mini_revealer.child = _mini_bar;
            mini_revealer.transition_type = Gtk.RevealerTransitionType.SLIDE_UP;
            _mini_bar.activated.connect (leaflet.push);
            append (mini_revealer);
            leaflet.bind_property ("folded", mini_revealer, "reveal-child", BindingFlags.SYNC_CREATE);
            leaflet.bind_property ("folded", header_bar, "show-title-buttons");

            var top_revealer = new NarrowBar ();
            top_revealer.child = _switcher_top;
            _switcher_top.stack = stack_view;
            fix_switcher_style (_switcher_top);
            attach_switcher_clicks (_switcher_top);
            header_bar.pack_end (top_revealer);

            var btm_revealer = new Gtk.Revealer ();
            btm_revealer.child = _switcher_btm;
            btm_revealer.transition_type = Gtk.RevealerTransitionType.SLIDE_UP;
            append (btm_revealer);
            top_revealer.bind_property ("reveal", btm_revealer, "reveal-child", BindingFlags.INVERT_BOOLEAN);

            _switcher_btm.margin_top = 2;
            _switcher_btm.margin_start = 6;
            _switcher_btm.margin_end = 6;
            _switcher_btm.stack = stack_view;
            fix_switcher_style (_switcher_btm);
            attach_switcher_clicks (_switcher_btm);

            app.known_playlists_changed.connect (on_known_playlists_changed);
            app.music_changed.connect (on_music_changed);
            app.music_library_changed.connect (on_music_library_changed);
            app.playlist_added.connect (on_playlist_added);
            app.thumbnail_changed.connect (on_thumbnail_changed);

            var popover = menu_btn.popover as Gtk.PopoverMenu;
            if (popover != null) {
                var row = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 16);
                var title_lbl = new Gtk.Label.with_mnemonic (_("_Multiple Select"));
                title_lbl.halign = Gtk.Align.START;
                title_lbl.hexpand = true;
                var accel_lbl = new Gtk.Label ("Ctrl+Click");
                accel_lbl.halign = Gtk.Align.END;
                accel_lbl.add_css_class ("dim-label");
                accel_lbl.add_css_class ("accelerator");
                row.append (title_lbl);
                row.append (accel_lbl);

                var select_btn = new Gtk.Button ();
                select_btn.add_css_class ("flat");
                select_btn.add_css_class ("menu-item-btn");
                select_btn.child = row;
                select_btn.action_name = ACTION_WIN + ACTION_SELECT;
                select_btn.clicked.connect (() => ((!)popover).popdown ());
                ((!)popover).add_child (select_btn, "multiple_select");
            }

            var settings = app.settings;
            settings.bind ("sort-mode", this, "sort-mode", SettingsBindFlags.DEFAULT);
            _library_uri = settings.get_string ("library-uri");
            initialize_library_page ();
        }

        public MusicList current_list {
            get {
                return _current_list;
            }
        }

        private void reset_playlist_focus_memory () {
            foreach (var child in _playlist_stack.get_children ()) {
                if (child is MusicList && child != _playlist_list)
                    ((MusicList) child).reset_focus_for_next_open ();
            }
        }

        public void toggle_home_playlists () {
            var showing_home = stack_view.visible_child == _main_list;
            if (showing_home) {
                stack_view.visible_child = _playlist_stack.widget;
                run_idle_once (() => {
                    var list = _playlist_stack.visible_child as MusicList;
                    if (list == null)
                        return;
                    var active_list = (! )list;
                    if (active_list == _playlist_list) {
                        reset_playlist_focus_memory ();
                        active_list.focus_remembered ();
                        return;
                    }
                    var target = active_list.music_node as Playlist;
                    var playing_this = _app.player.playing
                        && target != null
                        && _playing_playlist_uri != null
                        && strcmp (((! )target).list_uri, (!)_playing_playlist_uri) == 0;
                    active_list.focus_on_open (playing_this);
                });
            } else {
                var playing_from_playlist = _app.player.playing
                    && _playing_playlist_uri != null
                    && ((!)_playing_playlist_uri).length > 0;
                stack_view.visible_child = _main_list;
                run_idle_once (() => {
                    if (!playing_from_playlist && _main_list.focus_current ())
                        return;
                    _main_list.focus_remembered ();
                });
            }
        }

        public bool activate_focused () {
            if (stack_view.visible_child == _main_list)
                return _main_list.activate_focused ();
            var list = _playlist_stack.visible_child as MusicList;
            return list?.activate_focused () ?? false;
        }

        public bool handle_focus_arrow (uint keyval) {
            if (stack_view.visible_child == _main_list)
                return _main_list.handle_focus_arrow (keyval);
            var list = _playlist_stack.visible_child as MusicList;
            return list?.handle_focus_arrow (keyval) ?? false;
        }

        public void leave_playlist_page () {
            if (stack_view.visible_child != _playlist_stack.widget)
                return;
            if (_playlist_stack.visible_child != _playlist_list)
                open_playlists_list ();
        }


        public bool modified {
            get {
                return _current_list.modified;
            }
            set {
                indicator.visible = _current_list.modified;
            }
        }

        public uint sort_mode {
            get {
                return _sort_mode;
            }
            set {
                var mode = normalize_sort_mode (value);
                _sort_mode = mode;
                sort_btn.set_icon_name (mode == SortMode.ARTIST
                    ? "system-users-symbolic"
                    : "folder-music-symbolic");
            }
        }

        public Gtk.Widget visible_child {
            set {
                if (_size_allocated) {
                    update_visible_stack ();
                }
                save_if_modified (true);

                if (value == stack_view.visible_child) {
                    var stack = get_current_stack ();
                    if (stack != null)
                        value = ((!)stack).visible_child;
                }
                if (value is MusicList) {
                    var list = _current_list = (MusicList) value;
                    indicator.visible = _current_list.modified;
                    sort_btn.visible = _current_list == _main_list;
                    _search_mode = SearchMode.ANY;
                    on_search_btn_toggled ();

                    var scroll = !_overlayed_lists.remove (list);
                    set_to_current_music (scroll);
                }
                save_current_page ();
            }
        }

        public void first_allocated () {
            // Delay set model after the window size allocated to avoid showing slowly
            _size_allocated = true;
        }

        public void refresh_music (Music music) {
            _main_list.refresh_item (music);
            foreach (var child in _playlist_stack.get_children ()) {
                if (child is MusicList)
                    ((MusicList) child).refresh_item (music);
            }
            if (music == _app.current_music)
                on_music_changed (music);
        }

        public void remove_from_list (Music music) {
            uint position = -1;
            if (_current_list.data_store.find (music, out position)) {
                _current_list.data_store.remove (position);
                _current_list.modified = true;
                _current_list.auto_save_if_existing_playlist ();
            }
        }

        public bool save_if_modified (bool prompt = true, VoidFunc? done = null) {
            if (_current_list != _main_list) {
                _main_list.save_if_modified.begin (false, (obj, res) => _main_list.save_if_modified.end (res));
            }
            var list = _current_list;
            if (list.modified || list.is_new_playlist) {
                list.save_if_modified.begin (prompt, (obj, res) => {
                    var ret = list.save_if_modified.end (res);
                    if (ret == Result.OK) {
                        list.modified = false;
                        if (list != _current_list && !list.is_new_playlist
                                && list.music_node is Playlist
                                && ((Playlist) list.music_node).list_uri.length == 0
                                && _playlist_stack.visible_child == list) {
                            pop_page_without_animation (_playlist_stack);
                        }
                        if (done != null)
                            ((!)done) ();
                    }
                });
                return true;
            }
            return false;
        }

        public void set_mini_cover (Gdk.Paintable? cover) {
            _mini_bar.cover = cover;
        }

        public void size_to_change (int width, int height) {
        }

        public void start_search (string text, uint mode = SearchMode.ANY) {
            if (!_current_list.playable) {
                stack_view.visible_child = _main_list;
            }

#if GTK_4_10
            var delay = search_entry.search_delay;
            search_entry.search_delay = 0;
            run_idle_once (() => search_entry.search_delay = delay);
#endif
            search_entry.text = text;
            search_entry.select_region (0, -1);
            search_btn.active = true;
            _search_mode = mode;
        }


        private void bind_music_list_properties (MusicList list, bool editable = false) {
            _app.settings.bind ("compact-playlist", list, "compact-list", SettingsBindFlags.DEFAULT);
            _app.settings.bind ("single-click-activate", list, "single-click-activate", SettingsBindFlags.DEFAULT);
            if (editable)
                list.bind_property ("modified", this, "modified");
        }

        private MusicList create_music_list (Playlist playlist) {
            var list = new MusicList (_app, typeof (Music), playlist, true);
            list.item_activated.connect ((position, obj) => play_current_list ((int) position));
            list.item_binded.connect ((item) => {
                var entry = (MusicEntry) item.child;
                var music = (Music) item.item;
                entry.paintable = _loading_paintable;
                entry.set_titles (music);
            });
            bind_music_list_properties (list, true);
            return list;
        }

        private MainMusicList create_main_music_list () {
            var list = new MainMusicList (_app);
            list.item_activated.connect ((position, obj) => play_current_list ((int) position));
            list.item_binded.connect ((item) => {
                var entry = (MusicEntry) item.child;
                var music = (Music) item.item;
                entry.paintable = _loading_paintable;
                entry.set_titles (music);
            });
            bind_music_list_properties (list, true);
            return list;
        }

        private MusicList create_playlist_list () {
            var list = new MusicList (_app, typeof (Playlist));
            list.item_activated.connect ((position, obj) => {
                if (obj is Playlist)
                    create_stack_page ((Playlist) obj);
            });
            list.item_binded.connect ((item) => {
                var cell = (MusicWidget) item.child;
                var playlist = (Playlist) item.item;
                cell.music = playlist;
                cell.paintable = _loading_paintable;
                cell.title = playlist.title;
                cell.subtitle = ((string?) _playlist_subtitles.lookup (playlist.list_uri)) ?? "";
            });
            list.playlists_reordered.connect (save_playlist_order_from_store);
            bind_music_list_properties (list);
            return list;
        }

        private void refresh_playlist_subtitles () {
            var store = _playlist_list.data_store;
            var count = store.get_n_items ();
            var uris = new string[count];
            var titles = new HashTable<string, string> (str_hash, str_equal);
            for (uint i = 0; i < count; i++) {
                var p = (Playlist) store.get_item (i);
                uris[i] = p.list_uri;
                titles[p.list_uri] = p.title;
            }
            var had_dups = _playlist_subtitles.length > 0;
            _playlist_subtitles = build_duplicate_playlist_subtitles (uris, titles);
            if (had_dups || _playlist_subtitles.length > 0) {
                _playlist_list.create_factory ();
            }
        }

        private Gtk.Box create_title_bar (string title, string? icon_name = null, Playlist? plist = null, MusicList? list = null, out Gtk.Label? title_label = null) {
            var label = new Gtk.Label (title);
            label.ellipsize = Pango.EllipsizeMode.MIDDLE;
            title_label = label;
            var icon = new Gtk.Image.from_icon_name (icon_name);
            var box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
            box.halign = Gtk.Align.CENTER;
            box.hexpand = true;
            box.append (icon);
            box.append (label);
            if (plist != null && list != null) {
                var playlist = (!)plist;
                var mlist = (!)list;
                var entry = new Gtk.Entry ();
                entry.max_width_chars = 1024;
                entry.text = title;
                entry.visible = false;
                entry.activate.connect (() => {
                    entry.visible = false;
                    label.visible = true;
                    var text = entry.text.strip ();
                    if (text.length == 0)
                        return;
                    if (playlist.list_uri.length > 0) {
                        if (text != playlist.title) {
                            _app.rename_playlist_async.begin (playlist, text, (obj, res) => {
                                var ret = _app.rename_playlist_async.end (res);
                                if (ret)
                                    label.label = playlist.title;
                            });
                        }
                    } else {
                        // New playlist: the typed name becomes the suggested file
                        // name and the save dialog lets the user pick a folder.
                        mlist.pending_save_name = text;
                        mlist.save_if_modified.begin (false, (obj, res) => {
                            var ret = mlist.save_if_modified.end (res);
                            if (ret != Result.OK)
                                label.label = playlist.title;
                        });
                    }
                });
                var event = new Gtk.EventControllerKey ();
                event.key_pressed.connect ((keyval, keycode, state) => {
                    if (keyval == Gdk.Key.Escape) {
                        entry.visible = false;
                        label.visible = true;
                        return true;
                    }
                    return false;
                });
                entry.add_controller (event);
                make_widget_clickable (label).released.connect (() => {
                    entry.text = label.label;
                    entry.visible = true;
                    entry.grab_focus ();
                    entry.select_region (0, -1);
                    label.visible = false;
                });
                box.append (entry);
            }

            var header = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            header.hexpand = true;
            header.add_css_class ("flat");
            header.add_css_class ("toolbar");
            header.append (box);
            return header;
        }

        private GenericSet<unowned MusicList> _overlayed_lists = new GenericSet<unowned MusicList> (direct_hash, direct_equal);

        private void create_stack_page (Playlist playlist, bool is_new = false) {
            if (playlist.list_uri.length > 0) {
                _app.remember_playlist (playlist.list_uri);
            }
            var mlist = create_music_list (playlist);
            if (is_new) {
                mlist.is_new_playlist = true;
                mlist.modified = true;
            }
            mlist.update_store ();

            Gtk.Label? title_label = null;
            var header = create_title_bar (playlist.title, "x-office-document-symbolic", playlist, mlist, out title_label);
            if (is_new && title_label != null) {
                var lbl = (!)title_label;
                mlist.playlist_saved.connect ((saved_pls) => {
                    lbl.label = saved_pls.title;
                });
            }
            mlist.prepend (header);

            var back_btn = new Gtk.Button.from_icon_name ("go-previous-symbolic");
            back_btn.tooltip_text = _("Back");
            back_btn.clicked.connect (() => open_playlists_list ());
            header.prepend (back_btn);

            if (playlist.list_uri.length > 0) {
                var menu = create_menu_for_playlist (playlist);
                menu.remove (0); // Play
                if (menu.get_n_items () > 0) {
                    var split_btn = new Adw.SplitButton ();
                    split_btn.icon_name = "media-playback-start-symbolic";
                    split_btn.tooltip_text = _("Play");
                    split_btn.clicked.connect (() => open_page (build_library_uri (playlist), true));
                    split_btn.menu_model = menu;
                    header.append (split_btn);
                } else {
                    var play_btn = new Gtk.Button.from_icon_name ("media-playback-start-symbolic");
                    play_btn.tooltip_text = _("Play");
                    play_btn.clicked.connect (() => open_page (build_library_uri (playlist), true));
                    header.append (play_btn);
                }
            }

            if (_playlist_stack.animate_transitions && _playlist_stack.visible_child == _current_list)
                _overlayed_lists.add (_current_list);
            var page_name = is_new ? "__new_playlist__" : playlist.list_uri;
            _playlist_stack.add (mlist, page_name);
        }

        private Stack? get_current_stack () {
            return stack_view.visible_child == _playlist_stack.widget ? _playlist_stack : (Stack?) null;
        }

        private void initialize_library_page () {
            if (_library_uri != null) {
                open_page ((!)_library_uri);
                if (!_library.empty) {
                    _library_uri = null;
                    if (_current_list.playable) {
                        var pls = _current_list.music_node as Playlist;
                        _playlist_uri_of_list = pls?.list_uri;
                        if (pls != null && ((!)pls).list_uri.length > 0) {
                            _playing_playlist_uri = ((!)pls).list_uri;
                            _app.current_list = _current_list.filter_model;
                        }
                    }
                    set_to_current_music ();
                }
            }
        }

        private void save_current_page () {
            if (_current_list.is_new_playlist)
                return;
            var paths = new GenericArray<string> (4);
            var stack = get_current_stack ();
            if (stack != null) {
                ((!)stack).get_visible_names (paths);
            } else {
                paths.add (stack_view.get_visible_child_name () ?? "");
            }
            var uri = build_library_uri_from_sa (paths.data);
            _app.settings.set_string ("library-uri", uri);
            _playlist_uri_of_list = (_current_list.music_node as Playlist)?.list_uri;
        }

        public bool open_page (string uri, bool play_now = false) {
            string? pl = null, page = null;
            if (parse_library_uri (uri, out pl, out page)) {
                var target_page = (strcmp (page, PageName.PLAYLIST) == 0) ? PageName.PLAYLIST : PageName.PLAYING;
                stack_view.transition_type = Gtk.StackTransitionType.NONE;
                stack_view.visible_child_name = target_page;
                stack_view.transition_type = Gtk.StackTransitionType.SLIDE_LEFT_RIGHT;
                var stk = get_current_stack ();
                if (stk != null) {
                    var stack = (!)stk;
                    stack.animate_transitions = false;
                    Playlist? playlist = null;
                    if (pl != null) {
                        playlist = _library.get_playlist ((!)pl);
                        if (playlist != null)
                            _app.remember_playlist ((!)pl);
                    }
                    var created = false;
                    if (playlist != null) {
                        var existing = stack.get_child_by_name (((!)playlist).list_uri);
                        if (existing == null) {
                            if ((stack.visible_child as MusicList)?.playable ?? false)
                                stack.pop ();
                            create_stack_page ((!)playlist);
                            created = true;
                        } else if (stack.visible_child != existing) {
                            stack.visible_child = (!)existing;
                        }
                    }
                    stack.animate_transitions = true;
                    if (playlist != null) {
                        _library_uri = null;
                        var target_list = stack.get_child_by_name (((!)playlist).list_uri) as MusicList;
                        if (target_list != null && _current_list != target_list) {
                            this.visible_child = (!)target_list;
                        }
                        if (target_list != null) {
                            var target = (! )target_list;
                            var target_playlist = target.music_node as Playlist;
                            var playing_this = _app.player.playing
                                && target_playlist != null
                                && _playing_playlist_uri != null
                                && strcmp (((! )target_playlist).list_uri, (!)_playing_playlist_uri) == 0;
                            run_idle_once (() => target.focus_on_open (playing_this));
                        }
                        if (!created && _current_list.data_store.get_n_items () == 0) {
                            ((!)playlist).overwrite_to (_current_list.data_store);
                        }
                        if (play_now) {
                            play_current_list ();
                        }
                    }
                    return true;
                }
            }
            return false;
        }

        public void open_main_library () {
            if (stack_view.visible_child != _main_list)
                stack_view.visible_child = _main_list;
            else
                set_to_current_music ();
        }

        public void open_playing_page () {
            var new_list = _playlist_stack.get_child_by_name ("__new_playlist__") as MusicList;
            if (new_list != null && ((!)new_list).is_new_playlist
                    && ((!)new_list).filter_model == _app.current_list) {
                stack_view.visible_child = _playlist_stack.widget;
                if (_playlist_stack.visible_child != (!)new_list) {
                    _playlist_stack.visible_child = (!)new_list;
                }
                run_idle_once (() => set_to_current_music (true));
                return;
            }
            if (_playing_playlist_uri != null && ((!)_playing_playlist_uri).length > 0) {
                var uri = (!) _playing_playlist_uri;
                var playlist = _library.get_playlist (uri)
                    ?? _library.get_playlist (canonicalize_playlist_uri (uri));
                if (playlist != null) {
                    var target_uri = build_library_uri ((!)playlist);
                    if (strcmp ((_current_list.music_node as Playlist)?.list_uri, ((!)playlist).list_uri) == 0
                            && stack_view.visible_child == _playlist_stack.widget) {
                        set_to_current_music (true);
                    } else if (_current_list.is_new_playlist || _current_list.modified) {
                        save_if_modified (true, () => {
                            open_page (target_uri, false);
                            run_idle_once (() => set_to_current_music (true));
                        });
                    } else {
                        open_page (target_uri, false);
                        run_idle_once (() => set_to_current_music (true));
                    }
                    return;
                }
            }
            open_main_library ();
        }

        public void open_new_playlist () {
            if (_current_list.is_new_playlist) {
                stack_view.visible_child = _playlist_stack.widget;
                return;
            }
            if (_current_list.modified) {
                save_if_modified (true, open_new_playlist);
                return;
            }
            stack_view.visible_child = _playlist_stack.widget;
            while (_playlist_stack.visible_child != _playlist_list) {
                pop_page_without_animation (_playlist_stack);
            }
            var playlist = new Playlist ("NEW PLAYLIST", "");
            create_stack_page (playlist, true);
        }

        public void open_external_tracks (GenericArray<Music> items, bool play_now = true) {
            if (items.length == 0)
                return;

            _library_uri = null;
            var existing = _playlist_stack.get_child_by_name ("__new_playlist__") as MusicList;
            var new_list = (existing != null && ((!)existing).is_new_playlist) ? existing : (MusicList?) null;

            stack_view.transition_type = Gtk.StackTransitionType.NONE;
            stack_view.visible_child = _playlist_stack.widget;
            stack_view.transition_type = Gtk.StackTransitionType.SLIDE_LEFT_RIGHT;

            if (new_list == null) {
                while (_playlist_stack.visible_child != _playlist_list) {
                    pop_page_without_animation (_playlist_stack);
                }
                var playlist = new Playlist ("NEW PLAYLIST", "");
                create_stack_page (playlist, true);
                new_list = _playlist_stack.visible_child as MusicList;
            } else if (_playlist_stack.visible_child != (!)new_list) {
                _playlist_stack.visible_child = (!)new_list;
            }

            if (new_list != null) {
                var target = (!)new_list;
                _current_list = target;
                uint position = -1;
                merge_items_to_store (target.data_store, items, ref position);
                target.modified = true;
                if (play_now) {
                    play_current_list ((int) position);
                }
            }
        }

        public void open_playlists_list () {
            reset_playlist_focus_memory ();
            if (_current_list.is_new_playlist || _current_list.modified) {
                save_if_modified (true, () => {
                    while (_playlist_stack.visible_child != _playlist_list) {
                        _playlist_stack.pop ();
                    }
                    if (stack_view.visible_child != _playlist_stack.widget) {
                        stack_view.visible_child = _playlist_stack.widget;
                    }
                    run_idle_once (() => _playlist_list.focus_remembered ());
                });
                return;
            }
            while (_playlist_stack.visible_child != _playlist_list) {
                _playlist_stack.pop ();
            }
            if (stack_view.visible_child != _playlist_stack.widget) {
                stack_view.visible_child = _playlist_stack.widget;
            }
            run_idle_once (() => _playlist_list.focus_remembered ());
        }

        private void attach_switcher_clicks (Gtk.StackSwitcher switcher) {
            var playlist_btn = switcher.get_last_child ();
            if (playlist_btn != null) {
                var gesture = new Gtk.GestureClick ();
                gesture.button = Gdk.BUTTON_PRIMARY;
                gesture.propagation_phase = Gtk.PropagationPhase.CAPTURE;
                gesture.pressed.connect ((n_press, x, y) => {
                    open_playlists_list ();
                });
                ((!)playlist_btn).add_controller (gesture);
            }
        }

        private void on_music_changed (Music? music) {
            if (_current_list.playable) {
                _current_list.current_node = music;
            } else if (_current_list.item_type == typeof (Playlist)) {
                if (_playlist_uri_of_list != null)
                    _current_list.current_node = _library.get_playlist ((!)_playlist_uri_of_list);
            }
            _mini_bar.title = music?.title ?? "";

            var scroll = _current_list.dropping_item == -1 && !_current_list.multi_selection;
            _current_list.set_to_current_item (scroll);
        }

        private void on_music_library_changed (bool external) {
            if (external) {
                _playlists_changed = true;
                if (_size_allocated) {
                    update_visible_stack ();
                    initialize_library_page ();
                }
            }
        }

        private void on_known_playlists_changed () {
            update_stack_pages (_playlist_stack);
            refresh_playlist_store ();
        }

        private void refresh_playlist_store () {
            var order = get_playlist_order (_app.settings);
            _library.overwrite_playlists_to (_playlist_list.data_store, order);
            sync_playlist_order_from_store ();
            refresh_playlist_subtitles ();
            var text = _("No playlist found in %s").printf (get_display_name (_app.music_folder));
            _playlist_list.set_empty_text (text);
        }

        private string[] get_store_playlist_uris () {
            var store = _playlist_list.data_store;
            var count = store.get_n_items ();
            var uris = new string[count];
            for (uint i = 0; i < count; i++) {
                uris[i] = ((Playlist) store.get_item (i)).list_uri;
            }
            return uris;
        }

        // After a drag the store order is authoritative: use set_playlist_order()
        // here, not sync_playlist_order(), which preserves the previous order.
        private void save_playlist_order_from_store () {
            var uris = get_store_playlist_uris ();
            set_playlist_order (_app.settings, uris);
        }

        private void sync_playlist_order_from_store () {
            var uris = get_store_playlist_uris ();
            sync_playlist_order (_app.settings, uris);
        }

        private void on_playlist_added (Playlist playlist) {
            // Update every open page for this playlist, not only the visible
            // one: a page opened earlier would otherwise keep a stale store
            // until the user leaves and reopens it.
            foreach (var child in _playlist_stack.get_children ()) {
                if (child is MusicList) {
                    var list = (MusicList) child;
                    var node = list.music_node as Playlist;
                    if (node != null && strcmp (((! )node).list_uri, playlist.list_uri) == 0) {
                        playlist.overwrite_to (list.data_store);
                        list.modified = false;
                    }
                }
            }

            refresh_playlist_store ();
        }

        private void on_search_btn_toggled () {
            if (search_btn.active) {
                search_entry.grab_focus ();
            }
            on_search_text_changed ();
        }

        public bool close_search () {
            if (!search_btn.active)
                return false;
            search_entry.text = "";
            search_btn.active = false;
            on_search_text_changed ();
            // Bring the playing track back into view and restore the focus
            // ring after the search filter has been removed.
            _current_list.focus_current ();
            return true;
        }

        private bool on_search_match (Object obj) {
            unowned var music = (Music) obj;
            unowned var text = _search_text;
            switch (_search_mode) {
                case SearchMode.ALBUM:
                    return text.match_string (music.album, true);
                case SearchMode.ARTIST:
                    return text.match_string (music.artist, true)
                        || text.match_string (music.album_artist, true);
                case SearchMode.TITLE:
                    return text.match_string (music.title, true);
                default:
                    return text.match_string (music.album, true)
                        || text.match_string (music.album_artist, true)
                        || text.match_string (music.artist, true)
                        || text.match_string (music.title, true);
            }
        }

        private void on_search_text_changed () {
            _search_text = search_entry.text;
            parse_search_mode (ref _search_text, ref _search_mode);

            var model = _current_list.filter_model;
            if (search_btn.active && model.get_filter () == null) {
                model.set_filter (new Gtk.CustomFilter (on_search_match));
            } else if (!search_btn.active && model.get_filter () != null) {
                model.set_filter (null);
            }
            model.get_filter ()?.changed (Gtk.FilterChange.DIFFERENT);
        }

        private void on_thumbnail_changed (Music music, Gdk.Paintable paintable) {
            _main_list.update_item_cover (music, paintable);
            foreach (var child in _playlist_stack.get_children ()) {
                if (child is MusicList)
                    ((MusicList) child).update_item_cover (music, paintable);
            }
        }

        private string? _playlist_uri_of_list = null;
        private string? _playing_playlist_uri = null;

        private void play_current_list (int index = 0) {
            if (_current_list.playable) {
                if (_app.current_list != _current_list.filter_model) {
                    _app.current_list = _current_list.filter_model;
                }
                _app.current_item = index;
            }
            if (!_app.player.playing) {
                _app.player.play ();
            }

            _playlist_uri_of_list = (_current_list.music_node as Playlist)?.list_uri;
            _playing_playlist_uri = (_current_list == _main_list) ? (string?) null : _playlist_uri_of_list;
        }

        private void pop_page_without_animation (Stack stack) {
            var animate = stack.animate_transitions;
            stack.animate_transitions = false;
            stack.pop ();
            stack.animate_transitions = animate;
        }

        private void set_to_current_music (bool scroll = true) {
            on_music_changed (_app.current_music);
            _current_list.set_to_current_item (scroll);
        }

        private void update_stack_pages (Stack stack) {
            var children = stack.get_children ();
            for (var i = children.length - 1; i >= 0; i--) {
                var mlist = (MusicList) children[i];
                var node = mlist.music_node;
                if (node is Playlist) {
                    if (mlist.is_new_playlist)
                        continue;
                    var plist = (Playlist) node;
                    mlist.update_store ();
                    if (plist.list_uri.length > 0 && _library.get_playlist (plist.list_uri) == null)
                        pop_page_without_animation (stack);
                }
            }
        }

        private void update_visible_stack () {
            if (stack_view.visible_child == _playlist_stack.widget && _playlists_changed) {
                _playlists_changed = false;
                update_stack_pages (_playlist_stack);
                refresh_playlist_store ();
            }
        }
    }

    public void fix_switcher_style (Gtk.StackSwitcher switcher) {
        var layout = switcher.get_layout_manager () as Gtk.BoxLayout;
        layout?.set_spacing (4);
        switcher.remove_css_class ("linked");
        for (var child = switcher.get_first_child (); child != null; child = child?.get_next_sibling ()) {
            child?.add_css_class ("flat");
            ((!)child).width_request = 48;
        }
    }

    public void parse_search_mode (ref string text, ref uint mode) {
        if (text.ascii_ncasecmp ("album:", 6) == 0) {
            mode = SearchMode.ALBUM;
            text = text.substring (6);
        } else if (text.ascii_ncasecmp ("artist:", 7) == 0) {
            mode = SearchMode.ARTIST;
            text = text.substring (7);
        } else if (text.ascii_ncasecmp ("title:", 6) == 0) {
            mode = SearchMode.TITLE;
            text = text.substring (6);
        }
    }
}
