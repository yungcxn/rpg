//! the werewolf's change of weapon in the run: what falls off him, holes, blood, the ring's wolves

const Swap = @This();

// he changed since the last reset: only then anything here can be live
awake: bool = false,
seen: ?Seen = null,
traces: Traces = .{},
left: [left_most]Left = @splat(.{}),
next_left: u8 = 0,
pieces: [pieces_most]Shed = @splat(.{}),
next_piece: u8 = 0,
/// the night that comes and goes at his feet: to be seen, nobody is lost in it
pools: [2]Night.Blot = @splat(.{}),
next_pool: u8 = 0,
hounds: [Hound.most]Hound = @splat(.{}),

const std = @import("std");
const fresh = @import("fresh.zig");
const fixed = @import("engine:fixed.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const fight_form_wolf = @import("../../fight/form/wolf.zig");
const FightFormWolfChange = @import("../../fight/form/wolf/Change.zig");
const player_form_wolf = @import("../../player/form/wolf.zig");
const Player = @import("../../Player.zig");
const system_fx_particle = @import("../fx/particle.zig");
const Scene = @import("../Scene.zig");
const weapon_marks = @import("marks.zig");
const Night = @import("Night.zig");
const WeaponTree = @import("Tree.zig");
const WeaponRing = @import("Ring.zig");
const swap_din = @import("Swap/din.zig");
pub const Left = @import("Swap/Left.zig");
pub const Shed = @import("Swap/Shed.zig");
pub const Hound = @import("Swap/Hound.zig");

const Fx = wolf_pack.Of(.swapfx);
const Traces = weapon_marks.Of(.swapfx, 8);
/// the oldest makes room: two changes never leave more
const left_most = 3;
const pieces_most = 14;

const Seen = struct { change: FightFormWolfChange, ticks: u32 };

pub fn reset(self: *Swap) void {
    if (self.awake) fresh.put(self);
}

/// before the weapons step: the tree he leaves may still stand, his pack run round him
pub fn step(self: *Swap, scene: Scene, tree: *WeaponTree, ring: *WeaponRing) void {
    const player = scene.player;
    const runs = player.form == .wolf and player_form_wolf.changes(player);
    if (!self.awake and !runs) return;
    self.awake = true;
    self.ages(scene);
    if (!runs) {
        self.seen = null;
        for (&self.hounds) |*hound| if (hound.state != .goes) {
            hound.state = .none;
        };
        return;
    }
    const now: Seen = .{ .change = player.beast.change, .ticks = player.mode_ticks };
    const last = self.seen;
    self.seen = now;
    if (last) |seen| {
        if (std.meta.eql(seen, now)) return;
        // begun anew before it was over: the jaw that lay ready goes back into the grass
        const other = seen.change.half != now.change.half or
            seen.change.set() != now.change.set();
        if (other) self.breaks_off(player, seen);
    }
    swap_din.says(scene, now.change.half, now.change.set(), now.ticks);
    switch (now.change.half) {
        .off => self.goes(scene, now, tree, ring),
        .on => self.comes(scene, now),
    }
}

fn ages(self: *Swap, scene: Scene) void {
    self.traces.step();
    for (&self.left) |*left| left.age +|= 1;
    for (&self.pieces) |*piece| if (piece.step()) {
        // the grass closes over it
        const at = fixed.from_floats(piece.at[0..2].*);
        turf(scene, at, 2);
    };
    for (&self.pools) |*pool| pool.step();
    for (&self.hounds) |*hound| hound.step();
}

fn breaks_off(self: *Swap, player: *const Player, seen: Seen) void {
    const ends_at = seen.change.ticks_of(player.beast.held.levels) - 1;
    if (seen.change.half != .on or seen.ticks >= ends_at) return;
    for (&self.hounds) |*hound| if (hound.state == .hides) {
        hound.state = .none;
    };
    if (seen.change.to == .jaw and seen.ticks < FightFormWolfChange.jaw_worn_at) {
        self.leaves(player, .left_jaw, .jaw, Left.opened_at);
    }
}

// how each leaves him, by the ticks of its strip
fn goes(self: *Swap, scene: Scene, now: Seen, tree: *WeaponTree, ring: *WeaponRing) void {
    const player = scene.player;
    const tick = now.ticks;
    const from = now.change.from;
    const drops = tick == FightFormWolfChange.lands_at(.off, from, player.beast.held.levels);
    switch (from) {
        .claws => {
            const nth: usize = switch (tick) {
                0 => 0,
                4 => 1,
                8 => 2,
                else => return,
            };
            self.drops_claw(player, nth);
        },
        .night => if (drops) self.spills(scene, 5, 24),
        .jaw => if (drops) {
            self.leaves(player, .left_jaw, .jaw, 0);
            earth(scene, ahead(player, 14), 5);
        },
        .tree => if (drops) {
            const planted = tree.stood.state != .none;
            const at = if (planted) tree.stood.at else player.feet_middle();
            tree.breaks(player);
            for (woods, 0..) |wood, nth| self.falls(player, wood, at, .off(nth, 0.8));
            shake(scene, 3);
            scene.parts.burst(.dust, at, 2, 5, 0.9, 0.5);
        },
        .bone => if (drops) {
            self.leaves(player, .left_bone, .bone, 0);
            scene.parts.burst(.dust, ahead(player, 14), 1, 5, 0.8, 0.5);
        },
        .howl => if (drops) {
            const at = player.feet_middle();
            for (rags, 0..) |rag, nth| self.falls(player, rag, at, .off(nth, 0.9));
            self.breathes(scene, .breath_off, level_of(player, from));
        },
        .ring => if (drops) self.leaves_pack(scene, ring),
    }
}
const woods = [_]Fx.Move{ .wood0, .wood1, .wood2, .wood3, .wood4, .wood5 };
const rags = [_]Fx.Move{ .rag0, .rag1, .rag2, .rag3, .rag4 };

// how each comes, by the ticks of its strip
fn comes(self: *Swap, scene: Scene, now: Seen) void {
    const player = scene.player;
    const level = level_of(player, now.change.to);
    const more: usize = level;
    const tick = now.ticks;
    switch (now.change.to) {
        .claws => {
            if (std.mem.indexOfScalar(u32, &FightFormWolfChange.claws_at, tick) != null) {
                shake(scene, 2 + more);
                for ([_]wolf_pack.Mark{ .right_hand, .left_hand }) |hand| {
                    const spot = marked(player, hand);
                    scene.parts.burst(.blood, spot.at, 1 + spot.up, 3 + more, 0.9, 0.8);
                }
            }
            if (tick != FightFormWolfChange.claws_tried_at) return;
            const at = marked(player, .right_hand).at;
            scene.parts.burst(.spark, at, 1, 5 + 3 * more, 1.4, 0.8);
            self.traces.leave(scene, .{
                .strip = .furrow,
                .level = level,
                .at = at - ahead_by(player, 10),
                .facing = weapon_marks.facing_of(player.dir),
                .flip = player.dir == .left,
            });
        },
        .night => if (tick == 0) self.spills(scene, 8, 33),
        .jaw => switch (tick) {
            0 => self.digs(scene, .dent_jaw, level, jaw_hole),
            FightFormWolfChange.jaw_shuts_at => {
                shake(scene, 3 + 2 * more);
                scene.parts.burst(.blood, marked(player, .mouth).at, 4, 6 + 2 * more, 1.1, 0.9);
            },
            FightFormWolfChange.jaw_torn_at => {
                earth(scene, place(player, jaw_hole), 5 + 2 * more);
            },
            else => {},
        },
        .tree => {
            if (tick == 0) self.digs(scene, .dent_tree, level, tree_hole);
            const pulls = &FightFormWolfChange.tree_pulls_at;
            const nth = std.mem.indexOfScalar(u32, pulls, tick) orelse return;
            shake(scene, 2 + more + nth);
            earth(scene, place(player, tree_hole), 5 + 2 * more);
        },
        .bone => {
            if (tick == 0) self.digs(scene, .dent_bone, level, bone_hole);
            const at = place(player, bone_hole);
            const digs_at = &FightFormWolfChange.bone_digs_at;
            if (std.mem.indexOfScalar(u32, digs_at, tick) != null) earth(scene, at, 3 + more);
            if (tick != FightFormWolfChange.bone_out_at) return;
            shake(scene, 2 + 2 * more);
            earth(scene, at, 8 + 2 * more);
        },
        .howl => if (tick == FightFormWolfChange.howl_calls_at) {
            shake(scene, 3 + 2 * more);
            self.breathes(scene, .breath_on, level);
            for ([_]i32{ 14, 23, 32 }) |px| {
                turf(scene, ahead(player, px), 3 + more);
            }
        },
        .ring => switch (tick) {
            0 => self.breathes(scene, .breath_off, level),
            FightFormWolfChange.ring_eyes => for (0..Hound.count_of[level - 1]) |nth| {
                self.hounds[nth] = .hidden(player, level, nth);
            },
            else => {
                const up = FightFormWolfChange.ring_risen(tick);
                if (up == 0 or up > Hound.count_of[level - 1]) return;
                const hound = &self.hounds[up - 1];
                if (hound.state != .hides) return;
                hound.rises();
                turf(scene, fixed.from_floats(hound.at), 4);
            },
        },
    }
}

// each half goes by the weapon it is about
fn level_of(player: *const Player, set: fight_form_wolf.Set) u2 {
    return fight_form_wolf.level_of(player.beast.held.levels, set);
}

fn shake(scene: Scene, amount: usize) void {
    scene.juice.shake = @max(scene.juice.shake, @as(u8, @intCast(amount)));
}

fn ahead(player: *const Player, px: i32) @Vector(2, i32) {
    return player.feet_middle() + ahead_by(player, px);
}

fn ahead_by(player: *const Player, px: i32) @Vector(2, i32) {
    const far: @Vector(2, i32) = .{ px, @divTrunc(px * 3, 4) };
    return fixed.from_px(player.dir.way() * far);
}

fn earth(scene: Scene, at: @Vector(2, i32), count: usize) void {
    if (!scene.wetness.is_water(fixed.px(at))) scene.parts.burst(.clod, at, 1, count, 1, 1.4);
    turf(scene, at, count / 2 + 2);
}

// what grows or lies there: blades, sand, drops
fn turf(scene: Scene, at: @Vector(2, i32), count: usize) void {
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, at, 0, std.math.pi, count);
}

/// where a hand or his mouth is seen: the ground under it, px over that
const Spot = struct { at: @Vector(2, i32), up: f32 };
fn marked(player: *const Player, which: wolf_pack.Mark) Spot {
    const px = player_form_wolf.shown_changing(player).look().mark(which);
    const x: i32 = if (player_form_wolf.mirrored(player)) -@as(i32, px[0]) else px[0];
    const down = @max(0, px[1]);
    return .{
        .at = player.feet_middle() + fixed.from_px(.{ x, down }),
        .up = @floatFromInt(@as(i32, down) - px[1]),
    };
}

// px round his feet a weapon comes out of the ground, as he looks right, down and up: before his
// mouth, the tree by its crown
const jaw_hole: [3][2]i32 = .{ .{ 15, 0 }, .{ 0, 6 }, .{ 0, -8 } };
const tree_hole: [3][2]i32 = .{ .{ -12, 0 }, .{ 14, 2 }, .{ 16, 0 } };
const bone_hole: [3][2]i32 = .{ .{ 14, 1 }, .{ -5, 8 }, .{ 12, -3 } };

fn place(player: *const Player, hole: [3][2]i32) @Vector(2, i32) {
    const off = switch (player.dir) {
        .right => hole[0],
        .left => .{ -hole[0][0], hole[0][1] },
        .down => hole[1],
        .up => hole[2],
    };
    return player.feet_middle() + fixed.from_px(off);
}

fn digs(self: *Swap, scene: Scene, strip: Fx.Move, level: u2, hole: [3][2]i32) void {
    const at = place(scene.player, hole);
    self.traces.leave(scene, .{ .strip = strip, .level = level, .at = at });
    earth(scene, at, 3 + @as(usize, level));
}

fn breathes(self: *Swap, scene: Scene, strip: Fx.Move, level: u2) void {
    const player = scene.player;
    const mouth = marked(player, .mouth);
    self.traces.leave(scene, .{
        .strip = strip,
        .level = level,
        .at = mouth.at,
        .up = @intFromFloat(mouth.up),
        .facing = weapon_marks.facing_of(player.dir),
        .flip = player.dir == .left,
    });
}

fn leaves(
    self: *Swap,
    player: *const Player,
    strip: Left.Strip,
    set: fight_form_wolf.Set,
    age: u16,
) void {
    self.left[self.next_left] = .of(player, strip, level_of(player, set), age);
    self.next_left = (self.next_left + 1) % left_most;
}

fn drops_claw(self: *Swap, player: *const Player, nth: usize) void {
    const strip = ([_]Fx.Move{ .claw0, .claw1, .claw2 })[nth];
    self.falls(player, strip, player.feet_middle(), .slips);
}

// off the weapon that leaves him; a level may have fewer of them
fn falls(
    self: *Swap,
    player: *const Player,
    strip: Fx.Move,
    at: @Vector(2, i32),
    how: Shed.How,
) void {
    const level = level_of(player, player.beast.change.from);
    self.pieces[self.next_piece] = Shed.of(player, level, strip, at, how) orelse return;
    self.next_piece = (self.next_piece + 1) % pieces_most;
}

fn spills(self: *Swap, scene: Scene, round: f32, lasts: u16) void {
    const more: f32 = @floatFromInt(level_of(scene.player, .night));
    const full = round + (if (round > 6) @as(f32, 3) else 2) * more;
    const at = fixed.to_float(ahead(scene.player, 11));
    self.pools[self.next_pool] = .{ .at = at, .now = full * 0.45, .full = full, .lasts = lasts };
    self.next_pool = (self.next_pool + 1) % 2;
}

// each from where it is: out of the pack, or called up beside him a moment ago
fn leaves_pack(self: *Swap, scene: Scene, ring: *WeaponRing) void {
    const level = level_of(scene.player, .ring);
    for (self.hounds[0..Hound.count_of[level - 1]], 0..) |*hound, nth| {
        const called: ?@Vector(2, f32) = if (hound.state == .watches) hound.at else null;
        const at = ring.lets_go(nth) orelse called orelse continue;
        hound.* = .leaving(scene.player, level, nth, at);
        turf(scene, fixed.from_floats(at), 3);
    }
}

test {
    _ = @import("test_swap.zig");
}
