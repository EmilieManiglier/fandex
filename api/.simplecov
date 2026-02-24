# frozen_string_literal: true

# This file is needed for external rubycritic check. Rubycritic runs coverage by default.
# We need to tell it to look for/plave coverage files into the proper jenkins-tmp directory on CI.
SimpleCov.coverage_dir(ENV.fetch('COVERAGE_OUTPUT_DIR', './'))
