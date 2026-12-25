//! him below: the mound that runs over him, the way he took, the blade of light that runs it

const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const loose_earth = @import("../../../../art/form/cyborg/drill/loose_earth.zig");
const thread = @import("../../../../art/form/cyborg/drill/thread.zig");
const Burrow = @import("../../../../system/weapon/Drill/Burrow.zig");
const Bore = @import("Bore.zig");
const float = cyborg_ink.float;

// drawn as it lies, whatever side he turns to
fn plainly(bore: Bore) Bore {
    var plain = bore;
    plain.dir = .right;
    return plain;
}

pub fn mound(bore: Bore) void {
    const plain = plainly(bore);
    if (bore.drill.burrow.since) |since| {
        const heading = bore.drill.burrow.heading;
        loose_earth.mound(plain.pen(), plain.apart(bore.feet), bore.feet, .{
            .t = (bore.game.tick -| since) / Bore.frame_ticks,
            .level = bore.level,
            .leans = @as(f64, heading[0]) * leans,
            .ground = bore.feet[1],
            .turf = Bore.turf_at(.{ @floatCast(bore.feet[0]), @floatCast(bore.feet[1]) }),
        });
        plain.pay(bore.feet_key);
    }
}

// degrees a px a tick
const leans = 8;
const parts = 2;

pub fn way(turned: Bore) void {
    const bore = plainly(turned);
    const burrow = &bore.drill.burrow;
    if (burrow.n < 2) return;
    // each bed over all before it: seen from above it is one furrow, no ladder
    for ([_]loose_earth.Bed{ .shade, .rim, .lit, .groove, .light }) |bed| {
        for (0..burrow.n - 1) |k| {
            const spot = burrow.spot(k);
            const age = bore.game.tick -| spot.tick;
            if (age >= Burrow.spot_ticks) continue;
            const from = rounded(burrow, k);
            const to = rounded(burrow, k + 1);
            const turf = Bore.turf_at(spot.at);
            for (0..parts) |part| {
                const at = cyborg_ink.mix(from, to, float(part) / parts);
                const nth: usize = spot.tick / Bore.frame_ticks * 3 + part;
                loose_earth.sod(bore.pen(), at, .{
                    .age = float(age / Bore.frame_ticks),
                    .nth = nth,
                    .level = burrow.level,
                    .turf = turf,
                }, bed);
            }
        }
    }
    bore.pay_under(bore.on_grass());
}

const bend = [5]f64{ 1, 2, 3, 2, 1 };

// spot k as it is drawn: he steers in eight ways, the earth opens in a bend
fn rounded(burrow: *const Burrow, k: usize) [2]f64 {
    // the last one is where he is
    const reach: usize = @min(2, k, burrow.n - 1 - k);
    var at: [2]f64 = .{ 0, 0 };
    var weights: f64 = 0;
    for (k - reach..k + reach + 1, bend[2 - reach ..][0 .. 2 * reach + 1]) |near, weight| {
        const spot = burrow.spot(near);
        at[0] += spot.at[0] * weight;
        at[1] += spot.at[1] * weight;
        weights += weight;
    }
    return .{ at[0] / weights, at[1] / weights };
}

const spot_px = 4;
// px of the way to one step of the strip's blade (dr_heavy_3)
const step_px = 5.8;
// lines across it a spot of the way: at the outside of a bend they still touch
const lines = 9;

pub fn blade(turned: Bore) void {
    const bore = plainly(turned);
    const on = bore.drill.blade_on(bore.game.tick) orelse return;
    const burrow = &bore.drill.burrow;
    if (on[1] < on[0] + 1 or burrow.n < 2) return;
    const head = @min(on[1], burrow.n - 1);
    const long = float((on[1] - on[0]) * spot_px) / step_px;
    const tip = rounded(burrow, head);
    for ([_]thread.Side{ .behind, .front }) |side| {
        const scratch = bore.apart(tip);
        var key: f64 = 0;
        for (on[0]..head) |k| {
            const from = rounded(burrow, k);
            const to = rounded(burrow, k + 1);
            if ((from[1] < bore.feet[1] - 4) != (side == .behind)) continue;
            key = if (key == 0) from[1] else @max(key, from[1]);
            const leaves = loose_earth.leans_out(way_at(burrow, k));
            const comes = loose_earth.leans_out(way_at(burrow, k + 1));
            for (0..lines) |line| {
                const share = float(line) / lines;
                const behind = (float(head - k) - share) * spot_px / step_px;
                if (behind > long) continue;
                const out = cyborg_ink.mix(leaves, comes, share);
                loose_earth.blade(scratch, cyborg_ink.mix(from, to, share), behind, long, out);
            }
        }
        scratch.lay(bore.pen(), .navy, @max(key, bore.feet[1]) + 60);
        bore.pay(key + Bore.under);
    }
    if (bore.drill.blade_runs(bore.game.tick)) {
        const t = bore.game.tick / Bore.frame_ticks;
        thread.forks(bore.pen(), .{ tip[0], tip[1] - 15 }, t % 3, 2, -90, t);
        cyborg_ink.clods(bore.pen(), tip, t % 4, t / 4, .{ .ground = tip[1], .n = 4, .up = 2.4 });
        bore.pay(tip[1] + Bore.before);
    }
}

// the way it goes at spot k, over a few px: no spot turns it by itself
fn way_at(burrow: *const Burrow, k: usize) [2]f64 {
    const from = rounded(burrow, k -| 2);
    const to = rounded(burrow, @min(k + 2, burrow.n - 1));
    const off = [2]f64{ to[0] - from[0], to[1] - from[1] };
    const far = @sqrt(off[0] * off[0] + off[1] * off[1]);
    return if (far < 1) .{ 1, 0 } else .{ off[0] / far, off[1] / far };
}
