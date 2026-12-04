namespace G4 {

    namespace PageName {
        public const string PLAYING = "playing";
        public const string PLAYLIST = "playlist";
    }

    public class MusicWidget : Gtk.Box {
        protected Gtk.Image _image = new Gtk.Image ();
        protected StableLabel _title = new StableLabel ();
        protected StableLabel _subtitle = new StableLabel ();
        protected RoundPaintable _paintable = new RoundPaintable ();
        protected Gtk.Image _playing = new Gtk.Image ();

        public ulong first_draw_handler = 0;
        public Music? music = null;

        public signal Menu? create_music_menu (Music? node);

        public MusicWidget () {
            _playing.halign = Gtk.Align.END;
            _playing.valign = Gtk.Align.END;
            _playing.icon_name = "media-playback-start-symbolic";
            _playing.margin_end = 4;
            _playing.margin_bottom = 4;
            _playing.pixel_size = 12;
            _playing.visible = false;
            _playing.add_css_class ("playing-badge");
        }

        public RoundPaintable cover {
            get {
                return _paintable;
            }
        }

        public Gtk.Image image {
            get {
                return _image;
            }
        }

        public Gdk.Paintable? paintable {
            set {
                _paintable.paintable = value;
            }
        }

        public Gtk.Image playing {
            get {
                return _playing;
            }
        }

        public string title {
            set {
                _title.label = value;
            }
        }

        public string subtitle {
            set {
                _subtitle.label = value;
                _subtitle.visible = value.length > 0;
            }
        }

        public void disconnect_first_draw () {
            if (first_draw_handler != 0) {
                _paintable.disconnect (first_draw_handler);
                first_draw_handler = 0;
            }
        }

        public void show_popover_menu (Gtk.Widget widget, double x, double y) {
            var menu = create_music_menu (music);
            if (menu != null) {
                var root = widget.get_root ();
                if (root is Gtk.Widget) {
                    var root_widget = (Gtk.Widget) root;
                    var point = Graphene.Point ();
                    point.init ((float) x, (float) y);
                    Graphene.Point root_point;
                    if (widget.compute_point (root_widget, point, out root_point)) {
                        var popover = create_popover_menu ((!)menu, root_point.x, root_point.y);
                        popover.set_parent (root_widget);
                        popup_menu_popover (popover);
                        return;
                    }
                }
                var popover = create_popover_menu ((!)menu, x, y);
                popover.set_parent (widget);
                popup_menu_popover (popover);
            }
        }
    }

    public class MusicCell : MusicWidget {
        public MusicCell () {
            orientation = Gtk.Orientation.VERTICAL;
            margin_top = 10;
            margin_bottom = 10;
            width_request = 200;

            var overlay = new Gtk.Overlay ();
            overlay.halign = Gtk.Align.CENTER;
            overlay.margin_bottom = 8;
            overlay.child = _image;
            overlay.add_overlay (_playing);
            append (overlay);

            _playing.pixel_size = 14;
            _playing.margin_end = 6;
            _playing.margin_bottom = 6;

            _image.halign = Gtk.Align.CENTER;
            _image.pixel_size = 160;
            _image.paintable = _paintable;
            _paintable.queue_draw.connect (_image.queue_draw);

            _title.halign = Gtk.Align.CENTER;
            _title.ellipsize = EllipsizeMode.MIDDLE;
            _title.margin_start = 2;
            _title.margin_end = 2;
            _title.add_css_class ("title-leading");
            append (_title);

            _subtitle.halign = Gtk.Align.CENTER;
            _subtitle.ellipsize = EllipsizeMode.MIDDLE;
            _subtitle.margin_start = 2;
            _subtitle.margin_end = 2;
            _subtitle.visible = false;
            _subtitle.add_css_class ("dim-label");
            var font_size = _subtitle.get_pango_context ().get_font_description ().get_size () / Pango.SCALE;
            if (font_size >= 13)
                _subtitle.add_css_class ("title-secondly");
            append (_subtitle);
        }
    }

    public class MusicEntry : MusicWidget {
        public MusicEntry (bool compact = true) {
            width_request = 324;

            var cover_margin = compact ? 3 : 4;
            var cover_size = compact ? 51 : 63;
            _image.pixel_size = cover_size;
            _image.paintable = _paintable;
            _paintable.queue_draw.connect (_image.queue_draw);

            var overlay = new Gtk.Overlay ();
            overlay.margin_top = cover_margin;
            overlay.margin_bottom = cover_margin;
            overlay.margin_start = 4;
            overlay.valign = Gtk.Align.CENTER;
            overlay.child = _image;
            overlay.add_overlay (_playing);
            append (overlay);

            var spacing = compact ? 2 : 6;
            var vbox = new Gtk.Box (Gtk.Orientation.VERTICAL, spacing);
            vbox.hexpand = true;
            vbox.valign = Gtk.Align.CENTER;
            vbox.margin_start = 12;
            vbox.margin_end = 4;
            vbox.append (_title);
            vbox.append (_subtitle);
            append (vbox);

            _title.halign = Gtk.Align.START;
            _title.ellipsize = EllipsizeMode.END;
            _title.add_css_class ("title-leading");

            _subtitle.halign = Gtk.Align.START;
            _subtitle.ellipsize = EllipsizeMode.END;
            _subtitle.add_css_class ("dim-label");
            var font_size = _subtitle.get_pango_context ().get_font_description ().get_size () / Pango.SCALE;
            if (font_size >= 13)
                _subtitle.add_css_class ("title-secondly");
        }

        public void set_titles (Music music) {
            this.music = music;
            _title.label = music.title;
            _subtitle.label = music.artist;
        }
    }

    public const string LIBRARY_SCHEME = "library://";

    public string build_library_uri (Playlist? playlist) {
        var arr = (playlist != null) ? new string[] { PageName.PLAYLIST, ((!)playlist).list_uri }
                    : new string[] { PageName.PLAYING };
        return build_library_uri_from_sa (arr);
    }

    public string build_library_uri_from_sa (string[] arr) {
        var sb = new StringBuilder (LIBRARY_SCHEME);
        if (arr.length > 0) {
            sb.append (arr[0]);
            for (var i = 1; i < arr.length; i++) {
                sb.append_c ('/');
                sb.append (Uri.escape_string (arr[i]));
            }
        }
        return sb.str;
    }

    public bool parse_library_uri (string uri_str, out string? playlist, out string? host = null) {
        host = null;
        playlist = null;
        if (uri_str.has_prefix (LIBRARY_SCHEME)) {
            var path = uri_str.substring (LIBRARY_SCHEME.length);
            var arr = path.split ("/");
            if (arr.length > 1 && arr[0] == PageName.PLAYLIST) {
                playlist = Uri.unescape_string (arr[1]) ?? "";
            }
            host = arr[0];
            return true;
        }
        return false;
    }

    public MenuItem create_menu_item_for_uri (string uri, string label, string action) {
        var item = new MenuItem (label, null);
        item.set_action_and_target_value (action, new Variant.string (uri));
        return item;
    }

    public Menu create_menu_for_playlist (Playlist playlist) {
        var uri = build_library_uri (playlist);
        var menu = new Menu ();
        menu.append_item (create_menu_item_for_uri (uri, _("Play"), ACTION_APP + ACTION_PLAY));
        unowned var list_uri = playlist.list_uri;
        if (list_uri.length > 0) {
            var section = new Menu ();
            section.append_item (create_menu_item_for_uri (list_uri, _("Export Playlist…"), ACTION_APP + ACTION_EXPORT_PLAYLIST));
            section.append_item (create_menu_item_for_uri (list_uri, _("Show List _File"), ACTION_APP + ACTION_SHOW_FILE));
            section.append_item (create_menu_item_for_uri (list_uri, _("Remove from _Known Playlists"), ACTION_APP + ACTION_FORGET_PLAYLIST));
            section.append_item (create_menu_item_for_uri (list_uri, _("_Delete Playlist File…"), ACTION_APP + ACTION_DELETE_PLAYLIST));
            menu.append_section (null, section);
        }
        return menu;
    }

    public Menu create_menu_for_music (Music music, bool has_cover) {
        unowned var uri = music.uri;
        var section2 = new Menu ();
        if (music.cover_uri != null)
            section2.append_item (create_menu_item_for_uri ((!)music.cover_uri, _("Show Cover _File"), ACTION_APP + ACTION_SHOW_FILE));
        else if (has_cover)
            section2.append_item (create_menu_item_for_uri (uri, _("_Export Cover"), ACTION_APP + ACTION_EXPORT_COVER));
        var file = File.new_for_uri (uri);
        if (file.is_native () && is_mp3_file (file)) {
            section2.append_item (create_menu_item_for_uri (uri, _("Edit Tags"), ACTION_APP + ACTION_EDIT_TAGS));
            section2.append_item (create_menu_item_for_uri (uri, _("Change Cover…"), ACTION_APP + ACTION_CHANGE_COVER));
        }
        var cover_menu = new Menu ();
        var album_query_menu = new Menu ();
        album_query_menu.append_item (create_menu_item_for_uri (uri, "Google Images", ACTION_APP + ACTION_SEARCH_COVER_GOOGLE));
        album_query_menu.append_item (create_menu_item_for_uri (uri, "Yandex Images", ACTION_APP + ACTION_SEARCH_COVER_YANDEX));
        album_query_menu.append_item (create_menu_item_for_uri (uri, "DuckDuckGo Images", ACTION_APP + ACTION_SEARCH_COVER_DUCKDUCKGO));
        album_query_menu.append_item (create_menu_item_for_uri (uri, "Bing Images", ACTION_APP + ACTION_SEARCH_COVER_BING));
        cover_menu.append_submenu (_("Artist + Album"), album_query_menu);
        var title_query_menu = new Menu ();
        title_query_menu.append_item (create_menu_item_for_uri (uri, "Google Images", ACTION_APP + ACTION_SEARCH_COVER_TITLE_GOOGLE));
        title_query_menu.append_item (create_menu_item_for_uri (uri, "Yandex Images", ACTION_APP + ACTION_SEARCH_COVER_TITLE_YANDEX));
        title_query_menu.append_item (create_menu_item_for_uri (uri, "DuckDuckGo Images", ACTION_APP + ACTION_SEARCH_COVER_TITLE_DUCKDUCKGO));
        title_query_menu.append_item (create_menu_item_for_uri (uri, "Bing Images", ACTION_APP + ACTION_SEARCH_COVER_TITLE_BING));
        cover_menu.append_submenu (_("Artist + Title"), title_query_menu);
        section2.append_submenu (_("Search Cover"), cover_menu);
        var more_menu = new Menu ();
        more_menu.append_item (create_menu_item_for_uri (uri, _("Show _Tags…"), ACTION_APP + ACTION_SHOW_TAGS));
        more_menu.append_item (create_menu_item_for_uri (uri, _("Show Music _File"), ACTION_APP + ACTION_SHOW_FILE));
        section2.append_submenu (_("More"), more_menu);
        var menu = new Menu ();
        menu.append_section (null, section2);
        return menu;
    }

    public Gtk.PopoverMenu create_popover_menu (Menu menu, double x, double y) {
        var rect = Gdk.Rectangle ();
        rect.x = (int) x;
        rect.y = (int) y;
        rect.width = rect.height = 0;

        var popover = new Gtk.PopoverMenu.from_model (menu);
        popover.autohide = true;
        popover.halign = Gtk.Align.START;
        popover.has_arrow = false;
        popover.pointing_to = rect;
        return popover;
    }

    // GtkPopoverMenu inserts the separators between menu sections from a
    // deferred idle. Presenting the popover in the same event handler creates
    // the popup surface before those separators exist, leaving it a few pixels
    // shorter than the final menu; the menu's internal GtkScrolledWindow then
    // shows scrollbars. Pop up after the pending idle so the content already
    // has its final size.
    public void popup_menu_popover (Gtk.Popover popover) {
        run_idle_once (() => {
            if (popover.get_parent () != null)
                popover.popup ();
        });
    }

    public delegate void Pressed (Gtk.Widget widget, double x, double y);

    public Gtk.GestureLongPress make_long_pressable (Gtk.Widget widget, Pressed pressed) {
        var gesture = new Gtk.GestureLongPress ();
        gesture.pressed.connect ((x, y) => pressed (widget, x, y));
        widget.add_controller (gesture);
        return gesture;
    }

    public Gtk.GestureClick make_right_clickable (Gtk.Widget widget, Pressed pressed) {
        var gesture = new Gtk.GestureClick ();
        gesture.button = Gdk.BUTTON_SECONDARY;
        // Open on release: opening on press can deliver the same release to
        // the first menu item and activate it immediately.
        gesture.released.connect ((n, x, y) => pressed (widget, x, y));
        widget.add_controller (gesture);
        return gesture;
    }
}
