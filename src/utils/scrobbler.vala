namespace G4 {

    public class Scrobbler : Object {
        public const uint TIMEOUT_SECONDS = 7;

        public signal void error_changed (string? message);

        public Settings settings;
        public ScrobblerTracker tracker = new ScrobblerTracker ();

        private Soup.Session _session = new Soup.Session ();
        private bool _sending = false;
        private string? _error = null;

        public string? last_error {
            get { return _error; }
        }

        public Scrobbler (Settings settings) {
            this.settings = settings;
            _session.timeout = TIMEOUT_SECONDS;
            reload_settings ();
        }

        public void reload_settings () {
            tracker.enabled = settings.get_boolean ("scrobbler-enabled");
            tracker.reset_session ();
            _error = null;
            error_changed (null);
        }

        public void update (Music? music, Gst.ClockTime position, Gst.ClockTime duration, bool playing) {
            tracker.enabled = settings.get_boolean ("scrobbler-enabled");
            var uri = music?.uri;
            var position_sec = position == Gst.CLOCK_TIME_NONE ? 0 : (int64) (position / Gst.SECOND);
            var duration_sec = duration == Gst.CLOCK_TIME_NONE ? 0 : (int64) (duration / Gst.SECOND);
            if (tracker.update (uri, playing, position_sec, duration_sec, get_monotonic_time ())
                    && music != null && !_sending) {
                send_async.begin ((! )music, duration);
            }
        }

        public void force_if_ready (Music music, Gst.ClockTime position, Gst.ClockTime duration) {
            var duration_sec = duration == Gst.CLOCK_TIME_NONE ? 0 : (int64) (duration / Gst.SECOND);
            var position_sec = position == Gst.CLOCK_TIME_NONE ? 0 : (int64) (position / Gst.SECOND);
            if (position_sec >= 20 && !_sending
                    && tracker.force_ready (music.uri, duration_sec, get_monotonic_time ())) {
                send_async.begin (music, duration);
            }
        }

        private async void send_async (Music music, Gst.ClockTime duration) {
            _sending = true;
            var uri = music.uri;
            string? error = null;
            try {
                File? external_cover = null;
                var cover_uri = music.cover_uri;
                if (cover_uri != null && ((! )cover_uri).length > 0) {
                    var file = File.new_for_uri ((! )cover_uri);
                    if (file.is_native ())
                        external_cover = file;
                }
                var variables = yield collect_scrobbler_variables (music, duration, external_cover);
                var header_names = settings.get_strv ("scrobbler-header-names");
                var header_values = settings.get_strv ("scrobbler-header-values");
                var field_names = settings.get_strv ("scrobbler-field-names");
                var field_values = settings.get_strv ("scrobbler-field-values");
                var headers = build_scrobbler_pairs (header_names, header_values, variables);
                var fields = build_scrobbler_pairs (field_names, field_values, variables);
                var mode = settings.get_string ("scrobbler-mode");
                var url = settings.get_string ("scrobbler-url").strip ();
                if (!url.has_prefix ("http://") && !url.has_prefix ("https://"))
                    throw new IOError.INVALID_ARGUMENT (_("Invalid scrobbler URL"));

                var is_get = strcmp (mode, ScrobblerMode.GET) == 0;
                var is_json = strcmp (mode, ScrobblerMode.JSON) == 0;
                string? body = null;
                string? query = null;
                if (is_get) {
                    query = build_scrobbler_query (fields);
                } else if (is_json) {
                    body = build_scrobbler_json (fields);
                } else {
                    body = build_scrobbler_form (fields);
                }

                var final_url = url;
                if (is_get && query != null && ((! )query).length > 0) {
                    var separator = url.contains ("?") ? "&" : "?";
                    final_url = url + separator + (! )query;
                }
                var message = new Soup.Message (is_get ? "GET" : "POST", final_url);
                foreach (var header in headers) {
                    if (!header.is_cover && header.name.length > 0)
                        message.request_headers.append (header.name, header.value);
                }
                if (!is_get && body != null) {
                    var content_type = is_json ? "application/json" : "application/x-www-form-urlencoded";
                    message.set_request_body_from_bytes (content_type, new Bytes.static ((uint8[]) ((! )body).data));
                }

                var response = yield _session.send_and_read_async (message, Priority.DEFAULT, null);
                var status = (uint) message.get_status ();
                var response_data = response.get_data ();
                var response_body = response_data != null ? (string) ((! )response_data) : "";
                if (response_body.length > 4096)
                    response_body = response_body.substring (0, 4096) + "…";
                if (status < 200 || status >= 300) {
                    error = @"HTTP $status: $response_body";
                }
            } catch (Error e) {
                error = e.message;
            }

            _sending = false;
            if (strcmp (tracker.uri, uri) == 0) {
                if (error == null) {
                    tracker.on_success ();
                    set_error (null);
                } else {
                    tracker.on_failure (get_monotonic_time ());
                    set_error (error);
                }
            }
        }

        private void set_error (string? message) {
            if (strcmp (_error ?? "", message ?? "") == 0)
                return;
            _error = message;
            error_changed (message);
        }
    }
}
