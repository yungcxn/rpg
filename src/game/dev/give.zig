//! a dev run's extra start inventory: --give apple=9,moon_ring,haki (items and cards by name)

const std = @import("std");
const Game = @import("../Game.zig");
const items = @import("../items.zig");
const cards = @import("../cards.zig");
const systems_menus = @import("../systems/menus.zig");

pub const Error = error{ UnknownName, BadCount, BagFull };

pub const item_names = names(items.Id);
pub const card_names = names(cards.Id);

fn names(comptime E: type) []const u8 {
    comptime var out: []const u8 = "";
    inline for (@typeInfo(E).@"enum".field_names, 0..) |name, i| {
        out = out ++ (if (i > 0) " " else "") ++ name;
    }
    return out;
}

/// adds each `name[=count]` of the comma list; a card is owned once whatever the count
pub fn give(game: *Game, list: []const u8) Error!void {
    var entries = std.mem.tokenizeScalar(u8, list, ',');
    while (entries.next()) |entry| {
        const equals_index = std.mem.indexOfScalar(u8, entry, '=');
        const name = entry[0 .. equals_index orelse entry.len];
        const count = if (equals_index) |index|
            std.fmt.parseInt(u8, entry[index + 1 ..], 10) catch return error.BadCount
        else
            1;
        if (std.meta.stringToEnum(items.Id, name)) |item| {
            if (!game.inventory.add(item, count)) return error.BagFull;
            game.ui.hud.counts.set(item, game.inventory.count_of(item));
        } else if (std.meta.stringToEnum(cards.Id, name)) |card| {
            game.cards.owned.insert(card);
        } else return error.UnknownName;
    }
    systems_menus.sync_strains(&game.skilltree, &game.inventory);
}

test "give: items by count, cards owned, rings open their branch; bad names and counts fail" {
    const t = std.testing;
    var game = Game.init_plain();
    try give(&game, "apple=9,moon_ring,haki");
    try t.expectEqual(@as(u8, 9), game.inventory.count_of(.apple));
    try t.expect(game.cards.owned.contains(.haki) and game.skilltree.branch_open(.wolf));
    try t.expectError(error.UnknownName, give(&game, "sword"));
    try t.expectError(error.BadCount, give(&game, "apple=lots"));
}
