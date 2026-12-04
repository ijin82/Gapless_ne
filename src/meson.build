
sources = [
  'action-handles.vala',
  'application.vala',
  'config.vapi',
  'main.vala',
  'gst/ape-demux.c',
  'gst/gst-player.vala',
  'gst/peak-calculator.vala',
  'gst/tag-parser.vala',
  'gst/tag-cover.cpp',
  'ui/dialogs.vala',
  'ui/leaflet.vala',
  'ui/mini-bar.vala',
  'ui/music-list.vala',
  'ui/music-widgets.vala',
  'ui/narrow-bar.vala',
  'ui/paintables.vala',
  'ui/peak-bar.vala',
  'ui/play-bar.vala',
  'ui/play-panel.vala',
  'ui/playlist-dialog.vala',
  'ui/preferences.vala',
  'ui/scrobbler-dialog.vala',
  'ui/stable-label.vala',
  'ui/store-panel.vala',
  'ui/tag-editor-dialog.vala',
  'ui/taglist-dialog.vala',
  'ui/volume-button.vala',
  'ui/window.vala',
  'utils/async-task.vala',
  'utils/cover-cache.vala',
  'utils/data-io.vala',
  'utils/dir-cache.vala',
  'utils/dir-monitor.vala',
  'utils/image-utils.vala',
  'utils/scrobbler-config.vala',
  'utils/scrobbler-tracker.vala',
  'utils/scrobbler.vala',
  'utils/scrobbler-payload.vala',
  'utils/scrobbler-data.vala',
  'utils/known-playlists.vala',
  'utils/mpris.vala',
  'utils/music.vala',
  'utils/music-library.vala',
  'utils/music-loader.vala',
  'utils/playback-mode.vala',
  'utils/playlist-file.vala',
  'utils/portal.vala',
  'utils/selection-utils.vala',
  'utils/tag-writer.vala',
  'utils/tag-cache.vala',
  'utils/thumbnailer.vala',
  'utils/web-search.vala',
]

conf = configuration_data()
conf.set_quoted('APP_ID', app_id)
conf.set_quoted('CODE_NAME', meson.project_name())
conf.set_quoted('VERSION', version)
conf.set_quoted('LOCALEDIR', get_option('prefix') / get_option('localedir'))
configure_file(output: 'config.h', configuration: conf)

c_name = meson.project_name()
res_name = c_name + '-resources'

sources += gnome.compile_resources(res_name,
  'gresource.xml',
  c_name: c_name
)

add_project_arguments('-I' + meson.current_source_dir () + '/gst/', language: 'c')

executable(c_name, sources,
  vala_args: [
    # meson.current_source_dir () + '/config.vapi',
    meson.current_source_dir () + '/gst/gst-ext.vapi',
    meson.current_source_dir () + '/gst/tag-cover.vapi',
  ],
  dependencies: dependencies,
  install: true,
)

core_test_sources = [
  'config.vapi',
  'gst/ape-demux.c',
  'gst/tag-cover.cpp',
  'gst/tag-parser.vala',
  'utils/async-task.vala',
  'utils/cover-cache.vala',
  'utils/data-io.vala',
  'utils/dir-cache.vala',
  'utils/dir-monitor.vala',
  'utils/image-utils.vala',
  'utils/scrobbler-config.vala',
  'utils/scrobbler-payload.vala',
  'utils/scrobbler-tracker.vala',
  'utils/known-playlists.vala',
  'utils/music.vala',
  'utils/music-library.vala',
  'utils/music-loader.vala',
  'utils/playback-mode.vala',
  'utils/playlist-file.vala',
  'utils/selection-utils.vala',
  'utils/tag-writer.vala',
  'utils/tag-cache.vala',
  'utils/web-search.vala',
]

core_test_lib = static_library('gapless_ne_core_test', core_test_sources,
  vala_args: [
    meson.current_source_dir () + '/gst/gst-ext.vapi',
    meson.current_source_dir () + '/gst/tag-cover.vapi',
  ],
  dependencies: dependencies,
  build_by_default: false,
)
