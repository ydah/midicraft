# frozen_string_literal: true

module Midicraft
  class Error < StandardError; end

  class ParseError < Error; end

  class ValidationError < Error; end

  class InvalidNoteError < Error; end
end
