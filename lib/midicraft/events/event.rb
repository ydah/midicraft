# frozen_string_literal: true

module Midicraft
  module Events
    class Event
      include Comparable

      attr_accessor :delta_time, :absolute_time

      def initialize(delta_time: 0, absolute_time: 0)
        @delta_time = delta_time
        @absolute_time = absolute_time
      end

      def <=>(other)
        absolute_time <=> other.absolute_time
      end

      def to_bytes
        raise NotImplementedError, "#{self.class}#to_bytes must be implemented"
      end

      def to_s
        "#<#{self.class} delta_time=#{delta_time} absolute_time=#{absolute_time}>"
      end

      def dup
        self.class.allocate.tap do |copy|
          instance_variables.each do |var|
            val = instance_variable_get(var)
            copy.instance_variable_set(var, val.respond_to?(:dup) ? val.dup : val)
          end
        end
      end
    end
  end
end
