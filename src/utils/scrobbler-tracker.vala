namespace G4 {

    public class ScrobblerTracker : Object {
        public const int64 PLAY_THRESHOLD_US = 20 * 1000 * 1000;
        public const int64 RETRY_DELAY_US = 5 * 1000 * 1000;
        public const uint MAX_ATTEMPTS = 3;

        public bool enabled = false;
        public bool failed = false;
        public bool sent = false;
        public uint attempts = 0;

        private string _uri = "";
        private bool _playing = false;
        private bool _waiting = false;
        private bool _has_update = false;
        private int64 _elapsed_us = 0;
        private int64 _last_position = 0;
        private int64 _last_update_us = 0;
        private int64 _next_attempt_us = 0;

        public string uri {
            get { return _uri; }
        }

        public void reset_session () {
            failed = false;
            reset_instance ();
            _uri = "";
        }

        private void reset_instance () {
            sent = false;
            attempts = 0;
            _waiting = false;
            _elapsed_us = 0;
            _last_position = 0;
            _last_update_us = 0;
            _has_update = false;
            _next_attempt_us = 0;
        }

        public bool force_ready (string uri, int64 duration_sec, int64 now_us) {
            if (!enabled || failed || sent || _waiting || attempts >= MAX_ATTEMPTS || duration_sec < 20)
                return false;
            if (strcmp (uri, _uri) != 0) {
                _uri = uri;
                reset_instance ();
            }
            _playing = true;
            _elapsed_us = PLAY_THRESHOLD_US;
            _waiting = true;
            attempts++;
            _next_attempt_us = now_us + RETRY_DELAY_US;
            return true;
        }

        public void on_success () {
            sent = true;
            _waiting = false;
        }

        public void on_failure (int64 now_us = 0) {
            _waiting = false;
            _next_attempt_us = now_us > 0 ? now_us + RETRY_DELAY_US : get_monotonic_time () + RETRY_DELAY_US;
            if (attempts >= MAX_ATTEMPTS)
                failed = true;
        }

        public bool update (string? uri, bool playing, int64 position_sec, int64 duration_sec, int64 now_us) {
            if (!enabled || uri == null) {
                _playing = false;
                return false;
            }
            var track_uri = (!) uri;
            if (strcmp (track_uri, _uri) != 0) {
                _uri = track_uri;
                reset_instance ();
                _playing = false;
            }

            if (playing && _last_position > 5 && position_sec < 2) {
                // The same track restarted (Repeat One or a manual seek to 0).
                reset_instance ();
                _playing = false;
            }
            _last_position = position_sec;

            if (!playing) {
                _playing = false;
                _has_update = false;
                _elapsed_us = 0;
                _last_update_us = now_us;
                return false;
            }
            if (!_playing) {
                _playing = true;
                _has_update = true;
                _elapsed_us = 0;
                _last_update_us = now_us;
                return false;
            }

            if (_has_update)
                _elapsed_us += int64.max (now_us - _last_update_us, 0);
            _has_update = true;
            _last_update_us = now_us;

            if (failed || sent || _waiting || duration_sec < 20)
                return false;
            if (_elapsed_us < PLAY_THRESHOLD_US || now_us < _next_attempt_us)
                return false;

            _waiting = true;
            attempts++;
            _next_attempt_us = now_us + RETRY_DELAY_US;
            return true;
        }
    }
}
