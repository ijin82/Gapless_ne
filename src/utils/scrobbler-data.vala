namespace G4 {

    public async HashTable<string, string> collect_scrobbler_variables (Music music, Gst.ClockTime duration, File? external_cover = null) {
        var variables = new HashTable<string, string> (str_hash, str_equal);
        variables[ScrobblerSource.TITLE] = music.title;
        variables[ScrobblerSource.ARTIST] = music.artist;
        variables[ScrobblerSource.ALBUM] = music.album;
        variables[ScrobblerSource.YEAR] = music.date / 400 > 0 ? (music.date / 400).to_string () : "";
        variables[ScrobblerSource.DURATION] = duration == Gst.CLOCK_TIME_NONE
            ? "0" : (duration / Gst.SECOND).to_string ();
        variables[ScrobblerSource.PLAYER] = @"Gapless Neuro $(Config.VERSION)";
        variables[ScrobblerSource.ARTIST_TITLE] = strcmp (music.artist, UNKNOWN_ARTIST) == 0
            ? music.title : @"$(music.artist) — $(music.title)";
        variables[ScrobblerSource.BITRATE] = "";
        variables[ScrobblerSource.SAMPLE_RATE] = "";
        variables[ScrobblerSource.COVER] = "";

        var uri = music.uri;
        var cover_path = external_cover?.get_path ();
        var values = new string?[3] { null, null, null };
        yield run_async<void> (() => {
            var file = File.new_for_uri (uri);
            var tags = parse_gst_tags (file);
            Gst.Sample? sample = tags != null ? parse_image_from_tag_list ((! )tags) : null;
            var bitrate = 0;
            var sample_rate = 0;
            try {
                var discoverer = new Gst.PbUtils.Discoverer (7 * Gst.SECOND);
                var info = discoverer.discover_uri (uri);
                var audio_streams = info.get_audio_streams ();
                if (audio_streams.length () > 0) {
                    var audio = (Gst.PbUtils.DiscovererAudioInfo) audio_streams.nth_data (0);
                    bitrate = (int) audio.get_bitrate ();
                    sample_rate = (int) audio.get_sample_rate ();
                }
            } catch (Error e) {
            }
            if (bitrate > 0)
                values[0] = (bitrate / 1000).to_string ();
            if (sample_rate > 0)
                values[1] = "%.1f".printf (sample_rate / 1000.0).replace (",", ".");

            Gdk.Pixbuf? pixbuf = null;
            if (cover_path != null && ((! )cover_path).length > 0) {
                try {
                    pixbuf = new Gdk.Pixbuf.from_file ((! )cover_path);
                } catch (Error e) {
                }
            } else if (sample != null) {
                pixbuf = pixbuf_from_sample ((! )sample);
            }
            if (pixbuf != null) {
                var square = center_crop_square ((! )pixbuf);
                try {
                    string mime;
                    var data = pixbuf_to_cover_bytes (square, out mime);
                    values[2] = Base64.encode (data);
                } catch (Error e) {
                }
            }
        }, false, true);

        if (values[0] != null)
            variables[ScrobblerSource.BITRATE] = (!)values[0];
        if (values[1] != null)
            variables[ScrobblerSource.SAMPLE_RATE] = (!)values[1];
        if (values[2] != null)
            variables[ScrobblerSource.COVER] = (!)values[2];
        return variables;
    }

    private static Gdk.Pixbuf? pixbuf_from_sample (Gst.Sample sample) {
        var buffer = sample.get_buffer ();
        Gst.MapInfo? info = null;
        try {
            if (buffer?.map (out info, Gst.MapFlags.READ) ?? false) {
                var bytes = new Bytes.static (info?.data);
                var stream = new MemoryInputStream.from_bytes (bytes);
                return new Gdk.Pixbuf.from_stream (stream);
            }
        } catch (Error e) {
        } finally {
            if (info != null)
                buffer?.unmap ((! )info);
        }
        return null;
    }
}
