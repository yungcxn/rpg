//! the hollow giants as they stand: trunk, ring and floor at each end (hollows.zig)

const Site = @import("Site.zig");
const hollows = @import("../hollows.zig");
const land_pack = @import("../../art/land/pack.zig");
const land_iron = @import("../../art/land/iron.zig");
const land_drawn = @import("../../art/land/drawn.zig");
const cell = @import("engine:sheet/cell.zig");
const std = @import("std");

const End = struct { x: i32, y: i32, way: hollows.Way, wood: land_iron.Giant };

// a pair stands in one wood
const woods = [_]land_iron.Giant{
    land_iron.giants.drowned, land_iron.giants.drowned, land_iron.giants.red,
    land_iron.giants.red,     land_iron.giants.sakura,  land_iron.giants.sakura,
};

const log_step = 48;
// the last one's top lies over the tallest view when the ring's foot is its lowest row
const logs_to_view_top = 5;
const logs_in_open = 3;

pub fn lay_all(site: *Site) Site.Error!void {
    for (hollows.ends, 0..) |at, n| {
        const end: End = .{ .x = at.x, .y = at.y, .way = at.way, .wood = woods[n / 2] };
        try check(site, end);
        for (0..5) |i| for (0..4) |j| {
            const x: usize = @intCast(end.x - 2 + @as(i32, @intCast(i)));
            const y: usize = @intCast(end.y - 2 + @as(i32, @intCast(j)));
            site.bare(x, y, land_pack.ground(.road, @intCast(x), @intCast(y), 15));
        };
        switch (end.way) {
            .ring, .turn => try up(site, end),
            .trunk => try down(site, end),
        }
    }
}

// the map holds the floor he walks on and the solid trunk round it
fn check(site: *Site, end: End) Site.Error!void {
    const x: usize = @intCast(end.x);
    const y: usize = @intCast(end.y);
    const kinds = &site.land.source.kind;
    // a trunk he goes under begins south of the floor, a ring's lies beside it
    const row_of_log = if (end.way == .trunk) y + 2 else y;
    const is_there = kinds[y][x] == .hollow and kinds[row_of_log][x - 2] == .log and
        kinds[row_of_log][x + 2] == .log;
    if (!is_there) {
        std.debug.print("no hollow giant on the map at {d},{d}\n", .{ x, y });
        return error.BadGround;
    }
    for (y - 12..y + 8) |row| for (x - 3..x + 4) |col| {
        if (kinds[row][col] != .log) continue;
        site.taken[row][col] = true;
        site.land.solid[row][col] = true;
        site.out.cover[row][col] = true;
    };
}

fn up(site: *Site, end: End) Site.Error!void {
    const x = end.x * Site.tile + 8;
    const y = (end.y + 2) * Site.tile;
    // he is drawn between the floor inside and the ring: all behind sorts over his furthest step
    const behind = y - log_step;
    const logs: i32 = if (end.way == .turn) logs_in_open else logs_to_view_top;
    var k = logs;
    if (end.way == .turn) {
        try site.stand(behind, Site.piece(end.wood.end, x - 44, y - 226));
    }
    while (k > 0) {
        k -= 1;
        try site.stand(behind, Site.piece(end.wood.log, x - 48, y - 66 - log_step * k));
    }
    try site.stand(behind, Site.piece(end.wood.moss, x - 22, y - 171));
    const inside = land_pack.of(land_drawn.ends.inside);
    try site.stand(behind, cell.flat(Site.piece(inside, x - 39, y - 63)));
    try site.stand(y, Site.piece(end.wood.ring, x - 46, y - 63));
}

fn down(site: *Site, end: End) Site.Error!void {
    const x = end.x * Site.tile + 8;
    const y = (end.y + 2) * Site.tile;
    try site.lie(Site.piece(land_pack.of(land_drawn.ends.dusk), x - 40, y - 98));
    const trunk = end.wood.trunk;
    try site.stand(y - 66 + trunk.stands.?, Site.piece(trunk, x - 46, y - 66));
}
