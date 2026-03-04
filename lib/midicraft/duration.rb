# frozen_string_literal: true

module Midicraft
  class Duration
    NAMES = {
      whole: 4.0,
      half: 2.0,
      quarter: 1.0,
      eighth: 0.5,
      sixteenth: 0.25,
      thirty_second: 0.125,
      sixty_fourth: 0.0625
    }.freeze

    DOTTED_PREFIX = "dotted_"
    TRIPLET_SUFFIX = "_triplet"

    STRING_PATTERN = /\A(\d+)n([.]|t)?\z/

    STRING_TO_QUARTERS = {
      "1" => 4.0,
      "2" => 2.0,
      "4" => 1.0,
      "8" => 0.5,
      "16" => 0.25,
      "32" => 0.125,
      "64" => 0.0625
    }.freeze

    def self.resolve(value, ppqn)
      case value
      when Integer
        value
      when Float
        (value * ppqn).round
      when Symbol
        resolve_symbol(value, ppqn)
      when String
        resolve_string(value, ppqn)
      else
        raise ArgumentError, "Cannot resolve duration from #{value.class}: #{value.inspect}"
      end
    end

    def self.resolve_symbol(sym, ppqn)
      name = sym.to_s

      if name.start_with?(DOTTED_PREFIX)
        base_name = name.delete_prefix(DOTTED_PREFIX).to_sym
        base = NAMES.fetch(base_name) { raise ArgumentError, "Unknown duration: #{sym.inspect}" }
        (base * 1.5 * ppqn).round
      elsif name.end_with?(TRIPLET_SUFFIX)
        base_name = name.delete_suffix(TRIPLET_SUFFIX).to_sym
        base = NAMES.fetch(base_name) { raise ArgumentError, "Unknown duration: #{sym.inspect}" }
        (base * (2.0 / 3.0) * ppqn).round
      else
        base = NAMES.fetch(sym) { raise ArgumentError, "Unknown duration: #{sym.inspect}" }
        (base * ppqn).round
      end
    end
    private_class_method :resolve_symbol

    def self.resolve_string(str, ppqn)
      match = STRING_PATTERN.match(str)
      raise ArgumentError, "Unknown duration string: #{str.inspect}" unless match

      base_number = match[1]
      modifier = match[2]

      quarters = STRING_TO_QUARTERS.fetch(base_number) do
        raise ArgumentError, "Unknown duration string: #{str.inspect}"
      end

      case modifier
      when "."
        (quarters * 1.5 * ppqn).round
      when "t"
        (quarters * (2.0 / 3.0) * ppqn).round
      else
        (quarters * ppqn).round
      end
    end
    private_class_method :resolve_string
  end
end
