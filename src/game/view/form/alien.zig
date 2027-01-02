//! the alien beside his body: his arms and legs px by px, and the fire he carries

const std = @import("std");
const Game = @import("../../Game.zig");
const GameView = @import("../../View.zig");
const Layer = @import("../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const cull = @import("engine:cull.zig");
const palette = @import("palette");
const cell = @import("engine:sheet/cell.zig");
const alien_pack = @import("../../art/form/alien/pack.zig");
const form_pack = @import("form_pack");
const limb = @import("../../art/form/alien/limb.zig");
const alien_limbs = @import("../../art/form/alien/limbs.zig");
const AlienRig = @import("../../art/form/alien/Rig.zig");
const Player = @import("../../Player.zig");
const trig = @import("engine:trig.zig");
const AlienShape = @import("../../art/form/alien/Shape.zig");
const stored = @import("../../art/base/stored.zig");
const number = @import("../../art/base/number.zig");
const player_form_alien = @import("../../player/form/alien.zig");
const player_look = @import("../../player/look.zig");
const alien_on_ground = @import("alien/on_ground.zig");
const player_form_alien_change = @import("../../player/form/alien/change.zig");
const view_form_alien_change = @import("alien/change.zig");
const view_form_alien_mantis = @import("alien/mantis.zig");
const view_form_alien_lure = @import("alien/lure.zig");
const view_form_alien_colony = @import("alien/colony.zig");
const view_form_alien_plumb = @import("alien/plumb.zig");
const view_form_alien_shard = @import("alien/shard.zig");
const view_form_alien_nerve = @import("alien/nerve.zig");
const blink = @import("../blink.zig");
const key_bias = @import("../key_bias.zig");
const RedArms = @import("../../system/weapon/RedArms.zig");
const Fires = @import("../../system/weapon/RedArms/Fires.zig");

const Fire = alien_pack.Tables.Of(.armsfx);

/// the most runs his limbs come to (the test below)
const max_runs = 1100;
/// the fire he holds, those at his feet in the ring, the one over his head
const max_own_fires = 8;
/// what is in the world: flames, pictures of three pieces at most, the thrown ones
const max_fires = Fires.most_flames + 3 * Fires.most_pictures + 6;
pub const max_sprites = max_runs + max_own_fires + max_fires + alien_on_ground.max_sprites +
    view_form_alien_change.max_sprites + view_form_alien_mantis.max_sprites +
    view_form_alien_lure.max_sprites + view_form_alien_colony.max_sprites +
    view_form_alien_plumb.max_sprites + view_form_alien_nerve.max_sprites +
    view_form_alien_shard.max_sprites;
pub const max_ground = alien_on_ground.max_ground + view_form_alien_mantis.max_ground +
    view_form_alien_lure.max_ground + view_form_alien_colony.max_ground +
    view_form_alien_plumb.max_ground + view_form_alien_nerve.max_ground +
    view_form_alien_shard.max_ground;
/// px over the view: under all that stands
const under_all = 100;

// round his feet's key, from the back: his far arms, the fire one of them holds, his far legs,
// the fires at their ends, him, what is before him, the fire there
const key_far_arms = -0.09;
const key_far_fire = -0.08;
const key_far_legs = -0.07;
const key_far_posts = -0.06;
const key_near = 0.07;
const key_near_fire = 0.08;

const Depth = enum { far_arms, far_legs, near };

pub fn add(sorted: *Sorted, game: *const Game, look: GameView, cam: [2]f32) void {
    const player = &game.player;
    add_fires(sorted, &game.runs.redarms, game.tick);
    // set by begin: a default would copy its whole 100 KB
    var layer: Layer = undefined;
    view_form_alien_change.add(sorted, &layer, game, cam);
    view_form_alien_mantis.add(sorted, &layer, game, look, cam);
    view_form_alien_lure.add(sorted, &layer, game, look, cam);
    view_form_alien_colony.add(sorted, &layer, game, look, cam);
    view_form_alien_plumb.add(sorted, &layer, game, look, cam);
    view_form_alien_shard.add(sorted, &layer, game, look, cam);
    view_form_alien_nerve.add(sorted, game, look, cam);
    if (player.drawn_id() != .alien or player.alien.held.set != .arms) return;
    if (blink.off(game)) return;
    if (player_form_alien_change.hidden(player)) return;
    // out of the seam he stands as nothing has moved him yet
    const steps_out = player.form != .alien;
    var own_rig: AlienRig = undefined;
    if (steps_out) still(&own_rig, player);
    const rig = if (steps_out) &own_rig else &game.runs.redarms.rig;
    if (!rig.known()) return;
    const figure = player_look.sprite_at(player, look.draw_t);
    const feet = stored.stand(figure);
    const key = cull.bottom(player_look.drawn(player, figure));
    const drawn: Drawn = .{
        .rig = rig,
        .limbs = shown_limbs(player),
        .level = rig.level,
        .clock = @truncate(game.tick / 2),
        .late = late(player, look.draw_t, rig.flip),
    };
    const flip = rig.flip;
    if (drawn.level == alien_pack.levels) alien_on_ground.add_grass(sorted, feet, drawn.clock);
    layer.begin(cam);
    drawn.shade(&layer, feet, flip);
    layer.put(sorted, cam[1] - under_all);
    for ([_]struct { Depth, f32 }{
        .{ .far_arms, key_far_arms }, .{ .far_legs, key_far_legs }, .{ .near, key_near },
    }) |part| {
        layer.begin(cam);
        var pen = layer.lit_pen().in_light(burning(drawn.level));
        if (flip) pen.mirror = feet[0] - 0.5;
        drawn.draw(part[0], pen, feet);
        layer.put(sorted, key + part[1]);
    }
    drawn.add_fire(sorted, feet, key, flip, player.alien.coal.size);
    drawn.add_posts(sorted, feet, key, flip, game.runs.redarms.posts.height);
    const fed = &game.runs.redarms.fed;
    if (!fed.lit) return;
    const over = [2]f32{ feet[0] + 1, feet[1] - fed_up[drawn.level - 1] };
    const strip = fat_of(fed.height);
    add_piece(sorted, strip, .right, drawn.clock, over, false, key - key_near);
}

// px over his feet he holds it
const fed_up = [alien_pack.levels]f32{ 36, 42, 47 };

fn fat_of(height: f32) Fire.Move {
    if (height < 10) return .fat8;
    if (height < 14) return .fat12;
    if (height < 18) return .fat16;
    return if (height < 22) .fat20 else .fat24;
}

// a frame of a strip with its foot at `at`, burning by itself
fn add_piece(
    sorted: *Sorted,
    move: Fire.Move,
    facing: form_pack.Facing,
    clock: u32,
    at: [2]f32,
    flip: bool,
    key: f32,
) void {
    const strip = Fire.strip(move, 1, facing);
    add_frame(
        sorted,
        &alien_pack.Tables.frames[strip.first + alien_on_ground.turned(clock, strip.count)],
        at,
        flip,
        key,
    );
}

fn add_frame(
    sorted: *Sorted,
    frame: *const alien_pack.Tables.Frame,
    at: [2]f32,
    flip: bool,
    key: f32,
) void {
    for (alien_pack.Tables.pieces(frame)) |piece| {
        const drawn = stored.standing(at, @intCast(piece.body), piece.foot, flip);
        sorted.add_keyed(cell.unlit(drawn), key);
    }
}

// what burns and flies in the world, he may be a man again by then
fn add_fires(sorted: *Sorted, arms: *const RedArms, tick: u64) void {
    if (!arms.awake) return;
    alien_on_ground.add_burns(sorted, &arms.fires);
    const clock: u32 = @truncate(tick / 2);
    for (&arms.fires.flames, 0..) |*flame, n| {
        const strip = Fires.strip_of(flame.height()) orelse continue;
        const own = clock + 3 * @as(u32, @intCast(n));
        add_piece(sorted, strip, .right, own, flame.at, false, flame.at[1]);
    }
    for (&arms.fires.pictures) |*picture| {
        const frame = picture.frame() orelse continue;
        const at = [2]f32{ picture.at[0], picture.at[1] - picture.up };
        add_frame(sorted, frame, at, picture.flip, picture.at[1] + key_bias.shot);
    }
    for (&arms.flights) |*flight| {
        if (!flight.live) continue;
        const at = [2]f32{ flight.at[0], flight.at[1] - @max(3, flight.up) };
        const strip = comet_of(flight);
        const key = flight.at[1] + key_bias.shot;
        add_piece(sorted, strip, .right, clock, at, flight.way[0] < 0, key);
    }
}

// the comet drawn for the way it flies as it is seen, a picture every 15 degrees from up to down
fn comet_of(flight: *const RedArms.Flight) Fire.Move {
    const down = flight.way[1] * flight.speed - flight.climbs;
    return comet(flight.size, .{ flight.way[0] * flight.speed, down });
}

fn comet(size: u2, goes: [2]f64) Fire.Move {
    const turns = trig.atan2(goes[1], @abs(goes[0])) / (std.math.pi / 12.0);
    const at: usize = @intFromFloat(std.math.clamp(@round(turns) + 6, 0, 12));
    return comets[@max(1, size) - 1][at];
}

const comets = blk: {
    @setEvalBranchQuota(20_000);
    var out: [3][13]Fire.Move = undefined;
    for (&out, 1..) |*row, size| for (row, 0..) |*move, way| {
        move.* = @field(Fire.Move, std.fmt.comptimePrint("comet{d}_{d}", .{ size, way }));
    };
    break :blk out;
};

// what glows by itself on him: the coals, at the third level the whole end
pub fn burning(level: u2) []const palette.Color {
    return if (level == 3) &.{ .orange, .sand, .snow } else &.{ .orange, .sand };
}

// his limbs as the frame shown has them, no fire yet: it catches as he is there, its light too
fn still(rig: *AlienRig, player: *const Player) void {
    const shown = player_form_alien.shown(player);
    var given: AlienRig.Given = .{
        .now = shown.limbs(shown.at),
        .strip = shown.strip.first,
        .at = shown.at,
        .level = shown.level,
        .flip = player.dir == .left,
        .moved = .{ 0, 0 },
        .stands = true,
        .holder = null,
    };
    rig.forget();
    rig.step(&given);
}

/// him as he stands, to be drawn px by px round his feet
pub const Standing = struct {
    rig: AlienRig,
    /// null: his limbs are in his picture
    now: ?alien_limbs.Frame,
    clock: u32,

    pub fn limbs(self: *const Standing, depth: Depth, pen: anytype) void {
        const drawn: Drawn = .{
            .rig = &self.rig,
            .limbs = self.now orelse return,
            .level = self.rig.level,
            .clock = self.clock,
        };
        drawn.draw(depth, pen, .{ 0, 0 });
    }
};

pub fn standing(out: *Standing, player: *const Player) void {
    out.clock = player.mode_ticks / 2;
    out.now = if (player.alien.held.set == .arms) shown_limbs(player) else null;
    if (out.now != null) still(&out.rig, player);
}

fn shown_limbs(player: *const Player) alien_limbs.Frame {
    const now = player_form_alien.shown(player);
    return now.limbs(now.at);
}

// px his feet are drawn short of where they are: a foot that stands is not carried along
fn late(player: *const Player, draw_t: f32, flip: bool) [2]f64 {
    const at = stored.stand(player_look.sprite_at(player, 1));
    const seen = stored.stand(player_look.sprite_at(player, draw_t));
    const across: f64 = at[0] - @floor(seen[0] + 0.5);
    return .{ if (flip) -across else across, at[1] - @floor(seen[1] + 0.5) };
}

const Drawn = struct {
    rig: *const AlienRig,
    limbs: alien_limbs.Frame,
    level: u2,
    // his clock, two ticks a frame
    clock: u32,
    late: [2]f64 = .{ 0, 0 },

    fn shade(self: *const Drawn, layer: *Layer, feet: [2]f32, flip: bool) void {
        var ends: [AlienRig.most][2]f64 = undefined;
        const legs = self.rig.legs[0..self.limbs.legs()];
        for (ends[0..legs.len], legs) |*end, *leg| {
            end.* = leg.now.foot;
            if (leg.planted) for (end, self.late) |*px, off| {
                px.* += off;
            };
            if (flip) end[0] = -end[0];
        }
        alien_on_ground.add_shadows(layer, feet, ends[0..legs.len]);
    }

    fn draw(self: *const Drawn, depth: Depth, pen: anytype, feet: [2]f32) void {
        var shape: AlienShape = undefined;
        shape.clear();
        if (depth != .far_arms) for (self.rig.legs[0..self.limbs.legs()]) |*leg| {
            if (leg.over != (depth == .near)) continue;
            if (leg.streaks()) {
                limb.draw_lash(&shape, &leg.past, self.level);
                put(&shape, pen, feet, null);
            }
            var own = leg.now;
            if (leg.planted) for (&own.foot, self.late) |*px, off| {
                px.* += off;
            };
            limb.draw_leg(&shape, &own, self.level, self.limbs.ground());
            put(&shape, pen, feet, null);
        };
        if (depth != .far_legs) for (self.rig.arms[0..self.limbs.arms()], 0..) |*arm, j| {
            if (arm.front != (depth == .near)) continue;
            const face = if (arm.front) self.limbs.face() else null;
            limb.draw_smear(&shape, &arm.seen, self.level);
            put(&shape, pen, feet, face);
            limb.draw_arm(&shape, &arm.now, self.level, self.clock, @intCast(j));
            put(&shape, pen, feet, face);
        };
    }

    // at the end of the arm that holds it, over that arm; behind him under all the rest
    fn add_fire(
        self: *const Drawn,
        sorted: *Sorted,
        feet: [2]f32,
        key: f32,
        flip: bool,
        coal: u2,
    ) void {
        const fire = &self.rig.fire;
        if (!fire.lit) return;
        const across = number.half_even(if (flip) -fire.at[0] else fire.at[0]);
        const down = number.half_even(fire.at[1]);
        const at = [2]f32{ feet[0] + cast(across), feet[1] + cast(down) };
        const over = self.rig.arms[fire.holder].front and !self.hides_face(fire.at, coal);
        const nudge: f32 = if (over) key_near_fire else key_far_fire;
        if (fire.flies()) {
            const strip = comet(coal, fire.goes);
            const back = (fire.goes[0] < 0) != flip;
            return add_piece(sorted, strip, .right, self.clock, at, back, key + nudge);
        }
        add_piece(sorted, held[coal - 1], .right, self.clock, at, flip, key + nudge);
    }

    // a fire before his eyes goes behind him: his face is seen whatever he holds
    fn hides_face(self: *const Drawn, end: [2]f64, coal: u2) bool {
        const face = self.limbs.face() orelse return false;
        const high: f64 = ([_]f64{ 6, 10, 16 })[coal - 1];
        const aside = @abs(end[0] - face[0]);
        return aside < 5 + high / 4 and end[1] > face[1] - 5 and end[1] - high < face[1] + 5;
    }

    // a fire at each end of the ring
    fn add_posts(
        self: *const Drawn,
        sorted: *Sorted,
        feet: [2]f32,
        key: f32,
        flip: bool,
        height: f32,
    ) void {
        for (self.rig.legs[0..self.limbs.legs()], 0..) |*leg, j| {
            const share: f32 = if (leg.over) 1 else 0.85;
            const strip = Fires.strip_of(height * share) orelse continue;
            var end = leg.end();
            if (leg.planted) for (&end, self.late) |*px, off| {
                px.* += off;
            };
            const across = number.half_even(if (flip) -end[0] else end[0]);
            const at = [2]f32{
                feet[0] + cast(across),
                feet[1] + cast(number.half_even(end[1])),
            };
            const nudge: f32 = if (leg.over) key_near_fire else key_far_posts;
            const clock = self.clock + 5 * @as(u32, @intCast(j));
            add_piece(sorted, strip, .right, clock, at, flip, key + nudge);
        }
    }
};

const held = [3]Fire.Move{ .fire6, .fire10, .fire16 };

fn cast(px: f64) f32 {
    return @floatCast(px);
}

// the picture onto the world round his feet, clean after; nothing over his face
fn put(shape: *AlienShape, pen: anytype, feet: [2]f32, face: ?[2]f64) void {
    var each = shape.drawn();
    while (each.next()) |own| {
        const x: f64 = @floatFromInt(own.x);
        const y: f64 = @floatFromInt(own.y);
        if (face) |middle| {
            const u = (x - middle[0]) / 7.6;
            const v = (y - middle[1]) / 8.4;
            if (u * u + v * v <= 1) continue;
        }
        pen.put(@as(f64, feet[0]) + x, @as(f64, feet[1]) + y, own.color);
    }
    shape.clear();
}

const Arms = alien_pack.Tables.Of(.arms);

test {
    _ = view_form_alien_mantis;
    _ = view_form_alien_lure;
    _ = view_form_alien_colony;
    _ = view_form_alien_plumb;
    _ = view_form_alien_shard;
    _ = view_form_alien_nerve;
}

test "his limbs in every frame of every move keep to their sprites" {
    const t = std.testing;
    var most: usize = 0;
    const facings = std.enums.values(form_pack.Facing);
    for (std.enums.values(Arms.Move)) |move| for (1..alien_pack.levels + 1) |worn| {
        for (facings) |facing| {
            const level: u2 = @intCast(worn);
            const strip = Arms.strip(move, level, facing);
            var rig: AlienRig = .{};
            for (0..strip.count) |at| {
                const now = alien_limbs.frame(move, level, facing, at);
                var given: AlienRig.Given = .{
                    .now = now,
                    .strip = strip.first,
                    .at = @intCast(at),
                    .level = level,
                    .flip = false,
                    .moved = .{ 0, 0 },
                    .stands = false,
                    .holder = null,
                };
                rig.step(&given);
                const drawn: Drawn = .{
                    .rig = &rig,
                    .limbs = now,
                    .level = level,
                    .clock = @intCast(at),
                };
                var buffers: Sorted.Buffers(max_runs + 1, 0) = .{};
                var sorted = buffers.sorted();
                var layer: Layer = undefined;
                for (std.enums.values(Depth)) |depth| {
                    layer.begin(.{ 0, 0 });
                    drawn.draw(depth, layer.lit_pen(), .{ 160, 120 });
                    layer.put(&sorted, 0);
                }
                try t.expect(sorted.n > 100);
                most = @max(most, sorted.n);
            }
        }
    };
    if (most > max_runs or most * 5 < max_runs * 4) {
        std.debug.print("his limbs come to {d} runs\n", .{most});
        return error.LimbSprites;
    }
}
