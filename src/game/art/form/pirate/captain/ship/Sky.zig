//! the cloud round his ship, and what of its px was worked out on the frames before

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const canvas = @import("../canvas.zig");
const deck = @import("deck.zig");
const ship_cloud = @import("ship_cloud.zig");
const ship_glow = @import("ship_glow.zig");
const ship_hull = @import("ship_hull.zig");

/// she and her cloud, px from her stern on her waterline
pub const Canvas = canvas.Of(320, 136);

drawn: Canvas,
// how she was as `drawn` was; level 0: nothing is
pose: Pose,
high: [ship_cloud.most_high]ship_cloud.Kept(17),
// a ball of the low bank is four, from the front to the back
low: [ship_cloud.most_low][4]ship_cloud.Kept(13),
smoke: ship_cloud.Kept(13),

const Sky = @This();

/// set in place: 190 KB, kept by who draws the ship, never on a stack
pub fn init(sky: *Sky) void {
    sky.pose.level = 0;
    for (&sky.high) |*kept| kept.look.radius = 0;
    for (&sky.low) |*four| for (four) |*kept| {
        kept.look.radius = 0;
    };
    sky.smoke.look.radius = 0;
}

/// how she lies in it, eased as she goes her ways
pub const Look = struct {
    /// px from where she lies
    x: f64 = 0,
    /// all of her aft of it is still inside the cloud
    veil: f64 = 999,
    /// how thick the low cloud under her keel is and the high one, how far the wind fills her sails
    bank: f64 = 0,
    pile: f64 = 0,
    fill: f64 = 0,
    /// how far the cloud has gathered, how far it is torn up
    birth: f64 = 1,
    tear: f64 = 0,
    /// where along her the high cloud lies
    span: [2]f64 = .{ 0, 0 },

    /// from where to where along her there is cloud: all of her once the high one is gone
    pub fn clouded(look: *const Look, long: f64) [2]f64 {
        return if (look.pile > 0.05 or look.veil > long) look.span else .{ -99, long + 40 };
    }
};

pub const Puff = struct { at: [2]f64, radius: f64, born: u32, seed: u32 };
pub const most_puffs = 14;

/// all that says which px she and her cloud have, but where she is
pub const Pose = struct {
    level: u2,
    t: u32,
    look: Look,
    hold: f64,
    heel: f64,
    luff: f64,
    guns: [ship_hull.most_ports]deck.Port,
    puffs: [most_puffs]Puff,
    puff_count: usize,
    lights: ship_glow.Lights,
};

/// what of the ship her cloud goes by
pub const View = struct {
    level: u2,
    long: f64,
    t: f64,
    // px it lags behind a jump of hers
    hold: f64,
    look: *const Look,

    pub fn lay_bank(view: View, out: *[ship_cloud.most_low]Roll) []const Roll {
        const n = view.long;
        const look = view.look;
        const t = view.t;
        const all = ship_cloud.low[view.level - 1];
        const about = look.clouded(n);
        for (out[0..all.len], all) |*roll, *ball| {
            const run = ball.index * ship_cloud.apart + t * 0.55;
            const round = n + 60;
            const x = n + 20 - (run - round * @floor(run / round));
            const dying = view.torn_up(x);
            const born = view.gathered(x);
            const ends = unit((n + 22 - x) * (1.0 / 16.0)) * unit((x + 40) * (1.0 / 26.0));
            const within = unit((x - about[0] + 12) * (1.0 / 14.0)) *
                unit((about[1] + 12 - x) * (1.0 / 14.0));
            const grown = number.power(0.7, born) * (1 - 0.7 * dying);
            const frayed = if (x > -4) 0 else (-4 - x) * 0.2;
            roll.* = .{
                .x = x + view.hold - 24 * number.power(1.5, dying) - 12 * (1 - born),
                .y = ball.down + trig.sin(t * 0.06 + ball.phase) * 1.3 - 3 * dying,
                .grown = look.bank * ends * within * grown,
                .torn = frayed + 6.5 * dying + 6 * (1 - born),
                .ball = ball,
            };
        }
        return out[0..all.len];
    }

    // how far along the high cloud `x` is
    fn along(view: View, x: f64) f64 {
        const span = view.look.span;
        return unit((x - span[0]) / @max(1, span[1] - span[0]));
    }

    fn gathered(view: View, x: f64) f64 {
        if (view.look.birth >= 1) return 1;
        return unit(view.look.birth * 1.7 - view.along(x) * 0.7);
    }

    fn torn_up(view: View, x: f64) f64 {
        if (view.look.tear <= 0) return 0;
        return unit(view.look.tear * 1.6 - view.along(x) * 0.6);
    }
};

// a ball of the low bank: it runs aft under her, born small at the bow, torn off past the stern
pub const Roll = struct { x: f64, y: f64, grown: f64, torn: f64, ball: *const ship_cloud.Low };

pub fn before_her(sky: *Sky, rolls: []const Roll) void {
    var i = rolls.len;
    while (i > 0) {
        i -= 1;
        const roll = &rolls[i];
        const ball = roll.ball;
        if (ball.seed % 3 != 0) sky.low[i][1].draw(&sky.drawn, .{
            .at = .{ roll.x + 4, roll.y + 11 + ball.down * 2 },
            .radius = 5.4 * ball.size * roll.grown,
            .seed = @as(u32, ball.seed) + 2,
            .dark = 1.6,
            .torn = roll.torn + 1,
            .under = 0.8,
        });
        sky.low[i][0].draw(&sky.drawn, .{
            .at = .{ roll.x, roll.y + 7 + ball.down * 1.5 },
            .radius = 7.6 * ball.size * roll.grown,
            .seed = @as(u32, ball.seed) + 1,
            .torn = roll.torn,
        });
    }
}

pub fn behind_her(sky: *Sky, rolls: []const Roll, long: f64) void {
    var i = rolls.len;
    while (i > 0) {
        i -= 1;
        const roll = &rolls[i];
        const ball = roll.ball;
        sky.low[i][2].draw(&sky.drawn, .{
            .at = .{ roll.x + 3, roll.y - 1 },
            .radius = 10.5 * ball.size * roll.grown,
            .seed = @as(u32, ball.seed) + 3,
            .dark = 1,
            .torn = roll.torn,
            .under = 0.6,
        });
        // she hides all but the ends of them
        if (roll.x < 9 or roll.x > long - 8) sky.low[i][3].draw(&sky.drawn, .{
            .at = .{ roll.x, roll.y - 9 - 3 * ball.size },
            .radius = 9.5 * ball.size * roll.grown,
            .seed = ball.seed,
            .torn = roll.torn,
        });
    }
}

pub fn pile(sky: *Sky, view: View) void {
    const look = view.look;
    const t = view.t;
    const middle = (look.span[0] + look.span[1]) * 0.5;
    const half = @max(8, (look.span[1] - look.span[0]) * 0.5 + 9);
    const per_half = 1 / half;
    const all = ship_cloud.high[view.level - 1];
    var i = all.len;
    while (i > 0) {
        i -= 1;
        const ball = &all[i];
        const seed = cyborg_ink.float(ball.seed);
        const off = @abs(ball.x - middle) * per_half;
        if (off >= 1) continue;
        const edge = 1 - number.power(2.6, off);
        if (ball.y <= -@as(f64, ship_cloud.tall) * @min(1, 0.35 + edge * 0.8)) continue;
        const own_born = view.gathered(ball.x);
        const dying = view.torn_up(ball.x);
        const open = unit((look.veil + 9 - ball.x - view.hold) * (1.0 / 13.0));
        // it swells from its foot, and goes the same way
        const up = @max(0, -ball.y) * (0.5 / @as(f64, ship_cloud.tall));
        const far = (off * 0.5 + up) * 0.8 + (seed - 7 * @floor(seed / 7)) * (0.2 / 7.0);
        const swells = number.power(0.6, unit((look.pile * 1.75 - far) * (1.0 / 0.75)));
        const grown = swells * open * @min(1, 0.45 + edge * 1.4) *
            number.power(0.7, own_born) * (1 - 0.7 * dying);
        if (ball.radius * grown <= 3.5) continue;
        const under = @max(0, (ball.y + 14) * 0.125);
        const aside = (ball.x - middle) * per_half * 1.4;
        const back = (1 - open) * 10 + 26 * number.power(1.5, dying) + 14 * (1 - own_born);
        const sinks = (1 - look.pile) * 8 + 6 * (1 - own_born) - 5 * dying;
        const breath = 1 + 0.06 * trig.sin(t * 0.09 + ball.phase);
        sky.high[i].draw(&sky.drawn, .{
            .at = .{
                ball.x + view.hold + trig.sin(t * 0.05 + ball.phase) * 2 - back,
                ball.y + trig.cos(t * 0.043 + ball.phase) * 1.6 + sinks,
            },
            .radius = ball.radius * grown * breath,
            .seed = ball.seed,
            .dark = @max(-0.5, 0.9 + under + aside + (seed - 5 * @floor(seed / 5) - 2) * 0.6),
            .torn = (1 - @min(open, grown)) * 7 * (1 - dying) + 6.5 * dying,
        });
    }
}

fn unit(share: f64) f64 {
    return std.math.clamp(share, 0, 1);
}
