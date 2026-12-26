# Changelog

## [0.6.0] - 2026-12-26

- Add `mouse_pressed?` to `Input`, which tells in one frame that a mouse button went down, as `key_pressed?` does for keys. It also notices clicks that are shorter than a frame.

## [0.5.0] - 2026-12-26

- Add `Metaco::Ext::Input`, which knows the keys and mouse buttons that are down.

## [0.4.0] - 2026-12-25

- Add `poll_events`, which returns the normalized events of a window with positions from its top left corner. The loop in the README used the old height for mouse events that arrived together with a new window size.

## [0.3.0] - 2026-12-25

- Turn the `:dy` of `:mouse_move` events downward in `normalize_event` when it counts the position from the top. A metaco version newer than 0.4.0 reports this movement.

## [0.2.0] - 2026-12-24

- Add `key_name`, which turns the key code of an event into a name such as `:left` or `:space`.
- Accept the window height as the second argument of `normalize_event` to count the mouse position from the top of the window.
- Convert string event types to symbols in `normalize_event`, as it already does for modifiers.
- Name the required metaco version when an older or missing one lacks texture support.
- Add RBS signatures for the helper methods.

## [0.1.1] - 2026-09-25

## [0.1.0] - 2026-09-23

- Initial release.
