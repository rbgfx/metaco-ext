<h1 align="center">metaco-ext</h1>

<p align="center">Small Ruby adapters for metaco textures, pixels, events, and resize data.</p>

<p align="center">
  <a href="https://rubygems.org/gems/metaco-ext"><img src="https://badge.fury.io/rb/metaco-ext.svg" alt="Gem Version"></a>
  <a href="https://rubygems.org/gems/metaco-ext"><img src="https://img.shields.io/gem/dt/metaco-ext?label=downloads" alt="Downloads"></a>
  <a href="https://www.ruby-lang.org/"><img src="https://img.shields.io/badge/ruby-%3E%3D3.1-CC342D?logo=ruby&amp;logoColor=white" alt="Ruby Version"></a>
  <a href="LICENSE.txt"><img src="https://img.shields.io/badge/license-MIT-750014.svg" alt="License"></a>
</p>

[Features](#features) · [Installation](#installation) · [Quick Start](#quick-start)

***

metaco-ext adds Ruby-side helpers around the native [metaco](https://github.com/rbgfx/metaco) API. Resource methods delegate to metaco, while event helpers provide a stable, normalized shape for graphics applications.

## Features

- Texture create, update, bind, and destroy helpers.
- Compute and framebuffer pixel readback delegation.
- Frozen events with symbol keys, one by one or directly from a window.
- Names for key codes, and mouse positions from the top left corner.
- Logical and framebuffer dimensions in resize events.
- No in-memory substitute for native texture resources.

## Installation

Add the extension to your Gemfile:

~~~ruby
gem "metaco-ext"
~~~

For native resource methods on macOS, add metaco too:

~~~ruby
gem "metaco"
~~~

Then run `bundle install`, or install the gem directly:

~~~sh
gem install metaco-ext
~~~

On macOS, install both gems for native resource methods:

~~~sh
gem install metaco metaco-ext
~~~

### Requirements

- Ruby 3.1 or newer.
- Native resource methods require a compatible metaco installation and are available on macOS only. Calls without metaco raise <code>LoadError</code>.

## Quick Start

~~~ruby
require "metaco/ext"

resize = Metaco::Ext.resize_event(
  width: 800,
  height: 450,
  framebuffer_width: 1600,
  framebuffer_height: 900
)

puts resize[:framebuffer_width]
~~~

Metaco reports keys as macOS key codes and counts the mouse position from the bottom of the window. This example prints key names, and clicks from the top left corner:

~~~ruby
require "metaco"
require "metaco/ext"

Metaco.init
handle = Metaco.window_create(320, 240, "Events")
until Metaco.should_close?(handle)
  Metaco::Ext.poll_events(handle).each do |event|
    case event[:type]
    when :key_press then puts Metaco::Ext.key_name(event[:key]) || event[:key]
    when :mouse_press then puts "click at #{event[:x]}, #{event[:y]}"
    end
  end
  sleep 0.01
end
Metaco.window_destroy(handle)
~~~

`poll_events` takes the `timeout:` of `Metaco.poll_events`, for metaco 0.4.0 or newer. It keeps positions right while the user resizes the window. To convert a single event, pass it to `normalize_event` with the height of the window.

Both also make the `:dy` of `:mouse_move` events grow downward. Metaco versions newer than 0.4.0 report this movement. The `:dy` of `:scroll` events stays positive for scrolling up.

A game asks in every frame which keys are down. `Input` remembers that between the events:

~~~ruby
require "metaco"
require "metaco/ext"

Metaco.init
handle = Metaco.window_create(320, 240, "Move with W, A, S, and D")
input = Metaco::Ext::Input.new
x = y = 0
until Metaco.should_close?(handle)
  input.update(Metaco::Ext.poll_events(handle))
  x += 1 if input.key_down?(:d)
  x -= 1 if input.key_down?(:a)
  y += 1 if input.key_down?(:s)
  y -= 1 if input.key_down?(:w)
  puts "jump at #{x}, #{y}" if input.key_pressed?(:space)
  sleep 1 / 60.0
end
Metaco.window_destroy(handle)
~~~

`key_pressed?` is true only in the frame in which the key went down, and `mouse_pressed?` does the same for a mouse button. It also notices a click that began and ended between two frames, which `mouse_down?` misses. Both `mouse_pressed?` and `mouse_down?` take a button number, 0 (left) by default, and `mouse_x` and `mouse_y` are the last position. All keys and buttons count as released when the window loses the focus.

A name tells the position of a key on a US keyboard, so it suits controls such as W, A, S, and D. Use `event[:char]` for text.

Native texture operations need metaco 0.3.0 or newer. This example copies a texture through a compute shader and prints `true`:

~~~ruby
require "metaco"
require "metaco/ext"
shader = <<~MSL
  #include <metal_stdlib>
  using namespace metal;
  kernel void compute_shader(texture2d<float, access::write> output [[texture(0)]],
                             texture2d<float> input [[texture(1)]],
                             uint2 gid [[thread_position_in_grid]]) {
    output.write(input.read(gid), gid);
  }
MSL
rgba_bytes = "\xFF\x00\x00\xFF".b * 4

Metaco.init
handle = Metaco.window_create(2, 2, "Texture")
Metaco.compile_compute_shader(handle, shader)
texture = Metaco::Ext.texture_create(handle, 2, 2, rgba_bytes)
Metaco::Ext.bind_compute_texture(handle, 0, texture)
Metaco.dispatch_compute(handle, "")
p Metaco::Ext.read_pixels(handle) == rgba_bytes
Metaco::Ext.poll_events(handle).each { |event| p event }
Metaco::Ext.texture_destroy(texture)
Metaco.window_destroy(handle)
~~~

Texture index 0 is `[[texture(1)]]` in the shader, because `[[texture(0)]]` is the output.

## Development

~~~sh
bundle install
bundle exec rake verify
~~~

## Contributing

Bug reports and pull requests are welcome at [rbgfx/metaco-ext](https://github.com/rbgfx/metaco-ext).

## License

[MIT](LICENSE.txt)
