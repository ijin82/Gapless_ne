namespace G4 {

    namespace SortMode {
        public const uint ALBUM = 0;
        public const uint ARTIST = 1;
        public const uint ARTIST_ALBUM = 2;
        public const uint TITLE = 3;
        public const uint RECENT = 4;
        public const uint MAX = 4;
    }

    public class Playlist : Music {
        protected HashTable<unowned string, Music> _musics = new HashTable<unowned string, Music> (str_hash, str_equal);
        public GenericArray<Music> items = new GenericArray<Music> (128);
        public string list_uri;

        public Playlist (string name, string uri = "") {
            base.titled (name, "");
            base.album = name;
            set_list_uri (uri);
        }

        public uint length {
            get {
                return items.length;
            }
        }

        public bool add_music (Music music) {
#if VALA_56_10
            if (_musics.insert (music.uri, music)) {
#else
            var prev = _musics.length;
            _musics.insert (music.uri, music);
            if (_musics.length > prev) {
#endif
                var count = items.length;
                items.add (music);
                items[count]._order = count;
                return true;
            }
            return false;
        }

        public void clear () {
            _musics.remove_all ();
            items.remove_range (0, items.length);
        }

        public void copy_from (Playlist playlist) {
            clear ();
            extend (playlist.items);
            set_cover_uri ();
            set_title (playlist.title);
        }

        public void extend (GenericArray<Music> musics) {
            items.extend (musics, (src) => src);
        }

        public bool remove_music (Music music) {
            _musics.remove (music.uri);
            return items.remove (music);
        }

        public void get_sorted_musics (GenericArray<Music> musics) {
            musics.extend (items, (src) => src);
        }

        public void overwrite_to (ListStore store) {
            var musics = new GenericArray<Music> (items.length);
            get_sorted_musics (musics);
            store.splice (0, store.get_n_items (), (Object[]) musics.data);
        }

        public void set_cover_uri () {
            has_cover = false;
            foreach (var music in items) {
                if (music.has_cover) {
                    has_cover = true;
                    uri = music.uri;
                    break;
                }
            }
            if (!has_cover && items.length > 0) {
                uri = items[0].uri;
            }
        }

        public void set_list_uri (string uri) {
            list_uri = uri;
            _album_key = uri;
        }

        public void set_title (string title) {
            this.album = title;
            this.title = title;
            _title_key = title.collate_key_for_filename ();
        }
    }

    public class MusicLibrary : Object {
        private HashTable<unowned string, Music> _musics = new HashTable<unowned string, Music> (str_hash, str_equal);
        private HashTable<unowned string, Playlist> _playlists = new HashTable<unowned string, Playlist> (str_hash, str_equal);

        public bool empty {
            get {
                return _musics.length == 0 && _playlists.length == 0;
            }
        }

        public uint music_count {
            get {
                return _musics.length;
            }
        }

        public uint playlist_count {
            get {
                return _playlists.length;
            }
        }

        public bool add_music (Music music) {
            lock (_musics) {
#if VALA_56_10
                return _musics.insert (music.uri, music);
#else
                var prev = _musics.length;
                _musics.insert (music.uri, music);
                return _musics.length > prev;
#endif
            }
        }

        public Playlist add_playlist (Playlist playlist) {
            unowned string key;
            Playlist oldlist;
            lock (_playlists) {
                if (_playlists.lookup_extended (playlist.list_uri, out key, out oldlist)) {
                    if (oldlist != playlist)
                        oldlist.copy_from (playlist);
                    return oldlist;
                } else {
                    _playlists.insert (playlist.list_uri, playlist);
                }
            }
            return playlist;
        }

        public Playlist? get_playlist (string key) {
            lock (_playlists) {
                return _playlists[key];
            }
        }

        public void overwrite_playlists_to (ListStore store, string[]? order = null) {
            var arr = new GenericArray<Music> (_playlists.length);
            lock (_playlists) {
                _playlists.foreach ((uri, playlist) => arr.add (playlist));
            }
            if (order == null) {
                arr.sort (Music.compare_by_title);
                store.splice (0, store.get_n_items (), (Object[]) arr.data);
                return;
            }

            var by_uri = new HashTable<string, Music> (str_hash, str_equal);
            foreach (var music in arr) {
                by_uri[canonicalize_playlist_uri (((Playlist) music).list_uri)] = music;
            }

            var result = new GenericArray<Music> (arr.length);
            var used = new GenericSet<string> (str_hash, str_equal);
            foreach (var uri in order) {
                var canonical = canonicalize_playlist_uri (uri);
                if (by_uri.contains (canonical) && !used.contains (canonical)) {
                    result.add (by_uri[canonical]);
                    used.add (canonical);
                }
            }

            var unknown = new GenericArray<Music> (arr.length);
            foreach (var music in arr) {
                var canonical = canonicalize_playlist_uri (((Playlist) music).list_uri);
                if (!used.contains (canonical))
                    unknown.add (music);
            }
            unknown.sort (Music.compare_by_title);
            foreach (var music in unknown)
                result.add (music);

            store.splice (0, store.get_n_items (), (Object[]) result.data);
        }

        public void remove_music (Music music) {
            lock (_musics) {
                _musics.remove (music.uri);
            }
        }

        public bool remove_playlist (string key) {
            lock (_playlists) {
                return _playlists.remove (key);
            }
        }

        public bool remove_uri (string uri, GenericSet<Music> removed) {
            string key;
            Playlist oldlist;
            lock (_playlists) {
                if (_playlists.steal_extended (uri, out key, out oldlist)) {
                    oldlist.clear ();
                    return true;
                }
            }

            var prefix = uri + "/";
            uint n_removed = 0;
            lock (_musics) {
                n_removed = _musics.foreach_remove ((m_uri, music) => {
                    if (m_uri.has_prefix (prefix)) {
                        removed.add (music);
                        return true;
                    }
                    return false;
                });
            }
            return n_removed != 0;
        }

        public void remove_all () {
            lock (_musics) {
                _musics.remove_all ();
            }
            lock (_playlists) {
                _playlists.remove_all ();
            }
        }
    }

    public int find_item_in_model (ListModel model, Object? obj, int start_pos = 0) {
        var count = model.get_n_items ();
        for (var i = start_pos; i < count; i++) {
            if (model.get_item (i) == obj)
                return (int) i;
        }
        for (var i = 0; i < start_pos; i++) {
            if (model.get_item (i) == obj)
                return (int) i;
        }
        return -1;
    }

    public bool merge_items_to_store (ListStore store, GenericArray<Music> arr, ref uint position) {
        var first_pos = -1;
        var removed = remove_items_from_store (store, arr, out first_pos);
        if (position >= first_pos + removed)
            position -= removed;
        position = uint.min (position, store.get_n_items ());
        store.splice (position, 0, (Object[]) arr.data);
        return !(arr.length == 1 && arr[0] == store.get_item (first_pos));
    }

    // Move `from` to `to` with directional semantics: when moving down
// (from < to) the item lands after the target, when moving up (from > to)
// it lands before the target, matching track reordering inside playlists.
public bool move_item_in_store (ListStore store, uint from, uint to) {
    var count = store.get_n_items ();
    if (from >= count || to >= count || from == to)
        return false;
    var item = store.get_item (from);
    if (item == null)
        return false;
    store.remove (from);
    store.insert (to, (!)item);
    return true;
}

public int remove_items_from_store (ListStore store, GenericArray<Music> arr, out int first_pos = null) {
        var map = new GenericSet<Object?> (direct_hash, direct_equal);
        arr.foreach ((obj) => map.add (obj));
        var removed = 0;
        var first_removed = -1;
        var size = (int) store.get_n_items ();
        if (arr.length < size / 4) {
            for (var i = size - 1; i >= 0; i--) {
                var obj = store.get_item (i);
                if (map.contains (obj)) {
                    store.remove (i);
                    removed++;
                    first_removed = i;
                }
            }
        } else {
            var remain = new GenericArray<Music> (size);
            for (var i = 0; i < size; i++) {
                var obj = store.get_item (i);
                if (!map.contains (obj)) {
                    remain.add ((Music) obj);
                } else {
                    removed++;
                    if (first_removed == -1)
                        first_removed = i;
                }
            }
            store.splice (0, size, (Object[]) remain.data);
        }
        first_pos = first_removed;
        return removed;
    }

    // Keeps the first occurrence of each URI and returns how many entries
    // were removed. Order is preserved.
    public uint remove_duplicate_items_from_store (ListStore store) {
        var count = store.get_n_items ();
        var seen = new GenericSet<string> (str_hash, str_equal);
        var unique = new GenericArray<Music> (count);
        for (var i = 0; i < count; i++) {
            var music = (Music) store.get_item ((uint) i);
            if (!seen.contains (music.uri)) {
                seen.add (music.uri);
                unique.add (music);
            }
        }
        if (unique.length == count)
            return 0;
        store.splice (0, count, (Object[]) unique.data);
        return count - unique.length;
    }

    public void sort_music_array (GenericArray<Music> arr, uint sort_mode) {
        CompareFunc<Music> compare = Music.compare_by_order;
        switch (sort_mode) {
            case SortMode.ALBUM:
                compare = Music.compare_by_album; break;
            case SortMode.ARTIST:
                compare = Music.compare_by_artist; break;
            case SortMode.ARTIST_ALBUM:
                compare = Music.compare_by_artist_album; break;
            case SortMode.TITLE:
                compare = Music.compare_by_title; break;
            case SortMode.RECENT:
                compare = Music.compare_by_recent; break;
        }
        arr.sort (compare);
    }

    public void sort_music_store (ListStore store, uint sort_mode) {
        var count = store.get_n_items ();
        var arr = new GenericArray<Music> (count);
        for (var pos = 0; pos < count; pos++) {
            arr.add ((Music) store.get_item (pos));
        }
        sort_music_array (arr, sort_mode);
        store.splice (0, count, (Object[]) arr.data);
    }

    public Playlist to_playlist (Music[] musics, string? title = null) {
        var count = musics.length;
        var arr = new GenericArray<Music> (count);
        foreach (var music in musics) {
            if (music is Playlist) {
                ((Playlist) music).get_sorted_musics (arr);
            } else {
                arr.add (music);
            }
        }
        if (title == null && count == 1) {
            title = musics[0].title;
        }
        var playlist = new Playlist (title ?? _("Untitled"));
        arr.foreach ((music) => playlist.add_music (music));
        return playlist;
    }
}
