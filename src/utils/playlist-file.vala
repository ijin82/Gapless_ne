namespace G4 {

    namespace PlayListType {
        public const uint NONE = 0;
        public const uint M3U = 1;
        public const uint PLS = 2;
    }

    public class PlaylistExportResult : Object {
        public uint copied = 0;
        public uint skipped = 0;
        public string? playlist_uri = null;
        public string? error = null;
    }

    public uint get_playlist_type (string mimetype) {
        switch (mimetype) {
            case "audio/x-mpegurl":
            case "public.m3u-playlist":
                return PlayListType.M3U;
            case "audio/x-scpls":
            case "public.pls-playlist":
                return PlayListType.PLS;
            default:
                return PlayListType.NONE;
        }
    }

    public bool is_playlist_file (string mimetype) {
        return get_playlist_type (mimetype) != PlayListType.NONE;
    }

    public bool is_playlist_uri (string uri) {
        var lower = uri.ascii_down ();
        return lower.has_suffix (".m3u") || lower.has_suffix (".m3u8") || lower.has_suffix (".pls");
    }

    public bool is_valid_uri (string uri, UriFlags flags = UriFlags.NONE) {
        try {
            return Uri.is_valid (uri, flags);
        } catch (Error e) {
        }
        return false;
    }

    public string? load_playlist_file (File file, GenericArray<string> uris) {
        string? title = null;
        try {
            var info = file.query_info (FileAttribute.STANDARD_CONTENT_TYPE, FileQueryInfoFlags.NONE);
            var type = get_playlist_type (info.get_content_type () ?? "");
            var fis = file.read ();
            var bis = new BufferedInputStream (fis);
            var dis = new DataInputStream (bis);
            var orig_parent = file.get_parent ();
            var real_file = File.new_for_uri (canonicalize_playlist_uri (file.get_uri ()));
            var parent = real_file.get_parent () ?? orig_parent;
            var fallback_parent = (orig_parent != null && parent != null && ((!)orig_parent).get_uri () != ((!)parent).get_uri ())
                ? orig_parent : (File?) null;
            switch (type) {
                case PlayListType.M3U:
                    title = load_m3u_file (dis, parent, uris, fallback_parent);
                    break;
                case PlayListType.PLS:
                    title = load_pls_file (dis, parent, uris, fallback_parent);
                    break;
            }
            return title ?? get_file_display_name (file);
        } catch (Error e) {
        }
        return null;
    }

    public string? load_m3u_file (DataInputStream dis, File? parent, GenericArray<string> uris, File? fallback_parent = null) throws Error {
        size_t length = 0;
        string? str = null, title = null;
        while ((str = dis.read_line_utf8 (out length)) != null) {
            var line = (!)str;
            if (line.has_prefix ("#PLAYLIST:")) {
                var text = line.substring (10).strip ();
                if (text.length > 0)
                    title = text;
            } else if (length > 0 && line[0] != '#') {
                var abs_uri = parse_relative_uri (line.strip (), parent, fallback_parent);
                if (abs_uri != null && !is_playlist_uri ((!)abs_uri))
                    uris.add ((!)abs_uri);
            }
        }
        return title;
    }

    public string? load_pls_file (DataInputStream dis, File? parent, GenericArray<string> uris, File? fallback_parent = null) throws Error {
        bool list_found = false;
        size_t length = 0;
        string? str = null, title = null;
        while ((str = dis.read_line_utf8 (out length)) != null) {
            int pos = -1;
            var line = ((!)str).strip ();
            if (line.length > 1 && line[0] == '[') {
                list_found = line == "[playlist]";
            } else if (list_found && (pos = line.index_of_char ('=')) > 0) {
                if (line.has_prefix ("File")) {
                    var uri = line.substring (pos + 1).strip ();
                    var abs_uri = parse_relative_uri (uri, parent, fallback_parent);
                    if (abs_uri != null && !is_playlist_uri ((!)abs_uri))
                        uris.add ((!)abs_uri);
                } else if (line.ascii_ncasecmp ("X-GNOME-Title", pos) == 0) {
                    var text = line.substring (pos + 1).strip ();
                    if (text.length > 0)
                        title = text;
                }
            }
        }
        return title;
    }

    private File canonicalize_file_if_exists (File file) {
        var path = file.get_path ();
        if (path != null) {
            var resolved = Posix.realpath ((!)path);
            if (resolved != null && ((!)resolved).length > 0)
                return File.new_for_path ((!)resolved);
        }
        return file;
    }

    public string get_relative_path (File? parent, File file) {
        var real_parent = parent != null ? canonicalize_file_if_exists ((!)parent) : (File?) null;
        var real_file = canonicalize_file_if_exists (file);
        var path = real_parent?.get_relative_path (real_file);
        if (path != null)
            return (!)path;

        path = real_file.get_path ();
        if (path == null)
            return "";
        var file_path = (!)path;

        path = real_parent?.get_path ();
        if (path == null)
            return file_path;
        var parent_path = (!)path;

        var pos = 0;
        do {
            var ret = file_path.index_of_char ('/', pos + 1);
            if (ret > pos && file_path.ascii_ncasecmp (parent_path, ret) == 0)
                pos = ret;
            else
                break;
        } while (pos > 0);
        if (pos > 1) { // Skip the first '/'
            var len = parent_path.length;
            var sb = new StringBuilder ();
            for (var p = pos; p > 0 && p < len; p = parent_path.index_of_char ('/', p + 1))
                sb.append ("../");
            file_path = sb.str + file_path.substring (pos + 1);
        }
        return file_path;
    }

    public string? parse_relative_uri (string uri, File? parent = null, File? fallback_parent = null) {
        if (uri.length > 0 && uri[0] == '/') {
            return File.new_for_path (uri).get_uri ();
        } else if (is_valid_uri (uri)) {
            //  Native files only
            return uri.has_prefix ("file://") ? (string?) uri : null;
        }
        var resolved = parent?.resolve_relative_path (uri);
        if (resolved != null && ((!)resolved).query_exists ())
            return ((!)resolved).get_uri ();
        if (fallback_parent != null) {
            var alt = ((!)fallback_parent).resolve_relative_path (uri);
            if (alt.query_exists ())
                return alt.get_uri ();
        }
        return resolved?.get_uri ();
    }

    public bool save_m3u8_file (DataOutputStream dos, File? parent, GenericArray<string> uris, string? title, bool with_titles) throws Error {
        if (!dos.put_string ("#EXTM3U\n"))
            return false;
        if (title != null && with_titles && !dos.put_string (@"#PLAYLIST:$((!)title)\n"))
            return false;
        foreach (var uri in uris) {
            var f = File.new_for_uri (uri);
            var path = get_relative_path (parent, f);
            if (with_titles) {
                var name = get_file_display_name (f);
                if (!dos.put_string (@"#EXTINF:,$name\n"))
                    return false;
            }
            if (!dos.put_string (@"$path\n"))
                return false;
        }
        return true;
    }

    public bool save_pls_file (DataOutputStream dos, File? parent, GenericArray<string> uris, string? title, bool with_titles) throws Error {
        if (!dos.put_string ("[playlist]\n"))
            return false;
        if (title != null && with_titles && !dos.put_string (@"X-GNOME-Title=$((!)title)\n"))
            return false;
        var count = uris.length;
        if (!dos.put_string (@"NumberOfEntries=$count\n"))
            return false;
        for (var i = 0; i < count; i++) {
            var f = File.new_for_uri (uris[i]);
            var path = get_relative_path (parent, f);
            var n = i + 1;
            if (with_titles) {
                var name = get_file_display_name (f);
                if (!dos.put_string (@"Title$n=$name\n"))
                    return false;
            }
            if (!dos.put_string (@"File$n=$path\n"))
                return false;
        }
        return true;
    }

    public File build_unique_file (File dir, string name) {
        var candidate = dir.get_child (name);
        if (!candidate.query_exists ())
            return candidate;

        var dot = name.last_index_of_char ('.');
        var stem = dot > 0 ? name.substring (0, dot) : name;
        var ext = dot > 0 ? name.substring (dot) : "";
        var index = 2;
        while (true) {
            candidate = dir.get_child (@"$stem ($index)$ext");
            if (!candidate.query_exists ())
                return candidate;
            index++;
        }
    }

    private bool directory_is_empty (File dir) {
        try {
            var enumerator = dir.enumerate_children (FileAttribute.STANDARD_NAME, FileQueryInfoFlags.NONE);
            return enumerator.next_file () == null;
        } catch (Error e) {
        }
        return false;
    }

    public File build_unique_directory (File parent, string name) {
        var base_name = sanitize_playlist_filename (name);
        var candidate = parent.get_child (base_name);
        var index = 2;
        while (candidate.query_exists ()) {
            candidate = parent.get_child (@"$base_name ($index)");
            index++;
        }
        return candidate;
    }

    public bool save_playlist_file (File file, GenericArray<string> uris, string? title = null, bool with_titles = true) {
        var bname = file.get_basename () ?? "";
        var pos = bname.last_index_of_char ('.');
        var name = bname.substring (0, pos);
        var ext = bname.substring (pos + 1);
        try {
            var fos = file.replace (null, false, FileCreateFlags.NONE);
            var bos = new BufferedOutputStream (fos);
            var dos = new DataOutputStream (bos);
            var parent = file.get_parent ();
            if (ext.ascii_ncasecmp ("pls", 3) == 0) {
                return save_pls_file (dos, parent, uris, title ?? name, with_titles);
            } else {
                return save_m3u8_file (dos, parent, uris, title ?? name, with_titles);
            }
        } catch (Error e) {
            print ("Save playlist %s: %s\n", file.get_parse_name (), e.message);
        }
        return false;
    }

    public PlaylistExportResult export_playlist_files (Playlist playlist, File destination) {
        var result = new PlaylistExportResult ();
        var target_dir = destination;
        var created_subdirectory = false;

        // An empty folder receives the files directly. A non-empty folder is
        // treated as a parent, so the export gets its own subfolder instead of
        // mixing with unrelated files (including an existing `System Volume
        // Information` on removable drives).
        if (!directory_is_empty (destination)) {
            var title = playlist.title.length > 0 ? playlist.title : _("Untitled");
            target_dir = build_unique_directory (destination, title);
            try {
                target_dir.make_directory ();
                created_subdirectory = true;
            } catch (Error e) {
                result.error = e.message;
                return result;
            }
        }

        var exported_uris = new GenericArray<string> (playlist.length);
        var destination_by_source = new HashTable<string, string> (str_hash, str_equal);

        foreach (var music in playlist.items) {
            var source = File.new_for_uri (music.uri);
            if (!source.is_native () || !source.query_exists ()) {
                result.skipped++;
                continue;
            }

            string? exported_uri = destination_by_source[music.uri];
            if (exported_uri == null) {
                var name = source.get_basename () ?? "track";
                var target = build_unique_file (target_dir, name);
                try {
                    source.copy (target, FileCopyFlags.NONE, null, null);
                    exported_uri = target.get_uri ();
                    destination_by_source[music.uri] = (!)exported_uri;
                    result.copied++;
                } catch (Error e) {
                    result.skipped++;
                    continue;
                }
            }
            exported_uris.add ((! )exported_uri);
        }

        if (exported_uris.length > 0) {
            var title = playlist.title.length > 0 ? playlist.title : _("Untitled");
            var target = build_unique_playlist_file (target_dir, title, "m3u8");
            if (save_playlist_file (target, exported_uris, title))
                result.playlist_uri = target.get_uri ();
        } else if (created_subdirectory) {
            try {
                target_dir.delete ();
            } catch (Error e) {
            }
        }
        return result;
    }
}