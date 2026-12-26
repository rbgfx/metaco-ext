# frozen_string_literal: true

require_relative "ext/version"

module Metaco
  module Ext
    # Virtual key codes of macOS, which name the position of a key on a US keyboard.
    KEY_NAMES = {
      0 => :a, 1 => :s, 2 => :d, 3 => :f, 4 => :h, 5 => :g, 6 => :z, 7 => :x,
      8 => :c, 9 => :v, 10 => :section, 11 => :b, 12 => :q, 13 => :w, 14 => :e, 15 => :r,
      16 => :y, 17 => :t, 18 => :one, 19 => :two, 20 => :three, 21 => :four,
      22 => :six, 23 => :five, 24 => :equal, 25 => :nine, 26 => :seven,
      27 => :minus, 28 => :eight, 29 => :zero, 30 => :right_bracket, 31 => :o,
      32 => :u, 33 => :left_bracket, 34 => :i, 35 => :p, 36 => :enter, 37 => :l,
      38 => :j, 39 => :quote, 40 => :k, 41 => :semicolon, 42 => :backslash,
      43 => :comma, 44 => :slash, 45 => :n, 46 => :m, 47 => :period, 48 => :tab,
      49 => :space, 50 => :grave, 51 => :backspace, 53 => :escape, 54 => :right_meta,
      55 => :left_meta, 56 => :left_shift, 57 => :caps_lock, 58 => :left_alt,
      59 => :left_control, 60 => :right_shift, 61 => :right_alt, 62 => :right_control,
      63 => :function, 64 => :f17, 65 => :keypad_decimal, 67 => :keypad_multiply,
      69 => :keypad_plus, 71 => :keypad_clear, 72 => :volume_up, 73 => :volume_down,
      74 => :mute, 75 => :keypad_divide, 76 => :keypad_enter, 78 => :keypad_minus,
      79 => :f18, 80 => :f19, 81 => :keypad_equal, 82 => :keypad_zero,
      83 => :keypad_one, 84 => :keypad_two, 85 => :keypad_three, 86 => :keypad_four,
      87 => :keypad_five, 88 => :keypad_six, 89 => :keypad_seven, 90 => :f20,
      91 => :keypad_eight, 92 => :keypad_nine, 93 => :yen, 94 => :underscore,
      95 => :keypad_comma, 96 => :f5, 97 => :f6, 98 => :f7, 99 => :f3, 100 => :f8,
      101 => :f9, 102 => :eisu, 103 => :f11, 104 => :kana, 105 => :f13,
      106 => :f16, 107 => :f14, 109 => :f10, 110 => :menu, 111 => :f12, 113 => :f15,
      114 => :help, 115 => :home, 116 => :page_up, 117 => :delete,
      118 => :f4, 119 => :end, 120 => :f2, 121 => :page_down, 122 => :f1,
      123 => :left, 124 => :right, 125 => :down, 126 => :up
    }.freeze
    private_constant :KEY_NAMES

    # Remembers which keys and mouse buttons are down between the events of a window.
    class Input
      attr_reader :mouse_x, :mouse_y

      def initialize
        @keys = {}
        @buttons = {}
        @pressed = []
        @clicked = []
      end

      # Takes the events of one poll_events call, and returns them.
      def update(events)
        @pressed = []
        @clicked = []
        events.each do |event|
          @mouse_x, @mouse_y = event.values_at(:x, :y) if event[:x] && event[:y]
          case event[:type]
          when :key_press
            name = Ext.key_name(event[:key]) || event[:key]
            @pressed << name unless @keys[name]
            @keys[name] = true
          when :key_release then @keys.delete(Ext.key_name(event[:key]) || event[:key])
          when :mouse_press
            @clicked << event[:button]
            @buttons[event[:button]] = true
          when :mouse_release then @buttons.delete(event[:button])
          when :blur
            # The window hears of no release while another one has the focus.
            @keys.clear
            @buttons.clear
          end
        end
      end

      def key_down?(name) = @keys.key?(name)

      # Whether the key went down in the last update. A key that repeats does not count again.
      def key_pressed?(name) = @pressed.include?(name)

      # Metaco numbers the buttons 0 (left), 1 (right), and 2 (middle).
      def mouse_down?(button = 0) = @buttons.key?(button)

      # Whether the button went down in the last update.
      def mouse_pressed?(button = 0) = @clicked.include?(button)
    end

    module_function

    def texture_create(handle, width, height, bytes, **options)
      native.texture_create(handle, width, height, bytes, **options)
    end

    def texture_update(texture, bytes)
      native.texture_update(texture, bytes)
    end

    def texture_destroy(texture)
      native.texture_destroy(texture)
    end

    def bind_compute_texture(handle, index, texture)
      native.bind_compute_texture(handle, index, texture)
    end

    def read_pixels(handle, source: :compute)
      native.read_pixels(handle, source: source)
    end

    # Returns the normalized events of a window, with positions from its top left corner. Events that arrive
    # together with a new window size are measured with the size that the window had at that moment.
    def poll_events(handle, **options)
      height = native.window_size(handle).last
      native.poll_events(handle, **options).map do |event|
        event = normalize_event(event, height)
        height = event[:height] if event[:type] == :resize
        event
      end
    end

    # Returns the name of the key code in a key event, or nil for an unknown code.
    def key_name(code) = KEY_NAMES[code]

    # Metaco counts y from the bottom of the window. With the logical height of the window, y
    # counts from the top, as in images, and the dy of a mouse movement grows downward with it.
    def normalize_event(event, height = nil)
      event = event.transform_keys(&:to_sym)
      event[:y] = height - 1 - event[:y] if height && event[:y]
      event[:type] = event[:type].to_sym if event[:type]
      event[:dy] = 0 - event[:dy] if height && event[:dy] && event[:type] == :mouse_move
      event[:modifiers] = Array(event[:modifiers]).map(&:to_sym).freeze if event.key?(:modifiers)
      event.freeze
    end

    def resize_event(width:, height:, framebuffer_width: width, framebuffer_height: height)
      normalize_event(type: :resize, width: width, height: height, framebuffer_width: framebuffer_width, framebuffer_height: framebuffer_height)
    end

    def native
      require "metaco" unless Metaco.respond_to?(:texture_create)
      raise LoadError, "metaco 0.3.0 or newer is required for textures and pixel readback" unless Metaco.respond_to?(:texture_create)
      Metaco
    end
    private_class_method :native
  end
end
