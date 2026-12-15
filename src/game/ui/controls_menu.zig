//! the controls menu's words in a language: key names, the two columns and the footer

const std = @import("std");
const engine_input = @import("engine:input.zig");
const text = @import("text.zig");
const TextStrings = @import("text/Strings.zig");
const input_controls = @import("../input/controls.zig");

pub fn key_name(comptime strings: *const TextStrings, comptime key: engine_input.Key) []const u8 {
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

pub fn keys_of(
    comptime strings: *const TextStrings,
    comptime action: input_controls.Action,
) []const []const u8 {
    comptime var out: []const []const u8 = &.{};
    if (comptime std.mem.indexOfScalar(
        input_controls.Action,
        &input_controls.moves,
        action,
    ) != null) {
        inline for (0..input_controls.bindings.get(.left).len) |slot| {
            comptime var word: []const u8 = "";
            inline for (input_controls.moves) |move| {
                word = word ++ comptime key_name(strings, input_controls.bindings.get(move)[slot]);
            }
            const arrows = comptime std.mem.eql(u8, word, "UpLeftDownRight");
            out = out ++ .{if (arrows) strings.controls.arrows else word};
        }
        return out;
    }
    inline for (input_controls.bindings.get(action)) |key| {
        const name = comptime key_name(strings, key);
        const seen = comptime for (out) |known| {
            if (std.mem.eql(u8, known, name)) break true;
        } else false;
        if (!seen) out = out ++ .{name};
    }
    return out;
}

pub const Entry = struct {
    label: []const u8,
    keys: []const []const u8,
    act: ?input_controls.Action = null,
};
pub const Group = struct { title: []const u8, entries: []const Entry };

fn entries(
    comptime strings: *const TextStrings,
    comptime actions: []const input_controls.Action,
) []const Entry {
    comptime var out: []const Entry = &.{};
    inline for (actions) |action| out = out ++ .{entry(strings, action)};
    return out;
}

pub fn entry(comptime strings: *const TextStrings, comptime action: input_controls.Action) Entry {
    return .{
        .label = strings.controls.labels.get(action),
        .keys = keys_of(strings, action),
        .act = action,
    };
}

pub const menu_groups = menu_groups_of(text.lang);
pub const menu_footer = menu_footer_of(text.lang);

/// the controls menu's two columns in a language
pub fn menu_groups_of(comptime strings: *const TextStrings) [2]Group {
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
pub fn menu_footer_of(comptime strings: *const TextStrings) [3]Entry {
    return .{
        entry(strings, .menu),
        entry(strings, .quit),
        .{ .label = strings.controls.debug, .keys = &.{key_name(
            strings,
            input_controls.debug_key,
        )} },
    };
}

test "the menu lists every action with its bound keys" {
    const t = std.testing;
    try t.expectEqualStrings("WASD", menu_groups[0].entries[0].keys[0]);
    try t.expectEqual(@as(usize, 1), menu_groups[0].entries[0].keys.len);
    try t.expectEqualStrings("Right", menu_groups[1].entries[3].keys[0]);
    try t.expectEqualStrings("Left", menu_groups[1].entries[4].keys[0]);
    for (std.enums.values(input_controls.Action)) |action| {
        if (std.mem.indexOfScalar(
            input_controls.Action,
            &input_controls.moves,
            action,
        ) != null) continue;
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
