//! tests: the state dump of a running game, back field for field and running on the same

const std = @import("std");
const engine_dump = @import("engine:dump.zig");
const Game = @import("../Game.zig");
const test_util = @import("test_util.zig");
const input_controls = @import("../input/controls.zig");

const Root = struct { game: *Game };
const cut = test_util.night_walk_ticks / 2;

fn dump(game: *Game, buf: *[engine_dump.size(Root)]u8) []const u8 {
    var w: std.Io.Writer = .fixed(buf);
    engine_dump.write(&w, Root{ .game = game }) catch unreachable;
    return w.buffered();
}

test "dump: a running game comes back field for field" {
    const t = std.testing;
    var original = test_util.night_walk();
    for (0..cut) |i| original.step(test_util.night_walk_input(i));
    var buf: [engine_dump.size(Root)]u8 = undefined;
    var restored = Game.init_plain();
    const report = try engine_dump.read(dump(&original, &buf), Root{ .game = &restored });
    try t.expect(report.same());
    try t.expect(std.meta.eql(original, restored));
}

test "dump: restored halfway, the run goes on tick for tick as the uninterrupted one" {
    const t = std.testing;
    var original = test_util.night_walk();
    var restored = Game.init_plain();
    var buf: [engine_dump.size(Root)]u8 = undefined;
    for (0..test_util.night_walk_ticks) |i| {
        if (i == cut) _ = try engine_dump.read(dump(&original, &buf), Root{ .game = &restored });
        original.step(test_util.night_walk_input(i));
        if (i < cut) continue;
        restored.step(test_util.night_walk_input(i));
        try t.expect(std.meta.eql(original, restored));
    }
}

// a sign read half way, closed, then the bag opened and walked: talk, toast and window state
fn gui_input(i: usize) input_controls.Actions {
    return switch (i) {
        40, 120, 124, 128 => test_util.press(.interact),
        150 => test_util.press(.bag),
        160, 170, 180 => test_util.press(.right),
        190 => test_util.press(.down),
        else => .empty,
    };
}

test "dump: a talk half typed and the open bag come back and run on as before" {
    const t = std.testing;
    var original = Game.init();
    original.talk = .{ .said = .{ .sign = .dish } };
    var restored = Game.init_plain();
    var buf: [engine_dump.size(Root)]u8 = undefined;
    for (0..240) |i| {
        if (i == 60 or i == 175) {
            _ = try engine_dump.read(dump(&original, &buf), Root{ .game = &restored });
        }
        original.step(gui_input(i));
        if (i < 60) continue;
        restored.step(gui_input(i));
        try t.expect(std.meta.eql(original, restored));
        if (i == 60) try t.expect(restored.talk != null and restored.talk.?.ticks > 0);
        if (i == 175) try t.expect(restored.windows.open(.bag));
    }
}
