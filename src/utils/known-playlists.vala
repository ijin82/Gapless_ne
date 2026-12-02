namespace G4 {

    public string canonicalize_playlist_uri (string uri) {
        if (uri.length == 0)
            return "";

        var file = File.new_for_uri (uri);
        var path = file.get_path ();
        if (path != null && ((!)path).length > 0) {
            var real = Posix.realpath ((!)path);
            if (real != null && ((!)real).length > 0) {
                return File.new_for_path ((!)real).get_uri ();
            }
            var parent = file.get_parent ();
            var bname = file.get_basename ();
            var parent_path = parent?.get_path ();
            if (parent_path != null && ((!)parent_path).length > 0 && bname != null && ((!)bname).length > 0) {
                var real_parent = Posix.realpath ((!)parent_path);
                if (real_parent != null && ((!)real_parent).length > 0) {
                    return File.new_for_path ((!)real_parent).get_child ((!)bname).get_uri ();
                }
            }
        }
        return file.get_uri ();
    }

    public string[] get_known_playlist_uris (Settings settings) {
        return settings.get_strv ("known-playlists");
    }

    public bool is_known_playlist_uri (Settings settings, string uri) {
        if (uri.length == 0)
            return false;
        var canonical = canonicalize_playlist_uri (uri);
        var known = settings.get_strv ("known-playlists");
        foreach (var item in known) {
            if (item == uri || item == canonical || canonicalize_playlist_uri (item) == canonical)
                return true;
        }
        return false;
    }

    public bool remember_known_playlist_uri (Settings settings, string uri, string? ignore_uri = null) {
        if (uri.length == 0)
            return false;

        var canonical = canonicalize_playlist_uri (uri);
        if (ignore_uri != null) {
            var canonical_ignore = canonicalize_playlist_uri ((!)ignore_uri);
            if (uri == (!)ignore_uri || canonical == canonical_ignore)
                return false;
        }

        var known = settings.get_strv ("known-playlists");
        foreach (var item in known) {
            if (item == uri || item == canonical || canonicalize_playlist_uri (item) == canonical)
                return false;
        }
        var result = new string[known.length + 1];
        for (var i = 0; i < known.length; i++) {
            result[i] = known[i];
        }
        result[known.length] = canonical;
        settings.set_strv ("known-playlists", result);
        return true;
    }

    public bool forget_known_playlist_uri (Settings settings, string uri) {
        if (uri.length == 0)
            return false;

        var canonical = canonicalize_playlist_uri (uri);
        var known = settings.get_strv ("known-playlists");
        string[] result = {};
        var removed = false;
        foreach (var item in known) {
            if (item == uri || item == canonical || canonicalize_playlist_uri (item) == canonical)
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

    private string build_parent_suffix (string uri, int depth) {
        var file = File.new_for_uri (uri);
        var parts = new GenericArray<string> (depth);
        var parent = file.get_parent ();
        for (var i = 0; i < depth && parent != null; i++) {
            var bname = ((!)parent).get_basename ();
            if (bname == null || ((!)bname).length == 0 || (!)bname == "/")
                break;
            parts.add ((!)bname);
            parent = ((!)parent).get_parent ();
        }
        if (parts.length == 0)
            return file.get_basename () ?? uri;

        var sb = new StringBuilder ();
        for (var i = (int) parts.length - 1; i >= 0; i--) {
            if (sb.len > 0)
                sb.append_c ('/');
            sb.append (parts[i]);
        }
        return sb.str;
    }

    public string format_playlist_location_subtitle (string uri) {
        if (uri.length == 0)
            return "";
        var file = File.new_for_uri (uri);
        var bname = file.get_basename () ?? "";
        var parent = file.get_parent ();
        var parent_name = parent?.get_basename ();
        if (parent_name != null && ((!)parent_name).length > 0 && (!)parent_name != "/")
            return @"$((!)parent_name)/$bname";
        return bname;
    }

    public HashTable<string, string> build_duplicate_playlist_subtitles (string[] uris, HashTable<string, string> raw_titles) {
        var result = new HashTable<string, string> (str_hash, str_equal);
        var groups = new HashTable<string, GenericArray<string>> (str_hash, str_equal);

        foreach (var uri in uris) {
            var title = ((string?) raw_titles.lookup (uri)) ?? get_file_display_name (File.new_for_uri (uri));
            var key = title.casefold ();
            var group = (GenericArray<string>?) groups.lookup (key);
            if (group == null) {
                var new_group = new GenericArray<string> (2);
                new_group.add (uri);
                groups[key] = new_group;
            } else {
                ((!)group).add (uri);
            }
        }

        groups.foreach ((key, group) => {
            if (group.length > 1) {
                foreach (var uri in group) {
                    result[uri] = format_playlist_location_subtitle (uri);
                }
            }
        });

        return result;
    }

    public File ensure_playlist_file_extension (File file) {
        var name = file.get_basename () ?? "";
        var lower = name.down ();
        if (lower.has_suffix (".m3u") || lower.has_suffix (".m3u8") || lower.has_suffix (".pls"))
            return file;
        var parent = file.get_parent ();
        return parent != null ? ((!)parent).get_child (name + ".m3u") : file;
    }


    public string[] get_playlist_order (Settings settings) {
        return settings.get_strv ("playlist-order");
    }

    public void set_playlist_order (Settings settings, string[] uris) {
        var result = new string[uris.length];
        for (var i = 0; i < uris.length; i++) {
            result[i] = canonicalize_playlist_uri (uris[i]);
        }
        settings.set_strv ("playlist-order", result);
    }

    // Keep the stored order for playlists that still exist, append new ones,
    // and drop stale entries.
    public void sync_playlist_order (Settings settings, string[] current_uris) {
        var current = new GenericSet<string> (str_hash, str_equal);
        foreach (var uri in current_uris) {
            current.add (canonicalize_playlist_uri (uri));
        }

        var result = new GenericArray<string> (current_uris.length);
        var seen = new GenericSet<string> (str_hash, str_equal);
        foreach (var uri in get_playlist_order (settings)) {
            var canonical = canonicalize_playlist_uri (uri);
            if (current.contains (canonical) && !seen.contains (canonical)) {
                seen.add (canonical);
                result.add (canonical);
            }
        }
        foreach (var uri in current_uris) {
            var canonical = canonicalize_playlist_uri (uri);
            if (!seen.contains (canonical)) {
                seen.add (canonical);
                result.add (canonical);
            }
        }

        var old = get_playlist_order (settings);
        var changed = old.length != result.length;
        if (!changed) {
            for (var i = 0; i < old.length; i++) {
                if (old[i] != result[i]) {
                    changed = true;
                    break;
                }
            }
        }
        if (changed) {
            var uris = new string[result.length];
            for (var i = 0; i < result.length; i++)
                uris[i] = result[i];
            settings.set_strv ("playlist-order", uris);
        }
    }

    public HashTable<string, string> build_disambiguated_playlist_labels (string[] uris, HashTable<string, string> raw_titles) {
        var result = new HashTable<string, string> (str_hash, str_equal);
        var groups = new HashTable<string, GenericArray<string>> (str_hash, str_equal);

        foreach (var uri in uris) {
            var title = ((string?) raw_titles.lookup (uri)) ?? get_file_display_name (File.new_for_uri (uri));
            var key = title.casefold ();
            var group = (GenericArray<string>?) groups.lookup (key);
            if (group == null) {
                var new_group = new GenericArray<string> (2);
                new_group.add (uri);
                groups[key] = new_group;
            } else {
                ((!)group).add (uri);
            }
        }

        groups.foreach ((key, group) => {
            if (group.length == 1) {
                var uri = group[0];
                result[uri] = ((string?) raw_titles.lookup (uri)) ?? get_file_display_name (File.new_for_uri (uri));
                return;
            }

            // Find minimal parent directory depth that disambiguates all URIs in this group
            var depth = 1;
            var max_depth = 8;
            var suffixes = new HashTable<string, string> (str_hash, str_equal);
            while (depth <= max_depth) {
                suffixes.remove_all ();
                var seen = new GenericSet<string> (str_hash, str_equal);
                var unique = true;
                foreach (var uri in group) {
                    var suf = build_parent_suffix (uri, depth);
                    suffixes[uri] = suf;
                    if (seen.contains (suf))
                        unique = false;
                    else
                        seen.add (suf);
                }
                if (unique)
                    break;
                depth++;
            }

            // If parent paths are identical (same directory, different files with same #PLAYLIST title),
            // disambiguate cleanly using stem/basename without redundant "Name (Name.m3u)" duplication.
            var final_seen = new GenericSet<string> (str_hash, str_equal);
            var has_dup_suffix = false;
            foreach (var uri in group) {
                var suf = ((string?) suffixes.lookup (uri)) ?? "";
                if (final_seen.contains (suf)) {
                    has_dup_suffix = true;
                    break;
                }
                final_seen.add (suf);
            }

            foreach (var uri in group) {
                var title = ((string?) raw_titles.lookup (uri)) ?? get_file_display_name (File.new_for_uri (uri));
                if (has_dup_suffix) {
                    var file = File.new_for_uri (uri);
                    var stem = get_file_display_name (file);
                    if (stem.casefold () == title.casefold () || stem.casefold ().has_prefix (title.casefold () + " ")) {
                        result[uri] = stem;
                    } else {
                        var bname = file.get_basename () ?? stem;
                        result[uri] = @"$title ($bname)";
                    }
                } else {
                    var disamb = ((string?) suffixes.lookup (uri)) ?? "";
                    result[uri] = disamb.length > 0 ? @"$title ($disamb)" : title;
                }
            }
        });

        return result;
    }
}
