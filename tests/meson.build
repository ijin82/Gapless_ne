test_exe = executable('test-gapless-ne',
  [
    'test-gapless-ne.vala',
    meson.project_source_root() / 'src' / 'config.vapi',
  ],
  c_args: [
    '-I' + meson.project_build_root() / 'src',
  ],
  link_with: core_test_lib,
  dependencies: dependencies,
  build_by_default: false,
)

test('Gapless_ne unit tests', test_exe,
  env: {
    'GSETTINGS_SCHEMA_DIR': meson.project_build_root() / 'data',
    'GSETTINGS_BACKEND': 'memory',
    'GAPLESS_NE_SRC_DIR': meson.project_source_root(),
  },
)
