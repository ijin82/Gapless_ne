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
}
