//! the weapons' blade looks: each weapon's file holds its three looks and their hits

const std = @import("std");
const Grid = @import("../Grid.zig");
const paint = @import("paint.zig");
const Pen = @import("Pen.zig");
const Look = paint.Look;
const blade = paint.blade;
const smear = paint.smear;
const thrust = paint.thrust;
const tip = paint.tip;
const layer = paint.layer;

pub const levels = paint.levels;

const files = struct {
    const hedgecutter = @import("hedgecutter.zig");
    const bridgebreaker = @import("bridgebreaker.zig");
    const wren = @import("wren.zig");
    const moon = @import("moon.zig");
    const fallow = @import("fallow.zig");
    const dreck = @import("dreck.zig");
    const shears = @import("shears.zig");
    const reach = @import("reach.zig");
    const boulderhead = @import("boulderhead.zig");
    const wellchain = @import("wellchain.zig");
};

// FIXME: arcs_of and long are weapon traits as hard coded lists that belong in one weapon
// table (the weapon spread thread)
pub const Weapon = enum {
    hedgecutter,
    bridgebreaker,
    wren,
    moon,
    fallow,
    dreck,
    shears,
    reach,
    boulderhead,
    wellchain,
};

/// the weapon whose arcs (hand marks, lengths, smear radii) a weapon swings: the moon sword the
/// Bridgebreaker's (kb/design/weapons.txt moon sword)
pub fn arcs_of(weapon: Weapon) Weapon {
    return if (weapon == .moon) .bridgebreaker else weapon;
}

/// a two handed weapon as long as Bridgebreaker: its spec length and smear radius
pub fn long(weapon: Weapon) bool {
    return switch (arcs_of(weapon)) {
        .bridgebreaker, .fallow, .reach, .boulderhead => true,
        else => false,
    };
}

// FIXME: level is u2 while levels = 3 (look(.., 3) indexes past the end), and the same count is
// looks / Look in src/game/art/base/blade_pack.zig: one Level type, one name
pub fn look(weapon: Weapon, level: u2) *const Look {
    return switch (weapon) {
        inline else => |w| &@field(files, @tagName(w)).looks[level],
    };
}

// FIXME: hit_frames and hit_cell_px have no reader outside this file: derive/blade_pack.zig uses
// blade_pack.zig hit_frames and hit_cell_px, the same numbers: import those
pub const hit_frames = 3;

/// the hit cell, px a side; its middle is the contact
pub const hit_cell_px = 48;

/// frame k (0..2) of a look's hit into a hit_cell_px grid
pub fn hit(grid: Grid, weapon: Weapon, level: u2, k: u2) void {
    const pen: Pen = .{ .grid = grid, .c = .{ hit_cell_px / 2, hit_cell_px / 2 } };
    switch (weapon) {
        inline else => |w| @field(files, @tagName(w)).hit(pen, level, k),
    }
}

test "every look draws a blade with its outline, longer for the great, the stroke curved" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    for (std.enums.values(Weapon)) |weapon| for (0..levels) |level| {
        const l = look(weapon, @intCast(level));
        const grid = try layer(arena, .{ .w = 48, .h = 16, .px = &.{} });
        try blade(arena, grid, l, .{ .hand = .{ 6, 8 }, .deg = 0 });
        var right: usize = 0;
        var outlined: usize = 0;
        for (0..grid.h) |py| for (0..grid.w) |px| {
            const c = grid.px[py * grid.w + px];
            if (c != 0) right = @max(right, px);
            outlined += @intFromBool(c == @backingInt(l.outline));
        };
        const reach: usize = @intFromFloat(tip(l));
        try std.testing.expect(right >= 6 + reach - 1 and right <= 6 + reach + 2);
        try std.testing.expect(outlined > 10);
        if (weapon == .bridgebreaker) try std.testing.expect(tip(l) > 20);
    };
}

test "a shortened blade ends sooner, its hilt the same" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const l = look(.bridgebreaker, 0);
    const full = try layer(arena, .{ .w = 48, .h = 16, .px = &.{} });
    const short = try layer(arena, .{ .w = 48, .h = 16, .px = &.{} });
    try blade(arena, full, l, .{ .hand = .{ 6, 8 }, .deg = 0 });
    try blade(arena, short, l, .{ .hand = .{ 6, 8 }, .deg = 0, .scale = 0.5 });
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
    for (std.enums.values(Weapon)) |weapon| for (0..levels) |level| {
        const l = look(weapon, @intCast(level));
        const grid = try layer(arena, .{ .w = 64, .h = 64, .px = &.{} });
        try smear(arena, grid, l, .{ .center = .{ 32, 32 }, .tail = -90, .head = 0, .radius = 20 });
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
    const l = look(.wren, 2);
    const grid = try layer(arena, .{ .w = 48, .h = 16, .px = &.{} });
    try thrust(arena, grid, l, .{ .hand = .{ 4, 8 }, .deg = 0 });
    var right: usize = 0;
    for (0..grid.h) |py| for (0..grid.w) |px| {
        if (grid.px[py * grid.w + px] == 0) continue;
        right = @max(right, px);
        try std.testing.expect(py >= 5 and py <= 10);
    };
    try std.testing.expect(@as(f32, @floatFromInt(right)) >= 4 + tip(l) + l.lead - 1);
}

test "every hit draws in its cell on every frame, the first the fullest" {
    var px: [hit_cell_px * hit_cell_px]u8 = undefined;
    const grid: Grid = .{ .w = hit_cell_px, .h = hit_cell_px, .px = &px };
    for (std.enums.values(Weapon)) |weapon| for (0..levels) |level| {
        var inked: [hit_frames]usize = undefined;
        for (0..hit_frames) |k| {
            @memset(&px, 0);
            hit(grid, weapon, @intCast(level), @intCast(k));
            inked[k] = 0;
            for (0..hit_cell_px) |yy| for (0..hit_cell_px) |x| {
                const c = px[yy * hit_cell_px + x];
                if (c == 0) continue;
                inked[k] += 1;
                const inside = x > 0 and yy > 0 and x < hit_cell_px - 1 and yy < hit_cell_px - 1;
                try std.testing.expect(inside);
            };
            try std.testing.expect(inked[k] > 0);
        }
        try std.testing.expect(inked[0] > inked[2]);
    };
}
