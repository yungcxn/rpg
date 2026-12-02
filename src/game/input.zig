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
    colors,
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
    // the color mode: 32, 16, 8 (art.Colors)
    .colors = &.{.p},
    // the controls menu (the game holds still while it is open)
    .menu = &.{.escape},
});

// the controls menu, built from `bindings` at compile time so it always shows the keys
// that work: a movement row, then the other actions as `LABEL KEYS` cells
pub const labels = std.enums.EnumArray(Action, []const u8).init(.{
    .up = "MOVE",
    .down = "MOVE",
    .left = "MOVE",
    .right = "MOVE",
    .run = "RUN",
    .roll = "ROLL",
    .interact = "USE",
    .item = "ITEM",
    .bag = "BAG",
    .attack = "ATTACK",
    .heavy = "HEAVY",
    .parry = "PARRY",
    .spell = "SPELL",
    .swap = "WEAPON",
    .morph = "WOLF",
    .colors = "COLORS",
    .menu = "MENU",
});
const label_cols = 7;
const moves = [_]Action{ .up, .left, .down, .right };

pub fn key_name(comptime k: Key) []const u8 {
    return switch (k) {
        .left_control, .right_control => "CTRL",
        .escape => "ESC",
        else => blk: {
            var up: [@tagName(k).len]u8 = undefined;
            _ = std.ascii.upperString(&up, @tagName(k));
            const out = up;
            break :blk &out;
        },
    };
}

// an action's keys by name, each name once
pub fn keys_of(comptime a: Action) []const u8 {
    comptime var out: []const u8 = "";
    inline for (bindings.get(a)) |k| {
        const name = comptime key_name(k);
        if (comptime std.mem.indexOf(u8, out, name) != null) continue;
        out = if (out.len == 0) name else out ++ " " ++ name;
    }
    return out;
}

// the movement keys: one word per binding slot (`WASD`, `ARROWS`)
fn move_keys() []const u8 {
    comptime var out: []const u8 = "";
    inline for (0..bindings.get(.up).len) |slot| {
        comptime var word: []const u8 = "";
        inline for (moves) |m| word = word ++ comptime key_name(bindings.get(m)[slot]);
        const arrows = comptime std.mem.eql(u8, word, "UPLEFTDOWNRIGHT");
        const w = if (arrows) "ARROWS" else word;
        out = if (out.len == 0) w else out ++ " " ++ w;
    }
    return out;
}

fn padded(comptime label: []const u8) []const u8 {
    const pad: [label_cols - label.len]u8 = @splat(' ');
    return label ++ &pad;
}

fn cell(comptime a: Action) []const u8 {
    return padded(labels.get(a)) ++ keys_of(a);
}

// the rows below the movement row: every other action, in two columns
pub const menu_move = padded(labels.get(.up)) ++ move_keys();
pub const menu_cells = blk: {
    var out: []const []const u8 = &.{};
    for (std.enums.values(Action)) |a| {
        if (std.mem.indexOfScalar(Action, &moves, a) != null) continue;
        out = out ++ .{cell(a)};
    }
    break :blk out;
};
pub const menu_footer = keys_of(.menu) ++ " CLOSE  " ++ keys_of(.item) ++ " QUIT";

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

test "the menu lists every action with its bound keys, in plain glyphs" {
    const t = std.testing;
    try t.expect(std.mem.indexOf(u8, menu_move, "WASD") != null);
    try t.expect(std.mem.indexOf(u8, menu_move, "ARROWS") != null);
    for (std.enums.values(Action)) |a| {
        if (std.mem.indexOfScalar(Action, &moves, a) != null) continue;
        var found = false;
        for (menu_cells) |c| found = found or std.mem.startsWith(u8, c, labels.get(a));
        try t.expect(found);
    }
    try t.expectEqualStrings("RUN    CTRL", menu_cells[0]);
    for (menu_cells ++ .{ menu_move, menu_footer }) |row| for (row) |ch| {
        try t.expect(std.ascii.isUpper(ch) or std.ascii.isDigit(ch) or ch == ' ');
    };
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
