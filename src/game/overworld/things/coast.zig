//! the shore by the lighthouse: sea wall and its buried ends, quay, crane, groynes, wreck, stakes

const std = @import("std");
const Site = @import("Site.zig");
const wire = @import("wire.zig");
const Source = @import("../Source.zig");
const lay = @import("../lay.zig");
const world_grid = @import("../../world/grid.zig");
const land_pack = @import("../../art/land/pack.zig");
const land_iron = @import("../../art/land/iron.zig");
const land_drawn = @import("../../art/land/drawn.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");

const px = Site.tile;

pub fn lay_all(site: *Site) Site.Error!void {
    const ends = try sea_wall(site);
    try buried(site, ends);
    try quay(site);
    try crane(site);
    try groynes(site);
    try beside_quay(site);
    try wreck(site);
    try stakes(site);
    try sea_buoys(site);
}

/// the wall's first and last column, the row under its foot there
const Ends = struct { west: [2]i32, east: [2]i32 };

fn is_wall(kind: Source.Kind) bool {
    return kind == .wall or kind == .stairs;
}

// the wall's rows in a column: two, or none
fn wall_top(source: *const Source, x: usize) Site.Error!?usize {
    var top: ?usize = null;
    var rows: usize = 0;
    for (0..world_grid.h) |y| if (is_wall(source.kind[y][x])) {
        top = top orelse y;
        rows += 1;
    };
    const first = top orelse return null;
    // where it steps down beside a groyne the map has the groyne's stones for its lower row
    const lower = source.kind[first + 1][x];
    const is_whole = rows == 2 and is_wall(lower) or rows == 1 and lower == .stones;
    if (!is_whole) {
        std.debug.print("the sea wall is not two tiles deep at {d},{d}\n", .{ x, first });
        return error.OddWall;
    }
    return first;
}

fn sea_wall(site: *Site) Site.Error!Ends {
    const source = site.land.source;
    const bank = land_pack.of(land_drawn.iron.bank);
    const steps = land_pack.of(land_drawn.iron.steps);
    var ends: ?Ends = null;
    var last: ?usize = null;
    for (0..world_grid.w) |x| {
        const top = try wall_top(source, x) orelse continue;
        const foot: i32 = @intCast(top + 2);
        const at = [2]i32{ @intCast(x), foot };
        if (ends) |*both| both.east = at else ends = .{ .west = at, .east = at };
        const part: u8 = @intCast(x % bank.w);
        const over = lay.fill_at(source, x, top - 1);
        const under = lay.fill_at(source, x, top + 2);
        if (runs_on(source, x, top - 1)) site.bare(x, top - 1, over);
        if (runs_on(source, x, top + 2)) site.bare(x, top + 2, under);
        site.bare(x, top, over);
        // what lies over the wall goes on to its lip, the stairs' road with its edge too
        site.land.cells[top][x] = site.land.cells[top - 1][x];
        site.bare(x, top + 1, under);
        try site.put(x, top, cell.lifted(land_pack.tile(bank, part, 0), 1));
        try site.put(x, top + 1, land_pack.tile(bank, part, 1));
        for (top..top + 2) |y| {
            site.taken[y][x] = true;
            site.land.solid[y][x] = source.kind[y][x] != .stairs;
        }
        if (last) |before| if (before != top) try jog(site, at[0], before, top);
        last = top;
    }
    const both = ends orelse {
        std.debug.print("the map has no sea wall\n", .{});
        return error.OddWall;
    };
    for (@intCast(both.west[0])..@intCast(both.east[0])) |x| {
        const top = try wall_top(source, x) orelse continue;
        if (source.kind[top][x] != .stairs or source.kind[top][x - 1] == .stairs) continue;
        for (0..steps.h) |j| for (0..steps.w) |i| {
            const drawn_tile = land_pack.tile(steps, @intCast(i), @intCast(j));
            // he climbs 28 px over their 71
            try site.put(x + i, top + j, cell.lifted(drawn_tile, @intFromBool(j < 2)));
            // the lowest step ends inside its tile: the water comes over it
            site.out.raised[top + j][x + i] = j + 1 < steps.h;
            site.taken[top + j][x + i] = true;
        };
    }
    return both;
}

// one ground on both sides of a tile: where the wall steps, the ground over it must not reach under
fn runs_on(source: *const Source, x: usize, y: usize) bool {
    const own = source.kind[y][x];
    for ([_]usize{ x - 1, x + 1 }) |beside| {
        if (source.kind[y][beside] != own and source.kind[y][beside] != .wall) return false;
    }
    return own == .lawn or own == .grass or own == .flat;
}

// where the wall steps a tile south the nearer wall's end is a line of ink
fn jog(site: *Site, x: i32, before: usize, top: usize) !void {
    if (x > quay_right - quay_wide and x <= quay_right) return;
    const nearer: i32 = @intCast(@max(before, top) + 2);
    const col = if (before > top) x * px - 1 else x * px;
    try wire.hang(site, .{
        .from = .{ col, nearer * px - 28 },
        .to = .{ col, nearer * px - 1 },
        .key = nearer * px - 28,
    });
}

const Line = struct { land_pack.Piece, i32, i32, bool };
// the dune's lines and tufts, from the drift's right end and the wall's foot (world-wall-dunes)
const dunes = [_]Line{
    .{ land_drawn.ends.dune_steep, -28, -2, false },
    .{ land_drawn.ends.dune_slope, -17, -8, false },
    .{ land_drawn.ends.dune_slope, -2, -18, false },
    .{ land_drawn.ends.dune_flat, 40, -11, false },
    .{ land_drawn.ends.dune_flat, 86, -11, true },
    .{ land_drawn.ends.dune_bend, 75, 5, false },
    .{ land_drawn.ends.dune_flat, 29, 6, false },
    .{ land_drawn.ends.dune_flat, 21, 22, true },
    .{ land_drawn.ends.dune_flat, 64, 22, true },
    .{ land_drawn.ends.dune_flat, 110, 27, true },
    .{ land_drawn.ends.dune_flat, 127, -9, false },
    .{ land_drawn.ends.dune_flat, 125, 9, false },
    .{ land_drawn.ends.tuft, 42, -38, false },
    .{ land_drawn.ends.tuft, -2, 0, false },
    .{ land_drawn.ends.tuft, 60, 17, false },
    .{ land_drawn.ends.tuft, 104, -2, true },
};

fn buried(site: *Site, ends: Ends) !void {
    const drift = land_pack.of(land_drawn.ends.drift);
    const grass = land_pack.of(land_drawn.ends.drift_grass);
    const bank_end = 14;
    // the drift's right end lies this far from its tiles' left side
    const drift_right = 103;
    const east = (ends.east[0] + 1) * px + bank_end;
    const foot = ends.east[1] * px;
    try site.lie(Site.piece(drift, east - drift_right, foot - 32));
    inline for (dunes) |one| {
        const at = land_pack.of(one[0]);
        const line = Site.piece(at, east + one[1], foot + one[2]);
        // a loose line counts from its tile's top: it sorts over the drift
        try site.lie(Site.flipped_if(line, one[3]));
    }
    const west = ends.west[0] * px - bank_end;
    const west_x = west + drift_right - @as(i32, drift.w) * px;
    try site.lie(Site.flipped(Site.piece(grass, west_x, ends.west[1] * px - 32)));
}

// the harbour: right of it the wall goes on, its paving reaches the coast road
const quay_right: usize = 386;
const quay_wide: usize = 14;
const quay_lip: usize = 831;
const quay_deep: usize = 16;

fn quay(site: *Site) Site.Error!void {
    const pave = land_pack.of(land_drawn.iron.pave);
    const rails = land_pack.of(land_drawn.iron.rails);
    const wall = land_pack.of(land_drawn.iron.wall);
    const front = land_pack.of(land_drawn.iron.kerb_front);
    const left = quay_right - quay_wide;
    for (left..quay_right) |x| {
        const i = quay_right - 1 - x;
        for (0..quay_deep) |j| {
            const y = quay_lip - 1 - j;
            try check_quay(site, x, y);
            const slab = land_pack.tile(pave, 0, @intCast(2 - j % 3));
            site.bare(x, y, slab);
            site.land.solid[y][x] = false;
            site.out.raised[y][x] = true;
            site.taken[y][x] = true;
        }
        for (0..quay_deep / 3) |j| worn(site, x, quay_lip - 3 * j);
        for (0..rails.h) |j| {
            const y = quay_lip - rails.h + j;
            try site.put(x, y, land_pack.tile(rails, 0, @intCast(j)));
        }
        try site.put(x, quay_lip - 1, land_pack.tile(front, 0, 0));
        for (0..wall.h) |j| {
            const y = quay_lip + j;
            try check_quay(site, x, y);
            const stone = land_pack.tile(wall, @intCast(2 - i % 3), @intCast(j));
            site.bare(x, y, lay.fill_at(site.land.source, x, quay_lip + wall.h));
            try site.put(x, y, cell.lifted(stone, @intCast(wall.h - 1 - j)));
            site.land.solid[y][x] = true;
            site.out.raised[y][x] = true;
            site.taken[y][x] = true;
        }
    }
    try kerbs(site, quay_right, false);
    try kerbs(site, left - 1, true);
}

fn check_quay(site: *Site, x: usize, y: usize) Site.Error!void {
    const kind = site.land.source.kind[y][x];
    const is_free = kind == .lawn or kind == .grass or kind == .wall or kind == .flat;
    if (is_free) return;
    std.debug.print("the quay cannot lie on tile {d},{d}\n", .{ x, y });
    return error.BadGround;
}

// a worn slab on one place in five, never two beside each other
fn worn(site: *Site, x: usize, lip: usize) void {
    if (x % 2 != 0) return;
    const roll = Site.roll(@intCast(x), @intCast(lip)) % 10;
    if (roll < 2) {
        const slab = land_pack.of(land_drawn.iron.pave_worn);
        site.land.cells[lip - 2][x][0] = land_pack.tile(slab, 0, 0);
    } else if (roll < 4) {
        const slab = land_pack.of(land_drawn.iron.pave_worn2);
        for (0..2) |j| {
            site.land.cells[lip - 2 + j][x][0] = land_pack.tile(slab, 0, @intCast(j));
        }
    }
}

// the quay's side: a px strip in the column beside it; he cannot step off where it falls away
fn kerbs(site: *Site, x: usize, is_left: bool) !void {
    const top = try wall_top(site.land.source, x) orelse return error.OddWall;
    const left: i32 = @intCast(x * px);
    for (1..quay_deep) |j| {
        const y = quay_lip - 1 - j;
        const falls = y >= top;
        const strip = if (falls)
            land_pack.of(land_drawn.iron.kerb_side_drop)
        else
            land_pack.of(land_drawn.iron.kerb_side);
        const drawn_strip = Site.flipped_if(Site.piece(strip, left, @intCast(y * px)), is_left);
        try site.lie(Site.raised(drawn_strip));
        if (falls) site.land.solid[y][x] = true;
    }
    const lip: i32 = @intCast(quay_lip * px);
    const corner = land_pack.of(land_drawn.iron.kerb_corner);
    const end = land_pack.of(land_drawn.iron.wall_end);
    const drawn_corner = Site.flipped_if(Site.piece(corner, left, lip - px), is_left);
    try site.lie(Site.raised(drawn_corner));
    const drawn_end = Site.flipped_if(Site.piece(end, left, lip), is_left);
    try site.lie(Site.raised(drawn_end));
    for (quay_lip - 1..quay_lip + 2) |y| {
        site.land.solid[y][x] = true;
        site.taken[y][x] = true;
    }
}

fn crane(site: *Site) !void {
    // the jib's tip hangs over the flat beside the quay
    const x: i32 = @intCast(quay_right * px - 112);
    const y: i32 = @intCast(quay_lip * px - 112);
    const foot: i32 = @intCast(quay_lip * px - 16);
    for ([_]i32{ x + 22, x + 66 }) |leg| {
        site.block(.{ .x = leg, .y = foot - 24, .w = 16, .h = 24 }, .hides);
    }
    try site.stand(foot, Site.piece(land_pack.of(land_drawn.iron.crane), x, y));
    const tip = x + 140;
    try wire.hang(site, .{ .from = .{ tip, y + 50 }, .to = .{ tip, y + 91 }, .key = foot });
    // it hangs over the flat: the flood does not reach up to it, and it throws no shadow
    const hook = Site.piece(land_pack.of(land_drawn.iron.hook), tip - 3, y + 92);
    try site.stand(foot, Site.raised(cell.flat(hook)));
}

// a boulder on the flat, x its middle, y its lowest row
fn stone_at(x: i32, y: i32, roll: u32) layout.Sprite {
    const at = land_iron.stones[roll % land_iron.stones.len];
    return Site.flipped_if(Site.on_foot(at, x, y), roll >> 8 & 1 != 0);
}

const stone_rows = [2][]const i32{ &.{ -17, -1, 15 }, &.{ -12, 8 } };
const stone_step = 5;

// he walks on them: flat sprites, each row over the last
fn groynes(site: *Site) !void {
    const kinds = &site.land.source.kind;
    for (1..world_grid.h - 1) |y| {
        var x: usize = 0;
        while (x < world_grid.w) : (x += 1) {
            if (kinds[y][x] != .stones) continue;
            const from = x;
            while (x < world_grid.w and kinds[y][x] == .stones) x += 1;
            const middle: i32 = @intCast((from + x) * px / 2);
            const next = below(kinds, from, x, y + 1) orelse middle;
            var row: i32 = @intCast(y * px);
            const end = row + px;
            row += @mod(-row, stone_step);
            while (row < end) : (row += stone_step) {
                const t = row - end + px;
                const line = middle + @divTrunc((next - middle) * t, px);
                for (stone_rows[@intCast(@mod(@divFloor(row, stone_step), 2))]) |off| {
                    const roll = Site.roll(line + off, row);
                    const jitter: i32 = @intCast(roll >> 12 & 3);
                    try site.lie(stone_at(line + off + jitter - 2, row + px, roll));
                }
            }
        }
    }
}

// the middle of the stones that go on in the next row
fn below(kinds: anytype, from: usize, end: usize, y: usize) ?i32 {
    var first: ?usize = null;
    var last: usize = 0;
    for (from -| 2..end + 2) |x| if (kinds[y][x] == .stones) {
        first = first orelse x;
        last = x + 1;
    };
    return @intCast(((first orelse return null) + last) * px / 2);
}

const small_foot: Site.Rect = .{ .x = -8, .y = -12, .w = 16, .h = 12 };

// what lies on the flat between wall and water in the picked quay, from the stairs' left side
fn beside_quay(site: *Site) !void {
    const stairs = 391 * px;
    const foot: i32 = @intCast((try wall_top(site.land.source, 391) orelse 0) * px + 2 * px);
    const loose = [_][3]i32{ .{ 73, 22, 0 }, .{ 87, 26, 4 }, .{ 59, 62, 5 } };
    for (loose) |one| {
        const at: Site.Point = .{ .x = stairs + one[0], .y = foot + one[1] };
        const drawn_stone = Site.on_foot(land_iron.stones[@intCast(one[2])], at.x, at.y);
        try site.stand(at.y, drawn_stone);
        site.block(Site.from(at, small_foot), .low);
    }
    const at: Site.Point = .{ .x = stairs + 89, .y = foot + 70 };
    try site.claim("the buoy", Site.from(at, small_foot), .flat, .low);
    try site.stand(at.y, Site.on_foot(land_pack.of(land_drawn.iron.buoy), at.x, at.y));
}

fn wreck(site: *Site) !void {
    const keel: Site.Rect = .{ .x = -72, .y = -24, .w = 144, .h = 24 };
    const room: Site.Rect = .{ .x = -88, .y = -40, .w = 176, .h = 48 };
    const at = try site.found("the wreck", Site.foot_of(648, 894), &.{room}, .flat, 14);
    try site.claim("the wreck", Site.from(at, keel), .flat, .hides);
    try site.stand(at.y, Site.on_foot(land_pack.of(land_drawn.iron.wreck), at.x, at.y));
}

const Row = struct { tile: [2]i32, count: i32 };
// the sketch's stakes: from the first to the last of each group
const stake_rows = [_]Row{
    .{ .tile = .{ 516, 858 }, .count = 15 }, .{ .tile = .{ 606, 858 }, .count = 9 },
    .{ .tile = .{ 972, 438 }, .count = 6 },  .{ .tile = .{ 981, 534 }, .count = 6 },
    .{ .tile = .{ 993, 612 }, .count = 6 },
};
const stake_step = 13;

fn stakes(site: *Site) !void {
    for (stake_rows) |row| {
        const wide = (row.count - 1) * stake_step + 8;
        const room: Site.Rect = .{ .x = -4, .y = -16, .w = wide, .h = 16 };
        const wanted = Site.foot_of(row.tile[0], row.tile[1]);
        const at = try site.found("a row of stakes", wanted, &.{room}, .flat, 14);
        var i: i32 = 0;
        while (i < row.count) : (i += 1) {
            const angle = @as(f32, @floatFromInt(i)) * 0.7;
            const sway: i32 = @round(4 * @sin(angle));
            const x = at.x + i * stake_step;
            const y = at.y - 5 + sway;
            const post = if (@mod(i, 2) == 0)
                land_pack.of(land_drawn.iron.stake_low)
            else
                land_pack.of(land_drawn.iron.stake);
            try site.stand(y, Site.flipped_if(Site.on_foot(post, x, y), @mod(i, 3) == 0));
        }
        try site.claim("a row of stakes", Site.from(at, room), .flat, .low);
    }
}

fn sea_buoys(site: *Site) !void {
    const buoy = land_pack.of(land_drawn.iron.buoy);
    for ([_][2]i32{ .{ 522, 939 }, .{ 852, 951 } }) |tile| {
        const wanted = Site.foot_of(tile[0], tile[1]);
        const at = try site.found("a buoy", wanted, &.{small_foot}, .sea, 40);
        try site.claim("a buoy", Site.from(at, small_foot), .sea, .low);
        try site.stand(at.y, Site.sunk(Site.on_foot(buoy, at.x, at.y), 3));
    }
}
