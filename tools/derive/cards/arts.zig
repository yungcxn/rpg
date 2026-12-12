//! the perk scenes drawn on the card faces

const std = @import("std");
const art = @import("art");
const palette = @import("palette");
const figures = @import("figures.zig");
const cards = @import("cards");

pub const window_w = 36;
pub const window_h = 26;

const Scene = *const fn (std.mem.Allocator, art.Grid) anyerror!void;

pub const scenes = std.enums.EnumArray(cards.Id, Scene).init(.{
    .slow_soul = slow_soul,
    .homesick = homesick,
    .still_frame = still_frame,
    .hush_before = hush_before,
    .field_mouse = field_mouse,
    .billardo = billardo,
    .dont_stop = dont_stop,
    .featherweight = featherweight,
    .lights_out = lights_out,
    .pitcher = pitcher,
    .grain_against = grain_against,
    .hand_me_down = hand_me_down,
    .ring_true = ring_true,
    .hackles = hackles,
    .nose_for_trouble = nose_for_trouble,
    .parasol = parasol,
    .bank_shot = bank_shot,
    .short_fuse = short_fuse,
    .tinder = tinder,
    .haki = haki,
    .afterclap = afterclap,
});

pub fn ground(c: art.Grid, color: palette.Color) void {
    var x: i32 = 0;
    while (x < window_w) : (x += 1) {
        if (@mod(x, 2) == 0) c.put(x, 19, color);
        var y: i32 = 20;
        while (y < window_h) : (y += 1) {
            if (@mod(x + y, 2) == 0) c.put(x, y, color);
        }
    }
}

fn star(c: art.Grid, cx: i32, cy: i32, r: i32, color: palette.Color) void {
    c.rect(cx - r, cy, 2 * r + 1, 1, color);
    c.rect(cx, cy - r, 1, 2 * r + 1, color);
    const d = @divTrunc(r * 2, 3);
    c.put(cx - d, cy - d, color);
    c.put(cx + d, cy - d, color);
    c.put(cx - d, cy + d, color);
    c.put(cx + d, cy + d, color);
}

fn blade(c: art.Grid, from: figures.V, to: figures.V) void {
    c.capsule(from, to, 0.9, .ink);
}

fn slow_soul(_: std.mem.Allocator, c: art.Grid) !void {
    figures.draw(c, figures.run(9), .pink);
    c.line(.{ 1, 11 }, .{ 8, 11 }, .pink, 1);
    c.line(.{ 2, 14 }, .{ 9, 14 }, .peach, 1);
    c.line(.{ 3, 17 }, .{ 8, 17 }, .pink, 1);
    figures.draw(c, figures.run(21), .ink);
    star(c, 31, 8, 3, .red);
    c.put(31, 8, .snow);
}

fn homesick(arena: std.mem.Allocator, c: art.Grid) !void {
    try figures.hollow(arena, c, figures.stand(8), .red);
    c.line(.{ 22, 12 }, .{ 13, 12 }, .red, 2);
    c.put(12, 12, .red);
    c.put(13, 11, .red);
    c.put(13, 13, .red);
    c.put(14, 10, .red);
    c.put(14, 14, .red);
    figures.draw(c, figures.look_back(27), .ink);
}

fn still_frame(_: std.mem.Allocator, c: art.Grid) !void {
    const p = figures.lunge(13);
    figures.draw(c, p, .ink);
    blade(c, p.hand_a, .{ p.hand_a[0] + 9, p.hand_a[1] - 4.5 });
    star(c, 26, 4, 3, .blue);
    c.put(26, 4, .sky);
    for ([_][2]i32{ .{ 1, 1 }, .{ 33, 1 }, .{ 1, 23 }, .{ 33, 23 } }) |q| {
        const sx: i32 = if (q[0] < 5) 1 else -1;
        const sy: i32 = if (q[1] < 5) 1 else -1;
        c.rect(q[0], q[1], 1, 1, .blue);
        c.rect(q[0] + sx, q[1], 1, 1, .blue);
        c.rect(q[0] + 2 * sx, q[1], 1, 1, .blue);
        c.rect(q[0], q[1] + sy, 1, 1, .blue);
        c.rect(q[0], q[1] + 2 * sy, 1, 1, .blue);
    }
}

fn hush_before(_: std.mem.Allocator, c: art.Grid) !void {
    figures.draw(c, figures.stand(11), .ink);
    c.arc(17, 8, 7, -0.9, 0.9, .blue);
    c.arc(17, 8, 11, -0.9, 0.9, .sky);
    var a: f32 = -0.9;
    while (a < 0.9) : (a += 0.18) {
        const x: i32 = @intFromFloat(@floor(17 + @cos(a) * 15));
        const y: i32 = @intFromFloat(@floor(8 + @sin(a) * 15));
        c.put(x, y, .blue);
    }
}

fn field_mouse(_: std.mem.Allocator, c: art.Grid) !void {
    var x: i32 = 1;
    while (x < window_w) : (x += 3) {
        const top: i32 = 11 + @mod(x * 5, 5);
        c.rect(x, top, 1, 24 - top, .green);
        c.put(x, top - 1, .lime);
    }
    figures.draw(c, figures.crouch(17), .ink);
    x = 2;
    while (x < window_w) : (x += 3) {
        const top: i32 = 18 + @mod(x, 3);
        c.rect(x, top, 1, 24 - top, .green);
        c.put(x, top, .lime);
    }
}

fn billardo(_: std.mem.Allocator, c: art.Grid) !void {
    figures.draw(c, figures.kick(11), .ink);
    star(c, 21, 13, 2, .orange);
    c.disc(25.5, 13, 2.6, .orange);
    c.disc(25, 12.5, 1, .sand);
    c.disc(32, 13, 2.2, .rust);
    c.disc(31.5, 12.5, 0.8, .peach);
    c.line(.{ 22, 17 }, .{ 29, 17 }, .orange, 1);
    c.line(.{ 22, 9 }, .{ 29, 9 }, .orange, 1);
}

fn dont_stop(_: std.mem.Allocator, c: art.Grid) !void {
    figures.draw(c, figures.run(16), .ink);
    c.frame(10, 1, 15, 4, .red);
    c.rect(11, 2, 1, 2, .red);
    const heart = [_][2]i32{ .{ 0, 0 }, .{ 2, 0 }, .{ 0, 1 }, .{ 1, 1 }, .{ 2, 1 }, .{ 1, 2 } };
    for (heart) |h| c.put(28 + h[0], 1 + h[1], .red);
    c.put(26, 3, .orange);
    c.put(26, 1, .orange);
    c.line(.{ 1, 12 }, .{ 6, 12 }, .orange, 2);
}

fn featherweight(_: std.mem.Allocator, c: art.Grid) !void {
    figures.draw(c, figures.leap(18), .ink);
    const feathers = [_][3]f32{ .{ 6, 12, 1 }, .{ 29, 11, -1 }, .{ 9, 5, -1 }, .{ 27, 4, 1 } };
    for (feathers) |f| {
        c.capsule(.{ f[0], f[1] }, .{ f[0] + 3 * f[2], f[1] - 3 }, 0.9, .blue);
        c.line(.{ f[0], f[1] }, .{ f[0] + 3 * f[2], f[1] - 3 }, .sky, 1);
    }
    c.rect(13, 22, 10, 1, .blue);
}

fn lights_out(_: std.mem.Allocator, c: art.Grid) !void {
    figures.draw(c, figures.parry(9), .ink);
    c.rect(26, 9, 2, 14, .wine);
    c.rect(24, 4, 6, 5, .navy);
    c.rect(24, 4, 6, 2, .orange);
    c.rect(25, 4, 4, 1, .sand);
    c.checker(21, 1, 12, 9, .sand, 0);
    c.rect(24, 4, 6, 5, .navy);
    c.rect(24, 4, 6, 2, .orange);
    c.rect(25, 4, 4, 1, .sand);
    c.put(28, 1, .ink);
    c.put(29, 0, .ink);
    c.put(31, 2, .ink);
}

fn pitcher(_: std.mem.Allocator, c: art.Grid) !void {
    figures.draw(c, figures.throw(10), .ink);
    c.disc(27, 6, 3.2, .orange);
    c.rect(25, 2, 4, 2, .orange);
    c.disc(26, 5, 1.1, .sand);
    c.line(.{ 17, 2 }, .{ 23, 4 }, .orange, 1);
    c.line(.{ 16, 6 }, .{ 22, 7 }, .sand, 1);
    c.line(.{ 18, 9 }, .{ 23, 9 }, .orange, 1);
}

fn grain_against(_: std.mem.Allocator, c: art.Grid) !void {
    const p = figures.lunge(10);
    figures.draw(c, p, .ink);
    blade(c, p.hand_a, .{ p.hand_a[0] + 7, p.hand_a[1] + 5 });
    c.rect(24, 12, 10, 11, .ink);
    c.rect(25, 13, 8, 9, .rust);
    c.checker(25, 18, 8, 4, .wine, 0);
    c.line(.{ 28, 13 }, .{ 27, 16 }, .snow, 1);
    c.line(.{ 27, 16 }, .{ 30, 18 }, .snow, 1);
    c.line(.{ 30, 18 }, .{ 29, 21 }, .snow, 1);
    c.put(22, 10, .sand);
    c.put(32, 9, .sand);
    c.put(34, 11, .sand);
}

fn hand_me_down(_: std.mem.Allocator, c: art.Grid) !void {
    const p = figures.lunge(12);
    figures.draw(c, p, .ink);
    const tip: figures.V = .{ p.hand_a[0] + 9, p.hand_a[1] - 4.5 };
    blade(c, p.hand_a, tip);
    c.capsule(.{ tip[0] - 3.5, tip[1] - 2.5 }, .{ tip[0] + 0.5, tip[1] + 4 }, 2.4, .purple);
    c.capsule(.{ tip[0] - 3, tip[1] - 2 }, .{ tip[0], tip[1] + 3 }, 0.8, .pink);
}

fn ring_true(_: std.mem.Allocator, c: art.Grid) !void {
    const p = figures.parry(11);
    figures.draw(c, p, .ink);
    blade(c, p.hand_a, .{ p.hand_a[0] + 5, p.hand_a[1] - 3 });
    c.ring(25, 5, 3, .orange);
    c.ring(25, 5, 6, .sand);
    star(c, 25, 5, 2, .red);
    c.line(.{ 30, 11 }, .{ 33, 14 }, .red, 1);
    c.line(.{ 19, 1 }, .{ 21, 0 }, .red, 1);
}

fn hackles(_: std.mem.Allocator, c: art.Grid) !void {
    figures.wolf(c, 17, .ink);
    var x: i32 = 8;
    while (x < 17) : (x += 2) {
        const h: i32 = 3 + @mod(x, 3);
        c.rect(x, 12 - h, 1, h, .orange);
        c.put(x, 11 - h, .sand);
    }
    star(c, 4, 7, 2, .red);
    star(c, 31, 6, 2, .red);
}

fn nose_for_trouble(_: std.mem.Allocator, c: art.Grid) !void {
    figures.wolf(c, 13, .ink);
    var t: f32 = 0;
    while (t < 1) : (t += 0.04) {
        const x = 24 + t * 10;
        const y = 12 - t * 8 + @sin(t * 14) * 1.5;
        const even = @mod(@as(i32, @intFromFloat(t * 25)), 2) == 0;
        const col: palette.Color = if (even) .pink else .purple;
        c.put(@intFromFloat(@floor(x)), @intFromFloat(@floor(y)), col);
    }
    c.put(34, 3, .purple);
    c.put(33, 3, .purple);
    c.put(34, 4, .purple);
}

fn parasol(_: std.mem.Allocator, c: art.Grid) !void {
    const p = figures.stand(14);
    figures.draw(c, p, .ink);
    figures.cape(c, p, .ink);
    c.disc(14, 4, 9, .purple);
    c.rect(0, 4, 36, 22, .clear);
    figures.draw(c, p, .ink);
    figures.cape(c, p, .ink);
    c.rect(5, 4, 19, 1, .ink);
    c.disc(14, 0, 1, .ink);
    c.checker(4, 20, 20, 4, .purple, 1);
    c.put(10, 2, .pink);
    c.put(14, 1, .pink);
}

fn bank_shot(_: std.mem.Allocator, c: art.Grid) !void {
    const p = figures.lunge(7);
    figures.draw(c, p, .ink);
    c.capsule(p.hand_a, .{ p.hand_a[0] + 4, p.hand_a[1] - 0.5 }, 2.1, .ink);
    c.rect(29, 11, 6, 12, .ink);
    c.rect(30, 12, 4, 10, .rust);
    c.line(.{ 21, 8 }, .{ 29, 16 }, .blue, 1);
    c.line(.{ 29, 16 }, .{ 20, 22 }, .blue, 1);
    c.line(.{ 21, 9 }, .{ 29, 17 }, .sky, 1);
    star(c, 29, 16, 2, .sky);
}

fn short_fuse(_: std.mem.Allocator, c: art.Grid) !void {
    const p = figures.crouch(9);
    figures.draw(c, p, .ink);
    c.capsule(p.hand_a, .{ p.hand_a[0] + 4, p.hand_a[1] - 1 }, 2, .ink);
    c.ring(p.hand_a[0] + 4, p.hand_a[1] - 1, 3.5, .orange);
    var k: i32 = 0;
    while (k < 5) : (k += 1) {
        const x = 16 + k * 4;
        c.frame(x, 1, 3, 4, if (k < 3) .ink else .rust);
        if (k < 3) c.rect(x + 1, 2, 1, 2, .orange);
    }
    c.line(.{ 22, 11 }, .{ 27, 8 }, .wine, 1);
    star(c, 28, 7, 2, .sand);
    c.put(28, 7, .snow);
}

fn tinder(_: std.mem.Allocator, c: art.Grid) !void {
    const p = figures.lunge(9);
    figures.draw(c, p, .ink);
    const hx: i32 = @intFromFloat(p.hand_a[0]);
    const hy: i32 = @intFromFloat(p.hand_a[1]);
    c.rect(hx + 1, hy - 3, 5, 6, .ink);
    c.rect(hx + 2, hy - 2, 3, 4, .sand);
    c.put(hx + 3, hy - 1, .snow);
    c.capsule(.{ 27, 22.5 }, .{ 33, 22.5 }, 1.2, .ink);
    for ([_]i32{ 25, 28, 31 }) |x| {
        c.capsule(.{ @floatFromInt(x), 20 }, .{ @floatFromInt(x), 16 }, 1.4, .orange);
        c.rect(x, 17, 1, 3, .sand);
        c.put(x, 14, .red);
    }
}

fn haki(_: std.mem.Allocator, c: art.Grid) !void {
    const p = figures.lunge(11);
    figures.draw(c, p, .ink);
    const tip: figures.V = .{ p.hand_a[0] + 5, p.hand_a[1] - 2.5 };
    blade(c, p.hand_a, tip);
    c.arc(14, 19, 15, -1.6, -0.1, .blue);
    c.arc(14, 19, 14, -1.6, -0.1, .blue);
    var r: f32 = 11.5;
    while (r < 13.5) : (r += 1) c.arc(14, 19, r, -1.5, -0.1, .sand);
    c.arc(14, 19, 10, -1.4, -0.1, .orange);
    c.arc(14, 19, 9, -1.4, -0.1, .orange);
    figures.draw(c, p, .ink);
    blade(c, p.hand_a, tip);
}

fn afterclap(_: std.mem.Allocator, c: art.Grid) !void {
    const p = figures.lunge(8);
    figures.draw(c, p, .ink);
    star(c, 21, 9, 2, .red);
    star(c, 26, 9, 2, .orange);
    star(c, 31, 9, 2, .sand);
    c.checker(18, 12, 16, 3, .blue, 0);
    c.put(21, 13, .blue);
    c.put(26, 13, .blue);
    c.put(31, 13, .blue);
    c.rect(21, 15, 1, 2, .blue);
    c.rect(26, 15, 1, 3, .blue);
    c.rect(31, 15, 1, 4, .blue);
}
