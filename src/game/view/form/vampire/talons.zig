//! the vampire's rakes as the mockup drew them: glint, smear, each rake's cuts, star and bleed

const Game = @import("../../../Game.zig");
const Talons = @import("../../../system/weapon/Talons.zig");
const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const Sorted = @import("engine:Sorted.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const DotPen = @import("../../fight/DotPen.zig");
const view_mob = @import("../../mob.zig");

// the mockup's frames are two ticks
const tick_frames = 2;
// the mockup's crab is a size 32 mob: its px offsets scale by a mob's size over it
const crab_size = 32.0;
// the fx sort just in front of the body they are on, and of the vampire
const over: f32 = 0.5;

// where each rake cuts (from, to, bow) and its star, in the mockup's px off the crab's middle
// and ground, the vampire standing left; the third rake both hands
const Line = struct { from: [2]f64, to: [2]f64, bow: f64 };
const Rake = struct { lines: []const Line, star: [2]f64, big: bool, opened: [2]f64, power: f64 };
const rakes = [3]Rake{
    .{
        .lines = &.{.{ .from = .{ -15, -21 }, .to = .{ 1, -2 }, .bow = -3 }},
        .star = .{ -5, -10 },
        .big = false,
        .opened = .{ -11, -4 },
        .power = 1,
    },
    .{
        .lines = &.{.{ .from = .{ 3, -21 }, .to = .{ -14, -2 }, .bow = 3 }},
        .star = .{ -4, -12 },
        .big = false,
        .opened = .{ -12, -5 },
        .power = 1,
    },
    .{
        .lines = &.{
            .{ .from = .{ -17, -23 }, .to = .{ -9, -1 }, .bow = -3 },
            .{ .from = .{ -5, -24 }, .to = .{ 3, -1 }, .bow = -3 },
        },
        .star = .{ -5, -11 },
        .big = true,
        .opened = .{ -14, -2 },
        .power = 1.5,
    },
};
const claws_a_hand = 4;

// a struck body: a mockup offset off its middle and ground, mirrored when struck from the right
const Body = struct {
    x: f64,
    ground: f64,
    scale: f64,
    side: f64,

    fn at(body: Body, off: [2]f64) [2]f64 {
        return .{ body.x + body.side * off[0] * body.scale, body.ground + off[1] * body.scale };
    }
};

// the most dots a frame: the glint and smear, every mark at its fullest (cuts, spray, splat)
pub const max_sprites = 1600;

pub fn add(sorted: *Sorted, game: *const Game, feet_key: f32) void {
    const talons = &game.runs.talons;
    const player = &game.player;
    const pen: DotPen = .{ .sorted = sorted, .key = feet_key + over };
    const frame = game.tick / tick_frames;
    if (player.mode == .attack and player.fighter() == .talons) {
        if (Talons.rake_of(player)) |rake| if (player.mode_ticks < player.spec().windup) {
            for (Talons.hands_of(rake)) |hand| {
                const spot = Talons.hand_spot(player, rake, Talons.wind_frame, hand);
                const at = fixed.to_float(spot.at);
                vampire_ink.glint(pen, .{ at[0], at[1] - spot.z }, frame);
            }
        };
    }
    const sweep = talons.sweep;
    const swept = (game.tick -% sweep.tick) / tick_frames;
    for (sweep.path[0..sweep.hands]) |hand| {
        const points = [3][2]f64{
            .{ hand[0][0], hand[0][1] },
            .{ hand[1][0], hand[1][1] },
            .{ hand[2][0], hand[2][1] },
        };
        vampire_ink.smear(pen, &points, swept);
    }
}

/// what the rakes left in the foes
pub fn add_field(sorted: *Sorted, game: *const Game) void {
    const talons = &game.runs.talons;
    for (talons.marks) |mark| {
        if (!mark.live or game.tick -% mark.tick >= Talons.mark_ticks) continue;
        landed(sorted, game, mark);
    }
}

fn landed(sorted: *Sorted, game: *const Game, mark: Talons.Mark) void {
    const mobs = &game.mobs;
    const i = mark.mob;
    const alive = i < mobs.n and mobs.alive(i);
    const age = (game.tick -% mark.tick) / tick_frames;
    const side: f64 = if (mark.from_left) 1 else -1;
    const scale: f64 = if (alive) mobs.size_px(i) / crab_size else 1;
    const x: f64 = if (alive) fixed.float_of(mobs.middle(i)[0]) else mark.x;
    // the drawn feet are the mockup's ground (the body's foot line sits a few px above them)
    const feet: f32 = if (alive) cull.feet(view_mob.sprite(game, i)) else mark.ground;
    const gy: f64 = feet;
    const key = feet + over;
    const rake = rakes[mark.rake];
    const body: Body = .{ .x = x, .ground = gy, .scale = scale, .side = side };
    const cuts: DotPen = .{ .sorted = sorted, .key = key };
    for (rake.lines) |line| {
        const from = body.at(line.from);
        const to = body.at(line.to);
        vampire_ink.talon_cuts(cuts, from, to, line.bow * side, age, claws_a_hand);
    }
    const star = body.at(rake.star);
    vampire_ink.hit(cuts, star[0], star[1], age, rake.big);
    const blood = DotPen.bleeding(sorted, key, mark.bleeds);
    const x0 = x + side * rake.opened[0] * scale;
    const x1 = x + side * rake.opened[1] * scale;
    vampire_ink.bleed(blood, x0, x1, gy, age, mark.rake, rake.power, x - mark.x, -side);
}
