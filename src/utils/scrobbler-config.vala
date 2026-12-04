namespace G4 {

    namespace ScrobblerMode {
        public const string GET = "get";
        public const string FORM = "form";
        public const string JSON = "json";
    }

    namespace ScrobblerSource {
        public const string TITLE = "title";
        public const string ARTIST = "artist";
        public const string ALBUM = "album";
        public const string YEAR = "year";
        public const string DURATION = "duration";
        public const string BITRATE = "bitrate";
        public const string SAMPLE_RATE = "sample_rate";
        public const string COVER = "cover";
        public const string PLAYER = "player";
        public const string ARTIST_TITLE = "artist_title";
    }

    public string[] get_scrobbler_sources (bool include_cover = true) {
        if (include_cover) {
            return {
                ScrobblerSource.TITLE, ScrobblerSource.ARTIST, ScrobblerSource.ALBUM,
                ScrobblerSource.YEAR, ScrobblerSource.DURATION, ScrobblerSource.BITRATE,
                ScrobblerSource.SAMPLE_RATE, ScrobblerSource.COVER, ScrobblerSource.PLAYER,
                ScrobblerSource.ARTIST_TITLE,
            };
        }
        return {
            ScrobblerSource.TITLE, ScrobblerSource.ARTIST, ScrobblerSource.ALBUM,
            ScrobblerSource.YEAR, ScrobblerSource.DURATION, ScrobblerSource.BITRATE,
            ScrobblerSource.SAMPLE_RATE, ScrobblerSource.PLAYER,
            ScrobblerSource.ARTIST_TITLE,
        };
    }

    public string scrobbler_variable (string source) {
        return "var:" + source;
    }

    public string scrobbler_literal (string text) {
        return "lit:" + text;
    }

    public bool scrobbler_value_is_variable (string value) {
        return value.has_prefix ("var:");
    }

    public string scrobbler_value_source (string value) {
        return value.has_prefix ("var:") ? value.substring (4) : "";
    }

    public string scrobbler_value_literal_text (string value) {
        return value.has_prefix ("lit:") ? value.substring (4) : value;
    }
}
