# frozen_string_literal: true

if ENV["COVERAGE"] == "1"
  require "simplecov"
  SimpleCov.start do
    add_filter "/spec/"
    minimum_coverage 90
  end
end

require "midicraft"
require "stringio"
require "tmpdir"
require_relative "support/midi_fixture_helper"

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.include MidiFixtureHelper
end
