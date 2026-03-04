# frozen_string_literal: true

module Midicraft
  module Constants
    module CC
      NUMBERS = {
        bank_select: 0,
        modulation: 1,
        breath_controller: 2,
        foot_controller: 4,
        portamento_time: 5,
        data_entry: 6,
        volume: 7,
        balance: 8,
        pan: 10,
        expression: 11,
        effect_control_1: 12,
        effect_control_2: 13,
        general_purpose_1: 16,
        general_purpose_2: 17,
        general_purpose_3: 18,
        general_purpose_4: 19,
        sustain: 64,
        portamento: 65,
        sostenuto: 66,
        soft_pedal: 67,
        legato_footswitch: 68,
        hold_2: 69,
        sound_variation: 70,
        timbre: 71,
        release_time: 72,
        attack_time: 73,
        brightness: 74,
        decay_time: 75,
        vibrato_rate: 76,
        vibrato_depth: 77,
        vibrato_delay: 78,
        reverb: 91,
        tremolo: 92,
        chorus: 93,
        detune: 94,
        phaser: 95,
        data_increment: 96,
        data_decrement: 97,
        nrpn_lsb: 98,
        nrpn_msb: 99,
        rpn_lsb: 100,
        rpn_msb: 101,
        all_sound_off: 120,
        reset_all_controllers: 121,
        local_control: 122,
        all_notes_off: 123,
        omni_off: 124,
        omni_on: 125,
        mono_on: 126,
        poly_on: 127
      }.freeze

      NUMBERS.each do |name, number|
        const_set(name.to_s.upcase, number)
      end

      CC_NAMES = NUMBERS.invert.freeze

      module_function

      def number_for(name)
        NUMBERS.fetch(name) { raise ArgumentError, "Unknown CC name: #{name.inspect}" }
      end

      def name_for(number)
        CC_NAMES[number]
      end
    end
  end
end
