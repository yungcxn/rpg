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

pub fn ground(canvas: art.Grid, color: palette.Color) void {
    var x: i32 = 0;
    while (x < window_w) : (x += 1) {
        if (@mod(x, 2) == 0) canvas.put(x, 19, color);
        var y: i32 = 20;
        while (y < window_h) : (y += 1) {
            if (@mod(x + y, 2) == 0) canvas.put(x, y, color);
        }
    }
}

fn star(canvas: art.Grid, cx: i32, cy: i32, r: i32, color: palette.Color) void {
    canvas.rect(cx - r, cy, 2 * r + 1, 1, color);
    canvas.rect(cx, cy - r, 1, 2 * r + 1, color);
    const d = @divTrunc(r * 2, 3);
    canvas.put(cx - d, cy - d, color);
    canvas.put(cx + d, cy - d, color);
    canvas.put(cx - d, cy + d, color);
    canvas.put(cx + d, cy + d, color);
}

fn blade(canvas: art.Grid, from: figures.V, to: figures.V) void {
    canvas.capsule(from, to, 0.9, .ink);
}

fn slow_soul(_: std.mem.Allocator, canvas: art.Grid) !void {
    figures.draw(canvas, figures.run(9), .pink);
    canvas.line(.{ 1, 11 }, .{ 8, 11 }, .pink, 1);
    canvas.line(.{ 2, 14 }, .{ 9, 14 }, .peach, 1);
    canvas.line(.{ 3, 17 }, .{ 8, 17 }, .pink, 1);
    figures.draw(canvas, figures.run(21), .ink);
    star(canvas, 31, 8, 3, .red);
    canvas.put(31, 8, .snow);
}

fn homesick(arena: std.mem.Allocator, canvas: art.Grid) !void {
    try figures.hollow(arena, canvas, figures.stand(8), .red);
    canvas.line(.{ 22, 12 }, .{ 13, 12 }, .red, 2);
    canvas.put(12, 12, .red);
    canvas.put(13, 11, .red);
    canvas.put(13, 13, .red);
    canvas.put(14, 10, .red);
    canvas.put(14, 14, .red);
    figures.draw(canvas, figures.look_back(27), .ink);
}

fn still_frame(_: std.mem.Allocator, canvas: art.Grid) !void {
    const pose = figures.lunge(13);
    figures.draw(canvas, pose, .ink);
    blade(canvas, pose.hand_a, .{ pose.hand_a[0] + 9, pose.hand_a[1] - 4.5 });
    star(canvas, 26, 4, 3, .blue);
    canvas.put(26, 4, .sky);
    for ([_][2]i32{ .{ 1, 1 }, .{ 33, 1 }, .{ 1, 23 }, .{ 33, 23 } }) |corner| {
        const sx: i32 = if (corner[0] < 5) 1 else -1;
        const sy: i32 = if (corner[1] < 5) 1 else -1;
        canvas.rect(corner[0], corner[1], 1, 1, .blue);
        canvas.rect(corner[0] + sx, corner[1], 1, 1, .blue);
        canvas.rect(corner[0] + 2 * sx, corner[1], 1, 1, .blue);
        canvas.rect(corner[0], corner[1] + sy, 1, 1, .blue);
        canvas.rect(corner[0], corner[1] + 2 * sy, 1, 1, .blue);
    }
}

fn hush_before(_: std.mem.Allocator, canvas: art.Grid) !void {
    figures.draw(canvas, figures.stand(11), .ink);
    canvas.arc(17, 8, 7, -0.9, 0.9, .blue);
    canvas.arc(17, 8, 11, -0.9, 0.9, .sky);
    var a: f32 = -0.9;
    while (a < 0.9) : (a += 0.18) {
        const x: i32 = @intFromFloat(@floor(17 + @cos(a) * 15));
        const y: i32 = @intFromFloat(@floor(8 + @sin(a) * 15));
        canvas.put(x, y, .blue);
    }
}

fn field_mouse(_: std.mem.Allocator, canvas: art.Grid) !void {
    var x: i32 = 1;
    while (x < window_w) : (x += 3) {
        const top: i32 = 11 + @mod(x * 5, 5);
        canvas.rect(x, top, 1, 24 - top, .green);
        canvas.put(x, top - 1, .lime);
    }
    figures.draw(canvas, figures.crouch(17), .ink);
    x = 2;
    while (x < window_w) : (x += 3) {
        const top: i32 = 18 + @mod(x, 3);
        canvas.rect(x, top, 1, 24 - top, .green);
        canvas.put(x, top, .lime);
    }
}

fn billardo(_: std.mem.Allocator, canvas: art.Grid) !void {
    figures.draw(canvas, figures.kick(11), .ink);
    star(canvas, 21, 13, 2, .orange);
    canvas.disc(25.5, 13, 2.6, .orange);
    canvas.disc(25, 12.5, 1, .sand);
    canvas.disc(32, 13, 2.2, .rust);
    canvas.disc(31.5, 12.5, 0.8, .peach);
    canvas.line(.{ 22, 17 }, .{ 29, 17 }, .orange, 1);
    canvas.line(.{ 22, 9 }, .{ 29, 9 }, .orange, 1);
}

fn dont_stop(_: std.mem.Allocator, canvas: art.Grid) !void {
    figures.draw(canvas, figures.run(16), .ink);
    canvas.frame(10, 1, 15, 4, .red);
    canvas.rect(11, 2, 1, 2, .red);
    const heart = [_][2]i32{ .{ 0, 0 }, .{ 2, 0 }, .{ 0, 1 }, .{ 1, 1 }, .{ 2, 1 }, .{ 1, 2 } };
    for (heart) |dot| canvas.put(28 + dot[0], 1 + dot[1], .red);
    canvas.put(26, 3, .orange);
    canvas.put(26, 1, .orange);
    canvas.line(.{ 1, 12 }, .{ 6, 12 }, .orange, 2);
}

fn featherweight(_: std.mem.Allocator, canvas: art.Grid) !void {
    figures.draw(canvas, figures.leap(18), .ink);
    const feathers = [_][3]f32{ .{ 6, 12, 1 }, .{ 29, 11, -1 }, .{ 9, 5, -1 }, .{ 27, 4, 1 } };
    for (feathers) |feather| {
        const quill: [2]f32 = .{ feather[0], feather[1] };
        const tip: [2]f32 = .{ feather[0] + 3 * feather[2], feather[1] - 3 };
        canvas.capsule(quill, tip, 0.9, .blue);
        canvas.line(quill, tip, .sky, 1);
    }
    canvas.rect(13, 22, 10, 1, .blue);
}

fn lights_out(_: std.mem.Allocator, canvas: art.Grid) !void {
    figures.draw(canvas, figures.parry(9), .ink);
    canvas.rect(26, 9, 2, 14, .wine);
    canvas.rect(24, 4, 6, 5, .navy);
    canvas.rect(24, 4, 6, 2, .orange);
    canvas.rect(25, 4, 4, 1, .sand);
    canvas.checker(21, 1, 12, 9, .sand, 0);
    canvas.rect(24, 4, 6, 5, .navy);
    canvas.rect(24, 4, 6, 2, .orange);
    canvas.rect(25, 4, 4, 1, .sand);
    canvas.put(28, 1, .ink);
    canvas.put(29, 0, .ink);
    canvas.put(31, 2, .ink);
}

fn pitcher(_: std.mem.Allocator, canvas: art.Grid) !void {
    figures.draw(canvas, figures.throw(10), .ink);
    canvas.disc(27, 6, 3.2, .orange);
    canvas.rect(25, 2, 4, 2, .orange);
    canvas.disc(26, 5, 1.1, .sand);
    canvas.line(.{ 17, 2 }, .{ 23, 4 }, .orange, 1);
    canvas.line(.{ 16, 6 }, .{ 22, 7 }, .sand, 1);
    canvas.line(.{ 18, 9 }, .{ 23, 9 }, .orange, 1);
}

fn grain_against(_: std.mem.Allocator, canvas: art.Grid) !void {
    const pose = figures.lunge(10);
    figures.draw(canvas, pose, .ink);
    blade(canvas, pose.hand_a, .{ pose.hand_a[0] + 7, pose.hand_a[1] + 5 });
    canvas.rect(24, 12, 10, 11, .ink);
    canvas.rect(25, 13, 8, 9, .rust);
    canvas.checker(25, 18, 8, 4, .wine, 0);
    canvas.line(.{ 28, 13 }, .{ 27, 16 }, .snow, 1);
    canvas.line(.{ 27, 16 }, .{ 30, 18 }, .snow, 1);
    canvas.line(.{ 30, 18 }, .{ 29, 21 }, .snow, 1);
    canvas.put(22, 10, .sand);
    canvas.put(32, 9, .sand);
    canvas.put(34, 11, .sand);
}

fn hand_me_down(_: std.mem.Allocator, canvas: art.Grid) !void {
    const pose = figures.lunge(12);
    figures.draw(canvas, pose, .ink);
    const tip: figures.V = .{ pose.hand_a[0] + 9, pose.hand_a[1] - 4.5 };
    blade(canvas, pose.hand_a, tip);
    canvas.capsule(.{ tip[0] - 3.5, tip[1] - 2.5 }, .{ tip[0] + 0.5, tip[1] + 4 }, 2.4, .purple);
    canvas.capsule(.{ tip[0] - 3, tip[1] - 2 }, .{ tip[0], tip[1] + 3 }, 0.8, .pink);
}

fn ring_true(_: std.mem.Allocator, canvas: art.Grid) !void {
    const pose = figures.parry(11);
    figures.draw(canvas, pose, .ink);
    blade(canvas, pose.hand_a, .{ pose.hand_a[0] + 5, pose.hand_a[1] - 3 });
    canvas.ring(25, 5, 3, .orange);
    canvas.ring(25, 5, 6, .sand);
    star(canvas, 25, 5, 2, .red);
    canvas.line(.{ 30, 11 }, .{ 33, 14 }, .red, 1);
    canvas.line(.{ 19, 1 }, .{ 21, 0 }, .red, 1);
}

fn hackles(_: std.mem.Allocator, canvas: art.Grid) !void {
    figures.wolf(canvas, 17, .ink);
    var x: i32 = 8;
    while (x < 17) : (x += 2) {
        const h: i32 = 3 + @mod(x, 3);
        canvas.rect(x, 12 - h, 1, h, .orange);
        canvas.put(x, 11 - h, .sand);
    }
    star(canvas, 4, 7, 2, .red);
    star(canvas, 31, 6, 2, .red);
}

fn nose_for_trouble(_: std.mem.Allocator, canvas: art.Grid) !void {
    figures.wolf(canvas, 13, .ink);
    var t: f32 = 0;
    while (t < 1) : (t += 0.04) {
        const x = 24 + t * 10;
        const y = 12 - t * 8 + @sin(t * 14) * 1.5;
        const even = @mod(@as(i32, @intFromFloat(t * 25)), 2) == 0;
        const col: palette.Color = if (even) .pink else .purple;
        canvas.put(@intFromFloat(@floor(x)), @intFromFloat(@floor(y)), col);
    }
    canvas.put(34, 3, .purple);
    canvas.put(33, 3, .purple);
    canvas.put(34, 4, .purple);
}

fn parasol(_: std.mem.Allocator, canvas: art.Grid) !void {
    const pose = figures.stand(14);
    figures.draw(canvas, pose, .ink);
    figures.cape(canvas, pose, .ink);
    canvas.disc(14, 4, 9, .purple);
    canvas.rect(0, 4, 36, 22, .clear);
    figures.draw(canvas, pose, .ink);
    figures.cape(canvas, pose, .ink);
    canvas.rect(5, 4, 19, 1, .ink);
    canvas.disc(14, 0, 1, .ink);
    canvas.checker(4, 20, 20, 4, .purple, 1);
    canvas.put(10, 2, .pink);
    canvas.put(14, 1, .pink);
}

fn bank_shot(_: std.mem.Allocator, canvas: art.Grid) !void {
    const pose = figures.lunge(7);
    figures.draw(canvas, pose, .ink);
    canvas.capsule(pose.hand_a, .{ pose.hand_a[0] + 4, pose.hand_a[1] - 0.5 }, 2.1, .ink);
    canvas.rect(29, 11, 6, 12, .ink);
    canvas.rect(30, 12, 4, 10, .rust);
    canvas.line(.{ 21, 8 }, .{ 29, 16 }, .blue, 1);
    canvas.line(.{ 29, 16 }, .{ 20, 22 }, .blue, 1);
    canvas.line(.{ 21, 9 }, .{ 29, 17 }, .sky, 1);
    star(canvas, 29, 16, 2, .sky);
}

fn short_fuse(_: std.mem.Allocator, canvas: art.Grid) !void {
    const pose = figures.crouch(9);
    figures.draw(canvas, pose, .ink);
    canvas.capsule(pose.hand_a, .{ pose.hand_a[0] + 4, pose.hand_a[1] - 1 }, 2, .ink);
    canvas.ring(pose.hand_a[0] + 4, pose.hand_a[1] - 1, 3.5, .orange);
    var k: i32 = 0;
    while (k < 5) : (k += 1) {
        const x = 16 + k * 4;
        canvas.frame(x, 1, 3, 4, if (k < 3) .ink else .rust);
        if (k < 3) canvas.rect(x + 1, 2, 1, 2, .orange);
    }
    canvas.line(.{ 22, 11 }, .{ 27, 8 }, .wine, 1);
    star(canvas, 28, 7, 2, .sand);
    canvas.put(28, 7, .snow);
}

fn tinder(_: std.mem.Allocator, canvas: art.Grid) !void {
    const pose = figures.lunge(9);
    figures.draw(canvas, pose, .ink);
    const hx: i32 = @intFromFloat(pose.hand_a[0]);
    const hy: i32 = @intFromFloat(pose.hand_a[1]);
    canvas.rect(hx + 1, hy - 3, 5, 6, .ink);
    canvas.rect(hx + 2, hy - 2, 3, 4, .sand);
    canvas.put(hx + 3, hy - 1, .snow);
    canvas.capsule(.{ 27, 22.5 }, .{ 33, 22.5 }, 1.2, .ink);
    for ([_]i32{ 25, 28, 31 }) |x| {
        canvas.capsule(.{ @floatFromInt(x), 20 }, .{ @floatFromInt(x), 16 }, 1.4, .orange);
        canvas.rect(x, 17, 1, 3, .sand);
        canvas.put(x, 14, .red);
    }
}

fn haki(_: std.mem.Allocator, canvas: art.Grid) !void {
    const pose = figures.lunge(11);
    figures.draw(canvas, pose, .ink);
    const tip: figures.V = .{ pose.hand_a[0] + 5, pose.hand_a[1] - 2.5 };
    blade(canvas, pose.hand_a, tip);
    canvas.arc(14, 19, 15, -1.6, -0.1, .blue);
    canvas.arc(14, 19, 14, -1.6, -0.1, .blue);
    var r: f32 = 11.5;
    while (r < 13.5) : (r += 1) canvas.arc(14, 19, r, -1.5, -0.1, .sand);
    canvas.arc(14, 19, 10, -1.4, -0.1, .orange);
    canvas.arc(14, 19, 9, -1.4, -0.1, .orange);
    figures.draw(canvas, pose, .ink);
    blade(canvas, pose.hand_a, tip);
}

fn afterclap(_: std.mem.Allocator, canvas: art.Grid) !void {
    const pose = figures.lunge(8);
    figures.draw(canvas, pose, .ink);
    star(canvas, 21, 9, 2, .red);
    star(canvas, 26, 9, 2, .orange);
    star(canvas, 31, 9, 2, .sand);
    canvas.checker(18, 12, 16, 3, .blue, 0);
    canvas.put(21, 13, .blue);
    canvas.put(26, 13, .blue);
    canvas.put(31, 13, .blue);
    canvas.rect(21, 15, 1, 2, .blue);
    canvas.rect(26, 15, 1, 3, .blue);
    canvas.rect(31, 15, 1, 4, .blue);
}
