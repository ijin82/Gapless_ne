namespace G4 {

    private static Mutex _write_mutex;

    public enum TagField {
        ARTIST,
        ALBUM,
    }

    // Returns selected MP3 tracks in order, deduplicated by canonical path.
    // Non-MP3 and duplicate entries are skipped silently.
    public GenericArray<Music> collect_unique_mp3_musics (GenericArray<Music> musics) {
        var result = new GenericArray<Music> (musics.length);
        var seen = new GenericSet<string> (str_hash, str_equal);
        foreach (var music in musics) {
            var file = File.new_for_uri (music.uri);
            if (!file.is_native () || !is_mp3_file (file))
                continue;
            var key = canonicalize_playlist_uri (music.uri);
            if (seen.contains (key))
                continue;
            seen.add (key);
            result.add (music);
        }
        return result;
    }

    public bool is_mp3_file (File file) {
        var name = file.get_basename () ?? "";
        return name.down ().has_suffix (".mp3");
    }

    // Rewrites a single basic tag while leaving the other fields untouched.
    public bool write_tag_field (string path, TagField field, string value) {
        if (path.length == 0)
            return false;

        _write_mutex.lock ();
        var saved = false;
        try {
            TagLib.set_strings_unicode (true);
            var file = new TagLib.File (path);
            if (file.is_valid ()) {
                unowned var tag = file.tag;
                if (field == TagField.ALBUM)
                    tag.album = value;
                else
                    tag.artist = value;
                saved = file.save ();
            }
        } finally {
            TagLib.Tag.free_strings ();
            _write_mutex.unlock ();
        }
        return saved;
    }

    // Writes the basic title/artist/album/year tags with TagLib.
    // Returns false when the file format is unsupported or TagLib cannot save.
    public bool write_basic_tags (string path, string title, string artist, string album, uint year) {
        if (path.length == 0)
            return false;

        _write_mutex.lock ();
        var saved = false;
        try {
            TagLib.set_strings_unicode (true);
            var file = new TagLib.File (path);
            if (file.is_valid ()) {
                unowned var tag = file.tag;
                tag.title = title;
                tag.artist = artist;
                tag.album = album;
                tag.year = year;
                saved = file.save ();
            }
        } finally {
            TagLib.Tag.free_strings ();
            _write_mutex.unlock ();
        }
        return saved;
    }
}
