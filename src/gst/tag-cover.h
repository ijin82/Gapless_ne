#pragma once

#include <glib.h>

G_BEGIN_DECLS

gboolean gapless_write_mp3_cover (const char *path,
                                  const guint8 *data,
                                  gint data_len,
                                  const char *mime);

G_END_DECLS
