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
    menu,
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
    // the controls menu (the game holds still while it is open)
    .menu = &.{.escape},
});

// the controls menu, built from `bindings` at compile time so it always shows the keys
// that work: two groups of rows (a label, its keys as keycaps), a footer row
pub const labels = std.enums.EnumArray(Action, []const u8).init(.{
    .up = "Walk",
    .down = "Walk",
    .left = "Walk",
    .right = "Walk",
    .run = "Run",
    .roll = "Roll",
    .interact = "Use",
    .item = "Item",
    .bag = "Bag",
    .attack = "Attack",
    .heavy = "Heavy",
    .parry = "Parry",
    .spell = "Spell",
    .swap = "Weapon",
    .morph = "Wolf",
    .menu = "Close",
});
const moves = [_]Action{ .up, .left, .down, .right };

// a key as its cap reads, capitalized (`W`, `Space`, `Ctrl`)
pub fn key_name(comptime k: Key) []const u8 {
    return switch (k) {
        .left_control, .right_control => "Ctrl",
        .escape => "Esc",
        else => blk: {
            var name = @tagName(k)[0..].*;
            name[0] = std.ascii.toUpper(name[0]);
            const out = name;
            break :blk &out;
        },
    };
}

// an action's keys by name, each name once; walking: one name per binding slot (`WASD`,
// `Arrows`)
pub fn keys_of(comptime a: Action) []const []const u8 {
    comptime var out: []const []const u8 = &.{};
    if (comptime std.mem.indexOfScalar(Action, &moves, a) != null) {
        inline for (0..bindings.get(.up).len) |slot| {
            comptime var word: []const u8 = "";
            inline for (moves) |m| word = word ++ comptime key_name(bindings.get(m)[slot]);
            const arrows = comptime std.mem.eql(u8, word, "UpLeftDownRight");
            out = out ++ .{if (arrows) "Arrows" else word};
        }
        return out;
    }
    inline for (bindings.get(a)) |k| {
        const name = comptime key_name(k);
        const seen = comptime for (out) |o| {
            if (std.mem.eql(u8, o, name)) break true;
        } else false;
        if (!seen) out = out ++ .{name};
    }
    return out;
}

// `act`: whose pad controls the entry shows when the pad was used last (pad.zig); none: keys
pub const Entry = struct { label: []const u8, keys: []const []const u8, act: ?Action = null };
pub const Group = struct { title: []const u8, entries: []const Entry };

fn entries(comptime acts: []const Action) []const Entry {
    comptime var out: []const Entry = &.{};
    inline for (acts) |a| out = out ++ .{entry(a)};
    return out;
}

fn entry(comptime a: Action) Entry {
    return .{ .label = labels.get(a), .keys = keys_of(a), .act = a };
}

pub const menu_groups = [_]Group{
    .{ .title = "Move", .entries = entries(&.{ .up, .run, .roll, .interact, .item, .bag }) },
    .{ .title = "Fight", .entries = entries(&.{ .attack, .heavy, .parry, .spell, .swap, .morph }) },
};
// the debug view (main.zig, debug.zig): no action, the sim never sees it; shift cycles layers
pub const debug_key: Key = .f3;
pub const menu_footer = [_]Entry{
    entry(.menu),
    .{ .label = "Quit", .keys = keys_of(.item), .act = .item },
    .{ .label = "Debug", .keys = &.{key_name(debug_key)} },
};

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

test "the menu lists every action with its bound keys" {
    const t = std.testing;
    try t.expectEqualStrings("WASD", menu_groups[0].entries[0].keys[0]);
    try t.expectEqualStrings("Arrows", menu_groups[0].entries[0].keys[1]);
    for (std.enums.values(Action)) |a| {
        if (std.mem.indexOfScalar(Action, &moves, a) != null) continue;
        var found = false;
        for (menu_groups) |g| for (g.entries) |e| {
            found = found or std.mem.eql(u8, e.label, labels.get(a));
        };
        for (menu_footer) |e| found = found or std.mem.eql(u8, e.label, labels.get(a));
        try t.expect(found);
    }
    try t.expectEqualStrings("Ctrl", menu_groups[0].entries[1].keys[0]);
    try t.expectEqualStrings("Space", menu_groups[0].entries[2].keys[0]);
    try t.expectEqual(@as(usize, 1), menu_groups[0].entries[1].keys.len);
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
