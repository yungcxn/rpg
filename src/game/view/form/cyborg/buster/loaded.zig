//! the buster under a load as drawn: the world at its muzzle, the light it throws on him, let go

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const arm_band = @import("../../../../art/form/cyborg/arm_band.zig");
const base_sheet = @import("../../../../art/base/sheet.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const little_world = @import("../../../../art/form/cyborg/buster/little_world.zig");
const globe = @import("../../../../art/form/cyborg/buster/globe.zig");
const load_light = @import("../../../../art/form/cyborg/buster/load_light.zig");
const load = @import("../../../../fight/form/cyborg/load.zig");
const leaves = @import("../../../../fight/form/cyborg/buster.zig").leaves;
const Layer = @import("../../../fight/Layer.zig");
const Player = @import("../../../../Player.zig");
const Worlds = @import("../../../../system/weapon/Buster/Worlds.zig");
const flown = @import("../../../../system/weapon/Buster/flown.zig");
const at_rest = @import("../at_rest.zig");
const Air = @import("Air.zig");

const frame_ticks = Air.frame_ticks;
/// sprites the light, his own px in it and the world at the muzzle cost at most
const light_most = 420;
const world_most = 330;
/// frames the light left behind by a shot takes to break up
const broken_up = 6;
/// frames a new stage flashes; held on, only his colours turn
const flashes = 8;

pub fn add(air: Air) void {
    const player = &air.game.player;
    if (!air.shown) return;
    if (player.mode == .attack) return let_go(air);
    const held = player.arms.charge;
    if (held < load.shown_from) return;
    const stage: usize = player.charge_stage();
    const now: Now = .{
        .stage = stage,
        .age = (if (stage == 0) held - load.shown_from else air.buster.load_age) / frame_ticks,
        .t = air.buster.load_clock / frame_ticks,
    };
    shines(air, now, null);
    at_muzzle(air, now);
}

/// the stage that stands at his muzzle now, null: none
pub fn shown_stage(player: *const Player) ?usize {
    if (player.in_hand() != .buster) return null;
    if (player.mode != .attack) {
        return if (player.arms.charge < load.shown_from) null else player.charge_stage();
    }
    const stage = load.stage_of_move(player.move);
    return if (stage > 0 and player.mode_ticks < leaves) stage else null;
}

fn at_muzzle(air: Air, now: Now) void {
    const at = muzzle(air, now.stage);
    little_world.held(air.both(at, air.dir), .{
        .at = at,
        .stage = now.stage,
        .age = now.age,
        .t = now.t,
    });
    air.pay(air.feet_key + Air.over, world_most);
}

/// where the world of a stage stands before the muzzle: from there it flies
fn muzzle(air: Air, stage: usize) [2]f64 {
    // in a dash he carries it low: one mouth, the load before it
    if (at_rest.before_mouth(air.body, air.dir, globe.radius[stage])) |low| return low;
    const ahead = air.dir.ahead();
    const far = Worlds.from_feet[stage];
    const at = [2]f32{
        @as(f32, @floatCast(air.feet[0])) + far * ahead[0],
        @as(f32, @floatCast(air.feet[1])) + far * ahead[1],
    };
    var out = flown.seen(at, air.dir, 0);
    // it goes with his hand as he walks
    if (Air.is_side(air.dir)) out[0] += air.hand(.fist)[0] - air.feet[0] - 7 * ahead[0];
    return out;
}

const Now = struct { stage: usize, age: usize, t: usize };

/// the light round arm and body, `torn` frames after the shot in ever fewer pieces
fn shines(air: Air, now: Now, torn: ?usize) void {
    const stage = now.stage -| 1;
    const clock = load_light.reach[stage] + now.age;
    const hand = air.hand(.fist);
    const ahead = air.dir.ahead();
    const far = 3 + cyborg_ink.float(stage) * 1.6;
    const low = at_rest.before_mouth(air.body, air.dir, globe.radius[now.stage]);
    const at: [2]f64 = if (low) |mouth| mouth else switch (air.dir) {
        .right, .left => .{ hand[0] + far * ahead[0], @min(hand[1], air.feet[1] - 11) },
        .down => .{ hand[0], hand[1] + far },
        // where his raised hand is, not on his back
        .up => muzzle(air, now.stage),
    };
    var remapped = air.pen();
    remapped.remap = &load_light.maps[stage];
    const pen: Torn = .{ .pen = remapped, .part = part: {
        break :part cyborg_ink.float(torn orelse 0) / broken_up;
    }, .seed = now.t / 2 };
    const aura = load_light.aura_of(stage, now.t);
    const tint = if (torn == null and now.stage > 0) tint_of(stage, now, clock, at) else null;
    if (aura != null or tint != null) {
        var body: Figure = undefined;
        body.read(air.body);
        if (aura) |how| load_light.aura(pen, body.shape(), air.feet, now.t, how);
        if (tint) |own| body.tinted(pen, air.body, own);
    }
    load_light.frame(
        pen,
        now.t,
        clock,
        stage,
        at[0],
        at[1],
        air.feet[0],
        air.feet[1],
    );
    air.pay(air.feet_key + Air.over / 2.0, light_most);
}

// white alone as the stage begins: a full load is held for as long as he likes
fn tint_of(stage: usize, now: Now, clock: usize, at: [2]f64) ?load_light.Tint {
    const t = if (now.age < flashes) now.t else now.t / 2;
    const tint = load_light.flash_of(stage, t, clock, at[0], at[1]) orelse return null;
    if (tint.solid == null or now.age < flashes) return tint;
    return load_light.flash_of(stage, 1, clock, at[0], at[1]);
}

// a pen that lets go of cells of about 3 px, more with `part` 0 to 1
const Torn = struct {
    pen: Layer.Pen,
    part: f64,
    seed: usize,

    pub fn put(torn: Torn, x: f64, y: f64, color: palette.Color) void {
        if (torn.part > 0) {
            const across: usize = @intFromFloat(@max(0, @round(x)));
            const down: usize = @intFromFloat(@max(0, @round(y)));
            const lane = (across + down / 2) / 3 + torn.seed * 7;
            const cell = cyborg_ink.noise(lane, (down + across / 3) / 2 + torn.seed);
            if (cell < torn.part) return;
        }
        torn.pen.put(x, y, color);
    }

    pub fn kept(torn: Torn, x: f64, y: f64, share: f64) bool {
        return torn.pen.kept(x, y, share);
    }
};

fn let_go(air: Air) void {
    const player = &air.game.player;
    const stage: usize = load.stage_of_move(player.move);
    const age = player.mode_ticks / frame_ticks;
    // till it leaves on its tick it stands at the muzzle
    if (player.mode_ticks < leaves and (stage > 0 or player.move == .light1)) at_muzzle(air, .{
        .stage = stage,
        .age = globe.settled,
        .t = air.buster.load_clock / frame_ticks,
    });
    if (stage == 0 or age >= broken_up) return;
    shines(air, .{ .stage = stage, .age = age, .t = air.game.tick / frame_ticks }, age);
}

const cell_px = arm_band.cell * layout.tile_px;

/// his body as drawn, a mask a row
pub const Figure = struct {
    rows: [cell_px]u128,

    /// set in place: a value of it would be copied
    pub fn read(figure: *Figure, body: layout.Sprite) void {
        const shown: layout.Cell = @bitCast(body.cell);
        for (&figure.rows, 0..) |*row, y| {
            var own: u128 = 0;
            for (0..cell_px) |x| {
                if (pixel(shown, x, y) != .clear) own |= @as(u128, 1) << @intCast(x);
            }
            row.* = own;
        }
    }

    fn shape(figure: *const Figure) load_light.Shape {
        return .{ .rows = &figure.rows, .columns = cell_px, .feet = .{ 24, 46 } };
    }

    /// his own px within the light, turned to its ramp by how bright they are
    pub fn tinted(
        figure: *const Figure,
        pen: anytype,
        body: layout.Sprite,
        tint: load_light.Tint,
    ) void {
        const shown: layout.Cell = @bitCast(body.cell);
        const left = @round(body.x);
        const top = @round(body.y);
        for (&figure.rows, 0..) |row, j| {
            var rest = row;
            while (rest != 0) : (rest &= rest - 1) {
                const i: usize = @ctz(rest);
                const x = left + cyborg_ink.float(i);
                const y = top + cyborg_ink.float(j);
                const dx = x - tint.x;
                const dy = y - tint.y;
                if (dx * dx + dy * dy > tint.radius * tint.radius) continue;
                const color = pixel(shown, i, j);
                if (color == .ink) continue;
                const step = @min(3, load_light.rank(color) -| 1 + tint.shift);
                pen.put(x, y, tint.solid orelse tint.ramp[step]);
            }
        }
    }
};

fn pixel(shown: layout.Cell, x: usize, y: usize) palette.Color {
    const across = if (shown.flip) cell_px - 1 - x else x;
    const index = base_sheet.pixel(
        @as(usize, shown.tx) * layout.tile_px + across,
        @as(usize, shown.ty) * layout.tile_px + y,
    );
    return @fromBackingInt(@intCast(index));
}

test "loaded: a torn light keeps none of its cells at the end, all of them at first" {
    const t = std.testing;
    var layer: Layer = undefined;
    for ([3]f64{ 0, 0.5, 1 }, 0..) |part, k| {
        layer.begin(.{ 0, 0 });
        const pen: Torn = .{ .pen = layer.pen(), .part = part, .seed = 3 };
        cyborg_ink.disc(pen, 60, 60, 20, .red, 1);
        var px: usize = 0;
        for (&layer.px, layer.spans) |*row, span| {
            if (span.from > span.to) continue;
            for (row[span.from .. span.to + 1]) |own| px += @intFromBool(own != 0);
        }
        try t.expect(switch (k) {
            0 => px > 1200,
            1 => px > 200 and px < 1000,
            else => px == 0,
        });
    }
}
