//! what the thrower's blows leave: strokes of a grip, bursts, a shell in pieces, a felled tower

const std = @import("std");
const club = @import("../../../../system/weapon/Thrower/club.zig");
const Thrower = @import("../../../../system/weapon/Thrower.zig");
const Tower = @import("../../../../system/weapon/Thrower/Tower.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const debris = @import("../../../../art/form/cyborg/thrower/debris.zig");
const felled = @import("../../../../art/form/cyborg/thrower/felled.zig");
const shattered = @import("../../../../art/form/cyborg/thrower/shattered.zig");
const swept = @import("../../../../art/form/cyborg/thrower/swept.zig");
const Grasp = @import("Grasp.zig");
const float = cyborg_ink.float;

const Mark = Thrower.Mark;

const air = swept.accents[0];
const burst_most = 150;
const bits_most = 130;
const shell_most = 260;
const seam_most = 260;
// a blow's dust comes when the foe is read
const dust_from = 6;
// a blow lies behind the struck one, its chips before it
const under = 0.5;
const before = 8.5;
// px a small one's legs reach to each side
const beside = 11;

/// frames since it was left, null: gone
pub fn frames_of(mark: *const Mark, tick: u32) ?usize {
    const age = tick -| mark.tick;
    return if (mark.live and age < Thrower.mark_ticks) age / Grasp.frame_ticks else null;
}

pub fn draw(turned: Grasp, mark: *const Mark, age: usize) void {
    // as he stood then
    var grasp = turned;
    grasp.dir = mark.dir;
    const pen = grasp.pen();
    const at = grasp.own(.{ mark.at[0], mark.at[1] });
    const ground: f64 = mark.ground;
    const seed: usize = mark.seed;
    const level = @as(usize, mark.level) + 1;
    switch (mark.kind) {
        .grabbed => {
            debris.rays(pen, at, age, 5, air, 1);
            grasp.pay(ground + before, bits_most);
        },
        .caught => {
            debris.rays(pen, at, age, 4, air, 1);
            grasp.pay(ground + before, bits_most);
        },
        .picked => {
            debris.rays(pen, at, age, 5, air, seed);
            const foot: [2]f64 = .{ at[0] + 6, ground + 1 };
            debris.puff(pen, age, foot, seed, .{ .ground = ground, .push = 1, .size = 2.6 });
            grasp.pay(ground + before, bits_most);
        },
        .struck => struck(grasp, mark, at, age, level),
        .broke => broke(grasp, at, ground, age, level),
        .post => {
            swept.furrows(pen, at[0] - 4, at[0] + 5, ground, .{ .age = age });
            grasp.pay(on_grass(grasp), bits_most);
        },
        .felled => fell(grasp, mark, at, age, level),
        .landed => {
            const hard = mark.size > 0;
            const foot: [2]f64 = .{ at[0], ground + 1 };
            for ([2]f64{ -1, 1 }, 0..) |way, side| debris.puff(pen, age, .{
                foot[0] + beside * way,
                foot[1],
            }, seed + side, .{
                .ground = ground,
                .push = 2 * way,
                .size = if (hard) 3 else 2,
                .life = 12,
            });
            if (hard) cyborg_ink.clods(pen, .{ at[0], ground - 2 }, age, seed, .{
                .ground = ground,
                .n = 6,
                .up = 2.4,
                .grass = true,
            });
            grasp.pay(ground + before, bits_most);
        },
    }
}

// under all who stand on it
fn on_grass(grasp: Grasp) f64 {
    return @floatFromInt(grasp.purse.layer.corner[1]);
}

fn struck(grasp: Grasp, mark: *const Mark, at: [2]f64, age: usize, level: usize) void {
    const pen = grasp.pen();
    const ground: f64 = mark.ground;
    const seed: usize = mark.seed;
    cyborg_ink.burst(pen, at, age, seed, mark.size, swept.accents[level - 1]);
    if (cyborg_ink.since(age, dust_from)) |settling| {
        const foot: [2]f64 = .{ at[0], ground + 1 };
        const cloud: debris.Puff = .{ .ground = ground, .push = 2, .size = 3.4, .life = 14 };
        debris.puff(pen, settling, foot, seed, cloud);
    }
    grasp.pay(ground - under, burst_most);
    if (level > 1) debris.bits(pen, at, age, seed, .{
        .ground = ground,
        .level = level,
        .size = 0.6,
    });
    debris.scatter(pen, age, at, seed, .{
        .ground = ground,
        .count = 2,
        .angle = if (grasp.upright()) debris.up else -1,
        .speed = 3,
        .ramp = &debris.shell,
    });
    grasp.pay(ground + before, bits_most);
}

fn broke(grasp: Grasp, at: [2]f64, ground: f64, age: usize, level: usize) void {
    const pen = grasp.pen();
    cyborg_ink.burst(pen, at, age, 11, 15 + 4 * float(level), swept.accents[level - 1]);
    grasp.pay(ground - under, burst_most);
    const upright = grasp.upright();
    shattered.broken(pen, at, age, .{
        .ground = ground,
        .level = level,
        .aim = if (upright) debris.up else -1,
    });
    if (level == 3) if (upright) {
        const fan = -0.27;
        shattered.burning(pen, at, age, .{
            .ground = ground,
            .aim = debris.up - 2 * fan,
            .fan = fan,
            .until = shattered.burnt_out,
        });
    } else shattered.burning(pen, at, age, .{ .ground = ground, .until = shattered.burnt_out });
    grasp.pay(ground + before, shell_most);
}

fn fell(grasp: Grasp, mark: *const Mark, at: [2]f64, age: usize, level: usize) void {
    const pen = grasp.pen();
    const ahead = grasp.axes(false)[0];
    const long = mark.size * (@abs(ahead[0]) + @abs(ahead[1]));
    const seam: felled.Seam = .{
        .base = at,
        .along = .{ std.math.sign(ahead[0]), std.math.sign(ahead[1]) },
        .long = long,
        .level = level,
    };
    felled.fell(pen, seam, age);
    // who lies there lies on it, the fire stands before them
    const tip = at[1] + ahead[1] * mark.size;
    grasp.pay(@min(at[1], tip) - under, seam_most);
    felled.burns(pen, seam, age);
    const nearest = if (grasp.dir == .up) at[1] - Tower.first_px * club.depth else @max(at[1], tip);
    grasp.pay(nearest + Tower.most + before, seam_most);
    const count: usize = @intFromFloat(@round(mark.size / 14));
    for (0..count) |k| if (cyborg_ink.since(age, k)) |own_age| {
        const far = 14 * (float(k) + 0.7);
        const spot: [2]f64 = .{ at[0] + far * ahead[0], at[1] + far * ahead[1] };
        debris.bits(pen, .{ spot[0], spot[1] - 3 }, own_age, k * 7 + 3, .{
            .ground = spot[1],
            .level = level,
            .size = 0.7 + 0.25 * float(k),
        });
        if (grasp.upright()) felled.flanks(pen, spot, own_age, level);
        grasp.pay(spot[1] + float(k) + before, bits_most);
    };
}

// ticks and px between two spots of one way
const apart_ticks = 24;
const apart_px = 14;

/// where the dragged shell scratched the grass
pub fn trail(grasp: Grasp) void {
    const spots = &grasp.thrower.spots;
    const pen = grasp.purse.layer.pen();
    for (spots, 0..) |*spot, index| {
        const last = &spots[(index + spots.len - 1) % spots.len];
        const gone = grasp.game.tick -| spot.tick;
        if (!spot.live or !last.live or gone >= Thrower.spot_ticks) continue;
        if (last.tick > spot.tick or spot.tick - last.tick > apart_ticks) continue;
        const off = [2]f64{ spot.at[0] - last.at[0], spot.at[1] - last.at[1] };
        const long = @max(@abs(off[0]), @abs(off[1]));
        if (long < 1 or long > apart_px) continue;
        const upright = @abs(off[1]) > @abs(off[0]);
        var d: f64 = 0;
        while (d < long) : (d += 1) {
            const at: [2]f64 = .{
                @round(last.at[0] + off[0] * d / long),
                @round(last.at[1] + off[1] * d / long),
            };
            const far: usize = @intFromFloat(@abs(if (upright) at[1] else at[0]));
            swept.furrow(pen, at, far, gone / Grasp.frame_ticks, upright);
        }
    }
    grasp.pay(on_grass(grasp), seam_most);
}

/// px of light a mark throws on the grass round it, 0: none
pub fn flash(mark: *const Mark, age: usize) f32 {
    const wide: f32, const frames: usize = switch (mark.kind) {
        .struck => .{ 10 + mark.size, 6 },
        .broke => .{ if (mark.level == 2) 52 else 34, 8 },
        .felled => if (mark.level == 2)
            .{ 30 + mark.size, felled.seam_frames }
        else
            .{ 20 + mark.size / 2, 8 },
        .grabbed, .caught, .picked, .post, .landed => return 0,
    };
    if (age >= frames) return 0;
    return wide * @as(f32, @floatCast(1 - float(age) / float(frames)));
}

/// where its light is: a felled tower's half way along it
pub fn shines_at(mark: *const Mark) [2]f32 {
    if (mark.kind != .felled) return .{ mark.at[0], mark.ground };
    const way = mark.dir.ahead();
    const half = mark.size / 2;
    return .{ mark.at[0] + way[0] * half, mark.at[1] + way[1] * half * club.depth };
}
