namespace G4 {

    public class CoverPayload : Object {
        public uint8[] data;
        public string mime;

        public CoverPayload (uint8[] data, string mime) {
            this.data = data;
            this.mime = mime;
        }
    }

    // Crops the largest centered square and shrinks it to at most max_size.
    // Images smaller than max_size are not upscaled.
    public Gdk.Pixbuf center_crop_square (Gdk.Pixbuf pixbuf, int max_size = 320) {
        var width = pixbuf.get_width ();
        var height = pixbuf.get_height ();
        var side = int.min (width, height);
        var x = (width - side) / 2;
        var y = (height - side) / 2;

        var square = new Gdk.Pixbuf (Gdk.Colorspace.RGB, pixbuf.get_has_alpha (), 8, side, side);
        pixbuf.copy_area (x, y, side, side, square, 0, 0);

        if (side > max_size) {
            var scaled = square.scale_simple (max_size, max_size, Gdk.InterpType.BILINEAR);
            if (scaled != null)
                return (!)scaled;
        }
        return square;
    }

    // Keeps transparency as PNG; opaque images are encoded as JPEG q90.
    public uint8[] pixbuf_to_cover_bytes (Gdk.Pixbuf pixbuf, out string mime) throws Error {
        uint8[] buffer;
        if (pixbuf.get_has_alpha ()) {
            if (!pixbuf.save_to_bufferv (out buffer, "png", null, null))
                throw new IOError.FAILED ("Failed to encode PNG cover");
            mime = "image/png";
        } else {
            if (!pixbuf.save_to_bufferv (out buffer, "jpeg", { "quality" }, { "90" }))
                throw new IOError.FAILED ("Failed to encode JPEG cover");
            mime = "image/jpeg";
        }
        return buffer;
    }

    public CoverPayload create_cover_payload (File image) throws Error {
        var path = image.get_path ();
        if (path == null || ((! )path).length == 0)
            throw new IOError.INVALID_ARGUMENT ("Cover image must be a local file");

        var pixbuf = new Gdk.Pixbuf.from_file ((! )path);
        var square = center_crop_square (pixbuf);
        string mime;
        var data = pixbuf_to_cover_bytes (square, out mime);
        return new CoverPayload (data, mime);
    }
}
