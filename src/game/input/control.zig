//! the player's actions and their key bindings

const std = @import("std");
const engine_input = @import("engine:input.zig");

pub const Action = enum {
    up,
    down,
    left,
    right,
    run,
    roll,
    interact,
    quit,
    bag,
    attack,
    heavy,
    parry,
    swap,
    left_hand,
    morph,
    menu,
    skilltree,
    cards,
    map,
    browse_up,
    browse_down,
};
pub const Actions = std.EnumSet(Action);

pub const bindings = std.enums.EnumArray(Action, []const engine_input.Key).init(.{
    .up = &.{.w},
    .down = &.{.s},
    .left = &.{.a},
    .right = &.{.d},
    .run = &.{ .left_shift, .right_shift },
    .roll = &.{.space},
    .interact = &.{ .e, .enter },
    .quit = &.{.q},
    .bag = &.{ .i, .tab },
    .attack = &.{ .f, .j },
    .heavy = &.{ .r, .k },
    .parry = &.{ .c, .l },
    .swap = &.{.right},
    .left_hand = &.{.left},
    .morph = &.{ .t, .u },
    .menu = &.{.escape},
    .skilltree = &.{ .g, .h },
    .cards = &.{.b},
    .map = &.{.m},
    .browse_up = &.{.up},
    .browse_down = &.{.down},
});

/// -1, 0 or 1: the pressed edge of the positive action minus the negative's
pub fn axis(actions: Actions, prev: Actions, negative: Action, positive: Action) i8 {
    const negative_edge = actions.contains(negative) and !prev.contains(negative);
    const positive_edge = actions.contains(positive) and !prev.contains(positive);
    return @as(i8, @intFromBool(positive_edge)) - @intFromBool(negative_edge);
}

// the four that walk, named as one in the controls menu
pub const moves = [_]Action{ .up, .left, .down, .right };

pub const debug_key: engine_input.Key = .f3;
// the state dump in ram: one slot, F1 keeps the running state, F2 puts it back
pub const dump_key: engine_input.Key = .f1;
pub const restore_key: engine_input.Key = .f2;

pub fn sample(keys: anytype) Actions {
    var out: Actions = .empty;
    inline for (comptime std.enums.values(Action)) |action| {
        for (bindings.getPtrConst(action).*) |key| if (keys.key_down(key)) out.insert(action);
    }
    return out;
}

pub fn parse(name: []const u8) ?Action {
    return std.meta.stringToEnum(Action, name);
}

// no key does two actions: the build fails at the table
comptime {
    @setEvalBranchQuota(100_000);
    for (std.enums.values(Action)) |first| for (std.enums.values(Action)) |second| {
        if (@backingInt(first) >= @backingInt(second)) continue;
        for (bindings.get(first)) |key| {
            if (std.mem.indexOfScalar(engine_input.Key, bindings.get(second), key) != null)
                @compileError(@tagName(key) ++ " does two actions");
        }
    };
}

test "sample maps keys to actions" {
    const Fake = struct {
        down: []const engine_input.Key,
        fn key_down(self: @This(), key: engine_input.Key) bool {
            return std.mem.indexOfScalar(engine_input.Key, self.down, key) != null;
        }
    };
    const actions = sample(Fake{ .down = &.{ .w, .right_shift, .space } });
    try std.testing.expect(actions.contains(.up) and actions.contains(.run));
    try std.testing.expect(actions.contains(.roll));
    try std.testing.expect(!actions.contains(.down) and !actions.contains(.left));
}
