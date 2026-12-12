//! the player's actions, their key bindings, labels and the controls menu groups

const std = @import("std");
const engine = @import("engine");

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
    browse_up,
    browse_down,
};
pub const Actions = std.EnumSet(Action);

pub const bindings = std.enums.EnumArray(Action, []const engine.input.Key).init(.{
    .up = &.{.w},
    .down = &.{.s},
    .left = &.{.a},
    .right = &.{.d},
    .run = &.{ .left_control, .right_control },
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
    .browse_up = &.{.up},
    .browse_down = &.{.down},
});

pub const labels = std.enums.EnumArray(Action, []const u8).init(.{
    .up = "Walk",
    .down = "Walk",
    .left = "Walk",
    .right = "Walk",
    .run = "Run",
    .roll = "Roll",
    .interact = "Use",
    .quit = "Quit",
    .bag = "Bag",
    .attack = "Attack",
    .heavy = "Heavy",
    .parry = "Parry",
    .swap = "Right hand",
    .left_hand = "Left hand",
    .morph = "Change form",
    .menu = "Close",
    .skilltree = "Tree",
    .cards = "Cards",
    .browse_up = "Browse",
    .browse_down = "Browse",
});
const moves = [_]Action{ .up, .left, .down, .right };

pub fn key_name(comptime key: engine.input.Key) []const u8 {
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

pub fn keys_of(comptime action: Action) []const []const u8 {
    comptime var out: []const []const u8 = &.{};
    if (comptime std.mem.indexOfScalar(Action, &moves, action) != null) {
        inline for (0..bindings.get(.left).len) |slot| {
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
    .{
        .title = "Move",
        .entries = entries(&.{ .up, .run, .roll, .interact, .bag }) ++ &[_]Entry{bag_lift} ++
            entries(&.{.skilltree}) ++ &[_]Entry{.{
            .label = labels.get(.browse_up),
            .keys = &.{ key_name(.up), key_name(.down) },
        }},
    },
    .{
        .title = "Fight",
        .entries = entries(&.{ .attack, .heavy, .parry, .swap, .left_hand, .morph, .cards }),
    },
};
// in the bag E lifts the thing under the cursor and sets it down on a slot
const bag_lift: Entry = .{
    .label = "Bag: lift, drop",
    .keys = keys_of(.interact),
    .act = .interact,
};

pub const debug_key: engine.input.Key = .f3;
// the state dump in ram: one slot, F1 keeps the running state, F2 puts it back
pub const dump_key: engine.input.Key = .f1;
pub const restore_key: engine.input.Key = .f2;
pub const menu_footer = [_]Entry{
    entry(.menu),
    entry(.quit),
    .{ .label = "Debug", .keys = &.{key_name(debug_key)} },
};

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
    try t.expectEqual(@as(usize, 1), menu_groups[0].entries[0].keys.len);
    try t.expectEqualStrings("Right", menu_groups[1].entries[3].keys[0]);
    try t.expectEqualStrings("Left", menu_groups[1].entries[4].keys[0]);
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

// no key does two actions: the build fails at the table
comptime {
    @setEvalBranchQuota(100_000);
    for (std.enums.values(Action)) |a| for (std.enums.values(Action)) |b| {
        if (@backingInt(a) >= @backingInt(b)) continue;
        for (bindings.get(a)) |key| {
            if (std.mem.indexOfScalar(engine.input.Key, bindings.get(b), key) != null)
                @compileError(@tagName(key) ++ " does two actions");
        }
    };
}

test "sample maps keys to actions" {
    const Fake = struct {
        down: []const engine.input.Key,
        fn key_down(self: @This(), key: engine.input.Key) bool {
            return std.mem.indexOfScalar(engine.input.Key, self.down, key) != null;
        }
    };
    const actions = sample(Fake{ .down = &.{ .w, .right_control, .space } });
    try std.testing.expect(actions.contains(.up) and actions.contains(.run));
    try std.testing.expect(actions.contains(.roll));
    try std.testing.expect(!actions.contains(.down) and !actions.contains(.left));
}
