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
pub fn key_name(comptime key: Key) []const u8 {
    return switch (key) {
        .left_control, .right_control => "Ctrl",
        .escape => "Esc",
        else => blk: {
            var name = @tagName(key)[0..].*;
            name[0] = std.ascii.toUpper(name[0]);
            const out = name;
            break :blk &out;
        },
    };
}

// an action's keys by name, each name once; walking: one name per binding slot (`WASD`,
// `Arrows`)
pub fn keys_of(comptime action: Action) []const []const u8 {
    comptime var out: []const []const u8 = &.{};
    if (comptime std.mem.indexOfScalar(Action, &moves, action) != null) {
        inline for (0..bindings.get(.up).len) |slot| {
            comptime var word: []const u8 = "";
            inline for (moves) |move| word = word ++ comptime key_name(bindings.get(move)[slot]);
            const arrows = comptime std.mem.eql(u8, word, "UpLeftDownRight");
            out = out ++ .{if (arrows) "Arrows" else word};
        }
        return out;
    }
    inline for (bindings.get(action)) |key| {
        const name = comptime key_name(key);
        const seen = comptime for (out) |known| {
            if (std.mem.eql(u8, known, name)) break true;
        } else false;
        if (!seen) out = out ++ .{name};
    }
    return out;
}

// `act`: whose pad controls the entry shows when the pad was used last (pad.zig); none: keys
pub const Entry = struct { label: []const u8, keys: []const []const u8, act: ?Action = null };
pub const Group = struct { title: []const u8, entries: []const Entry };

fn entries(comptime actions: []const Action) []const Entry {
    comptime var out: []const Entry = &.{};
    inline for (actions) |action| out = out ++ .{entry(action)};
    return out;
}

fn entry(comptime action: Action) Entry {
    return .{ .label = labels.get(action), .keys = keys_of(action), .act = action };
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
    inline for (comptime std.enums.values(Action)) |action| {
        for (bindings.get(action)) |key| if (keys.key_down(key)) out.insert(action);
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
    for (std.enums.values(Action)) |action| {
        if (std.mem.indexOfScalar(Action, &moves, action) != null) continue;
        var found = false;
        for (menu_groups) |group| for (group.entries) |entry_item| {
            found = found or std.mem.eql(u8, entry_item.label, labels.get(action));
        };
        for (menu_footer) |entry_item| {
            found = found or std.mem.eql(u8, entry_item.label, labels.get(action));
        }
        try t.expect(found);
    }
    try t.expectEqualStrings("Ctrl", menu_groups[0].entries[1].keys[0]);
    try t.expectEqualStrings("Space", menu_groups[0].entries[2].keys[0]);
    try t.expectEqual(@as(usize, 1), menu_groups[0].entries[1].keys.len);
}

test "sample maps keys to actions" {
    const Fake = struct {
        down: []const Key,
        fn key_down(self: @This(), key: Key) bool {
            return std.mem.indexOfScalar(Key, self.down, key) != null;
        }
    };
    const actions = sample(Fake{ .down = &.{ .w, .right_control, .space } });
    try std.testing.expect(actions.contains(.up) and actions.contains(.run));
    try std.testing.expect(actions.contains(.roll));
    try std.testing.expect(!actions.contains(.down) and !actions.contains(.left));
}
