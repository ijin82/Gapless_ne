namespace G4 {

    public const int COVER_MIN_SIZE = 200;
    public const int COVER_MAX_SIZE = 320;

    public class CoverPayload : Object {
        public uint8[] data;
        public string mime;

        public CoverPayload (uint8[] data, string mime) {
            this.data = data;
            this.mime = mime;
        }
    }

    // Crops the largest centered square, flattens transparency onto white,
    // and shrinks it to at most COVER_MAX_SIZE. Smaller images are not
    // upscaled; callers must enforce COVER_MIN_SIZE beforehand.
    public Gdk.Pixbuf center_crop_square (Gdk.Pixbuf pixbuf, int max_size = COVER_MAX_SIZE) {
        var width = pixbuf.get_width ();
        var height = pixbuf.get_height ();
        var side = int.min (width, height);
        var x = (width - side) / 2;
        var y = (height - side) / 2;

        var cropped = new Gdk.Pixbuf (Gdk.Colorspace.RGB, pixbuf.get_has_alpha (), 8, side, side);
        pixbuf.copy_area (x, y, side, side, cropped, 0, 0);

        Gdk.Pixbuf square;
        if (cropped.get_has_alpha ()) {
            var flattened = new Gdk.Pixbuf (Gdk.Colorspace.RGB, false, 8, side, side);
            flattened.fill (0xffffffffu);
            cropped.composite (flattened, 0, 0, side, side, 0, 0, 1, 1, Gdk.InterpType.NEAREST, 255);
            square = flattened;
        } else {
            square = cropped;
        }

        if (side > max_size) {
            var scaled = square.scale_simple (max_size, max_size, Gdk.InterpType.BILINEAR);
            if (scaled != null)
                return (!)scaled;
        }
        return square;
    }

    public uint8[] pixbuf_to_cover_bytes (Gdk.Pixbuf pixbuf, out string mime) throws Error {
        uint8[] buffer;
        if (!pixbuf.save_to_bufferv (out buffer, "jpeg", { "quality" }, { "90" }))
            throw new IOError.FAILED (_("Failed to change cover"));
        mime = "image/jpeg";
        return buffer;
    }

    public GenericArray<File> find_image_files (File folder) throws Error {
        var images = new GenericArray<File> (32);
        var enumerator = folder.enumerate_children (
            FileAttribute.STANDARD_NAME + "," + FileAttribute.STANDARD_CONTENT_TYPE,
            FileQueryInfoFlags.NONE);
        FileInfo? info = null;
        while ((info = enumerator.next_file ()) != null) {
            unowned var file_info = (!)info;
            unowned var ctype = file_info.get_content_type () ?? "";
            if (!ContentType.is_mime_type (ctype, "image/*"))
                continue;
            var name = file_info.get_name ();
            if (name.length > 0)
                images.add (folder.get_child (name));
        }
        return images;
    }

    public int[] shuffled_indices (int count) {
        var result = new int[count];
        for (var i = 0; i < count; i++)
            result[i] = i;
        for (var i = count - 1; i > 0; i--) {
            var j = GLib.Random.int_range (0, i + 1);
            var tmp = result[i];
            result[i] = result[j];
            result[j] = tmp;
        }
        return result;
    }

    public CoverPayload create_cover_payload (File image) throws Error {
        var path = image.get_path ();
        if (path == null || ((! )path).length == 0)
            throw new IOError.INVALID_ARGUMENT ("Cover image must be a local file");

        var pixbuf = new Gdk.Pixbuf.from_file ((! )path);
        if (int.min (pixbuf.get_width (), pixbuf.get_height ()) < COVER_MIN_SIZE)
            throw new IOError.INVALID_ARGUMENT (_("Cover image must be at least 200×200"));

        var square = center_crop_square (pixbuf);
        string mime;
        var data = pixbuf_to_cover_bytes (square, out mime);
        return new CoverPayload (data, mime);
    }
}
