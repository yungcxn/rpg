//! the cable car: its weights at both ends, the pillars between them, the cabin at the beach

const std = @import("std");
const Site = @import("Site.zig");
const wire = @import("wire.zig");
const land_pack = @import("../../art/land/pack.zig");
const land_iron = @import("../../art/land/iron.zig");
const land_drawn = @import("../../art/land/drawn.zig");

const high_end = [2]i32{ 774, 90 };
const beach_end = [2]i32{ 954, 837 };
// the sketch's three rocks in the sea; between them the way is shared out evenly
const bends = [_][2]i32{
    .{ 1008, 183 }, .{ 1005, 435 }, .{ 1011, 609 },
    // the cabin comes home from the right (weight.txt): the line turns once more beside the beach
    .{ 978, 836 },
};
// a longer span would sag to the ground under a cabin (land_iron.txt: 1 px in 17)
const longest_span = 40 * Site.tile;
const sag_way = 17;

const necks = 2;
const arms_high = (4 + 2 * necks) * Site.tile;
const cable_gap = 9;

const pillar_feet = [_]Site.Rect{
    .{ .x = -32, .y = -20, .w = 16, .h = 20 }, .{ .x = 16, .y = -20, .w = 16, .h = 20 },
};

pub fn lay_all(site: *Site) Site.Error!void {
    const high = try weight(site, high_end, .high);
    const beach = try weight(site, beach_end, .beach);
    var from = high;
    var last = Site.foot_of(high_end[0], high_end[1]);
    for (0..bends.len + 1) |i| {
        const is_last = i == bends.len;
        const next = if (is_last) beach_end else bends[i];
        const to = Site.foot_of(next[0], next[1]);
        const way = std.math.hypot(
            @as(f32, @floatFromInt(to.x - last.x)),
            @as(f32, @floatFromInt(to.y - last.y)),
        );
        const spans: i32 = @ceil(way / longest_span);
        var k: i32 = 1;
        while (k <= spans) : (k += 1) {
            if (is_last and k == spans) break;
            const at: Site.Point = .{
                .x = last.x + @divTrunc((to.x - last.x) * k, spans),
                .y = last.y + @divTrunc((to.y - last.y) * k, spans),
            };
            const top = try pillar(site, at);
            try cables(site, from, top);
            from = top;
        }
        last = to;
    }
    try cables(site, from, beach);
    try cabin(site, beach, from);
}

/// where the upper cable hangs
const Top = struct { x: i32, y: i32, key: i32 };

fn cables(site: *Site, a: Top, b: Top) !void {
    const way = std.math.hypot(
        @as(f32, @floatFromInt(b.x - a.x)),
        @as(f32, @floatFromInt(b.y - a.y)),
    );
    const sag: i32 = @round(way / sag_way);
    for ([_]i32{ 0, cable_gap }) |down| try wire.hang(site, .{
        .from = .{ a.x, a.y + down },
        .to = .{ b.x, b.y + down },
        .sag = sag,
        .key = @max(a.key, b.key),
    });
}

const Reef = struct { x: i32, y: i32 };
const reef_table = [_]Reef{
    .{ .x = -36, .y = -3 }, .{ .x = -20, .y = 3 }, .{ .x = -2, .y = 7 }, .{ .x = 18, .y = 4 },
    .{ .x = 36, .y = -2 },  .{ .x = -28, .y = 9 }, .{ .x = 6, .y = 13 }, .{ .x = 26, .y = 11 },
};

fn pillar(site: *Site, wanted: Site.Point) Site.Error!Top {
    const at = site.near(wanted, &pillar_feet, .any, 10) orelse
        return .{ .x = wanted.x, .y = wanted.y - arms_high, .key = wanted.y };
    for (pillar_feet) |foot| try site.claim("a pillar", Site.from(at, foot), .any, .low);
    const x: usize = @intCast(@divFloor(at.x, Site.tile));
    const y: usize = @intCast(@divFloor(at.y - 1, Site.tile));
    const is_wet = site.land.source.kind[y][x] == .sea;
    const foot = Site.piece(land_pack.of(land_drawn.iron.foot), at.x - 32, at.y - 64);
    try site.stand(at.y, if (is_wet) Site.sunk(foot, 2) else foot);
    for (0..necks) |k| {
        const up = at.y - 96 - 32 * @as(i32, @intCast(k));
        try site.stand(at.y, Site.piece(land_pack.of(land_drawn.iron.neck), at.x - 16, up));
    }
    const top = at.y - arms_high;
    try site.stand(at.y, Site.piece(land_pack.of(land_drawn.iron.arms), at.x - 48, top - 48));
    if (is_wet) for (reef_table, 0..) |reef, i| {
        const row = at.y + reef.y + 4;
        const stone = Site.on_foot(land_iron.reefs[i % land_iron.reefs.len], at.x + reef.x, row);
        try site.stand(row, Site.sunk(Site.flipped_if(stone, i % 2 == 1), 2));
    };
    return .{ .x = at.x, .y = top, .key = at.y };
}

const End = enum { high, beach };
const weight_feet = [_]Site.Rect{
    .{ .x = -42, .y = -40, .w = 84, .h = 52 }, .{ .x = 78, .y = -40, .w = 16, .h = 52 },
};
// the block sinks this far while the cabin stands at its end
const block_drop = 23;

fn weight(site: *Site, tile: [2]i32, end: End) Site.Error!Top {
    const on: Site.On = if (end == .beach) .flat else .land;
    const at = try site.found("a weight", Site.foot_of(tile[0], tile[1]), &weight_feet, on, 6);
    for (weight_feet) |foot| try site.claim("a weight", Site.from(at, foot), on, .hides);
    const key = at.y + 12;
    const shaft = switch (end) {
        .high => land_pack.of(land_drawn.weight.shaft),
        .beach => land_pack.of(land_drawn.weight.shaft_wet),
    };
    const block = switch (end) {
        .high => land_pack.of(land_drawn.weight.block),
        .beach => land_pack.of(land_drawn.weight.block_wet),
    };
    // the cabin is at the beach: there the block is down, at the other end it hangs over its shaft
    const drop: i32 = if (end == .beach) block_drop else 0;
    const beams = land_pack.of(land_drawn.weight.beams);
    try site.stand(key, Site.piece(shaft, at.x - 33, at.y - 40));
    const back = land_pack.of(land_drawn.weight.frame_back);
    try site.stand(key, Site.piece(back, at.x - 45, at.y - 83 - 44));
    const stone = Site.piece(block, at.x - 22, at.y - 63 + drop);
    try site.stand(key, if (drop > 0) Site.sunk(stone, drop) else stone);
    try site.stand(key, Site.piece(beams, at.x - 44, at.y - 127 - 22));
    // behind the wheel, before the block
    try wire.hang(site, .{
        .from = .{ at.x, at.y - 82 },
        .to = .{ at.x, at.y - 60 + drop },
        .wide = 2,
        .key = key,
    });
    try site.stand(key, Site.piece(land_pack.of(land_drawn.weight.wheel0), at.x - 1, at.y - 127));
    try site.stand(key, Site.piece(land_pack.of(land_drawn.weight.frame), at.x - 45, at.y - 83));
    try site.stand(key, Site.piece(beams, at.x - 44, at.y - 127));
    try site.stand(key, Site.piece(land_pack.of(land_drawn.weight.bearing), at.x + 10, at.y - 95));
    return .{ .x = at.x + 15, .y = at.y - 122, .key = key };
}

const cabin_off = 134;

fn cabin(site: *Site, end: Top, next: Top) !void {
    const x = end.x - 15 + cabin_off;
    const t = @as(f32, @floatFromInt(x - end.x)) / @as(f32, @floatFromInt(next.x - end.x));
    const way = std.math.hypot(
        @as(f32, @floatFromInt(next.x - end.x)),
        @as(f32, @floatFromInt(next.y - end.y)),
    );
    const line = @as(f32, @floatFromInt(next.y - end.y)) * t + 4 * way / sag_way * t * (1 - t);
    const cable = end.y + @as(i32, @round(line));
    const whole = land_pack.of(land_drawn.iron.cabin);
    // its box begins 2 px right and 8 down in its tiles
    try site.stand(end.key, Site.piece(whole, x - 30 - 2, cable - 3 - 8));
}
