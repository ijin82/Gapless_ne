test_exe = executable('test-gapless-ne',
  [
    'test-gapless-ne.vala',
    meson.project_source_root() / 'src' / 'config.vapi',
  ],
  c_args: [
    '-I' + meson.project_build_root() / 'src',
  ],
  vala_args: [
    meson.project_source_root() / 'src' / 'gst' / 'tag-cover.vapi',
  ],
  link_with: core_test_lib,
  dependencies: dependencies,
  build_by_default: false,
)

test('Gapless_ne unit tests', test_exe,
  env: {
    'GSETTINGS_SCHEMA_DIR': meson.project_build_root() / 'data',
    'GSETTINGS_BACKEND': 'memory',
    'XDG_CACHE_HOME': meson.project_build_root() / 'test-cache',
    'GAPLESS_NE_SRC_DIR': meson.project_source_root(),
    'GAPLESS_NE_TEST_OUTPUT': meson.project_build_root() / 'cover-test-output',
  },
)
