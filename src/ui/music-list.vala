namespace G4 {

    public enum Result {
        CANCEL = -1,
        FAILED = 0,
        OK = 1
    }

    public class PlaylistDrag : Object {
        public Playlist playlist;
        public PlaylistDrag (Playlist playlist) {
            this.playlist = playlist;
        }
    }

    public class MusicList : Gtk.Box {
        protected Application _app;
        private HashTable<Music, Gtk.ListItem> _binding_items = new HashTable<Music, Gtk.ListItem> (direct_hash, direct_equal);
        private bool _compact_list = false;
        private Music? _current_node = null;
        private ListStore _data_store = new ListStore (typeof (Music));
        private bool _editable = false;
        private Gtk.FilterListModel _filter_model = new Gtk.FilterListModel (null, null);
        private bool _grid_mode = false;
        private Gtk.GridView _grid_view = new Gtk.GridView (null, null);
        private int _image_size = Thumbnailer.ICON_SIZE;
        private Type _item_type = typeof (Music);
        private bool _playlist_reorder = false;
        protected bool _modified = false;
        private Music? _music_node = null;
        private Gtk.ScrolledWindow _scroll_view = new Gtk.ScrolledWindow ();
        private bool _selectable = false;
        private bool _single_click_activate = true;
        private Gtk.MultiSelection _selection;
        private Thumbnailer _thmbnailer;

        private uint _columns = 0;
        private bool _music_lost_connected = false;
        private Graphene.Size _cell_size = Graphene.Size ();
        private int _scrolling_item = -1;
        private bool _focus_hidden = false;
        private int _remembered_focus = 0;
        private bool _reset_focus_on_open = false;
        private Gtk.Widget? _focus_widget = null;
        private uint _focus_hide_timeout = 0;

        public signal void item_activated (uint position, Object? obj);
        public signal void item_binded (Gtk.ListItem item);
        public signal void item_created (Gtk.ListItem item);
        public signal void item_unbinded (Gtk.ListItem item);
        public signal void playlist_saved (Playlist playlist);
        public signal void playlists_reordered ();

        public MusicList (Application app, Type item_type = typeof (Music), Music? node = null, bool editable = false, bool selectable = true) {
            orientation = Gtk.Orientation.VERTICAL;
            hexpand = true;

            _app = app;
            _editable = editable;
            _filter_model.model = _data_store;
            _item_type = item_type;
            _playlist_reorder = item_type == typeof (Playlist);
            _grid_mode = item_type == typeof (Playlist);
            _image_size = _grid_mode ? Thumbnailer.GRID_SIZE : Thumbnailer.ICON_SIZE;
            _music_node = node;
            _selectable = selectable;
            _thmbnailer = app.thumbnailer;

            _grid_view.max_columns = 5;
            _grid_view.margin_start = 6;
            _grid_view.margin_end = 6;
            _grid_view.model = _selection = new Gtk.MultiSelection (_filter_model);
            var click = new Gtk.GestureClick ();
            click.button = Gdk.BUTTON_PRIMARY;
            click.pressed.connect (() => _focus_hidden = false);
            _grid_view.add_controller (click);
            _grid_view.activate.connect ((position) => item_activated (position, _filter_model.get_item (position)));
            _grid_view.add_css_class ("navigation-sidebar");
            _selection.selection_changed.connect (on_selection_changed);
            create_factory ();
            update_grid_view ();

            _scroll_view.child = _grid_view;
            _scroll_view.hscrollbar_policy = Gtk.PolicyType.NEVER;
            _scroll_view.vscrollbar_policy = Gtk.PolicyType.AUTOMATIC;
            _scroll_view.propagate_natural_height = true;
            _scroll_view.vexpand = true;
            append (_scroll_view);

            if (editable && node is Playlist) {
                create_drop_target (_grid_view);
                setup_empty_area_menu (_("Add _Files…"), ACTION_WIN + ACTION_ADD_FILES, null, null, true);
                app.loader.music_lost.connect (on_music_lost);
                _music_lost_connected = true;
            } else if (item_type == typeof (Playlist)) {
                create_playlist_drop_target (_grid_view);
                setup_empty_area_menu (_("_New Playlist"), ACTION_APP + ACTION_NEW_PLAYLIST,
                    _("_Open Playlist File…"), ACTION_APP + ACTION_OPEN_PLAYLIST_FILE);
            }

            if (selectable) {
                var key_controller = new Gtk.EventControllerKey ();
                key_controller.propagation_phase = Gtk.PropagationPhase.CAPTURE;
                key_controller.key_pressed.connect (on_key_pressed);
                this.add_controller (key_controller);
            }
        }

        public bool compact_list {
            get {
                return _compact_list;
            }
            set {
                if (_compact_list != value) {
                    _compact_list = value;
                    create_factory ();
                }
            }
        }

        public Music? current_node {
            set {
                var cur = get_binding_widget (_current_node);
                if (cur != null)
                    ((!)cur).playing.visible = false;
                _current_node = value;
                var widget = get_binding_widget (value);
                if (widget != null)
                    ((!)widget).playing.visible = true;
            }
        }

        public ListStore data_store {
            get {
                return _data_store;
            }
            set {
                _data_store = value;
                _filter_model.model = value;
            }
        }

        public int dropping_item {
            get {
                return _dropping_item;
            }
            set {
                if (_dropping_item != value) {
                    _dropping_item = value;
                    queue_draw ();
                }
            }
        }

        public Gtk.FilterListModel filter_model {
            get {
                return _filter_model;
            }
        }

        public Type item_type {
            get {
                return _item_type;
            }
        }

        public bool is_new_playlist { get; set; default = false; }
        public string? pending_save_name = null;

        public bool modified {
            get {
                return _modified;
            }
            set {
                _modified = value;
            }
        }

        protected bool _prompt_to_save = true;
        private GenericArray<Gtk.Button> _action_buttons = new GenericArray<Gtk.Button> (4);
        private Gtk.Widget? _header_bar_hided = null;
        private Gtk.Revealer? _header_revealer = null;
        private Gtk.Label? _header_title = null;
        private bool _multi_selection = false;
        private int _selection_anchor = -1;

        public bool multi_selection {
            get {
                return _multi_selection;
            }
            set {
                if (value && _header_revealer == null) {
                    var child = get_first_child ();
                    _header_bar_hided = child != _scroll_view ? child : null;
                    var header = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
                    setup_selection_header_bar (header);
                    var revealer = new Gtk.Revealer ();
                    revealer.child = header;
                    revealer.transition_type = Gtk.RevealerTransitionType.SLIDE_DOWN;
                    revealer.insert_after (this, _header_bar_hided);
                    _header_revealer = revealer;
                }
                _header_bar_hided?.set_visible (!value);
                _header_revealer?.set_reveal_child (value);

                if (_multi_selection != value) {
                    _multi_selection = value;
                    update_grid_view ();
                    if (value) {
                        on_selection_changed (0, 0);
                    } else {
                        _selection_anchor = -1;
                        _selection.unselect_all ();
                    }
                }
            }
        }

        public Music? music_node {
            get {
                return _music_node;
            }
        }

        public bool playable {
            get {
                return _item_type == typeof (Music);
            }
        }

        public bool single_click_activate {
            get {
                return _single_click_activate;
            }
            set {
                if (_single_click_activate != value) {
                    _single_click_activate = value;
                    update_grid_view ();
                }
            }
        }

        public uint visible_count {
            get {
                return _filter_model.get_n_items ();
            }
        }

        public async void add_files_async () {
            if (!_editable || !(_music_node is Playlist))
                return;

            var parent = (root as Gtk.Window) ?? Window.get_default ();
            var initial = File.new_for_uri (_app.music_folder);
            var files = yield show_open_files_dialog (parent, initial,
                { create_audio_file_filter (), create_all_files_filter () });
            if (files.length == 0)
                return;

            var musics = new GenericArray<Music> (files.length);
            yield _app.loader.load_files_async (files, musics, false, false);
            if (musics.length == 0)
                return;

            var count = _data_store.get_n_items ();
            _data_store.splice (count, 0, (Object[]) musics.data);
            modified = true;
            auto_save_if_existing_playlist ();
        }

        public void auto_save_if_existing_playlist () {
            if (!is_new_playlist && _music_node is Playlist && ((Playlist) _music_node).list_uri.length > 0) {
                save_if_modified.begin (false, (obj, res) => save_if_modified.end (res));
            }
        }

        // Tracks removed outside this page (e.g. "Remove File to Trash" or an
        // external file deletion) must leave open playlists as well, otherwise
        // the playlist keeps showing a dead entry with a raw file name.
        private void on_music_lost (GenericSet<Music> removed) {
            var playlist = _music_node as Playlist;
            if (!_editable || playlist == null || removed.length == 0)
                return;

            // Match by URI as the playlist page may hold objects that are not
            // identical to the tag-cache instances reported by the loader.
            var lost_uris = new GenericSet<string> (str_hash, str_equal);
            removed.foreach ((music) => lost_uris.add (music.uri));
            var matches = new GenericArray<Music> (lost_uris.length);
            var count = (int) _data_store.get_n_items ();
            for (var i = 0; i < count; i++) {
                var music = (Music) _data_store.get_item ((uint) i);
                if (lost_uris.contains (music.uri))
                    matches.add (music);
            }
            if (matches.length == 0)
                return;

            remove_items_from_store (_data_store, matches);
            foreach (var music in matches) {
                ((!)playlist).remove_music (music);
            }
            ((!)playlist).set_cover_uri ();
            modified = true;
            _selection.unselect_all ();
            _selection_anchor = -1;
            on_selection_changed (0, 0);
            auto_save_if_existing_playlist ();
        }

        private async void _change_covers_async (GenericArray<Music> musics) {
            var image = yield show_open_file_dialog (Window.get_default (), null, { create_image_file_filter () });
            if (image == null)
                return;

            try {
                var updated = yield _app.change_covers_bulk_async (musics, (! )image);
                if (updated > 0)
                    Window.get_default ()?.show_toast (_("Covers updated"));
            } catch (Error e) {
                Window.get_default ()?.show_toast (e.message);
            }
        }

        private async void _random_covers_async (GenericArray<Music> musics) {
            var folder = yield show_select_folder_dialog (Window.get_default (), null);
            if (folder == null)
                return;

            try {
                var updated = yield _app.change_covers_random_folder_async (musics, (! )folder);
                if (updated > 0)
                    Window.get_default ()?.show_toast (_("Covers updated"));
            } catch (Error e) {
                Window.get_default ()?.show_toast (e.message);
            }
        }

        public void button_command (string name) {
            var playlist = create_playlist_for_selection ();
            switch (name) {
                case Button.CREATE:
                    _app.create_playlist_from_selection_async.begin (playlist, (obj, res) => {
                        if (_app.create_playlist_from_selection_async.end (res))
                            multi_selection = false;
                    });
                    break;

                case Button.ADDTO:
                    _app.show_add_playlist_dialog.begin (playlist, (obj, res) => _app.show_add_playlist_dialog.end (res));
                    break;

                case Button.ALBUM:
                case Button.ARTIST:
                    if (playlist.length > 0) {
                        var field = strcmp (name, Button.ALBUM) == 0 ? TagField.ALBUM : TagField.ARTIST;
                        var dialog = new BulkTagEditorDialog (_app, playlist.items, field);
                        dialog.present (Window.get_default ());
                    }
                    break;

                case Button.COVER:
                    if (playlist.length > 0)
                        _change_covers_async.begin (playlist.items, (obj, res) => _change_covers_async.end (res));
                    break;

                case Button.RANDOM_COVERS:
                    if (playlist.length > 0)
                        _random_covers_async.begin (playlist.items, (obj, res) => _random_covers_async.end (res));
                    break;

                case Button.UNIQUE:
                    if (_editable && _music_node is Playlist) {
                        var removed = remove_duplicate_items_from_store (_data_store);
                        if (removed > 0) {
                            modified = true;
                            _selection.unselect_all ();
                            _selection_anchor = -1;
                            on_selection_changed (0, 0);
                            auto_save_if_existing_playlist ();
                            Window.get_default ()?.show_toast (_("Removed duplicate tracks"));
                        }
                    }
                    break;

                case Button.REMOVE:
                    if (_editable && _music_node is Playlist) {
                        var removed = remove_items_from_store (_data_store, playlist.items);
                        if (removed != 0) {
                            modified = true;
                            _selection.unselect_all ();
                            _selection_anchor = -1;
                            on_selection_changed (0, 0);
                            auto_save_if_existing_playlist ();
                        }
                    }
                    break;
            }
        }

        public void create_factory () {
            var factory = new Gtk.SignalListItemFactory ();
            factory.setup.connect (on_create_item);
            factory.bind.connect (on_bind_item);
            factory.unbind.connect (on_unbind_item);
            _grid_view.factory = factory;
        }

        public Playlist get_store_as_playlist () {
            var pls = _music_node as Playlist;
            var playlist = new Playlist (pls?.title ?? "", pls?.list_uri ?? "");
            var items = playlist.items;
            var count = _data_store.get_n_items ();
            for (var i = 0; i < count; i++) {
                var music = (Music) _data_store.get_item (i);
                items.add (music);
            }
            return playlist;
        }

        private bool _saving = false;
        private bool _save_pending = false;

        public virtual async Result save_if_modified (bool prompt = true) {
            if (_saving) {
                _save_pending = true;
                return Result.CANCEL;
            }
            _saving = true;
            if (is_new_playlist && _music_node is Playlist) {
                var want_save = !prompt || yield show_alert_dialog (
                    _("New playlist is not saved. Do you want to save it?"), root as Gtk.Window);
                if (!want_save) {
                    is_new_playlist = false;
                    modified = false;
                    return finish_save (Result.OK);
                }
                var suggested = pending_save_name;
                pending_save_name = null;
                var base_name = "NEW PLAYLIST";
                if (suggested != null && ((!)suggested).strip ().length > 0)
                    base_name = sanitize_playlist_filename ((!)suggested);
                var initial = _app.get_default_playlist_dir ().get_child (@"$base_name.m3u");
                var file = yield show_save_file_dialog (root as Gtk.Window, initial, { create_playlist_file_filter () });
                if (file == null)
                    return finish_save (Result.CANCEL);

                var target_file = ensure_playlist_file_extension ((!)file);
                var playlist = get_store_as_playlist ();
                playlist.set_list_uri (canonicalize_playlist_uri (target_file.get_uri ()));
                playlist.set_title (get_file_display_name (target_file));
                var saved = yield _app.add_playlist_to_file_async (playlist, false);
                if (saved) {
                    var node_pls = (Playlist) _music_node;
                    node_pls.set_list_uri (playlist.list_uri);
                    node_pls.copy_from (playlist);
                    is_new_playlist = false;
                    modified = false;
                    playlist_saved (node_pls);
                    Window.get_default ()?.show_toast (_("Save playlist successfully"), build_library_uri (node_pls));
                    return finish_save (Result.OK);
                }
                return finish_save (Result.FAILED);
            }
            if (_modified && _music_node is Playlist) {
                var playlist = get_store_as_playlist ();
                var ret = yield _app.add_playlist_to_file_async (playlist, false);
                if (ret) {
                    modified = false;
                    var node_pls = (Playlist) _music_node;
                    node_pls.copy_from (playlist);
                }
                return finish_save (ret ? Result.OK : Result.FAILED);
            }
            return finish_save (_modified ? Result.CANCEL : Result.OK);
        }

        private Result finish_save (Result result) {
            _saving = false;
            if (_save_pending) {
                _save_pending = false;
                if (_modified || is_new_playlist) {
                    run_idle_once (() => save_if_modified.begin (false, (obj, res) => save_if_modified.end (res)));
                }
            }
            return result;
        }

        private Adw.Animation? _scroll_animation = null;

        public void scroll_to_item (int index, bool smoothly = true) {
            var adj = _scroll_view.vadjustment;
            var list_height = _grid_view.get_height ();
            var scroll_done = false;
            var item_size = Graphene.Size ();
            _columns = get_grid_view_item_size (_grid_view, ref item_size, ref _cell_size);
            if (smoothly && _columns > 0 && _cell_size.height > 0 && adj.upper - adj.lower > list_height) {
                var from = adj.value;
                var row = index / _columns;
                var max_to = double.max ((row + 1) * _cell_size.height - list_height, 0);
                var min_to = double.max (row * _cell_size.height, 0);
                var scroll_to =  from < max_to ? max_to : (from > min_to ? min_to : from);
                if ((scroll_to - from).abs () < list_height) {
                    //  Scroll smoothly
                    var target = new Adw.CallbackAnimationTarget (adj.set_value);
                    _scroll_animation?.pause ();
                    _scroll_animation = new Adw.TimedAnimation (_scroll_view, adj.value, scroll_to, 500, target);
                    _scroll_animation?.play ();
                    scroll_done = true;
                }
            }
            if (!scroll_done) {
                scroll_to_directly (index);
            }
            // Hack: sometime show only first item if no child drawed, so scroll it when first draw an item
            _scrolling_item = index;
        }

        private void ensure_item_visible (int index) {
            var adj = _scroll_view.vadjustment;
            var viewport = _grid_view.get_height ();
            var item_size = Graphene.Size ();
            var cell_size = Graphene.Size ();
            _columns = get_grid_view_item_size (_grid_view, ref item_size, ref cell_size);
            if (_columns == 0 || cell_size.height <= 0 || viewport <= 0)
                return;
            var row = index / (int) _columns;
            var top = row * cell_size.height;
            var bottom = top + cell_size.height;
            if (top < adj.value)
                adj.value = double.max (top, 0);
            else if (bottom > adj.value + viewport)
                adj.value = double.min (bottom - viewport, adj.upper - adj.page_size);
        }

        public void focus_item (int index) {
            if (visible_count == 0)
                return;
            var position = (uint) index.clamp (0, (int) visible_count - 1);
            _remembered_focus = (int) position;
            _focus_hidden = false;
            highlight_focus ((int) position);
            if (_focus_widget == null) {
                run_idle_once (() => {
                    if (_remembered_focus == (int) position)
                        highlight_focus ((int) position);
                });
            }
            scroll_to_item ((int) position, false);
            ensure_item_visible ((int) position);
            run_idle_once (() => {
                if (_remembered_focus == (int) position)
                    ensure_item_visible ((int) position);
            });
            grab_item_focus (position);
        }

        private void highlight_focus (int index) {
            if (_focus_widget != null) {
                ((! )_focus_widget).remove_css_class ("focus-item");
                _focus_widget = null;
            }
            var music = _filter_model.get_item ((uint) index) as Music;
            if (music == null)
                return;
            var item = _binding_items[(! )music];
            if (item is Gtk.ListItem) {
                var widget = ((Gtk.ListItem) item).child;
                _focus_widget = widget;
                widget.add_css_class ("focus-item");
                schedule_focus_hide ();
            }
        }

        private void schedule_focus_hide () {
            if (_focus_hide_timeout != 0)
                Source.remove (_focus_hide_timeout);
            _focus_hide_timeout = Timeout.add_seconds (5, () => {
                _focus_hide_timeout = 0;
                hide_focus ();
                return false;
            });
        }

        private void clear_focus_highlight () {
            if (_focus_widget != null) {
                ((! )_focus_widget).remove_css_class ("focus-item");
                _focus_widget = null;
            }
        }

        private void grab_item_focus (uint position) {
            var child = _grid_view.get_first_child ();
            uint index = 0;
            while (child != null) {
                if (index == position) {
                    var item_widget = (Gtk.Widget) child;
                    item_widget.grab_focus ();
                    return;
                }
                index++;
                child = ((! )child).get_next_sibling ();
            }
        }

        public void focus_first_item () {
            focus_item (0);
        }

        public void remember_focus (int index) {
            _remembered_focus = index;
            _focus_hidden = false;
            highlight_focus (index);
        }

        public bool hide_focus () {
            var had_highlight = _focus_widget != null;
            if (_focus_hide_timeout != 0) {
                Source.remove (_focus_hide_timeout);
                _focus_hide_timeout = 0;
            }
            if (visible_count == 0)
                return had_highlight;
            _focus_hidden = true;
            clear_focus_highlight ();
            return had_highlight;
        }

        public bool activate_focused () {
            if (visible_count == 0)
                return false;
            var index = _remembered_focus.clamp (0, (int) visible_count - 1);
            var obj = _filter_model.get_item ((uint) index);
            if (obj == null)
                return false;
            item_activated ((uint) index, obj);
            return true;
        }

        public bool handle_focus_arrow (uint keyval) {
            if (_focus_hidden) {
                focus_item (_remembered_focus);
                return true;
            }
            if (visible_count == 0)
                return false;

            var count = (int) visible_count;
            var index = _remembered_focus.clamp (0, count - 1);
            var item_size = Graphene.Size ();
            var cell_size = Graphene.Size ();
            var columns = (int) get_grid_view_item_size (_grid_view, ref item_size, ref cell_size);
            if (columns < 1)
                columns = 1;

            switch (keyval) {
                case Gdk.Key.Left:
                    index = int.max (index - 1, 0);
                    break;
                case Gdk.Key.Right:
                    index = int.min (index + 1, count - 1);
                    break;
                case Gdk.Key.Up:
                    index = int.max (index - columns, 0);
                    break;
                case Gdk.Key.Down:
                    index = int.min (index + columns, count - 1);
                    break;
                default:
                    return false;
            }
            focus_item (index);
            return true;
        }

        public bool focus_by_uri (string uri) {
            var count = _filter_model.get_n_items ();
            for (var i = 0; i < count; i++) {
                var music = _filter_model.get_item ((uint) i) as Music;
                if (music != null && strcmp (((! )music).uri, uri) == 0) {
                    focus_item (i);
                    return true;
                }
            }
            return false;
        }

        public bool focus_current () {
            var current = _app.current_music;
            if (!_app.player.playing || current == null)
                return false;
            return focus_by_uri (((! )current).uri);
        }

        public void focus_remembered () {
            focus_item (_remembered_focus);
        }

        public void focus_on_open (bool playing_this) {
            if (playing_this && focus_current ()) {
                _reset_focus_on_open = false;
                return;
            }
            if (_reset_focus_on_open) {
                _reset_focus_on_open = false;
                focus_first_item ();
                return;
            }
            focus_remembered ();
        }

        public void reset_focus_for_next_open () {
            if (_focus_hide_timeout != 0) {
                Source.remove (_focus_hide_timeout);
                _focus_hide_timeout = 0;
            }
            _remembered_focus = 0;
            _reset_focus_on_open = true;
            _focus_hidden = false;
            clear_focus_highlight ();
        }

        public void scroll_to_directly (uint index) {
#if GTK_4_12
            _grid_view.scroll_to (index, Gtk.ListScrollFlags.NONE, null);
#else
            _grid_view.activate_action_variant ("list.scroll-to-item", new Variant.uint32 (index));
#endif
        }

        public override void snapshot (Gtk.Snapshot snapshot) {
            if (_header_revealer?.reveal_child ?? false) {
                var child = (!)_header_revealer;
                var rect = Graphene.Rect ();
                child.compute_bounds (this, out rect);
                draw_outset_shadow (snapshot, rect);
            }

            base.snapshot (snapshot);

            var rc_scroll = Graphene.Rect ();
            if (((_editable && _music_node is Playlist) || _playlist_reorder) && _dropping_item >= 0
                    && _scroll_view.compute_bounds (this, out rc_scroll)) {
#if ADW_1_6
                var color = Adw.StyleManager.get_default ().accent_color.to_rgba ();
#elif GTK_4_10
                var color = get_color ();
#else
                var color = get_style_context ().get_color ();
#endif
                snapshot.push_clip (rc_scroll);
                if (_dropping_item < (int) visible_count) {
                    var target_music = _filter_model.get_item (_dropping_item) as Music;
                    var target_widget = get_binding_widget (target_music);
                    var rc_item = Graphene.Rect ();
                    if (target_widget != null && ((!)target_widget).compute_bounds (this, out rc_item)) {
                        var rounded = Gsk.RoundedRect ();
                        rounded.init_from_rect (rc_item, 8);
                        float[] widths = { 2, 2, 2, 2 };
                        Gdk.RGBA[] colors = { color, color, color, color };
                        snapshot.append_border (rounded, widths, colors);
                    }
                } else if (visible_count > 0) {
                    var last_music = _filter_model.get_item (visible_count - 1) as Music;
                    var last_widget = get_binding_widget (last_music);
                    var rc_last = Graphene.Rect ();
                    if (last_widget != null && ((!)last_widget).compute_bounds (this, out rc_last)) {
                        var rc_bar = Graphene.Rect ();
                        rc_bar.init (rc_last.origin.x, rc_last.origin.y + rc_last.size.height + 1, rc_last.size.width, 2);
                        snapshot.append_color (color, rc_bar);
                    }
                }
                snapshot.pop ();
            }
        }

        private Gtk.Label? _empty_label = null;

        public void set_empty_text (string? text) {
            if (_data_store.get_n_items () > 0 && _empty_label != null) {
                remove ((!)_empty_label);
                _empty_label = null;
            } else if (_data_store.get_n_items () == 0 && _empty_label == null) {
                _empty_label = new Gtk.Label (text);
                ((!)_empty_label).margin_top = 8;
                prepend ((!)_empty_label);
            }
        }

        public int set_to_current_item (bool scroll = true) {
            var item = find_item_in_model (_filter_model, _current_node);
            if (item != -1 && scroll)
                scroll_to_item (item);
            return item;
        }

        public void refresh_item (Music music) {
            var item = _binding_items[music];
            if (item is Gtk.ListItem) {
                on_unbind_item (item);
                on_bind_item (item);
            }
        }

        public void update_item_cover (Music music, Gdk.Paintable paintable) {
            var item = _binding_items[music];
            if (item is Gtk.ListItem) {
                item_unbinded (item);
                item_binded (item);
                var widget = item.child as MusicWidget;
                if (widget != null)
                    ((!)widget).paintable = paintable;
            }
        }

        public uint update_store () {
            if (_music_node is Playlist) {
                ((Playlist) _music_node).overwrite_to (_data_store);
            }
            return _data_store.get_n_items ();
        }

        private Menu? on_create_music_menu (Music? node) {
            int position = -1;
            if (_multi_selection && (position = find_item_in_model (_filter_model, node)) != -1) {
                _selection.select_item (position, false);
            }
            var sel_size = _selection.get_selection ().get_size ();
            if (sel_size > 1 || (_multi_selection && sel_size == 1)) {
                var action = ACTION_WIN + ACTION_BUTTON;
                var menu = new Menu ();
                menu.append_item (create_menu_item_for_button (Button.CREATE, _("_Create Playlist…"), action));
                menu.append_item (create_menu_item_for_button (Button.ADDTO, _("Add to _Playlist…"), action));
                if (selection_has_mp3 ()) {
                    var tag_menu = new Menu ();
                    tag_menu.append_item (create_menu_item_for_button (Button.ALBUM, _("Change Album…"), action));
                    tag_menu.append_item (create_menu_item_for_button (Button.ARTIST, _("Change Artist…"), action));
                    tag_menu.append_item (create_menu_item_for_button (Button.COVER, _("Change Cover…"), action));
                    tag_menu.append_item (create_menu_item_for_button (Button.RANDOM_COVERS, _("Random Covers from Folder…"), action));
                    menu.append_section (null, tag_menu);
                }
                if (_editable && _music_node is Playlist) {
                    menu.append (_("Add _Files…"), ACTION_WIN + ACTION_ADD_FILES);
                    var playlist_menu = new Menu ();
                    playlist_menu.append_item (create_menu_item_for_button (Button.UNIQUE, _("Only Unique Tracks"), action));
                    playlist_menu.append_item (create_menu_item_for_button (Button.REMOVE, _("_Remove from Playlist"), action));
                    menu.append_submenu (_("Playlist"), playlist_menu);
                }
                return menu;
            } else if (node is Playlist) {
                return create_menu_for_playlist ((Playlist) node);
            } else if (node is Music) {
                var music = (Music) node;
                unowned var uri = music.uri;
                var menu = create_menu_for_music (music, _app.thumbnailer.find (music) is Gdk.Texture);
                if (_editable) {
                    var section = new Menu ();
                    if (_music_node is Playlist) {
                        section.append (_("Add _Files…"), ACTION_WIN + ACTION_ADD_FILES);
                        var playlist_menu = new Menu ();
                        playlist_menu.append_item (create_menu_item_for_button (Button.UNIQUE, _("Only Unique Tracks"), ACTION_WIN + ACTION_BUTTON));
                        playlist_menu.append_item (create_menu_item_for_uri (uri, _("_Remove from Playlist"), ACTION_WIN + ACTION_REMOVE));
                        section.append_submenu (_("Playlist"), playlist_menu);
                    }
                    section.append_item (create_menu_item_for_uri (uri, _("Remove File to _Trash"), ACTION_APP + ACTION_TRASH_FILE));
                    menu.append_section (null, section);
                }
                return menu;
            }
            return null;
        }

        private void on_create_item (Object obj) {
            var child = _grid_mode ? (MusicWidget) new MusicCell () : (MusicWidget) new MusicEntry (_compact_list);
            var item = (Gtk.ListItem) obj;
            item.child = child;
            item.selectable = _multi_selection || !_single_click_activate;
            item_created (item);

            if (_selectable) {
                if (_playlist_reorder) {
                    create_drag_source (child, child.image, item);
                } else if (_editable && _music_node is Playlist) {
                    create_drag_source (child, child.image, item);
                }
                create_modifier_click_controller (child, item);
                child.create_music_menu.connect (on_create_music_menu);
                make_right_clickable (child, child.show_popover_menu);
                make_long_pressable (child, (widget, x, y) => multi_selection = true);
            }
        }

        private void on_bind_item (Object obj) {
            var item = (Gtk.ListItem) obj;
            var child = (MusicWidget) item.child;
            var music = (Music) item.item;
            child.playing.visible = music == _current_node;
            item_binded (item);
            _binding_items[music] = item;

            var paintable = _thmbnailer.find (music, _image_size);
            if (paintable != null) {
                child.paintable = paintable;
            } else {
                child.first_draw_handler = child.cover.first_draw.connect (() => {
                    child.disconnect_first_draw ();
                    load_thumbnail_async (music, child, item, 0);
                    if (_scrolling_item != -1) {
                        scroll_to_directly (_scrolling_item);
                        _scrolling_item = -1;
                    }
                });
            }
        }

        // A thumbnail load returns null when the same music is already being
        // loaded in another view. Retry shortly after the first load finishes
        // instead of leaving the row without a cover until a manual reload.
        private void load_thumbnail_async (Music music, MusicWidget child, Gtk.ListItem item, int attempt) {
            _thmbnailer.load_async.begin (music, _image_size, (obj, res) => {
                var paintable = _thmbnailer.load_async.end (res);
                if (_binding_items[music] != item || (Music) item.item != music)
                    return;
                if (paintable != null) {
                    child.paintable = (!)paintable;
                } else if (attempt < 20) {
                    run_timeout_once (250, () => load_thumbnail_async (music, child, item, attempt + 1));
                }
            });
        }

        private void on_unbind_item (Object obj) {
            var item = (Gtk.ListItem) obj;
            var child = (MusicWidget) item.child;
            child.remove_css_class ("focus-item");
            if (_focus_widget != null && _focus_widget == child)
                _focus_widget = null;
            child.paintable = null;
            child.disconnect_first_draw ();
            item_unbinded (item);
            var unbound_music = (Music) item.item;
            if (_binding_items.lookup (unbound_music) == item) {
                _binding_items.remove (unbound_music);
            }
        }

        private Gdk.ContentProvider? on_drag_prepare (Gtk.DragSource source, Gtk.Widget icon_widget, Music? music) {
            if (_playlist_reorder) {
                var playlist = music as Playlist;
                if (playlist == null)
                    return null;
                var icon_pt = Graphene.Point ();
                icon_pt.init (icon_widget.get_width () / 2f, icon_widget.get_height () / 2f);
                var icon = create_widget_paintable (icon_widget, ref icon_pt);
                source.set_icon (icon, (int) icon_pt.x, (int) icon_pt.y);
                var value = Value (typeof (PlaylistDrag));
                value.set_object (new PlaylistDrag ((!)playlist));
                return new Gdk.ContentProvider.for_value (value);
            }
            var position = find_item_in_model (_filter_model, music);
            if (position != -1)
                _selection.select_item (position, false);

            var size = _selection.get_selection ().get_size ();
            var title = size > 1 ? size.to_string () : (string) null;
            var icon_pt = Graphene.Point ();
            icon_pt.init (icon_widget.get_width () / 2f, icon_widget.get_height () / 2f);
            var icon = create_widget_paintable (icon_widget, ref icon_pt, title);
            source.set_icon (icon, (int) icon_pt.x, (int) icon_pt.y);

            var playlist = create_playlist_for_selection ();
            return create_content_provider (playlist);
        }

        private int _dropping_item = -1;

        private bool on_drop_done (Value value, double x, double y) {
            if (_editable && _music_node is Playlist && _dropping_item >= 0 && value.holds (typeof (Playlist))) {
                var playlist = (Playlist) value.get_object ();
                uint position = uint.min ((uint) _dropping_item, visible_count);
                var dst_obj = _filter_model.get_item (position);
                if (dst_obj == null || !_data_store.find ((!)dst_obj, out position)) {
                    position = _data_store.get_n_items ();
                } else if (playlist.length > 0) {
                    uint src_pos = 0;
                    if (_data_store.find (playlist.items[0], out src_pos) && position > src_pos) {
                        position++;
                    }
                }
                var changed = merge_items_to_store (_data_store, playlist.items, ref position);
                if (changed) {
                    modified = true;
                    auto_save_if_existing_playlist ();
                }
            }
            dropping_item = -1;
            return true;
        }

        private Gdk.DragAction on_drop_motion (double x, double y) {
            var picked = _grid_view.pick (x, y, Gtk.PickFlags.DEFAULT);
            MusicWidget? target_widget = null;
            if (picked != null) {
                target_widget = (picked as MusicWidget)
                    ?? (find_ancestry_with_type ((!)picked, typeof (MusicWidget)) as MusicWidget);
            }
            int index = -1;
            if (target_widget != null) {
                _binding_items.foreach ((music, item) => {
                    if (item.child == (!)target_widget) {
                        index = (int) item.position;
                    }
                });
            }
            if (index == -1) {
                var count = (int) visible_count;
                if (count > 0) {
                    var last_widget = get_binding_widget (_filter_model.get_item (count - 1) as Music);
                    var rc_last = Graphene.Rect ();
                    if (last_widget != null && ((!)last_widget).compute_bounds (_grid_view, out rc_last)
                            && y > rc_last.origin.y + rc_last.size.height) {
                        index = count;
                    }
                }
            }
            if (index != -1) {
                dropping_item = index;
            }
            return Gdk.DragAction.MOVE;
        }

        private MusicWidget? get_binding_widget (Music? music) {
            var item = music != null ? _binding_items[(!)music] : (Gtk.ListItem?) null;
            return item?.child as MusicWidget;
        }

        private static void create_modifier_click_controller (Gtk.Widget widget, Gtk.ListItem item) {
            var gesture = new Gtk.GestureClick ();
            gesture.button = Gdk.BUTTON_PRIMARY;
            // Bubble so plain clicks reach Gtk.GridView activation; modifier
            // clicks are claimed here before the grid handles selection.
            gesture.propagation_phase = Gtk.PropagationPhase.BUBBLE;
            gesture.pressed.connect ((n_press, x, y) => {
                var state = gesture.get_current_event_state ();
                var ctrl = (state & Gdk.ModifierType.CONTROL_MASK) != 0;
                var shift = (state & Gdk.ModifierType.SHIFT_MASK) != 0;
                var list = find_ancestry_with_type (widget, typeof (MusicList)) as MusicList;
                if (list != null)
                    ((! )list).remember_focus ((int) item.position);
                if (ctrl || shift) {
                    if (list != null && ((! )list).handle_modifier_click (item.position, ctrl, shift)) {
                        gesture.set_state (Gtk.EventSequenceState.CLAIMED);
                    }
                }
            });
            widget.add_controller (gesture);
        }

        private bool handle_modifier_click (uint position, bool ctrl, bool shift) {
            var total = _filter_model.get_n_items ();
            var change = compute_modifier_selection (position, total, ctrl, shift, ref _selection_anchor);
            if (change.op == SelectionOp.NONE)
                return false;

            if (!_multi_selection)
                multi_selection = true;

            switch (change.op) {
                case SelectionOp.TOGGLE:
                    if (_selection.is_selected (change.start))
                        _selection.unselect_item (change.start);
                    else
                        _selection.select_item (change.start, false);
                    break;
                case SelectionOp.RANGE_REPLACE:
                    _selection.select_range (change.start, change.count, true);
                    break;
                case SelectionOp.RANGE_ADD:
                    _selection.select_range (change.start, change.count, false);
                    break;
                default:
                    return false;
            }
            return true;
        }

        private bool on_key_pressed (uint keyval, uint keycode, Gdk.ModifierType state) {
            if (keyval == Gdk.Key.Escape && _multi_selection) {
                exit_multi_selection ();
                return true;
            }
            if ((keyval == Gdk.Key.Delete || keyval == Gdk.Key.KP_Delete)
                    && _editable && _music_node is Playlist && _multi_selection && _selection.get_selection ().get_size () > 0) {
                button_command (Button.REMOVE);
                return true;
            }
            return false;
        }

        public void cancel_multi_selection () {
            if (_multi_selection)
                exit_multi_selection ();
        }

        private void exit_multi_selection () {
            if (_modified && _prompt_to_save) {
                save_if_modified.begin (true, (obj, res) => {
                    var ret = save_if_modified.end (res);
                    if (ret != Result.FAILED) {
                        modified = false;
                        multi_selection = false;
                    }
                });
            } else {
                multi_selection = false;
            }
        }

        private static void create_drag_source (Gtk.Widget widget, Gtk.Widget icon_widget, Gtk.ListItem item) {
            //  Hack: don't use `this` directly, because it will not be destroyed when detach???
            var source = new Gtk.DragSource ();
            source.actions = Gdk.DragAction.MOVE;
            source.prepare.connect ((x, y) => {
                var list = find_ancestry_with_type (widget, typeof (MusicList));
                return (list as MusicList)?.on_drag_prepare (source, icon_widget, item.item as Music);
            });
            widget.add_controller (source);
        }

        private bool on_playlist_drop_done (Value value, double x, double y) {
            if (_playlist_reorder && _dropping_item >= 0 && value.holds (typeof (PlaylistDrag))) {
                var drag = (PlaylistDrag) value.get_object ();
                uint src_pos = 0;
                if (_data_store.find (drag.playlist, out src_pos)) {
                    uint dst_pos = 0;
                    if (_dropping_item < (int) visible_count) {
                        var target = _filter_model.get_item ((uint) _dropping_item) as Playlist;
                        if (target == null) {
                            dropping_item = -1;
                            return true;
                        }
                        if (!_data_store.find ((! )target, out dst_pos)) {
                            dropping_item = -1;
                            return true;
                        }
                    } else {
                        dst_pos = _data_store.get_n_items ();
                    }
                    var count = (int) _data_store.get_n_items ();
                    if (dst_pos >= (uint) count)
                        dst_pos = (uint) (count - 1);
                    if (move_item_in_store (_data_store, src_pos, dst_pos))
                        playlists_reordered ();
                }
            }
            dropping_item = -1;
            return true;
        }

        private void create_playlist_drop_target (Gtk.Widget widget) {
            widget.add_css_class ("playlist-reorder");
            var target = new Gtk.DropTarget (typeof (PlaylistDrag), Gdk.DragAction.MOVE);
            target.accept.connect ((drop) => drop.formats.contain_gtype (typeof (PlaylistDrag)));
            target.motion.connect (on_drop_motion);
            target.leave.connect (() => dropping_item = -1);
#if GTK_4_10
            target.drop.connect (on_playlist_drop_done);
#else
            target.on_drop.connect (on_playlist_drop_done);
#endif
            widget.add_controller (target);
        }

        private void create_drop_target (Gtk.Widget widget) {
            widget.add_css_class ("playlist-reorder");
            var target = new Gtk.DropTarget (typeof (Playlist), Gdk.DragAction.MOVE);
            target.accept.connect ((drop) => drop.formats.contain_gtype (typeof (Playlist)));
            target.motion.connect (on_drop_motion);
            target.leave.connect (() => dropping_item = -1);
#if GTK_4_10
            target.drop.connect (on_drop_done);
#else
            target.on_drop.connect (on_drop_done);
#endif
            widget.add_controller (target);
        }

        private bool selection_has_mp3 () {
            var count = _filter_model.get_n_items ();
            for (var i = 0; i < count; i++) {
                if (!_selection.is_selected (i))
                    continue;
                var music = _filter_model.get_item (i) as Music;
                if (music == null)
                    continue;
                var file = File.new_for_uri (((! )music).uri);
                if (file.is_native () && is_mp3_file (file))
                    return true;
            }
            return false;
        }

        private Playlist create_playlist_for_selection () {
            var count = _filter_model.get_n_items ();
            var musics = new GenericArray<Music> (count);
            for (var i = 0; i < count; i++) {
                if (_selection.is_selected (i))
                    musics.add ((Music) _filter_model.get_item (i));
            }
            return to_playlist (musics.data, _music_node?.title);
        }

        private uint _remove_selection_handle = 0;

        private void on_selection_changed (uint position, uint n_items) {
            var bits = _selection.get_selection ();
            var selected = bits.get_size ();
            if (selected > 1)
                multi_selection = true;
            if (selected == 1)
                _selection_anchor = (int) bits.get_minimum ();
            else if (selected == 0)
                _selection_anchor = -1;
            _header_title?.set_label (@"$selected/$visible_count");

            var enabled = selected > 0;
            foreach (var button in _action_buttons)
                button.sensitive = enabled;

            if (_remove_selection_handle != 0)
                Source.remove (_remove_selection_handle);
            if (!_multi_selection && selected == 1) {
                _remove_selection_handle = run_timeout_once (3000, () => {
                    _remove_selection_handle = 0;
                    if (!_multi_selection && _selection.get_selection ().get_size () == 1)
                        _selection.unselect_item (_selection.get_selection ().get_minimum ());
                });
            } else {
                _remove_selection_handle = 0;
            }
        }

        private Gtk.PopoverMenu? _empty_popover = null;

        public override void dispose () {
            if (_music_lost_connected) {
                _app.loader.music_lost.disconnect (on_music_lost);
                _music_lost_connected = false;
            }
            _empty_popover?.unparent ();
            _empty_popover = null;
            base.dispose ();
        }

        private void setup_empty_area_menu (string label, string action, string? label2 = null, string? action2 = null, bool add_unique = false) {
            var gesture = new Gtk.GestureClick ();
            gesture.button = Gdk.BUTTON_SECONDARY;
            gesture.released.connect ((n_press, x, y) => {
                var picked = _scroll_view.pick (x, y, Gtk.PickFlags.DEFAULT);
                if (picked != null && (picked is MusicWidget || find_ancestry_with_type ((!)picked, typeof (MusicWidget)) != null))
                    return;

                var pt = Graphene.Point ();
                pt.init ((float) x, (float) y);
                Graphene.Point box_pt;
                var px = x;
                var py = y;
                if (_scroll_view.compute_point (this, pt, out box_pt)) {
                    px = box_pt.x;
                    py = box_pt.y;
                }

                _empty_popover?.unparent ();
                var menu = new Menu ();
                menu.append (label, action);
                if (label2 != null && action2 != null)
                    menu.append ((!)label2, (!)action2);
                if (add_unique) {
                    var unique = new MenuItem (_("Only Unique Tracks"), null);
                    unique.set_action_and_target_value (ACTION_WIN + ACTION_BUTTON, new Variant.string (Button.UNIQUE));
                    menu.append_item (unique);
                }
                var popover = create_popover_menu (menu, px, py);
                popover.set_parent (this);
                _empty_popover = popover;
                popup_menu_popover (popover);
            });
            _scroll_view.add_controller (gesture);
        }

        private void setup_selection_header_bar (Gtk.Box header) {
            header.hexpand = true;
            header.add_css_class ("flat");
            header.add_css_class ("toolbar");

            var back_btn = new Gtk.Button.from_icon_name ("go-previous-symbolic");
            back_btn.clicked.connect (exit_multi_selection);
            back_btn.tooltip_text = _("Back");
            header.append (back_btn);

            var all_btn = new Gtk.Button.from_icon_name ("edit-select-all-symbolic");
            all_btn.tooltip_text = _("Select All");
            all_btn.clicked.connect (() => {
                if (_selection.get_selection ().get_size () == visible_count)
                    _selection.unselect_all ();
                else
                    _selection.select_all ();
            });
            header.append (all_btn);

            var title = new Gtk.Label (null);
            title.add_css_class ("dim-label");
            title.halign = Gtk.Align.CENTER;
            title.hexpand = true;
            header.append (title);
            _header_title = title;

            var create_btn = new Gtk.Button.from_icon_name ("folder-new-symbolic");
            create_btn.tooltip_text = _("Create Playlist…");
            create_btn.clicked.connect (() => button_command (Button.CREATE));
            create_btn.name = Button.CREATE;
            _action_buttons.add (create_btn);

            var addto_btn = new Gtk.Button.from_icon_name ("document-new-symbolic");
            addto_btn.tooltip_text = _("Add to Playlist");
            addto_btn.clicked.connect (() => button_command (Button.ADDTO));
            addto_btn.name = Button.ADDTO;
            _action_buttons.add (addto_btn);

            if (_editable && _music_node is Playlist) {
                var remove_btn = new Gtk.Button.from_icon_name ("list-remove-symbolic");
                remove_btn.tooltip_text = _("Remove from Playlist");
                remove_btn.clicked.connect (() => button_command (Button.REMOVE));
                remove_btn.name = Button.REMOVE;
                _action_buttons.add (remove_btn);
            }

            _action_buttons.foreach (header.append);
        }

        private void update_grid_view () {
            var enable = _multi_selection || !_single_click_activate;
            _grid_view.enable_rubberband = enable;
            _grid_view.single_click_activate = !enable;
            _binding_items.foreach ((music, item) => item.selectable = enable);
        }
    }

    public class MainMusicList : MusicList {
        public MainMusicList (Application app) {
            base (app, typeof (Music), null, true);
            _prompt_to_save = false;
        }
    }

    public Gdk.ContentProvider create_content_provider (Playlist playlist) {
        var val = Value (typeof (Playlist));
        val.set_object (playlist);
#if GTK_4_8
        var files = new GenericArray<File> (playlist.length);
        playlist.items.foreach ((music) => files.add (File.new_for_uri (music.uri)));
        var val2 = Value (typeof (Gdk.FileList));
        val2.set_boxed (new Gdk.FileList.from_array (files.data));
        return new Gdk.ContentProvider.union ({
            new Gdk.ContentProvider.for_value (val),
            new Gdk.ContentProvider.for_value (val2),
        });
#else
        return new Gdk.ContentProvider.for_value (val);
#endif
    }

    namespace Button {
        public const string ADDTO = "add";
        public const string ALBUM = "album";
        public const string ARTIST = "artist";
        public const string COVER = "cover";
        public const string CREATE = "create";
        public const string RANDOM_COVERS = "random-covers";
        public const string REMOVE = "remove";
        public const string UNIQUE = "unique";
    }

    public MenuItem create_menu_item_for_button (string button_name, string label, string action) {
        var item = new MenuItem (label, null);
        item.set_action_and_target_value (action, new Variant.string (button_name));
        return item;
    }

    public Gtk.Widget? find_ancestry_with_type (Gtk.Widget widget, Type type) {
        var parent = widget.get_parent ();
        if (parent?.get_type ()?.is_a (type) ?? false)
            return parent;
        else if (parent != null)
            return find_ancestry_with_type ((!)parent, type);
        return null;
    }

    public struct CountedRect {
        public int count;
        public int index;
        public Graphene.Rect rect;

        public CountedRect (int c = 0, int i = 0, Graphene.Rect? rc = null) {
            count = c;
            index = i;
            if (rc != null)
                rect = (!)rc;
            else
                rect.init (0, 0, 0, 0);
        }
    }

    public uint get_grid_view_item_size (Gtk.GridView grid_view, ref Graphene.Size inner_size, ref Graphene.Size outer_size) {
        var arr = new GenericArray<Graphene.Rect?> ();
        var w_map = new HashTable<int, CountedRect?> (null, null);
        var x_set = new GenericSet<int> (null, null);
        for (var c = grid_view.get_first_child (); c != null; c = c?.get_next_sibling ()) {
            var child = (!)c;
            var rect = Graphene.Rect ();
            if (child.is_drawable () && child.compute_bounds (grid_view, out rect)
                    && rect.origin.x >= 0 && rect.origin.y >= 0
                    && rect.size.width > 0 && rect.size.height > 0) {
                var width = (int) rect.size.width;
                var count = 1, index = arr.length;
                var cr0 = w_map[width];
                if (cr0 != null) {
                    count = ((!)cr0).count + 1;
                    index = ((!)cr0).index;
                }
                var cr = CountedRect (count, index, rect);
                w_map[width] = cr;
                x_set.add ((int) rect.origin.x);
                arr.add (rect);
            }
        }
        var columns = x_set.length.clamp (grid_view.min_columns, grid_view.max_columns);

        var best_rect = CountedRect ();
        best_rect.index = -1;
        w_map.foreach ((w, rect) => {
            var cr = (!)rect;
            if (best_rect.count < cr.count) {
                best_rect.count = cr.count;
                if (best_rect.index == -1)
                    best_rect.index = cr.index;
                best_rect.rect = cr.rect;
            }
        });
        inner_size.init_from_size (best_rect.rect.size);
        outer_size.init_from_size (inner_size);

        var index = best_rect.index;
        if (index >= 0 && index + 1 < arr.length) {
            outer_size.width = columns > 1 ? ((!)arr[index + 1]).origin.x - ((!)arr[index]).origin.x : grid_view.get_width () / int.max (1, (int) columns);
            if (index + columns < arr.length)
                outer_size.height = ((!)arr[index + columns]).origin.y - ((!)arr[index]).origin.y;
        }
        return columns;
    }
}
