namespace G4 {

    namespace PlaybackMode {
        public const uint NORMAL = 0;      // Play to end of list, then stop
        public const uint REPEAT_ALL = 1;  // Loop entire playlist/library in order
        public const uint SHUFFLE = 2;     // Random without repeats until all played, then reshuffle forever
        public const uint REPEAT_ONE = 3;  // Loop current track forever
        public const uint MAX = 3;
    }

    public class PlaybackOrder : Object {
        private GenericArray<string> _history = new GenericArray<string> (64);
        private GenericSet<string> _played = new GenericSet<string> (str_hash, str_equal);
        private int _history_pos = -1;
        private string? _peeked_next_uri = null;

        public void reset () {
            _history.remove_range (0, _history.length);
            _played.remove_all ();
            _history_pos = -1;
            _peeked_next_uri = null;
        }

        public void sync_manual_selection (string? current_uri) {
            reset ();
            if (current_uri != null && ((!)current_uri).length > 0) {
                var uri = (!)current_uri;
                _history.add (uri);
                _played.add (uri);
                _history_pos = 0;
            }
        }

        public int peek_next (ListModel model, int current_index, uint mode) {
            var count = model.get_n_items ();
            if (count == 0)
                return -1;

            switch (mode) {
                case PlaybackMode.REPEAT_ONE:
                    return (current_index >= 0 && current_index < (int) count) ? current_index : -1;

                case PlaybackMode.NORMAL:
                    return (current_index >= 0 && current_index + 1 < (int) count) ? current_index + 1 : -1;

                case PlaybackMode.REPEAT_ALL:
                    return current_index >= 0 ? (current_index + 1) % (int) count : 0;

                case PlaybackMode.SHUFFLE:
                    ensure_initialized (model, current_index);

                    // 1. If we stepped backward in shuffle history, replay the next existing history track
                    var fwd_hist = find_next_history_slot (model);
                    if (fwd_hist != -1) {
                        return find_uri_in_model (model, _history[fwd_hist]);
                    }

                    // 2. Otherwise pick from remaining unplayed tracks (reusing cached peek if still valid)
                    var unplayed = collect_unplayed (model);
                    if (unplayed.length > 0) {
                        if (_peeked_next_uri != null) {
                            var cached_idx = find_uri_in_indices (model, unplayed, (!)_peeked_next_uri);
                            if (cached_idx != -1)
                                return cached_idx;
                        }
                        var chosen = unplayed[Random.int_range (0, (int) unplayed.length)];
                        _peeked_next_uri = get_uri_at (model, chosen);
                        return chosen;
                    }

                    // 3. All tracks in the playlist have been played -> preview first track of next cycle
                    var avoid_uri = get_current_uri (model, current_index);
                    if (_peeked_next_uri != null) {
                        var cached_idx = find_uri_in_model (model, (!)_peeked_next_uri);
                        if (cached_idx != -1 && (count == 1 || !uri_equal (_peeked_next_uri, avoid_uri)))
                            return cached_idx;
                    }
                    var next_idx = pick_random_avoiding (model, avoid_uri);
                    _peeked_next_uri = next_idx >= 0 ? get_uri_at (model, next_idx) : (string?) null;
                    return next_idx;

                default:
                    return -1;
            }
        }

        public int advance_next (ListModel model, int current_index, uint mode) {
            var count = model.get_n_items ();
            if (count == 0)
                return -1;

            switch (mode) {
                case PlaybackMode.REPEAT_ONE:
                    return (current_index >= 0 && current_index < (int) count) ? current_index : -1;

                case PlaybackMode.NORMAL:
                    return (current_index >= 0 && current_index + 1 < (int) count) ? current_index + 1 : -1;

                case PlaybackMode.REPEAT_ALL:
                    return current_index >= 0 ? (current_index + 1) % (int) count : 0;

                case PlaybackMode.SHUFFLE:
                    ensure_initialized (model, current_index);

                    // 1. Replay recorded forward history if available (skipping deleted tracks)
                    var fwd_hist = find_next_history_slot (model);
                    if (fwd_hist != -1) {
                        _history_pos = fwd_hist;
                        _peeked_next_uri = null;
                        return find_uri_in_model (model, _history[fwd_hist]);
                    }

                    // 2. Pick a random unplayed track from the current playlist
                    var unplayed = collect_unplayed (model);
                    if (unplayed.length > 0) {
                        int chosen = -1;
                        if (_peeked_next_uri != null) {
                            chosen = find_uri_in_indices (model, unplayed, (!)_peeked_next_uri);
                        }
                        if (chosen == -1) {
                            chosen = unplayed[Random.int_range (0, (int) unplayed.length)];
                        }
                        var uri = get_uri_at (model, chosen);
                        if (uri != null) {
                            _history.add ((!)uri);
                            _played.add ((!)uri);
                            _history_pos = (int) _history.length - 1;
                        }
                        _peeked_next_uri = null;
                        return chosen;
                    }

                    // 3. All tracks have been played -> reset flags and history, start a fresh shuffle cycle
                    var avoid_uri = get_current_uri (model, current_index);
                    var cached_peek = _peeked_next_uri;
                    reset ();

                    int next_idx = -1;
                    if (cached_peek != null) {
                        var idx = find_uri_in_model (model, (!)cached_peek);
                        if (idx != -1 && (count == 1 || !uri_equal (cached_peek, avoid_uri)))
                            next_idx = idx;
                    }
                    if (next_idx == -1) {
                        next_idx = pick_random_avoiding (model, avoid_uri);
                    }
                    var next_uri = next_idx >= 0 ? get_uri_at (model, next_idx) : (string?) null;
                    if (next_uri != null) {
                        _history.add ((!)next_uri);
                        _played.add ((!)next_uri);
                        _history_pos = 0;
                    }
                    return next_idx;

                default:
                    return -1;
            }
        }

        public int advance_prev (ListModel model, int current_index, uint mode) {
            var count = model.get_n_items ();
            if (count == 0)
                return -1;

            switch (mode) {
                case PlaybackMode.REPEAT_ONE:
                    return (current_index >= 0 && current_index < (int) count) ? current_index : -1;

                case PlaybackMode.NORMAL:
                    return current_index > 0 ? current_index - 1 : 0;

                case PlaybackMode.REPEAT_ALL:
                    return current_index > 0 ? current_index - 1 : (int) count - 1;

                case PlaybackMode.SHUFFLE:
                    ensure_initialized (model, current_index);

                    // Walk backward through played shuffle history, skipping any deleted tracks
                    for (var i = _history_pos - 1; i >= 0; i--) {
                        var idx = find_uri_in_model (model, _history[i]);
                        if (idx != -1) {
                            _history_pos = i;
                            _peeked_next_uri = null;
                            return idx;
                        }
                    }

                    // Already at the start of the shuffle history: restart current track if still present
                    return (current_index >= 0 && current_index < (int) count) ? current_index : -1;

                default:
                    return current_index;
            }
        }

        private void ensure_initialized (ListModel model, int current_index) {
            if (_history.length == 0) {
                var uri = get_uri_at (model, current_index);
                if (uri != null && ((!)uri).length > 0) {
                    _history.add ((!)uri);
                    _played.add ((!)uri);
                    _history_pos = 0;
                }
            }
        }

        private int find_next_history_slot (ListModel model) {
            for (var i = _history_pos + 1; i < (int) _history.length; i++) {
                if (find_uri_in_model (model, _history[i]) != -1)
                    return i;
            }
            return -1;
        }

        private GenericArray<int> collect_unplayed (ListModel model) {
            var count = model.get_n_items ();
            var unplayed = new GenericArray<int> (count);
            for (uint i = 0; i < count; i++) {
                var music = model.get_item (i) as Music;
                if (music != null && !_played.contains (((!)music).uri)) {
                    unplayed.add ((int) i);
                }
            }
            return unplayed;
        }

        private string? get_current_uri (ListModel model, int current_index) {
            var uri = get_uri_at (model, current_index);
            if (uri != null)
                return uri;
            if (_history_pos >= 0 && _history_pos < (int) _history.length)
                return _history[_history_pos];
            return null;
        }

        private static string? get_uri_at (ListModel model, int index) {
            if (index < 0 || index >= (int) model.get_n_items ())
                return null;
            var music = model.get_item ((uint) index) as Music;
            return music?.uri;
        }

        private static int find_uri_in_model (ListModel model, string uri) {
            var count = model.get_n_items ();
            for (uint i = 0; i < count; i++) {
                var music = model.get_item (i) as Music;
                if (music != null && ((!)music).uri == uri)
                    return (int) i;
            }
            return -1;
        }

        private static int find_uri_in_indices (ListModel model, GenericArray<int> indices, string uri) {
            for (var i = 0; i < indices.length; i++) {
                var idx = indices[i];
                var u = get_uri_at (model, idx);
                if (u != null && (!)u == uri)
                    return idx;
            }
            return -1;
        }

        private static bool uri_equal (string? a, string? b) {
            if (a == null)
                return b == null;
            if (b == null)
                return false;
            return strcmp ((!)a, (!)b) == 0;
        }

        private static int pick_random_avoiding (ListModel model, string? avoid_uri) {
            var count = (int) model.get_n_items ();
            if (count == 0)
                return -1;
            if (count == 1 || avoid_uri == null)
                return Random.int_range (0, count);

            var candidates = new GenericArray<int> (count);
            for (var i = 0; i < count; i++) {
                var u = get_uri_at (model, i);
                if (!uri_equal (u, avoid_uri))
                    candidates.add (i);
            }
            if (candidates.length == 0)
                return Random.int_range (0, count);
            return candidates[Random.int_range (0, (int) candidates.length)];
        }
    }
}
