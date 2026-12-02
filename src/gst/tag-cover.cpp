#include "tag-cover.h"

#include <mpegfile.h>
#include <id3v2tag.h>
#include <attachedpictureframe.h>
#include <tstring.h>
#include <tbytevector.h>

extern "C" gboolean
gapless_write_mp3_cover (const char *path,
                         const guint8 *data,
                         gint data_len,
                         const char *mime)
{
    if (path == nullptr || data == nullptr || data_len <= 0 || mime == nullptr)
        return FALSE;

    TagLib::MPEG::File file (path);
    if (!file.isValid ())
        return FALSE;

    TagLib::ID3v2::Tag *tag = file.ID3v2Tag (true);
    if (tag == nullptr)
        return FALSE;

    tag->removeFrames ("APIC");

    auto *frame = new TagLib::ID3v2::AttachedPictureFrame ();
    frame->setMimeType (TagLib::String (mime, TagLib::String::Latin1));
    frame->setType (TagLib::ID3v2::AttachedPictureFrame::FrontCover);
    frame->setDescription (TagLib::String ("Cover", TagLib::String::Latin1));
    frame->setPicture (TagLib::ByteVector (reinterpret_cast<const char *> (data),
                                           static_cast<unsigned int> (data_len)));
    tag->addFrame (frame);

    return file.save () ? TRUE : FALSE;
}
