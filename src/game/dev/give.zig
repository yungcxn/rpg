//! a dev run's extra start inventory: --give apple=9,moon_ring,haki (items and cards by name)

const std = @import("std");
const Game = @import("../Game.zig");
const items = @import("../items.zig");
const cards = @import("../cards.zig");

pub const Error = error{ UnknownName, BadCount, BagFull };

pub const item_names = names(items.Id);
pub const card_names = names(cards.Id);

fn names(comptime E: type) []const u8 {
    comptime var out: []const u8 = "";
    inline for (@typeInfo(E).@"enum".field_names, 0..) |n, i| {
        out = out ++ (if (i > 0) " " else "") ++ n;
    }
    return out;
}

/// adds each `name[=count]` of the comma list; a card is owned once whatever the count
pub fn give(game: *Game, list: []const u8) Error!void {
    var it = std.mem.tokenizeScalar(u8, list, ',');
    while (it.next()) |entry| {
        const eq = std.mem.indexOfScalar(u8, entry, '=');
        const name = entry[0 .. eq orelse entry.len];
        const count = if (eq) |e|
            std.fmt.parseInt(u8, entry[e + 1 ..], 10) catch return error.BadCount
        else
            1;
        if (std.meta.stringToEnum(items.Id, name)) |item| {
            if (!game.inventory.add(item, count)) return error.BagFull;
            game.ui.hud.counts.set(item, game.inventory.count_of(item));
        } else if (std.meta.stringToEnum(cards.Id, name)) |card| {
            game.cards.owned.insert(card);
        } else return error.UnknownName;
    }
    game.sync_strains();
}

test "give: items by count, cards owned, rings open their branch; bad names and counts fail" {
    const t = std.testing;
    var g = Game.init_plain();
    try give(&g, "apple=9,moon_ring,haki");
    try t.expectEqual(@as(u8, 9), g.inventory.count_of(.apple));
    try t.expect(g.cards.owned.contains(.haki) and g.skilltree.branch_open(.wolf));
    try t.expectError(error.UnknownName, give(&g, "sword"));
    try t.expectError(error.BadCount, give(&g, "apple=lots"));
}
