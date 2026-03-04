# frozen_string_literal: true

require_relative "lib/midicraft/version"

Gem::Specification.new do |spec|
  spec.name = "midicraft"
  spec.version = Midicraft::VERSION
  spec.authors = ["Yudai Takada"]
  spec.email = ["t.yudai92@gmail.com"]

  spec.summary = "A modern Ruby MIDI library with DSL support"
  spec.description = "A pure Ruby MIDI library for reading/writing Standard MIDI Files with a modern, " \
                     "expressive DSL interface, note name support, and fluent method chaining."
  spec.homepage = "https://github.com/ydah/midicraft"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/ydah/midicraft"
  spec.metadata["changelog_uri"] = "https://github.com/ydah/midicraft/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  gemspec = File.basename(__FILE__)
  spec.files = ::IO.popen(%w[git ls-files -z], chdir: __dir__, err: ::IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ Gemfile .gitignore .rspec spec/ .github/ .idea/ examples/])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]
end
