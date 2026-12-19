//! a dev run's extra start inventory: --give apple=9,moon_ring,haki (items and cards by name)

const std = @import("std");
const Game = @import("../Game.zig");
const game_item = @import("../item.zig");
const game_card = @import("../card.zig");
const menus = @import("../system/menus.zig");

pub const Error = error{ UnknownName, BadCount, BagFull };

pub const item_names = names(game_item.Id);
pub const card_names = names(game_card.Id);

fn names(comptime E: type) []const u8 {
    comptime var out: []const u8 = "";
    inline for (@typeInfo(E).@"enum".field_names, 0..) |name, i| {
        out = out ++ (if (i > 0) " " else "") ++ name;
    }
    return out;
}

/// adds each `name[=count]` of the comma list; a card is owned once whatever the count
pub fn named(game: *Game, list: []const u8) Error!void {
    var entries = std.mem.tokenizeScalar(u8, list, ',');
    while (entries.next()) |entry| {
        const equals_index = std.mem.indexOfScalar(u8, entry, '=');
        const name = entry[0 .. equals_index orelse entry.len];
        const count = if (equals_index) |index|
            std.fmt.parseInt(u8, entry[index + 1 ..], 10) catch return error.BadCount
        else
            1;
        if (std.meta.stringToEnum(game_item.Id, name)) |id| {
            if (!game.inventory.add(id, count)) return error.BagFull;
            game.ui.hud.counts.set(id, game.inventory.counts().get(id));
        } else if (std.meta.stringToEnum(game_card.Id, name)) |id| {
            game.cards.owned.insert(id);
        } else return error.UnknownName;
    }
    menus.sync_forms(&game.skilltree, &game.inventory.counts());
}

test "give: items by count, cards owned, rings open their branch; bad names and counts fail" {
    const t = std.testing;
    var game = Game.init_plain();
    try named(&game, "apple=9,moon_ring,haki");
    try t.expectEqual(@as(u8, 9), game.inventory.counts().get(.apple));
    try t.expect(game.cards.owned.contains(.haki) and game.skilltree.branch_open(.wolf));
    try t.expectError(error.UnknownName, named(&game, "sword"));
    try t.expectError(error.BadCount, named(&game, "apple=lots"));
}
