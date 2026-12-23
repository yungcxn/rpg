//! take c, the breath drawn in: the braid is pulled after its rocket and stands up again as fire

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const flight = @import("flight.zig");
const burst = @import("burst.zig");
const volley = @import("volley.zig");
const launch = @import("launch.zig");
const kit = @import("../kit.zig");

const Color = palette.Color;
const float = form_fx.float;
const noise = form_fx.noise;
const ground = form_fx.ground;
const tau = std.math.tau;

/// the frames from the hit to the blast
pub const wait = 7;

pub fn pulled(shot: *const flight.Shot, t: usize, level: usize, i: usize) flight.Braid {
    var how: flight.Braid = .{
        .strands = level,
        .life = ([3]f64{ 30, 24, 10 })[level - 1],
        .seed = i,
    };
    if (t < shot.hit) return how;
    how.life += float(t - shot.hit);
    const u = @min(1, float(t - shot.hit + 1) / wait);
    how.from = shot.long() * u * u;
    if (t >= shot.bang) how.upto = -1;
    how.slack = 1 - 0.75 * u;
    return how;
}

/// the grass bows in to the crab while it holds its breath, and the air is drawn in to it
pub fn under(c: Canvas, shot: *const flight.Shot, t: usize, level: usize) void {
    if (t < shot.hit or t >= shot.bang + 5) return;
    // bent over by the breath, thrown the other way by the fire, then up again
    const bend = if (t < shot.bang)
        float(t - shot.hit + 1) / wait
    else
        -1 + float(t - shot.bang) / 5;
    const at = shot.at[shot.hit];
    const reach = 18 + 4 * float(level);
    const blades = 6 + 2 * level;
    for (0..blades) |i| {
        const place = (float(i) + 0.5) / float(blades) * 2 - 1;
        const x = at[0] + place * reach + (noise(i, 31) - 0.5) * 3;
        const y = ground + 1 + @round(noise(i, 17) * 5);
        const inward: f64 = if (place < 0) 1 else -1;
        const tall = 4 + 3 * noise(i, 5);
        const over = inward * bend * tall;
        const high = tall * @sqrt(@max(0.12, 1 - bend * bend * 0.8));
        const knee = [2]f64{ x + over * 0.25, y - high * 0.6 };
        c.put(x - inward, y, .navy);
        c.line(x, y, knee[0], knee[1], &.{.lime});
        c.line(knee[0], knee[1], x + over, y - high, &.{.lime});
    }
    if (t >= shot.bang) return;
    for (0..4 + level) |i| {
        const late = noise(i, 3) * 0.45;
        const own = std.math.clamp((bend - late) / 0.55, 0, 1);
        if (own <= 0 or own >= 1) continue;
        const a = -std.math.pi * (float(i) + 0.5) / float(4 + level);
        const far = reach * 0.9 * (1 - own * own) + 8;
        const long = 2 + 4 * own;
        c.line(
            at[0] + @cos(a) * far,
            at[1] + @sin(a) * far * 0.8,
            at[0] + @cos(a) * (far + long),
            at[1] + @sin(a) * (far + long) * 0.8,
            &.{if (i % 2 == 0) .sky else .lime},
        );
    }
}

/// the light it swallowed looks out of the shell, longer each frame
pub fn leaking(
    c: Canvas,
    shot: *const flight.Shot,
    mob: *const [volley.frames]launch.Mob,
    t: usize,
    level: usize,
) void {
    if (t < shot.hit + 2 or t >= shot.bang) return;
    const k = float(t - shot.hit - 1);
    const struck = shot.at[shot.hit];
    const at = [2]f64{
        struck[0] + mob[t].x - mob[shot.hit].x,
        struck[1] + mob[shot.hit].up - mob[t].up,
    };
    // white alone, warm where several hold their breath at once
    const heart: Color = if (level == 1) .snow else .sand;
    const share: f64 = if (level == 1) 1 else 0.7;
    for (0..4) |i| {
        const a = -std.math.pi * (float(i) + 0.3 + 0.4 * noise(i, shot.hit)) / 4;
        const long = k * (1.6 + 1.3 * noise(i, shot.lit)) * share;
        burst.thorn(c, .{ at[0], at[1] + 3 }, a, 2, 4 + long, 1.5, .orange);
        burst.thorn(c, .{ at[0], at[1] + 3 }, a, 1, 2.5 + long, 0.8, heart);
    }
}

pub fn blast(c: Canvas, seen: volley.Seen, part: volley.Part) !void {
    // beside a crab, all round a big one
    const beside: f64 = if (seen.level == 1) -2 else -4;
    const at = [2]f64{ seen.at[0] + if (seen.heavy) 7 else beside, ground + 1 };
    switch (part) {
        // the fire always stands behind what it hits
        .behind => {
            try pillar(c, seen, at);
            embers(c, seen, at);
        },
        .before => {
            burst.dust(c, at[0], ground + 2, 0.4 + 0.15 * float(seen.level), seen.age, .{
                .peach, .rust, .wine,
            });
            if (seen.age > 2) kit.clods(c, .{ at[0], ground }, seen.age, seen.seed, .{
                .n = 2 + 2 * seen.level,
                .up = 3.6,
                .out = 1.5,
                .grass = true,
                .rest = 5,
            });
        },
    }
}

const heights = [3]f64{ 28, 40, 47 };
const root_half = [3]f64{ 5.4, 5, 4.6 };
const sway = [3]f64{ 1.2, 5, 6.4 };
// how high a tongue stands against the highest
const shares = [3]f64{ 1, 0.85, 0.7 };

// a strand's fire from its root up, the last its shade
const fires = [3][4]Color{
    .{ .snow, .sky, .blue, .navy },
    .{ .snow, .sand, .orange, .rust },
    .{ .snow, .peach, .pink, .purple },
};

/// a tongue of fire a strand, wound round each other as the smoke was: wide and white at the
/// root, licking up to a torn tip each, no two as high
fn pillar(c: Canvas, seen: volley.Seen, at: [2]f64) !void {
    if (seen.age > 8) return;
    const k = float(seen.age);
    const layer = try flight.blank(seen.arena, c);
    const n = seen.level - 1;
    const opened = ([4]f64{ 0.62, 1, 1.08, 1.04 })[@min(3, seen.age)];
    // round a big one the tongues stand apart, he is seen between them
    const apart: f64 = if (seen.heavy) 6 else 0;
    // it lets go of the ground, its foot is eaten up
    const gone = if (seen.age < 5) 0 else (k - 4) * 0.17;
    for ([2]bool{ false, true }) |front| for (0..seen.level) |strand| {
        const tones = fires[if (seen.level == 1) 1 else strand];
        const high = heights[n] * opened * @min(1.08, seen.big) *
            shares[(strand + seen.seed) % seen.level];
        var up: f64 = 0;
        while (up <= high) : (up += 1) {
            const v = up / high;
            const lane: usize = @intFromFloat(up / 3);
            if (v < gone * (0.7 + 0.6 * noise(lane, seen.seed + strand))) continue;
            const turn = up / heights[n] * 1.15 * tau - k * 0.42 +
                float(strand) * tau / float(seen.level);
            if ((@cos(turn) > 0) != front) continue;
            const wide = (sway[n] + apart) * (0.45 + 0.55 * @min(1, v * 2));
            const bent: f64 = if (n == 0) 3 else 12;
            const curl = @max(0, v - 0.75) * bent * @sin(k * 0.8 + float(strand) * 2.3 + float(n));
            const x = at[0] + @sin(turn) * wide + curl;
            // barbs that climb: each lick is broad below and runs out to nothing above
            const lick = @mod(up - k * 3.5 + float(strand) * 4, 9) / 9;
            const taper = std.math.pow(f64, 1 - v, 0.5);
            const foot = 1 + 0.6 * @max(0, 1 - up / 5);
            const half = root_half[n] * taper * foot * (1.12 - 0.42 * lick) * (1 - k * 0.05);
            if (half < 0.3) continue;
            var dx = -@ceil(half + 1);
            while (dx <= half + 1) : (dx += 1) {
                const q = @abs(dx) / half;
                if (q > 1) {
                    // the front one cuts a dark line into those behind it
                    const px = @round(x + dx);
                    if (!front or n == 0 or px < 0 or px >= float(c.w)) continue;
                    const i = @as(usize, @intFromFloat(@round(at[1] - up))) * c.w +
                        @as(usize, @intFromFloat(px));
                    if (layer.px[i] != 0) layer.put(px, at[1] - up, tones[3]);
                    continue;
                }
                const heat = v * 1.7 + q * q * 0.9 + k * 0.16 + @as(f64, if (front) 0 else 0.7);
                const pick: usize = @intFromFloat(@min(3, heat));
                layer.put(x + dx, at[1] - up, tones[pick]);
            }
        }
    };
    if (n == 0) flight.lay_edged(c, layer, .rust) else flight.lay(c, layer);
}

/// at the end it is torn off upward in a few flames, each shrinking to its tip
fn embers(c: Canvas, seen: volley.Seen, at: [2]f64) void {
    if (seen.age < 6 or seen.age > 14) return;
    const k = float(seen.age - 6);
    const n = seen.level - 1;
    // how much smaller and higher each is than the last
    const less: f64 = if (n == 0) 1.2 else 0.35;
    const above: f64 = if (n == 0) 0.42 else 0.17;
    for (0..2 + n) |i| {
        const tones = fires[if (seen.level == 1) 1 else i % seen.level];
        const side: f64 = if (i % 2 == 0) 1 else -1;
        const roll = noise(i, seen.seed);
        const big = (3.4 - less * float(i)) * (1 - k / (7 + 3 * roll));
        if (big < 0.6) continue;
        const wide = if (seen.heavy) @as(f64, 8) else 3;
        const x = at[0] + side * (wide + 2 * roll + k * 0.35);
        const y = at[1] - heights[n] * (0.4 + above * float(i)) - k * (1.9 + roll);
        flame_shape(c, .{ x, y }, big, side * (0.5 + 0.1 * k), tones, k * 0.22);
    }
}

/// a loose flame: a round belly, one tip that curls over to its side
fn flame_shape(c: Canvas, at: [2]f64, big: f64, curl: f64, tones: [4]Color, cool: f64) void {
    for ([2]f64{ 0.9, 0 }) |grown| {
        var up = -big - grown;
        while (up <= big * 2.6 + grown) : (up += 1) {
            const belly = @sqrt(@max(0, 1 - up * up / (big * big)));
            const v = @max(0, up) / (big * 2.6);
            const half = grown + if (up < 0) big * belly else big * (1 - v) * (1 - 0.35 * v);
            if (half <= 0.2) continue;
            const x = at[0] + curl * v * v * big * 2;
            var dx = -half;
            while (dx <= half) : (dx += 0.5) {
                const heat = 0.9 + cool + v * 1.2 + @abs(dx) / @max(1, half) * 0.6;
                const pick: usize = @intFromFloat(@min(3, heat));
                c.put(x + dx, at[1] - up, tones[if (grown > 0) 3 else pick]);
            }
        }
    }
}
