//! the weapons' blade looks: each weapon's file holds its three looks and their hits

const std = @import("std");
const blade_room = @import("blade_room");
const Grid = @import("../Grid.zig");
const paint = @import("paint.zig");
const Pen = @import("Pen.zig");

const files = struct {
    const hedgecutter = @import("hedgecutter.zig");
    const bridgebreaker = @import("bridgebreaker.zig");
    const glowy = @import("glowy.zig");
    const moon = @import("moon.zig");
    const fallow = @import("fallow.zig");
    const dreck = @import("dreck.zig");
    const shears = @import("shears.zig");
    const reach = @import("reach.zig");
    const boulderhead = @import("boulderhead.zig");
    const wellchain = @import("wellchain.zig");
};

pub const Weapon = enum {
    hedgecutter,
    bridgebreaker,
    glowy,
    moon,
    fallow,
    dreck,
    shears,
    reach,
    boulderhead,
    wellchain,
};

/// a weapon's spec length (px from the hand) and its smear's radius and thickness at that length
const Arcs = struct { len: usize, smear_radius: f32, thick: f32 };

const sword_arcs: Arcs = .{ .len = 11, .smear_radius = 14, .thick = 5 };
const long_arcs: Arcs = .{ .len = 14, .smear_radius = 18, .thick = 6 };

/// the moon sword swings the Bridgebreaker's arcs (kb/design/weapons.txt moon sword)
pub const arcs = std.enums.EnumArray(Weapon, Arcs).init(.{
    .hedgecutter = sword_arcs,
    .bridgebreaker = long_arcs,
    .glowy = sword_arcs,
    .moon = long_arcs,
    .fallow = long_arcs,
    .dreck = sword_arcs,
    .shears = sword_arcs,
    .reach = long_arcs,
    .boulderhead = long_arcs,
    .wellchain = sword_arcs,
});

pub fn look(weapon: Weapon, level: blade_room.Look) *const paint.Look {
    return switch (weapon) {
        inline else => |w| &@field(files, @tagName(w)).looks[level],
    };
}

/// frame k (0..2) of a look's hit into a blade_room.hit_cell_px grid, its middle the contact
pub fn hit(grid: Grid, weapon: Weapon, level: blade_room.Look, k: u2) void {
    const middle = blade_room.hit_cell_px / 2;
    const pen: Pen = .{ .grid = grid, .c = .{ middle, middle } };
    switch (weapon) {
        inline else => |w| @field(files, @tagName(w)).hit(pen, level, k),
    }
}

test "every look draws a blade with its outline, longer for the great, the stroke curved" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    for (std.enums.values(Weapon)) |weapon| for (0..blade_room.looks) |level| {
        const blade_look = look(weapon, @intCast(level));
        const grid = try Grid.init(arena, 48, 16);
        try paint.blade(arena, grid, blade_look, .{ .hand = .{ 6, 8 }, .deg = 0 });
        var right: usize = 0;
        var outlined: usize = 0;
        for (0..grid.h) |py| for (0..grid.w) |px| {
            const pixel = grid.px[py * grid.w + px];
            if (pixel != 0) right = @max(right, px);
            outlined += @intFromBool(pixel == @backingInt(blade_look.outline));
        };
        const blade_reach: usize = @intFromFloat(paint.tip(blade_look));
        try std.testing.expect(right >= 6 + blade_reach - 1 and right <= 6 + blade_reach + 2);
        try std.testing.expect(outlined > 10);
        if (weapon == .bridgebreaker) try std.testing.expect(paint.tip(blade_look) > 20);
    };
}

test "a shortened blade ends sooner, its hilt the same" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const blade_look = look(.bridgebreaker, 0);
    const full = try Grid.init(arena, 48, 16);
    const short = try Grid.init(arena, 48, 16);
    try paint.blade(arena, full, blade_look, .{ .hand = .{ 6, 8 }, .deg = 0 });
    try paint.blade(arena, short, blade_look, .{ .hand = .{ 6, 8 }, .deg = 0, .scale = 0.5 });
    for (0..full.h) |py| for (0..10) |px| {
        try std.testing.expectEqual(full.px[py * 48 + px], short.px[py * 48 + px]);
    };
    var ends = [2]usize{ 0, 0 };
    for ([2]Grid{ full, short }, &ends) |g, *end| for (0..g.h) |py| for (0..g.w) |px| {
        if (g.px[py * g.w + px] != 0) end.* = @max(end.*, px);
    };
    try std.testing.expect(ends[1] + 7 < ends[0]);
}

test "a smear fills only its sweep, rim bright, none outside the tip's path" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    for (std.enums.values(Weapon)) |weapon| for (0..blade_room.looks) |level| {
        const blade_look = look(weapon, @intCast(level));
        const grid = try Grid.init(arena, 64, 64);
        try paint.smear(
            arena,
            grid,
            blade_look,
            .{ .center = .{ 32, 32 }, .tail = -90, .head = 0, .radius = 20 },
        );
        var inked: usize = 0;
        for (0..grid.h) |py| for (0..grid.w) |px| {
            if (grid.px[py * grid.w + px] == 0) continue;
            inked += 1;
            const dx = @as(f32, @floatFromInt(px)) - 32;
            const dy = @as(f32, @floatFromInt(py)) - 32;
            try std.testing.expect(@sqrt(dx * dx + dy * dy) < 20 + 7);
            try std.testing.expect(px >= 31 and py <= 33);
        };
        try std.testing.expect(inked > 20);
    };
}

test "a thrust band lies along the blade and runs past the point" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const blade_look = look(.glowy, 2);
    const grid = try Grid.init(arena, 48, 16);
    try paint.thrust(arena, grid, blade_look, .{ .hand = .{ 4, 8 }, .deg = 0 });
    var right: usize = 0;
    for (0..grid.h) |py| for (0..grid.w) |px| {
        if (grid.px[py * grid.w + px] == 0) continue;
        right = @max(right, px);
        try std.testing.expect(py >= 5 and py <= 10);
    };
    const blade_end = 4 + paint.tip(blade_look) + blade_look.lead - 1;
    try std.testing.expect(@as(f32, @floatFromInt(right)) >= blade_end);
}

test "every hit draws in its cell on every frame, the first the fullest" {
    var px: [blade_room.hit_cell_px * blade_room.hit_cell_px]u8 = undefined;
    const grid: Grid = .{ .w = blade_room.hit_cell_px, .h = blade_room.hit_cell_px, .px = &px };
    for (std.enums.values(Weapon)) |weapon| for (0..blade_room.looks) |level| {
        var inked: [blade_room.hit_frames]usize = undefined;
        for (0..blade_room.hit_frames) |k| {
            @memset(&px, 0);
            hit(grid, weapon, @intCast(level), @intCast(k));
            inked[k] = 0;
            for (0..blade_room.hit_cell_px) |yy| for (0..blade_room.hit_cell_px) |x| {
                const pixel = px[yy * blade_room.hit_cell_px + x];
                if (pixel == 0) continue;
                inked[k] += 1;
                const last = blade_room.hit_cell_px - 1;
                const inside = x > 0 and yy > 0 and x < last and yy < last;
                try std.testing.expect(inside);
            };
            try std.testing.expect(inked[k] > 0);
        }
        try std.testing.expect(inked[0] > inked[2]);
    };
}
