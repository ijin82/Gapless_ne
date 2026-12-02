[CCode (cheader_filename = "tag-cover.h")]
namespace TagCover {
    [CCode (cname = "gapless_write_mp3_cover")]
    public static bool write_mp3_cover (string path,
                                        [CCode (array_length = false)] uint8[] data,
                                        int data_len,
                                        string mime);
}
