# frozen_string_literal: true

RSpec.describe Metaco::Ext do
  it "has a version number" do
    expect(Metaco::Ext::VERSION).not_to be nil
  end

  it "delegates resource operations to the native metaco API" do
    texture = Object.new
    bytes = "\0\0\0\xff".b
    allow(Metaco).to receive(:texture_create).with(:handle, 1, 1, bytes).and_return(texture)
    expect(Metaco).to receive(:texture_update).with(texture, bytes)
    expect(Metaco).to receive(:bind_compute_texture).with(:handle, 0, texture)
    expect(Metaco).to receive(:texture_destroy).with(texture)
    expect(Metaco).to receive(:read_pixels).with(:handle, source: :compute).and_return(bytes)

    expect(Metaco::Ext.texture_create(:handle, 1, 1, bytes)).to be(texture)
    Metaco::Ext.texture_update(texture, bytes)
    Metaco::Ext.bind_compute_texture(:handle, 0, texture)
    Metaco::Ext.texture_destroy(texture)
    expect(Metaco::Ext.read_pixels(:handle)).to eq(bytes)
  end

  it "asks for a newer metaco when textures are missing" do
    expect(Metaco).not_to respond_to(:texture_create)
    expect(Metaco::Ext).to receive(:require).with("metaco")

    expect { Metaco::Ext.read_pixels(:handle) }.to raise_error(LoadError, /metaco 0\.3\.0 or newer/)
  end

  it "converts event types and modifiers to symbols without changing the source" do
    source = {"type" => "key_press", "modifiers" => ["shift"]}.freeze
    event = Metaco::Ext.normalize_event(source)

    expect(event).to eq(type: :key_press, modifiers: [:shift])
    expect(event).to be_frozen
  end

  it "names key codes" do
    expect([123, 49, 0, 104].map { |code| Metaco::Ext.key_name(code) }).to eq(%i[left space a kana])
    expect(Metaco::Ext.key_name(999)).to be_nil
  end

  it "counts mouse positions from the top when it knows the height" do
    click = {type: :mouse_press, x: 5.0, y: 30.0}

    expect(Metaco::Ext.normalize_event(click, 100)).to eq(type: :mouse_press, x: 5.0, y: 69.0)
    expect(Metaco::Ext.normalize_event(click)).to eq(click)
    expect(Metaco::Ext.normalize_event({type: :focus}, 100)).to eq(type: :focus)
  end

  it "turns the movement of the mouse with its position, but not the scroll distance" do
    move = {"type" => "mouse_move", "x" => 5.0, "y" => 0.0, "dx" => 2.0, "dy" => 3.0}

    expect(Metaco::Ext.normalize_event(move, 100)).to eq(type: :mouse_move, x: 5.0, y: 99.0, dx: 2.0, dy: -3.0)
    expect(Metaco::Ext.normalize_event(move)).to include(y: 0.0, dy: 3.0)
    expect(Metaco::Ext.normalize_event({type: :scroll, dx: 0.0, dy: 3.0}, 100)).to include(dy: 3.0)
  end

  it "polls events with the height that the window had at that moment" do
    allow(Metaco).to receive(:texture_create)
    allow(Metaco).to receive(:window_size).with(:handle).and_return([200, 100])
    allow(Metaco).to receive(:poll_events).with(:handle, timeout: 0).and_return([
      {type: :mouse_move, x: 5.0, y: 0.0, dx: 0.0, dy: 2.0},
      {type: :resize, width: 200, height: 150, framebuffer_width: 400, framebuffer_height: 300},
      {type: :mouse_press, x: 5.0, y: 0.0},
      {type: :key_press, key: 49}
    ])

    events = Metaco::Ext.poll_events(:handle, timeout: 0)
    expect(events.map { |event| event.values_at(:type, :y, :dy) }).to eq([[:mouse_move, 99.0, -2.0], [:resize, nil, nil], [:mouse_press, 149.0, nil], [:key_press, nil, nil]])
    expect(events).to all(be_frozen)
  end

  it "normalizes resize events" do
    event = Metaco::Ext.resize_event(width: 10, height: 8, framebuffer_width: 20, framebuffer_height: 16)

    expect(event).to include(type: :resize, framebuffer_width: 20)
  end

  it "notices clicks in the update in which they begin" do
    input = Metaco::Ext::Input.new
    pressed = -> { [input.mouse_pressed?, input.mouse_pressed?(1), input.mouse_down?] }
    expect(pressed.call).to eq([false, false, false])

    input.update([{type: :mouse_press, button: 0, x: 1.0, y: 1.0}])
    expect(pressed.call).to eq([true, false, true])
    input.update([])
    expect(pressed.call).to eq([false, false, true])

    input.update([{type: :mouse_press, button: 1, x: 1.0, y: 1.0}, {type: :mouse_release, button: 1, x: 1.0, y: 1.0}, {type: :mouse_release, button: 0, x: 1.0, y: 1.0}])
    expect(pressed.call).to eq([false, true, false])
  end

  it "remembers the keys and mouse buttons that are down" do
    input = Metaco::Ext::Input.new
    expect([input.key_down?(:w), input.key_pressed?(:w), input.mouse_down?, input.mouse_x]).to eq([false, false, false, nil])

    events = [{type: :key_press, key: 13}, {type: :key_press, key: 200}, {type: :mouse_press, button: 1, x: 5.0, y: 9.0}]
    expect(input.update(events)).to eq(events)
    expect([input.key_down?(:w), input.key_pressed?(:w), input.key_down?(200), input.key_down?(:a)]).to eq([true, true, true, false])
    expect([input.mouse_down?(1), input.mouse_down?, input.mouse_x, input.mouse_y]).to eq([true, false, 5.0, 9.0])

    input.update([{type: :key_press, key: 13, repeat: true}, {type: :mouse_release, button: 1, x: 6.0, y: 9.0}])
    expect([input.key_down?(:w), input.key_pressed?(:w), input.mouse_down?(1), input.mouse_x]).to eq([true, false, false, 6.0])

    # A short press starts and ends within one update.
    input.update([{type: :key_press, key: 49}, {type: :key_release, key: 49}, {type: :key_release, key: 13}])
    expect([input.key_down?(:space), input.key_pressed?(:space), input.key_down?(:w)]).to eq([false, true, false])

    input.update([{type: :key_press, key: 0}, {type: :mouse_press, button: 0, x: 1.0, y: 1.0}, {type: :blur}])
    expect([input.key_down?(:a), input.mouse_down?]).to eq([false, false])
  end
end
