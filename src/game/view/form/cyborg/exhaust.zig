//! his exhausts as drawn: motes and mouths before him, the soot behind or, his back turned, before

const std = @import("std");
const cull = @import("engine:cull.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const key_bias = @import("../../key_bias.zig");
const stored = @import("../../../art/base/stored.zig");
const worn_pack = @import("../../../art/form/cyborg/worn_pack.zig");
const art_form_cyborg_exhaust = @import("../../../art/form/cyborg/exhaust.zig");
const blink = @import("../../blink.zig");
const player_form_cyborg = @import("../../../player/form/cyborg.zig");
const player_look = @import("../../../player/look.zig");
const Exhaust = @import("../../../system/form/cyborg/Exhaust.zig");

const plume_most = 420;
const motes_most = 48;
pub const max_sprites = plume_most + motes_most;

// past the fins on his back and his dash's afterimages
const behind_all = 0.2;

pub fn add(sorted: *Sorted, layer: *Layer, game: *const Game, draw_t: f32, cam: [2]f32) void {
    const exhaust = &game.exhaust;
    const player = &game.player;
    const placed = player_look.sprite_at(player, draw_t);
    const feet_key = cull.bottom(placed);
    const plume = &exhaust.plume;
    if (!plume.gone()) {
        layer.begin(cam);
        add_plume(layer, plume);
        layer.put(sorted, feet_key + if (plume.before) key_bias.lit else -behind_all);
    }
    if (exhaust.age == 0 or blink.off(game)) return;
    const stands = stored.stand(placed);
    const at = [2]f32{ @round(stands[0]), @round(stands[1] - player.hop_lift()) };
    var open: [worn_pack.pipes_most][2]f64 = undefined;
    var count: usize = 0;
    for (player_form_cyborg.mouths(player, player_look.shown_cell(player), at)) |mouth| {
        const own = mouth orelse continue;
        open[count] = .{ own[0], own[1] };
        count += 1;
    }
    if (count == 0) return;
    layer.begin(cam);
    add_mouths(layer, exhaust, open[0..count], player_form_cyborg.body_level(player));
    layer.put(sorted, feet_key + key_bias.lit);
}

// the mouths light up a little before it goes out and die down in it
const lights_before = 2;
const lights_after = 3;

fn add_mouths(layer: *Layer, exhaust: *const Exhaust, mouths: []const [2]f64, level: u8) void {
    const frame = exhaust.frame();
    const pace = exhaust.pace();
    const pen = layer.pen();
    if (frame < exhaust.out) {
        const all: usize = if (level == worn_pack.levels) 8 else 5;
        art_form_cyborg_exhaust.draw_in(pen, mouths, .{
            .frame = frame,
            .seed = exhaust.breath,
            .motes = if (exhaust.quick) all - 2 else all,
            .in = pace.in,
            .long = level == worn_pack.levels,
        });
    }
    const full = frame + pace.held + lights_before >= exhaust.out;
    if (full and frame < exhaust.out + lights_after) {
        for (mouths) |mouth| art_form_cyborg_exhaust.glow(pen, mouth);
    }
}

// slices this far apart are one breath still: he ran on or dashed between them
const whole_px = 1.5;
const between_most = 5;
const balls_most = Exhaust.slices_most * worn_pack.pipes_most * between_most;

fn add_plume(layer: *Layer, plume: *const Exhaust.Plume) void {
    const frame = plume.frame();
    var balls: [balls_most]art_form_cyborg_exhaust.Ball = undefined;
    var count: usize = 0;
    for (0..worn_pack.pipes_most) |pipe| {
        var last: ?art_form_cyborg_exhaust.Ball = null;
        for (plume.slices[0..plume.count], 0..) |pipes, nth| {
            if (nth > frame) break;
            const own = ball_of(plume, pipes[pipe], frame - nth, nth) orelse {
                last = null;
                continue;
            };
            defer last = own;
            const from = last orelse own;
            const far = std.math.hypot(own.at[0] - from.at[0], own.at[1] - from.at[1]);
            const wanted = std.math.clamp(@ceil(far / whole_px), 1, between_most);
            const steps: usize = @intFromFloat(wanted);
            for (1..steps + 1) |step| {
                const share = @as(f64, @floatFromInt(step)) / @as(f64, @floatFromInt(steps));
                balls[count] = art_form_cyborg_exhaust.between_balls(from, own, share);
                count += 1;
            }
        }
    }
    const life: f64 = @floatFromInt(plume.count + art_form_cyborg_exhaust.slice_life);
    const old = @as(f64, @floatFromInt(frame)) / life;
    var soot: art_form_cyborg_exhaust.Soot = undefined;
    soot.draw(layer.pen(), balls[0..count], old, frame, plume.seed);
}

fn ball_of(
    plume: *const Exhaust.Plume,
    pipe: ?Exhaust.Slice,
    age: usize,
    nth: usize,
) ?art_form_cyborg_exhaust.Ball {
    const slice = pipe orelse return null;
    if (age >= art_form_cyborg_exhaust.slice_life) return null;
    const from = [2]f64{ slice.from[0], slice.from[1] };
    return art_form_cyborg_exhaust.ball(from, slice.drift, age, nth, plume.count, plume.big);
}

test "exhaust: a dash's breath is one shape and fits its sprites" {
    const t = std.testing;
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var most: usize = 0;
    for ([_]f32{ 0, 2.2, 6 }) |stride| for (0..28) |frame| {
        var plume: Exhaust.Plume = .{ .count = Exhaust.slices_most, .big = 1.35, .seed = 9 };
        plume.age = @intCast(frame * Exhaust.frame_ticks);
        for (&plume.slices, 0..) |*pipes, nth| for (pipes, 0..) |*pipe, k| {
            const on = @as(f32, @floatFromInt(nth)) * stride;
            const down: f32 = @floatFromInt(4 * k);
            pipe.* = .{ .from = .{ 100 + on, 90 + down }, .drift = stride * 0.22 };
        };
        var sorted = buffers.sorted();
        layer.begin(.{ 0, 0 });
        add_plume(&layer, &plume);
        layer.put(&sorted, 0);
        most = @max(most, sorted.n);
        // whole from end to end while it is fresh: no column between its ends is empty
        if (frame < 4 or frame > 9) continue;
        var columns: [320]bool = @splat(false);
        for (&layer.px, &layer.spans) |*line, span| {
            if (span.from > span.to) continue;
            for (span.from..span.to + 1) |x| columns[x] = columns[x] or line[x] != 0;
        }
        const first = std.mem.findScalar(bool, &columns, true).?;
        const end = std.mem.findScalarLast(bool, &columns, true).?;
        errdefer std.debug.print("M stride {d}, frame {d}\n", .{ stride, frame });
        if (stride > 0) try t.expect(end - first > 10);
        try t.expectEqual(null, std.mem.findScalar(bool, columns[first..end], false));
    };
    errdefer std.debug.print("M most {d}\n", .{most});
    try t.expect(most <= plume_most and most * 3 > plume_most);
}
