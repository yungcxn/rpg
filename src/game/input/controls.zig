//! the player's actions, their key bindings, labels and the controls menu groups

const std = @import("std");
const engine = @import("engine");
const text = @import("../ui/text.zig");
const Strings = @import("../ui/text/Strings.zig");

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
    .browse_up = &.{.up},
    .browse_down = &.{.down},
});

/// -1, 0 or 1: the pressed edge of the positive action minus the negative's
pub fn axis(actions: Actions, prev: Actions, negative: Action, positive: Action) i8 {
    const negative_edge = actions.contains(negative) and !prev.contains(negative);
    const positive_edge = actions.contains(positive) and !prev.contains(positive);
    return @as(i8, @intFromBool(positive_edge)) - @intFromBool(negative_edge);
}

const moves = [_]Action{ .up, .left, .down, .right };

pub fn key_name(comptime strings: *const Strings, comptime key: engine.input.Key) []const u8 {
    return switch (key) {
        .left_shift, .right_shift => strings.controls.shift,
        .escape => strings.controls.esc,
        else => blk: {
            var name = @tagName(key)[0..].*;
            name[0] = std.ascii.toUpper(name[0]);
            const out = name;
            break :blk &out;
        },
    };
}

pub fn keys_of(comptime strings: *const Strings, comptime action: Action) []const []const u8 {
    comptime var out: []const []const u8 = &.{};
    if (comptime std.mem.indexOfScalar(Action, &moves, action) != null) {
        inline for (0..bindings.get(.left).len) |slot| {
            comptime var word: []const u8 = "";
            inline for (moves) |move| {
                word = word ++ comptime key_name(strings, bindings.get(move)[slot]);
            }
            const arrows = comptime std.mem.eql(u8, word, "UpLeftDownRight");
            out = out ++ .{if (arrows) strings.controls.arrows else word};
        }
        return out;
    }
    inline for (bindings.get(action)) |key| {
        const name = comptime key_name(strings, key);
        const seen = comptime for (out) |known| {
            if (std.mem.eql(u8, known, name)) break true;
        } else false;
        if (!seen) out = out ++ .{name};
    }
    return out;
}

pub const Entry = struct { label: []const u8, keys: []const []const u8, act: ?Action = null };
pub const Group = struct { title: []const u8, entries: []const Entry };

fn entries(comptime strings: *const Strings, comptime actions: []const Action) []const Entry {
    comptime var out: []const Entry = &.{};
    inline for (actions) |action| out = out ++ .{entry(strings, action)};
    return out;
}

pub fn entry(comptime strings: *const Strings, comptime action: Action) Entry {
    return .{
        .label = strings.controls.labels.get(action),
        .keys = keys_of(strings, action),
        .act = action,
    };
}

pub const menu_groups = menu_groups_of(text.lang);
pub const menu_footer = menu_footer_of(text.lang);

/// the controls menu's two columns in a language
pub fn menu_groups_of(comptime strings: *const Strings) [2]Group {
    const words = strings.controls;
    // in the bag E lifts the thing under the cursor and sets it down on a slot
    const bag_lift: Entry = .{
        .label = words.bag_lift,
        .keys = keys_of(strings, .interact),
        .act = .interact,
    };
    const browse: Entry = .{
        .label = words.labels.get(.browse_up),
        .keys = &.{ key_name(strings, .up), key_name(strings, .down) },
    };
    return .{
        .{
            .title = words.move,
            .entries = entries(strings, &.{ .up, .run, .roll, .interact, .bag }) ++
                &[_]Entry{bag_lift} ++ entries(strings, &.{.skilltree}) ++ &[_]Entry{browse},
        },
        .{
            .title = words.fight,
            .entries = entries(
                strings,
                &.{ .attack, .heavy, .parry, .swap, .left_hand, .morph, .cards },
            ),
        },
    };
}

/// the line under the menu's columns in a language
pub fn menu_footer_of(comptime strings: *const Strings) [3]Entry {
    return .{
        entry(strings, .menu),
        entry(strings, .quit),
        .{ .label = strings.controls.debug, .keys = &.{key_name(strings, debug_key)} },
    };
}

pub const debug_key: engine.input.Key = .f3;
// the state dump in ram: one slot, F1 keeps the running state, F2 puts it back
pub const dump_key: engine.input.Key = .f1;
pub const restore_key: engine.input.Key = .f2;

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
        const label = text.lang.controls.labels.get(action);
        for (menu_groups) |group| for (group.entries) |entry_item| {
            found = found or std.mem.eql(u8, entry_item.label, label);
        };
        for (menu_footer) |entry_item| {
            found = found or std.mem.eql(u8, entry_item.label, label);
        }
        try t.expect(found);
    }
    try t.expectEqualStrings("Shift", menu_groups[0].entries[1].keys[0]);
    try t.expectEqualStrings("Space", menu_groups[0].entries[2].keys[0]);
    try t.expectEqual(@as(usize, 1), menu_groups[0].entries[1].keys.len);
}

// no key does two actions: the build fails at the table
comptime {
    @setEvalBranchQuota(100_000);
    for (std.enums.values(Action)) |first| for (std.enums.values(Action)) |second| {
        if (@backingInt(first) >= @backingInt(second)) continue;
        for (bindings.get(first)) |key| {
            if (std.mem.indexOfScalar(engine.input.Key, bindings.get(second), key) != null)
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
    const actions = sample(Fake{ .down = &.{ .w, .right_shift, .space } });
    try std.testing.expect(actions.contains(.up) and actions.contains(.run));
    try std.testing.expect(actions.contains(.roll));
    try std.testing.expect(!actions.contains(.down) and !actions.contains(.left));
}
