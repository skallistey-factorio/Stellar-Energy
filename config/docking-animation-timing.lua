-- Editable timing for the Stellar Station docking-probe overlay.
-- Reference GIF: 111 frames total. Its frame durations are 30 ms by default,
-- with frame 1 = 160 ms, frame 56 = 660 ms (closed hold), and frame 111 = 490 ms
-- (open hold). The GIF demonstrates the speed profile; the game uses the
-- 64-frame PNG sprite sheet and holds its endpoint frames indefinitely.
--
-- Values below are Factorio ticks (60 ticks = 1 second).
-- Frames 1-32: fast extension, 1 tick per frame.
-- Frames 33-64: slower final clamping, 2 ticks per frame.
-- Total forward movement: 96 ticks = 1.6 seconds.
-- Undocking uses the same per-frame durations in reverse order.
-- Edit any number below to tune the duration of that individual sprite frame.
return {
  reference_gif = {
    frame_count = 111,
    default_frame_duration_ms = 30,
    frame_duration_overrides_ms = {
      [1] = 160,
      [56] = 660,
      [111] = 490
    }
  },
  frame_count = 64,
  frame_width = 416,
  frame_height = 512,
  line_length = 8,
  frame_duration_ticks = {
    1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1,
    2, 2, 2, 2, 2, 2, 2, 2,
    2, 2, 2, 2, 2, 2, 2, 2,
    2, 2, 2, 2, 2, 2, 2, 2,
    2, 2, 2, 2, 2, 2, 2, 2
  }
}
