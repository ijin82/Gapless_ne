namespace G4 {

    namespace CoverSearchEngine {
        public const string GOOGLE = "google";
        public const string YANDEX = "yandex";
        public const string DUCKDUCKGO = "duckduckgo";
        public const string BING = "bing";
    }

    public enum CoverSearchMode {
        ARTIST_ALBUM,
        ARTIST_TITLE,
    }

    public string build_cover_search_url (Music music, string engine, CoverSearchMode mode = CoverSearchMode.ARTIST_ALBUM) {
        var has_artist = music.artist.length > 0 && strcmp (music.artist, UNKNOWN_ARTIST) != 0;
        var has_album = music.album.length > 0 && strcmp (music.album, UNKNOWN_ALBUM) != 0;
        var has_title = music.title.length > 0;

        var query = new StringBuilder ();
        if (has_artist)
            query.append (music.artist);
        if (mode == CoverSearchMode.ARTIST_TITLE) {
            if (has_title) {
                if (query.len > 0)
                    query.append_c (' ');
                query.append (music.title);
            } else if (has_album) {
                if (query.len > 0)
                    query.append_c (' ');
                query.append (music.album);
            }
        } else if (has_album) {
            if (query.len > 0)
                query.append_c (' ');
            query.append (music.album);
        } else if (has_title && query.len == 0) {
            query.append (music.title);
        }
        if (query.len > 0)
            query.append_c (' ');
        query.append ("cover");

        var encoded = Uri.escape_string (query.str);
        switch (engine) {
            case CoverSearchEngine.YANDEX:
                return "https://yandex.ru/images/search?text=" + encoded;
            case CoverSearchEngine.DUCKDUCKGO:
                return "https://duckduckgo.com/?q=" + encoded + "&iax=images&ia=images";
            case CoverSearchEngine.BING:
                return "https://www.bing.com/images/search?q=" + encoded;
            default:
                return "https://www.google.com/search?tbm=isch&q=" + encoded;
        }
    }
}
