namespace G4 {

#if ADW_1_5
    public class Dialog : Adw.Dialog {

        // Optional minimum size for dialogs that need more room.
        public int min_width = 0;
        public int min_height = 0;

        public new void present (Gtk.Widget? parent) {
            var width = compute_dialog_width (parent);
            if (min_width > width)
                width = min_width;
            content_width = width;
            if (min_height > 0)
                content_height = min_height;
            base.present (parent);
        }
#else
    public class Dialog : Gtk.Window {

        public override bool close_request () {
            closed ();
            return false;
        }

        public new void present (Gtk.Window? parent = null) {
            if (parent != null) {
                modal = true;
                transient_for = (!)parent;
            }
            set_titlebar (new Adw.Bin ());
            var width = compute_dialog_width (parent);
            if (min_width > width)
                width = min_width;
            width_request = width;
            if (min_height > 0)
                height_request = min_height;
            base.present ();
        }

        public override void measure (Gtk.Orientation orientation, int for_size, out int minimum, out int natural, out int minimum_baseline, out int natural_baseline) {
            child.measure (orientation, for_size, out minimum, out natural, out minimum_baseline, out natural_baseline);
            if (orientation == Gtk.Orientation.VERTICAL) {
                var height = transient_for.get_height ();
                if (natural > height && height > 0)
                    natural = height;
            }
        }

        public virtual signal void closed () {
        }
#endif
    }

    public int compute_dialog_width (Gtk.Widget? parent) {
        var width = parent?.get_width () ?? ContentWidth.MIN;
        if (width > 360)
            width = (width * 3 / 8).clamp (360, ContentWidth.MAX);
        return width;
    }

    public void show_about_dialog (Application app) {
        string[] authors = {
            "⭐ Nanling (original Gapless) https://gitlab.gnome.org/neithern/g4music",
            "⭐ Original Gapless Contributors https://gitlab.gnome.org/neithern/g4music",
            "Gapless_ne Contributors"
        };
        /* Translators: Replace "translator-credits" with your names, one name per line */
        var translator_credits = _("translator-credits");
        var website = "https://github.com/ijin82/Gapless_ne";
        var parent = Window.get_default ();
#if ADW_1_5
        var win = new Adw.AboutDialog ();
        run_idle_once (() => {
            if (parent != null && ((!)parent).get_width () < win.width_request)
                ((!)parent).default_width = win.width_request;
        });
#elif ADW_1_2
        var win = new Adw.AboutWindow ();
#endif
#if ADW_1_2
        win.application_icon = app.application_id;
        win.application_name = app.name;
        win.version = Config.VERSION;
        win.license_type = Gtk.License.GPL_3_0;
        win.developers = authors;
        win.website = website;
        win.issue_url = "https://github.com/ijin82/Gapless_ne/issues";
        win.translator_credits = translator_credits;
#if ADW_1_5
        win.present (parent);
#else
        if (parent != null)
            win.transient_for = (!)parent;
        win.present ();
#endif
#else
        Gtk.show_about_dialog (parent,
                               "logo-icon-name", app.application_id,
                               "program-name", app.name,
                               "version", Config.VERSION,
                               // "comments", comments,
                               "authors", authors,
                               "translator-credits", translator_credits,
                               "license-type", Gtk.License.GPL_3_0,
                               "website", website
                              );
#endif
    }

    public async string? show_new_playlist_dialog (Gtk.Window? parent, File save_dir, string initial_name = "") {
        string? result = null;
        var subtitle = _("Save in %s").printf (save_dir.get_path () ?? save_dir.get_parse_name ());
        var entry = new Gtk.Entry ();
        entry.placeholder_text = _("Playlist name");
        entry.text = initial_name;
        entry.activates_default = true;
        entry.hexpand = true;

#if ADW_1_5
        var dialog = new Adw.AlertDialog (_("New Playlist"), subtitle);
        dialog.extra_child = entry;
        dialog.add_response ("cancel", _("Cancel"));
        dialog.add_response ("create", _("Create"));
        dialog.set_response_appearance ("create", Adw.ResponseAppearance.SUGGESTED);
        dialog.default_response = "create";
        dialog.close_response = "cancel";
        dialog.set_response_enabled ("create", entry.text.strip ().length > 0);
        entry.changed.connect (() => {
            dialog.set_response_enabled ("create", entry.text.strip ().length > 0);
        });
        dialog.response.connect ((id) => {
            if (id == "create") {
                var text = entry.text.strip ();
                if (text.length > 0)
                    result = text;
            }
            Idle.add (show_new_playlist_dialog.callback);
        });
        dialog.present (parent);
        run_idle_once (() => {
            entry.grab_focus ();
            entry.select_region (0, -1);
        });
        yield;
        return result;
#else
        var win = new Gtk.Window ();
        win.title = _("New Playlist");
        win.modal = true;
        if (parent != null)
            win.transient_for = (!)parent;
        win.default_width = 360;

        var box = new Gtk.Box (Gtk.Orientation.VERTICAL, 12);
        box.margin_top = 16;
        box.margin_bottom = 16;
        box.margin_start = 16;
        box.margin_end = 16;
        var label = new Gtk.Label (subtitle);
        label.add_css_class ("dim-label");
        label.halign = Gtk.Align.START;
        label.ellipsize = Pango.EllipsizeMode.MIDDLE;
        box.append (label);
        box.append (entry);

        var btn_box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 8);
        btn_box.halign = Gtk.Align.END;
        var cancel_btn = new Gtk.Button.with_label (_("Cancel"));
        var create_btn = new Gtk.Button.with_label (_("Create"));
        create_btn.add_css_class ("suggested-action");
        create_btn.sensitive = entry.text.strip ().length > 0;
        entry.changed.connect (() => {
            create_btn.sensitive = entry.text.strip ().length > 0;
        });
        cancel_btn.clicked.connect (() => win.close ());
        create_btn.clicked.connect (() => {
            var text = entry.text.strip ();
            if (text.length > 0)
                result = text;
            win.close ();
        });
        entry.activate.connect (() => {
            if (create_btn.sensitive)
                create_btn.clicked ();
        });
        btn_box.append (cancel_btn);
        btn_box.append (create_btn);
        box.append (btn_box);
        win.child = box;
        win.close_request.connect (() => {
            Idle.add (show_new_playlist_dialog.callback);
            return false;
        });
        win.present ();
        entry.grab_focus ();
        yield;
        return result;
#endif
    }

    public async bool show_alert_dialog (string text, Gtk.Window? parent = null) {
#if ADW_1_5
        var result = false;
        var dialog = new Adw.AlertDialog (null, text);
        dialog.add_response ("no", _("No"));
        dialog.add_response ("yes", _("Yes"));
        dialog.default_response = "yes";
        dialog.response.connect ((id) => {
            result = id == "yes";
            Idle.add (show_alert_dialog.callback);
        });
        dialog.present (parent);
        yield;
        return result;
#elif GTK_4_10
        var dialog = new Gtk.AlertDialog (text);
        dialog.buttons = { _("No"), _("Yes") };
        dialog.cancel_button = 0;
        dialog.default_button = 1;
        dialog.modal = true;
        try {
            var btn = yield dialog.choose (parent, null);
            return btn == 1;
        } catch (Error e) {
        }
        return false;
#else
        var result = -1;
        var dialog = new Gtk.MessageDialog (parent, Gtk.DialogFlags.MODAL | Gtk.DialogFlags.DESTROY_WITH_PARENT,
                            Gtk.MessageType.QUESTION, Gtk.ButtonsType.YES_NO, text);
        dialog.response.connect ((id) => {
            dialog.destroy ();
            result = id;
            Idle.add (show_alert_dialog.callback);
        });
        dialog.set_titlebar (new Adw.Bin ());
        dialog.present ();
        yield;
        return result == Gtk.ResponseType.YES;
#endif
    }

    public async bool show_confirmation_dialog (string heading, string body, string confirm_label, Gtk.Window? parent = null) {
#if ADW_1_5
        var result = false;
        var dialog = new Adw.AlertDialog (heading, body);
        dialog.add_response ("cancel", _("Cancel"));
        dialog.add_response ("confirm", confirm_label);
        dialog.set_response_appearance ("confirm", Adw.ResponseAppearance.DESTRUCTIVE);
        dialog.default_response = "cancel";
        dialog.close_response = "cancel";
        dialog.response.connect ((id) => {
            result = id == "confirm";
            Idle.add (show_confirmation_dialog.callback);
        });
        dialog.present (parent);
        yield;
        return result;
#elif GTK_4_10
        var dialog = new Gtk.AlertDialog (heading);
        dialog.detail = body;
        dialog.buttons = { _("Cancel"), confirm_label };
        dialog.cancel_button = 0;
        dialog.default_button = 0;
        dialog.modal = true;
        try {
            var btn = yield dialog.choose (parent, null);
            return btn == 1;
        } catch (Error e) {
        }
        return false;
#else
        var result = false;
        var dialog = new Gtk.MessageDialog (parent, Gtk.DialogFlags.MODAL | Gtk.DialogFlags.DESTROY_WITH_PARENT,
                                            Gtk.MessageType.QUESTION, Gtk.ButtonsType.NONE, heading);
        dialog.secondary_text = body;
        dialog.add_button (_("Cancel"), Gtk.ResponseType.CANCEL);
        var confirm = dialog.add_button (confirm_label, Gtk.ResponseType.OK);
        confirm.add_css_class ("destructive-action");
        dialog.response.connect ((id) => {
            result = id == Gtk.ResponseType.OK;
            dialog.destroy ();
            Idle.add (show_confirmation_dialog.callback);
        });
        dialog.set_titlebar (new Adw.Bin ());
        dialog.present ();
        yield;
        return result;
#endif
    }

    public Gtk.FileFilter create_playlist_file_filter () {
        var filter = new Gtk.FileFilter ();
        filter.name = _("Playlist Files");
        filter.add_mime_type ("audio/x-mpegurl");
        filter.add_mime_type ("audio/x-scpls");
        filter.add_mime_type ("public.m3u-playlist");
        filter.add_suffix ("m3u");
        filter.add_suffix ("m3u8");
        filter.add_suffix ("pls");
        return filter;
    }

    public Gtk.FileFilter create_audio_file_filter () {
        var filter = new Gtk.FileFilter ();
        filter.name = _("Audio Files");
        filter.add_mime_type ("audio/*");
        string[] exts = {
            "mp3", "flac", "ogg", "oga", "opus", "wav", "m4a", "aac",
            "wma", "aiff", "aif", "ape", "wv", "mpc", "mka", "webm", "mp4", "dsf", "dff"
        };
        foreach (var ext in exts)
            filter.add_suffix (ext);
        return filter;
    }

    public Gtk.FileFilter create_image_file_filter () {
        var filter = new Gtk.FileFilter ();
        filter.name = _("Image Files");
        filter.add_mime_type ("image/*");
        string[] exts = { "jpg", "jpeg", "png", "webp", "avif", "gif", "bmp" };
        foreach (var ext in exts)
            filter.add_suffix (ext);
        return filter;
    }

    public Gtk.FileFilter create_all_files_filter () {
        var filter = new Gtk.FileFilter ();
        filter.name = _("All Files");
        filter.add_pattern ("*");
        return filter;
    }

    public async File[] show_open_files_dialog (Gtk.Window? parent, File? initial_folder = null, Gtk.FileFilter[]? filters = null) {
        Gtk.FileFilter? default_filter = filters != null && ((!)filters).length > 0 ? ((!)filters)[0] : (Gtk.FileFilter?) null;
        File[] result = {};
#if GTK_4_10
        var filter_list = new ListStore (typeof (Gtk.FileFilter));
        if (filters != null) {
            foreach (var filter in (!)filters)
                filter_list.append (filter);
        }
        var dialog = new Gtk.FileDialog ();
        dialog.filters = filter_list;
        dialog.modal = true;
        dialog.set_default_filter (default_filter);
        if (initial_folder != null && ((!)initial_folder).query_exists ())
            dialog.set_initial_folder ((!)initial_folder);
        try {
            var model = yield dialog.open_multiple (parent, null);
            if (model != null) {
                var count = ((!)model).get_n_items ();
                result = new File[count];
                for (uint i = 0; i < count; i++) {
                    result[i] = (File) ((!)model).get_item (i);
                }
            }
        } catch (Error e) {
            if (!(e is Gtk.DialogError.DISMISSED))
                warning ("show_open_files_dialog failed: %s\n", e.message);
        }
        return result;
#else
        var chooser = new Gtk.FileChooserNative (null, parent, Gtk.FileChooserAction.OPEN, null, null);
        chooser.modal = true;
        chooser.select_multiple = true;
        try {
            if (initial_folder != null)
                chooser.set_current_folder ((!)initial_folder);
        } catch (Error e) {
        }
        if (filters != null) {
            foreach (var filter in (!)filters)
                chooser.add_filter (filter);
            if (default_filter != null)
                chooser.set_filter ((!)default_filter);
        }
        chooser.response.connect ((id) => {
            if (id == Gtk.ResponseType.ACCEPT) {
                var model = chooser.get_files ();
                var count = model.get_n_items ();
                result = new File[count];
                for (uint i = 0; i < count; i++) {
                    result[i] = (File) model.get_item (i);
                }
            }
            Idle.add (show_open_files_dialog.callback);
        });
        chooser.show ();
        yield;
        return result;
#endif
    }

    public async File? show_open_file_dialog (Gtk.Window? parent, File? initial_folder = null, Gtk.FileFilter[]? filters = null) {
        Gtk.FileFilter? default_filter = filters != null && ((!)filters).length > 0 ? ((!)filters)[0] : (Gtk.FileFilter?) null;
#if GTK_4_10
        var filter_list = new ListStore (typeof (Gtk.FileFilter));
        if (filters != null) {
            foreach (var filter in (!)filters)
                filter_list.append (filter);
        }
        var dialog = new Gtk.FileDialog ();
        dialog.filters = filter_list;
        dialog.modal = true;
        dialog.set_default_filter (default_filter);
        if (initial_folder != null)
            dialog.set_initial_folder ((!)initial_folder);
        try {
            return yield dialog.open (parent, null);
        } catch (Error e) {
        }
        return null;
#else
        File? result = null;
        var chooser = new Gtk.FileChooserNative (null, parent, Gtk.FileChooserAction.OPEN, null, null);
        chooser.modal = true;
        try {
            if (initial_folder != null)
                chooser.set_current_folder ((!)initial_folder);
        } catch (Error e) {
        }
        if (filters != null) {
            foreach (var filter in (!)filters)
                chooser.add_filter (filter);
            if (default_filter != null)
                chooser.set_filter ((!)default_filter);
        }
        chooser.response.connect ((id) => {
            var file = chooser.get_file ();
            if (id == Gtk.ResponseType.ACCEPT && file is File) {
                result = file;
            }
            Idle.add (show_open_file_dialog.callback);
        });
        chooser.show ();
        yield;
        return result;
#endif
    }

    public async File? show_save_file_dialog (Gtk.Window? parent, File? initial = null, Gtk.FileFilter[]? filters = null) {
        Gtk.FileFilter? default_filter = filters != null && ((!)filters).length > 0 ? ((!)filters)[0] : (Gtk.FileFilter?) null;
#if GTK_4_10
        var filter_list = new ListStore (typeof (Gtk.FileFilter));
        if (filters != null) {
            foreach (var filter in (!)filters) 
                filter_list.append (filter);
        }
        var dialog = new Gtk.FileDialog ();
        dialog.filters = filter_list;
        dialog.modal = true;
        dialog.set_default_filter (default_filter);
        dialog.set_initial_file (initial);
        try {
            return yield dialog.save (parent, null);
        } catch (Error e) {
        }
        return null;
#else
        File? result = null;
        var chooser = new Gtk.FileChooserNative (null, parent, Gtk.FileChooserAction.SAVE, null, null);
        chooser.modal = true;
        try {
            var folder = initial?.get_parent ();
            if (folder != null)
                chooser.set_current_folder ((!)folder);
            chooser.set_current_name (initial?.get_basename () ?? "");
        } catch (Error e) {
        }
        if (filters != null) {
            foreach (var filter in (!)filters) 
                chooser.add_filter (filter);
            if (default_filter != null)
                chooser.set_filter ((!)default_filter);
        }
        chooser.response.connect ((id) => {
            var file = chooser.get_file ();
            if (id == Gtk.ResponseType.ACCEPT && file is File) {
                result = file;
                Idle.add (show_save_file_dialog.callback);
            }
        });
        chooser.show ();
        yield;
        return result;
#endif
    }

    public async File? show_select_folder_dialog (Gtk.Window? parent, File? initial = null) {
#if GTK_4_10
        var dialog = new Gtk.FileDialog ();
        dialog.set_initial_folder (initial);
        dialog.modal = true;
        try {
            return yield dialog.select_folder (parent, null);
        } catch (Error e) {
        }
        return null;
#else
        File? result = null;
        var chooser = new Gtk.FileChooserNative (null, parent,
                        Gtk.FileChooserAction.SELECT_FOLDER, null, null);
        try {
            if (initial != null)
                chooser.set_file ((!)initial);
        } catch (Error e) {
        }
        chooser.modal = true;
        chooser.response.connect ((id) => {
            if (id == Gtk.ResponseType.ACCEPT) {
                result = chooser.get_file ();
                Idle.add (show_select_folder_dialog.callback);
            }
        });
        chooser.show ();
        yield;
        return result;
#endif
    }
}
