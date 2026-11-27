namespace G4 {

    public string[] get_known_playlist_uris (Settings settings) {
        return settings.get_strv ("known-playlists");
    }

    public bool is_known_playlist_uri (Settings settings, string uri) {
        if (uri.length == 0)
            return false;
        var known = settings.get_strv ("known-playlists");
        foreach (var item in known) {
            if (item == uri)
                return true;
        }
        return false;
    }

    public bool remember_known_playlist_uri (Settings settings, string uri, string? ignore_uri = null) {
        if (uri.length == 0 || (ignore_uri != null && uri == (!)ignore_uri))
            return false;

        var known = settings.get_strv ("known-playlists");
        foreach (var item in known) {
            if (item == uri)
                return false;
        }
        var result = new string[known.length + 1];
        for (var i = 0; i < known.length; i++) {
            result[i] = known[i];
        }
        result[known.length] = uri;
        settings.set_strv ("known-playlists", result);
        return true;
    }

    public bool forget_known_playlist_uri (Settings settings, string uri) {
        if (uri.length == 0)
            return false;

        var known = settings.get_strv ("known-playlists");
        string[] result = {};
        var removed = false;
        foreach (var item in known) {
            if (item == uri)
                removed = true;
            else
                result += item;
        }
        if (removed) {
            settings.set_strv ("known-playlists", result);
        }
        return removed;
    }

    public File resolve_default_playlist_dir () {
        var music_dir = (string?) Environment.get_user_special_dir (UserDirectory.MUSIC);
        if (music_dir != null && ((!)music_dir).length > 0) {
            var dir = File.new_for_path ((!)music_dir);
            if (dir.query_exists ())
                return dir;
        }
        return File.new_for_path (Environment.get_home_dir ());
    }

    public string sanitize_playlist_filename (string name) {
        var trimmed = name.strip ();
        if (trimmed.length == 0)
            return "Untitled";

        var sb = new StringBuilder ();
        unichar c;
        for (int i = 0; trimmed.get_next_char (ref i, out c); ) {
            switch (c) {
                case '/':
                case '\\':
                case ':':
                case '*':
                case '?':
                case '"':
                case '<':
                case '>':
                case '|':
                case '\n':
                case '\r':
                case '\t':
                    sb.append_c ('_');
                    break;
                default:
                    sb.append_unichar (c);
                    break;
            }
        }
        var sanitized = sb.str.strip ();
        if (sanitized.length == 0 || sanitized == "." || sanitized == "..")
            return "Untitled";
        return sanitized;
    }

    public File build_unique_playlist_file (File dir, string name, string ext = "m3u") {
        var base_name = sanitize_playlist_filename (name);
        var candidate = dir.get_child (@"$base_name.$ext");
        var index = 2;
        while (candidate.query_exists ()) {
            candidate = dir.get_child (@"$base_name ($index).$ext");
            index++;
        }
        return candidate;
    }

    public uint append_unique_uris (GenericArray<string> existing_uris, GenericArray<Music> to_add) {
        var seen = new GenericSet<string> (str_hash, str_equal);
        existing_uris.foreach ((uri) => seen.add (uri));
        uint added = 0;
        foreach (var music in to_add) {
            var uri = music.uri;
            if (uri.length > 0 && !seen.contains (uri)) {
                seen.add (uri);
                existing_uris.add (uri);
                added++;
            }
        }
        return added;
    }
}
