const std = @import("std");
const Key = @import("engine").Renderer.Key;

pub const Action = enum {
    up,
    down,
    left,
    right,
    run,
    roll,
    interact,
    item,
    bag,
    attack,
    heavy,
    parry,
    spell,
    swap,
    morph,
};
pub const Actions = std.EnumSet(Action);

pub const bindings = std.enums.EnumArray(Action, []const Key).init(.{
    .up = &.{ .w, .up },
    .down = &.{ .s, .down },
    .left = &.{ .a, .left },
    .right = &.{ .d, .right },
    .run = &.{ .left_control, .right_control },
    .roll = &.{.space},
    .interact = &.{ .e, .enter },
    // next key item in hand, open or close the bag
    .item = &.{.q},
    .bag = &.{ .i, .tab },
    // a light attack (held: it charges), a heavy one at once, a parry; for either hand
    .attack = &.{ .f, .j },
    .heavy = &.{ .r, .k },
    .parry = &.{ .c, .l },
    // a spell, the next weapon
    .spell = &.{ .g, .h },
    .swap = &.{ .v, .n },
    // into the werewolf and back
    .morph = &.{ .t, .u },
});

// actions whose bound keys are down; `keys` is anything with `key_down(Key) bool`
pub fn sample(keys: anytype) Actions {
    var out: Actions = .empty;
    inline for (comptime std.enums.values(Action)) |a| {
        for (bindings.get(a)) |k| if (keys.key_down(k)) out.insert(a);
    }
    return out;
}

pub fn parse(name: []const u8) ?Action {
    return std.meta.stringToEnum(Action, name);
}

test "sample maps keys to actions" {
    const Fake = struct {
        down: []const Key,
        fn key_down(self: @This(), k: Key) bool {
            return std.mem.indexOfScalar(Key, self.down, k) != null;
        }
    };
    const a = sample(Fake{ .down = &.{ .w, .right_control, .space } });
    try std.testing.expect(a.contains(.up) and a.contains(.run) and a.contains(.roll));
    try std.testing.expect(!a.contains(.down) and !a.contains(.left));
}
