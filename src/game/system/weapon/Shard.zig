//! the Shard in the run: what he learns from a foe, what he strikes with, the heavy of each shape

const Shard = @This();

// it was in his hands since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
/// the foe the scales run over
teacher: ?Teacher = null,
/// the blow that is out: it strikes each foe once
out: ?Out = null,
/// the small one his claw has
caught: ?u8 = null,
/// px it hangs over the ground there
caught_up: f32 = 0,
ball: Shell = .{},
mown: Mobs.Set = .empty,
hound: Hound = .{},
tail_blow: TailBlow = .{},
tosses: Tosses = .{},
motes: Motes = .{},
pictures: Pictures = .{},
/// how far each shape he holds in reserve has swum out of his hand, 0 to 1
schools: [fight_form_alien_shard.most - 1]f32 = @splat(0),
heavies: shard_heavies.All = .{},
pictures2: Pictures2 = .{},
pictures3: Pictures3 = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Facing = @import("form_pack").Facing;
const trig = @import("engine:trig.zig");
const fresh = @import("fresh.zig");
const foe = @import("foe.zig");
const Beat = @import("Beat.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const Plumb = @import("Plumb.zig");
const Tosses = @import("Tosses.zig");
pub const Shell = @import("Shard/Shell.zig");
pub const Hound = @import("Shard/Hound.zig");
pub const Motes = @import("Shard/Motes.zig");
pub const TailBlow = @import("Shard/TailBlow.zig");
const lessons = @import("Shard/lessons.zig");
pub const Cowboy = @import("Shard/Cowboy.zig");
const shard_heavies = @import("Shard/heavies.zig");
pub const Pictures = @import("pictures.zig").Of(.shardfx, 48);
pub const Pictures2 = @import("pictures.zig").Of(.shardfx2, 32);
pub const Pictures3 = @import("pictures.zig").Of(.shardfx3, 32);
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_alien_shard = @import("../../fight/form/alien/shard.zig");
const shapes = fight_form_alien_shard.shapes;
const fight_form_alien_plumb = @import("../../fight/form/alien/plumb.zig");
const alien_pack = @import("../../art/form/alien/pack.zig");
const player_form_alien = @import("../../player/form/alien.zig");
const fight_hit = @import("../fight/hit.zig");

pub const Teacher = struct {
    mob: u8,
    shape: fight_form_alien_shard.Shape,
    /// ticks since he began
    ticks: u16 = 0,
};
const Out = struct { move: combat.Move, nth: usize, of: u2, part: u8 };

/// px ahead of his feet a foe teaches him at, a big one farther; px to each side
const teaches = [2]i32{ 52, 68 };
const teaches_side = 15;
/// px ahead a small one is that the claw takes instead of cutting
const catches = 50;

pub fn reset(self: *Shard, context: Context) void {
    if (self.awake) fresh.put(self);
    const carried = &context.scene.player.alien.shard;
    carried.drives = null;
    carried.part = .{};
    carried.out = false;
}

pub fn height(self: *const Shard, i: usize, tick: u32) f32 {
    if (!self.awake) return 0;
    if (self.caught == @as(u8, @intCast(i))) return self.caught_up;
    inline for (shaped) |name| if (comptime has(name, "height")) {
        if (@field(self.heavies, name).height(i)) |up| return up;
    };
    return self.tosses.height(i, tick);
}

const shaped = std.meta.fieldNames(shard_heavies.All);
fn has(comptime name: []const u8, comptime call: []const u8) bool {
    return @hasDecl(@FieldType(shard_heavies.All, name), call);
}

/// the deed of parts goes on with its strip `nth`
pub fn goes_on(scene: Scene, nth: u8) void {
    const part = &scene.player.alien.shard.part;
    part.nth = nth;
    part.tick = 0;
}

/// true once for each press of heavy since the deed asks for them
pub fn is_pressed(scene: Scene) bool {
    const part = &scene.player.alien.shard.part;
    defer part.pressed = false;
    return part.pressed;
}

/// the deed of parts is over before its longest: his clock goes on to its end
pub fn closes(self: *Shard, scene: Scene, now: fight_form_alien_shard.Now) void {
    const player = scene.player;
    player.mode_ticks += now.deed.lasts -| now.since;
    player.alien.shard.part = .{};
    // none of the ticks in between is acted on
    if (self.beat.seen) |*seen| seen.ticks = player.mode_ticks - 1;
}

pub fn facing_of(player: *const Player) Facing {
    return player_form_alien.facing(player);
}

pub fn level_of(player: *const Player) u2 {
    return player.gain + 1;
}

fn now_at(player: *const Player, move: combat.Move, tick: u32) ?fight_form_alien_shard.Now {
    return fight_form_alien_shard.now(&player.alien.shard, move, tick, facing_of(player));
}

fn deed_of(player: *const Player) ?fight_form_alien_shard.Now {
    if (player.mode != .attack) return null;
    return now_at(player, player.move, player.mode_ticks);
}

/// what is out of his blows at this tick of his strip; the heavies with a file strike by themselves
pub fn blade(self: *Shard, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .shard or player.mode != .attack) return box;
    const now = deed_of(player) orelse return null;
    if (now.rests()) return null;
    const blow = now.part.blow(now.tick, player_form_alien.facing(player)) orelse {
        self.out = null;
        return null;
    };
    const by_strip = now.deed.act == .strikes or now.deed.act == .own;
    if (!by_strip or now.part.harm == 0) return null;
    const own: Out = .{
        .move = player.move,
        .nth = blow.nth,
        .of = now.nth,
        .part = player.alien.shard.part.nth,
    };
    if (self.out == null or !std.meta.eql(self.out.?, own)) {
        self.out = own;
        context.scene.swing.mobs = .empty;
        context.scene.sounds.insert(.swing);
    }
    return Plumb.box_of(reach_of(player, now), player);
}

fn reach_of(player: *const Player, now: fight_form_alien_shard.Now) fight_form_alien_plumb.Blow {
    const met = shapes.meets(
        now.part,
        level_of(player),
        player_form_alien.facing(player),
        now.tick,
    );
    return .{ .ahead = met.ahead, .back = at_his_feet, .side = met.side };
}
const at_his_feet = 6;

/// each of the row takes what its own heavy takes
pub fn bite(_: *Shard, context: Context, base: u16, _: ?usize, _: @Vector(2, i32)) Bite {
    const player = context.scene.player;
    const now = deed_of(player) orelse return .{ .damage = base };
    return .{ .damage = harm_of(player, now.part) };
}

fn harm_of(player: *const Player, deed: *const shapes.Deed) u16 {
    return fight_form_alien_shard.harm_at(deed, player.gain);
}

pub fn cut(self: *Shard, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    const scene = context.scene;
    const player = scene.player;
    const i: u8 = @intCast(blow.mob);
    self.bites_in(scene, i);
    const now = deed_of(player) orelse return;
    if (!is_grab(player, now) or self.caught != null) return;
    if (now.since >= now.deed.blows(.right)[1] or !foe.light(scene.mobs, i)) return;
    if (foe.takes(scene, i)) self.caught = i;
}

fn is_grab(player: *const Player, now: fight_form_alien_shard.Now) bool {
    const row = shapes.row(player.alien.shard.newest());
    const grabs = row.grabs orelse return false;
    return now.deed == grabs;
}

fn bites_in(self: *Shard, scene: Scene, i: u8) void {
    const at = fixed.to_float(scene.mobs.feet(i));
    const middle = fixed.to_float(scene.mobs.middle(i));
    self.pictures.show(.{
        .move = .bite,
        .level = level_of(scene.player),
        .facing = player_form_alien.facing(scene.player),
        .at = at,
        .up = at[1] - middle[1],
        .flip = scene.player.dir == .left,
    });
    self.motes.sheds(at, at[1] - middle[1], 3 + @as(usize, scene.player.gain));
}

pub fn step(self: *Shard, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .alien and context.held == .shard;
    if (!self.awake and !his) return;
    self.awake = true;
    self.pictures.step();
    self.pictures2.step();
    self.pictures3.step();
    self.motes.step(fixed.to_float(player.feet_middle()));
    _ = self.tosses.step(scene);
    const news = self.beat.step(player, his);
    if (news.ended) |_| self.ends(scene, .over);
    if (!his) return self.rests(scene);
    if (player.flinching() or player.grip != null) self.ends(scene, .struck);
    looks(scene);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(context, span.move, @intCast(tick));
    };
    inline for (shaped) |name| if (comptime has(name, "lives")) {
        @field(self.heavies, name).lives(context);
    };
    self.hound.step(scene, hound_harm + 2 * @as(u16, player.gain));
    self.tail_blow.step(scene);
    for (&self.schools, 1..) |*out, nth| {
        out.* = if (nth < player.alien.shard.count) @min(1, out.* + 0.06) else 0;
    }
}
const hound_harm = 8;

// a move is over, or he was struck in it: all that is out comes home, who hangs on it falls free
fn ends(self: *Shard, scene: Scene, how: shard_heavies.Ends) void {
    const carried = &scene.player.alien.shard;
    self.teacher = null;
    self.out = null;
    self.caught = null;
    self.mown = .empty;
    self.ball.live = false;
    self.hound.phase = .none;
    carried.drives = null;
    carried.part = .{};
    carried.out = false;
    if (how != .over) self.tail_blow.live = false;
    // one that lives on past his move says again that it is out
    inline for (shaped) |name| if (comptime has(name, "ends")) {
        @field(self.heavies, name).ends(scene, how);
    };
}

fn rests(self: *Shard, scene: Scene) void {
    self.ends(scene, .gone);
    self.schools = @splat(0);
}

// who stands before him, asked until a press has gone on into something: then it stays so
fn looks(scene: Scene) void {
    const player = scene.player;
    const carried = &player.alien.shard;
    const learning = player.mode == .attack and player.move == fight_form_alien_shard.learns;
    if (!learning) carried.teacher = nearest(scene) != null;
    if (player.mode == .attack) return;
    carried.small_near = is_small_near(scene);
}

fn is_small_near(scene: Scene) bool {
    for (0..scene.mobs.n) |i| {
        const ahead = stands_ahead(scene, i) orelse continue;
        const small = foe.light(scene.mobs, i) and !foe.slips(scene.mobs, i);
        if (small and ahead < catches * fixed.one) return true;
    }
    return false;
}

// subpixels ahead of his feet mob i stands, null: not before him
fn stands_ahead(scene: Scene, i: usize) ?i32 {
    if (!scene.mobs.alive(i)) return null;
    const off = scene.mobs.feet(i) - scene.player.feet_middle();
    const way = scene.player.dir.way();
    const ahead = off[0] * way[0] + off[1] * way[1];
    const across = off[0] * way[1] + off[1] * way[0];
    if (ahead < -at_his_feet * fixed.one or @abs(across) > teaches_side * fixed.one) return null;
    return ahead;
}

fn nearest(scene: Scene) ?Teacher {
    var found: ?Teacher = null;
    var best: i32 = std.math.maxInt(i32);
    for (0..scene.mobs.n) |i| {
        const ahead = stands_ahead(scene, i) orelse continue;
        const big = @intFromBool(!foe.light(scene.mobs, i));
        if (ahead >= best or ahead > teaches[big] * fixed.one) continue;
        const shape = lessons.shape_of(scene.mobs.kind[i]) orelse continue;
        best = ahead;
        found = .{ .mob = @intCast(i), .shape = shape };
    }
    return found;
}

fn acts(self: *Shard, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    if (move == fight_form_alien_shard.learns) return self.learns(scene, tick);
    const part = &player.alien.shard.part;
    if (now_at(player, move, tick)) |own| if (own.deed.parts.len > 0) {
        if (own.since == 0) part.* = .{} else part.tick +|= 1;
    };
    const now = now_at(player, move, tick) orelse return;
    switch (now.deed.act) {
        .own => if (!now.rests()) inline for (shaped) |name| {
            if (now.shape == @field(fight_form_alien_shard.Shape, name)) {
                @field(self.heavies, name).acts(self, context, now);
            }
        },
        .strikes => if (is_grab(player, now)) self.carries(context, now),
        .rolls => self.rolls(scene, now),
        .mows => self.mows(context, now),
    }
    const own = &player.alien.shard;
    const last = own.known.len - 1;
    if (own.count == own.known.len and tick == TailBlow.leaves_at) {
        if (is_light(move)) self.tail_blow.leaves(scene, own.known[last]);
    }
    const hunts = now.shape == .collie and fight_form_alien_shard.act_of(move) == .first;
    if (hunts and now.since == Hound.leaves_at) self.hound.leaves(scene);
}

fn is_light(move: combat.Move) bool {
    return switch (fight_form_alien_shard.act_of(move) orelse return false) {
        .first, .second, .third => true,
        .learns, .heavy, .calls, .all => false,
    };
}

// the scales climb over it row by row, then slide off as its shape; it stands still for it, be it
// big or small, and is not hurt
fn learns(self: *Shard, scene: Scene, tick: u32) void {
    const player = scene.player;
    if (tick == 0) self.teacher = nearest(scene);
    const teacher = if (self.teacher) |*own| own else return;
    teacher.ticks = @intCast(tick);
    const i = teacher.mob;
    if (tick >= fight_form_alien_shard.learn.held) {
        if (tick == fight_form_alien_shard.learn.held) {
            player.alien.shard.takes(teacher.shape, level_of(player));
            // the one that was in his hand swims out of it
            self.schools[0] = 0;
            scene.sounds.insert(.switch_item);
        }
        return;
    }
    if (!scene.mobs.alive(i)) {
        if (tick < fight_form_alien_shard.learn.covered) self.teacher = null;
        return;
    }
    if (tick > fight_form_alien_shard.learn.comes) return;
    foe.hold(scene, i, scene.mobs.middle(i), 0);
    // one that no hand stops still holds its blow back
    if (!foe.gripped(scene.mobs, i)) foe.wind(scene, i, 4);
    if (tick != fight_form_alien_shard.learn.covered) return;
    const at = fixed.to_float(scene.mobs.feet(i));
    self.pictures.show(.{ .move = .scar, .level = level_of(player), .at = at, .lies = true });
    self.motes.sheds(at, 10, 4);
    scene.juice.shake = @max(scene.juice.shake, 2);
    scene.sounds.insert(.thud);
}

// shut on a small one he heaves it over his head and throws it on ahead
fn carries(self: *Shard, context: Context, now: fight_form_alien_shard.Now) void {
    const scene = context.scene;
    const i = self.caught orelse return;
    if (!scene.mobs.alive(i)) {
        self.caught = null;
        return;
    }
    const player = scene.player;
    const facing = player_form_alien.facing(player);
    const pictures = now.deed.strip.pictures(level_of(player), facing);
    const at = alien_pack.Tables.frame_at(pictures, now.since);
    const hand = now.deed.strip.row(level_of(player), facing, at);
    const way = player.dir.way();
    if (now.since >= now.deed.blows(.right)[1]) {
        self.caught = null;
        self.tosses.fling(context, i, .{
            .way = fixed.from_px(way),
            .px = 52,
            .from = self.caught_up,
            .up = 16,
            .ticks = 24,
            .harm = harm_of(player, now.deed),
        });
        scene.sounds.insert(.swing);
        return;
    }
    // it hangs so far along the shape: from the front and behind the heave is all height
    const long = @as(f32, @floatFromInt(hand.length)) * 0.072;
    const turned = @as(f32, @floatFromInt(hand.angle)) * (std.math.pi / 180.0);
    const ahead: f32 = if (facing == .right)
        17 + @as(f32, @floatCast(trig.cos(turned))) * long
    else
        0.72 * long;
    const lifts: f32 = @floatCast(-trig.sin(turned));
    const up = @max(0, 6 + lifts * long);
    self.caught_up = if (facing == .down) 6 else up;
    const out: i32 = @intFromFloat(@round(ahead));
    const to = player.feet_middle() + fixed.from_px(way * @as(@Vector(2, i32), @splat(out)));
    const middle = scene.mobs.middle(i) - scene.mobs.feet(i);
    foe.hold(scene, i, to + middle, 4 * fixed.one);
}

fn rolls(self: *Shard, scene: Scene, now: fight_form_alien_shard.Now) void {
    const deed = now.deed;
    if (now.since < deed.waits_at or now.since >= deed.waits_at + deed.waits) {
        if (self.ball.live) self.opens(scene);
        return;
    }
    if (now.since == deed.waits_at) self.ball.begins(scene);
    if (!self.ball.live) return;
    if (!self.ball.step(scene, harm_of(scene.player, deed))) {
        // it opens early: his clock goes on to where the shell does
        scene.player.mode_ticks += deed.waits_at + deed.waits - now.since;
        return self.opens(scene);
    }
    if (self.ball.ticks % 6 == 0) self.scars(scene);
}

fn opens(self: *Shard, scene: Scene) void {
    self.ball.live = false;
    scene.player.alien.shard.drives = null;
    scene.juice.shake = @max(scene.juice.shake, 3);
}

fn scars(self: *Shard, scene: Scene) void {
    self.pictures.show(.{
        .move = .scar,
        .level = level_of(scene.player),
        .at = fixed.to_float(scene.player.feet_middle()),
        .lies = true,
    });
}

// he lies down over the blades and goes through all before him, each once
fn mows(self: *Shard, context: Context, now: fight_form_alien_shard.Now) void {
    const scene = context.scene;
    const player = scene.player;
    const deed = now.deed;
    const lands = deed.blows(player_form_alien.facing(player));
    if (now.since == lands[0]) {
        self.mown = .empty;
        scene.sounds.insert(.swing);
    }
    if (now.since < lands[0] or now.since > lands[1]) return;
    const box = Plumb.box_of(reach_of(player, now), player);
    const from = player.feet_middle();
    var each = scene.mobs.meet(box, .body, &self.mown);
    while (each.next()) |i| {
        self.mown.set(i);
        const went = fight_hit.hit_mob(scene, i, .heavy, harm_of(player, deed), 3, from, .thud);
        if (!went) continue;
        self.bites_in(scene, @intCast(i));
        self.tosses.fling(context, @intCast(i), .{
            .way = fixed.from_px(player.dir.way()),
            .px = 18,
            .up = 14,
            .ticks = 22,
        });
    }
    fight_hit.hit_objects(scene, box, .heavy);
    if (now.since % 4 != 0) return;
    const way = player.dir.way();
    const ahead = fixed.from_px(way * @as(@Vector(2, i32), @splat(24)));
    self.pictures.show(.{
        .move = .mown,
        .level = level_of(player),
        .at = fixed.to_float(from + ahead),
        .lies = true,
    });
}

test {
    _ = lessons;
    _ = @import("test_shard.zig");
}
