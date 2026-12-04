namespace G4 {

    public class ScrobblerPair : Object {
        public string name;
        public string value;
        public bool numeric;
        public bool is_cover;

        public ScrobblerPair (string name, string value, bool numeric = false, bool is_cover = false) {
            this.name = name;
            this.value = value;
            this.numeric = numeric;
            this.is_cover = is_cover;
        }
    }

    public bool scrobbler_source_is_numeric (string source) {
        return strcmp (source, ScrobblerSource.YEAR) == 0
            || strcmp (source, ScrobblerSource.DURATION) == 0
            || strcmp (source, ScrobblerSource.BITRATE) == 0
            || strcmp (source, ScrobblerSource.SAMPLE_RATE) == 0;
    }

    public GenericArray<ScrobblerPair> build_scrobbler_pairs (string[] names, string[] values,
            HashTable<string, string> variables) {
        var pairs = new GenericArray<ScrobblerPair> (names.length);
        for (var i = 0; i < names.length; i++) {
            var name = names[i];
            var value = i < values.length ? values[i] : "";
            var numeric = false;
            var is_cover = false;
            string resolved = "";
            if (scrobbler_value_is_variable (value)) {
                var source = scrobbler_value_source (value);
                resolved = ((string?) variables.lookup (source)) ?? "";
                numeric = scrobbler_source_is_numeric (source) && resolved.length > 0;
                is_cover = strcmp (source, ScrobblerSource.COVER) == 0;
            } else {
                resolved = scrobbler_value_literal_text (value);
            }
            pairs.add (new ScrobblerPair (name, resolved, numeric, is_cover));
        }
        return pairs;
    }

    private static string json_escape (string value) {
        var sb = new StringBuilder ();
        for (var i = 0; i < value.length; i++) {
            var ch = (uint8) value[i];
            switch (ch) {
                case '"': sb.append ("\\\""); break;
                case '\\': sb.append ("\\\\"); break;
                case '\n': sb.append ("\\n"); break;
                case '\r': sb.append ("\\r"); break;
                case '\t': sb.append ("\\t"); break;
                case '\b': sb.append ("\\b"); break;
                case '\f': sb.append ("\\f"); break;
                default:
                    if (ch < 0x20)
                        sb.append_printf ("\\u%04x", (uint) ch);
                    else
                        sb.append_c ((char) ch);
                    break;
            }
        }
        return sb.str;
    }

    public string build_scrobbler_json (GenericArray<ScrobblerPair> pairs) {
        var sb = new StringBuilder ("{");
        for (var i = 0; i < pairs.length; i++) {
            if (i > 0)
                sb.append (",");
            var pair = pairs[i];
            sb.append ("\"");
            sb.append (json_escape (pair.name));
            sb.append ("\":");
            if (pair.numeric) {
                sb.append (pair.value);
            } else {
                sb.append ("\"");
                sb.append (json_escape (pair.value));
                sb.append ("\"");
            }
        }
        sb.append ("}");
        return sb.str;
    }

    private static string form_escape (string value) {
        return Uri.escape_string (value, null, true);
    }

    public string build_scrobbler_form (GenericArray<ScrobblerPair> pairs) {
        var sb = new StringBuilder ();
        for (var i = 0; i < pairs.length; i++) {
            if (i > 0)
                sb.append ("&");
            var pair = pairs[i];
            sb.append (form_escape (pair.name));
            sb.append ("=");
            sb.append (form_escape (pair.value));
        }
        return sb.str;
    }

    public string build_scrobbler_query (GenericArray<ScrobblerPair> pairs) {
        var sb = new StringBuilder ();
        var first = true;
        foreach (var pair in pairs) {
            if (pair.is_cover)
                continue;
            if (!first)
                sb.append ("&");
            first = false;
            sb.append (form_escape (pair.name));
            sb.append ("=");
            sb.append (form_escape (pair.value));
        }
        return sb.str;
    }
}
