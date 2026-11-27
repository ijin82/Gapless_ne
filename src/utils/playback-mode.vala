namespace G4 {

    namespace PlaybackMode {
        public const uint NORMAL = 0;      // Play to end of list, then stop
        public const uint REPEAT_ALL = 1;  // Loop entire playlist/library in order
        public const uint SHUFFLE = 2;     // Random without repeats until all played, then reshuffle forever
        public const uint REPEAT_ONE = 3;  // Loop current track forever
        public const uint MAX = 3;
    }

    public class PlaybackOrder : Object {
        private uint[] _deck = {};
        private uint[] _next_deck = {};
        private int _deck_pos = -1;
        private uint _deck_count = 0;

        public void reset () {
            _deck = {};
            _next_deck = {};
            _deck_pos = -1;
            _deck_count = 0;
        }

        public void sync_manual_index (int current_index, uint count) {
            if (count == 0 || current_index < 0 || current_index >= (int) count) {
                reset ();
                return;
            }
            if (_deck_count != count || _deck.length != (int) count || _deck_pos < 0 || _deck_pos >= _deck.length) {
                rebuild_deck (count, (uint) current_index);
                return;
            }
            for (var i = 0; i < _deck.length; i++) {
                if (_deck[i] == (uint) current_index) {
                    if (i > _deck_pos) {
                        // Mark this unplayed track as played in the current iteration
                        _deck_pos++;
                        var tmp = _deck[_deck_pos];
                        _deck[_deck_pos] = _deck[i];
                        _deck[i] = tmp;
                        _next_deck = {};
                    }
                    return;
                }
            }
            rebuild_deck (count, (uint) current_index);
        }

        public int peek_next (int current_index, uint count, uint mode) {
            if (count == 0 || current_index < 0 || current_index >= (int) count)
                return -1;

            switch (mode) {
                case PlaybackMode.REPEAT_ONE:
                    return current_index;

                case PlaybackMode.NORMAL:
                    return current_index + 1 < (int) count ? current_index + 1 : -1;

                case PlaybackMode.REPEAT_ALL:
                    return (current_index + 1) % (int) count;

                case PlaybackMode.SHUFFLE:
                    ensure_deck (count, (uint) current_index);
                    if (_deck_pos + 1 < _deck.length) {
                        return (int) _deck[_deck_pos + 1];
                    }
                    if (_next_deck.length != (int) count) {
                        _next_deck = generate_shuffled_deck (count, (int) _deck[_deck_pos]);
                    }
                    return _next_deck.length > 0 ? (int) _next_deck[0] : -1;

                default:
                    return -1;
            }
        }

        public int advance_next (int current_index, uint count, uint mode) {
            if (count == 0 || current_index < 0 || current_index >= (int) count)
                return -1;

            switch (mode) {
                case PlaybackMode.REPEAT_ONE:
                    return current_index;

                case PlaybackMode.NORMAL:
                    return current_index + 1 < (int) count ? current_index + 1 : -1;

                case PlaybackMode.REPEAT_ALL:
                    return (current_index + 1) % (int) count;

                case PlaybackMode.SHUFFLE:
                    ensure_deck (count, (uint) current_index);
                    if (_deck_pos + 1 < _deck.length) {
                        _deck_pos++;
                        return (int) _deck[_deck_pos];
                    }
                    if (_next_deck.length != (int) count) {
                        _next_deck = generate_shuffled_deck (count, (int) _deck[_deck_pos]);
                    }
                    _deck = _next_deck;
                    _next_deck = {};
                    _deck_pos = 0;
                    return _deck.length > 0 ? (int) _deck[0] : -1;

                default:
                    return -1;
            }
        }

        public int advance_prev (int current_index, uint count, uint mode) {
            if (count == 0 || current_index < 0 || current_index >= (int) count)
                return -1;

            switch (mode) {
                case PlaybackMode.REPEAT_ONE:
                    return current_index;

                case PlaybackMode.NORMAL:
                    return current_index > 0 ? current_index - 1 : 0;

                case PlaybackMode.REPEAT_ALL:
                    return current_index > 0 ? current_index - 1 : (int) count - 1;

                case PlaybackMode.SHUFFLE:
                    // In shuffle mode, both Next and Previous pick the next unplayed random track
                    return advance_next (current_index, count, PlaybackMode.SHUFFLE);

                default:
                    return current_index;
            }
        }

        private void ensure_deck (uint count, uint current_index) {
            if (_deck_count != count || _deck.length != (int) count || _deck_pos < 0 || _deck_pos >= _deck.length) {
                rebuild_deck (count, current_index);
            }
        }

        private void rebuild_deck (uint count, uint current_index) {
            _deck = generate_shuffled_deck (count, -1);
            // Place current_index at position 0 so it is not repeated in this cycle
            for (var i = 0; i < _deck.length; i++) {
                if (_deck[i] == current_index) {
                    var tmp = _deck[0];
                    _deck[0] = _deck[i];
                    _deck[i] = tmp;
                    break;
                }
            }
            _next_deck = {};
            _deck_pos = 0;
            _deck_count = count;
        }

        private static uint[] generate_shuffled_deck (uint count, int avoid_first) {
            var arr = new uint[count];
            for (uint i = 0; i < count; i++) {
                arr[i] = i;
            }
            // Fisher-Yates shuffle
            for (int i = (int) count - 1; i > 0; i--) {
                var j = Random.int_range (0, i + 1);
                var tmp = arr[i];
                arr[i] = arr[j];
                arr[j] = tmp;
            }
            // Avoid playing the same track twice in a row across cycle boundaries
            if (count > 1 && avoid_first >= 0 && arr[0] == (uint) avoid_first) {
                var swap_idx = Random.int_range (1, (int) count);
                var tmp = arr[0];
                arr[0] = arr[swap_idx];
                arr[swap_idx] = tmp;
            }
            return arr;
        }
    }
}
