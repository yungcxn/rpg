//! the werewolf's howl in the run: bites drawn in as breath, the land it tears, who it carries off

const Howl = @This();

// his weapon since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
lifts: Lifts = .{},
lanes: [lanes_most]HowlLane = @splat(.{}),
next_lane: u8 = 0,
/// torn land, patches of pressed and frozen grass
torn: weapon_marks.Of(.howlfx, 24) = .{},
/// steam, flakes, wisps and quills off his ribs: they stay where they left him
adrift: weapon_marks.Of(.howlfx, 32) = .{},
/// rags at his mouth, blown out or drawn in, and the lines a leap leaves: they go with him
at_mouth: weapon_marks.Of(.howlfx, 6) = .{},
at_feet: weapon_marks.Of(.howlfx, 1) = .{},
/// ticks since he last let his breath go: the land listens (world/ambience.zig)
howled: u8 = Where.long_ago,
/// how many a lane threw, so no two land on one place
thrown: u8 = 0,

const std = @import("std");
const trig = @import("engine:trig.zig");
const fresh = @import("fresh.zig");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_wolf = @import("../../fight/form/wolf.zig");
const fight_form_wolf_howl = @import("../../fight/form/wolf/howl.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const Status = @import("../../entity/Status.zig");
const Player = @import("../../Player.zig");
const player_form_wolf = @import("../../player/form/wolf.zig");
const system_fx_particle = @import("../fx/particle.zig");
const fight_hit = @import("../fight/hit.zig");
const foe = @import("foe.zig");
const Scene = @import("../Scene.zig");
const Where = @import("../../world/ambience/Where.zig");
const Context = @import("Context.zig");
const Blow = @import("Blow.zig");
const Bite = @import("Bite.zig");
const Beat = @import("Beat.zig");
const Lifts = @import("Lifts.zig");
const weapon_marks = @import("marks.zig");
const howl_din = @import("Howl/din.zig");
const HowlLane = @import("Howl/Lane.zig");

const Fx = wolf_pack.Of(.howlfx);
const lanes_most = 12;

/// px before its start a lane's pictures stand: to the sides, up and down
const pictures_ahead = [2]i32{ 40, 30 };

/// subpixels a tick it carries a small foe off at by its breaths, a big one, px up, ticks in it
const carry_small = [4]i32{ fixed.sub(1.3), fixed.sub(1.9), fixed.sub(2.6), fixed.sub(3.2) };
const carry_big = [4]i32{ fixed.sub(0.4), fixed.sub(0.8), fixed.sub(1.1), fixed.sub(1.4) };
const up_px = [4]f32{ 0, 0, 8, 22 };
const up_ticks = [4]u16{ 1, 1, 20, 34 };
/// a ride throws them aside of him, back over where he came from
const ride_up = 20;
const ride_ticks = 32;
/// a toss with the whole neck
const toss_up = 20;
const toss_ticks = 32;
const toss_away = fixed.sub(1.1);

pub fn reset(self: *Howl, context: Context) void {
    if (self.awake) fresh.put(self);
    if (context.held == .howl) context.scene.player.beast.how.count = 0;
}

/// what a bite of his reaches, on its own ticks
pub fn blade(_: *Howl, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .howl or player.mode != .attack) return box;
    const blow = fight_form_wolf_howl.blow_at(
        player.move,
        player.mode_ticks,
        player.gain,
    ) orelse return null;
    return before(player, blow.reach, blow.side);
}

// px from his feet on the way he looks, `side` to each side of it: his jaws are over the ground
fn before(player: *const Player, reach: i32, side: i32) [4]i32 {
    const at = fixed.px(player.feet_middle());
    // up and down the field is seen shorter
    const deep = @divTrunc(reach * 3, 4);
    return switch (player.dir) {
        .right => .{ at[0], at[1] - side - 4, reach, 2 * side },
        .left => .{ at[0] - reach, at[1] - side - 4, reach, 2 * side },
        .down => .{ at[0] - side, at[1], 2 * side, deep },
        .up => .{ at[0] - side, at[1] - deep, 2 * side, deep },
    };
}

pub fn bite(_: *const Howl, context: Context, base: u16, _: ?usize, _: @Vector(2, i32)) Bite {
    const player = context.scene.player;
    return .{ .damage = base, .sound = howl_din.hit_id(player.move, player.gain) };
}

pub fn cut(self: *Howl, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    const scene = context.scene;
    const player = scene.player;
    const i = blow.mob;
    const way = player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
    // he strikes from over them: the blow drives them the way he looks, never under him
    scene.mobs.aim[i] = fixed.scale(way, fixed.len(scene.mobs.aim[i]));
    if (!fight_form_wolf_howl.tosses(player.move, player.gain)) return;
    if (!scene.mobs.alive(i) or scene.mobs.row(i).heft != .small) return;
    self.lifts.up(i, scene.tick, toss_up, toss_ticks);
    context.knocks.hurl(scene, i, way, toss_away, 0);
}

pub fn step(self: *Howl, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .wolf and context.held == .howl;
    if (!self.awake and !his) return;
    self.awake = true;
    const how = &player.beast.how;
    if (his) how.count = @min(how.count, fight_form_wolf_howl.most[player.gain]);
    const breaths = how.count;
    self.torn.step();
    self.adrift.step();
    self.at_mouth.step();
    self.at_feet.step();
    self.howled +|= 1;
    const news = self.beat.step(player, his);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.act(context, span.move, @intCast(tick));
    };
    self.run(context);
    if (his) self.breathes_out(scene, breaths);
}

fn act(self: *Howl, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const gain: usize = player.gain;
    const how = player.beast.how;
    const breath_in = fight_form_wolf_howl.stands(move, how, player.landed, tick, gain);
    switch (fight_form_wolf_howl.act_of(move) orelse return) {
        .first, .second, .third, .full, .over => {
            if (tick == howl_din.swings_at) howl_din.say(scene, "swing");
            const drawn = !fight_form_wolf_howl.rides(move, gain) and breath_in != null;
            // his chest was not full: there is one breath more in it now
            if (drawn and how.from < fight_form_wolf_howl.most[gain]) self.drinks(scene, .drink);
            if (drawn and how.from < fight_form_wolf_howl.most[gain])
                howl_din.breathes(scene, how.from + 1);
        },
        .growls => {
            const every = howl_din.growl_ticks;
            if (tick % every == 0) howl_din.growls(scene, tick / every);
            self.pushes(scene);
        },
        .hushes => if (tick == 0) howl_din.say(scene, "hushes"),
        .barks, .blasts => if (tick == 0) howl_din.say(scene, "rears"),
        .fills => if (fight_form_wolf_howl.draws_at(how, tick, gain)) |breath| {
            howl_din.breathes(scene, breath);
            self.drinks(scene, .drink_far);
        },
        .howl1, .howl2, .howl3 => {
            const howled = fight_form_wolf_howl.howled(move).?;
            const span = fight_form_wolf_howl.howl_span(howled, gain);
            if (fight_form_wolf_howl.begins(howled, tick, gain)) |nth| howl_din.wails(scene, nth);
            if (tick >= span[0] and tick < span[1]) self.shoves(scene, tick - span[0]);
        },
    }
    if (fight_form_wolf_howl.off_at(move, how, tick, gain)) |off| self.sets_off(scene, off);
}

fn sets_off(self: *Howl, scene: Scene, off: fight_form_wolf_howl.Off) void {
    const player = scene.player;
    const feet = player.feet_middle();
    const leans = off.kind == .howl or fight_form_wolf_howl.howled(player.move) != null;
    const lean: i3 = if (leans) player.beast.how.lean else 0;
    howl_din.lets_go(scene, off);
    self.tears(scene, off, player.dir, lean);
    switch (off.kind) {
        .growl => return,
        .bark => shake(scene, 3),
        .blast => {
            shake(scene, 5 + 3 * @as(u8, off.breaths));
            if (off.breaths > 1) self.kicks_up(scene);
        },
        .howl => shake(scene, 3),
        .ride => {
            shake(scene, 6);
            self.at_feet.leave(scene, .{
                .strip = .streaks,
                .facing = facing_of(player),
                .flip = player.dir == .left,
                .at = feet,
                .up = 0,
            });
            self.kicks_up(scene);
        },
        .ribs => unreachable,
    }
    // the bang quiets the animals round about
    scene.hush.start(feet);
    if (off.kind != .bark) self.howled = 0;
    self.blows_out(scene, off, lean);
    if (player.gain < 2) return;
    self.adrift.leave(scene, .{
        .strip = if (off.kind == .howl) .pipes_few else .pipes,
        .facing = facing_of(player),
        .flip = player.dir == .left,
        .at = feet,
        .up = 0,
    });
    const whole = off.kind == .blast and off.breaths == 3;
    // his broken ribs howl behind him with all he has, not with the bark after a long howl
    if (whole and fight_form_wolf_howl.howled(player.move) == null) {
        self.tears(scene, .{ .kind = .ribs, .breaths = 3 }, opposite(player.dir), 0);
    }
}

fn opposite(dir: anytype) @TypeOf(dir) {
    return switch (dir) {
        .right => .left,
        .left => .right,
        .up => .down,
        .down => .up,
    };
}

fn facing_of(player: *const Player) wolf_pack.Facing {
    return switch (player.dir) {
        .down => .down,
        .up => .up,
        .left, .right => .right,
    };
}

fn shake(scene: Scene, amount: u8) void {
    scene.juice.shake = @max(scene.juice.shake, amount);
}

// dust behind his feet as he braces
fn kicks_up(_: *Howl, scene: Scene) void {
    const player = scene.player;
    const back = player.dir.way() * @as(@Vector(2, i32), .{ -8, -6 });
    const at = player.feet_middle() + fixed.from_px(back);
    const way: [2]f32 = player.dir.ahead();
    const behind: f32 = @floatCast(trig.atan2(-way[1], -way[0]));
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, at, behind, 0.7, 5);
}

// a strip drawn for the way it leans: to a side one each, up and down mirrored
const Leaned = struct { strip: Fx.Move, flip: bool };
fn leaned(comptime name: []const u8, facing: wolf_pack.Facing, lean: i3, left: bool) Leaned {
    const strips = [5]Fx.Move{
        @field(Fx.Move, name ++ "_farleft"),  @field(Fx.Move, name ++ "_left"),
        @field(Fx.Move, name),                @field(Fx.Move, name ++ "_right"),
        @field(Fx.Move, name ++ "_farright"),
    };
    const sideways = facing == .right;
    const at: i32 = if (sideways) lean else @intCast(@abs(lean));
    return .{
        .strip = strips[@intCast(at + 2)],
        .flip = if (sideways) left else lean < 0,
    };
}

// a lane sets off, and the land it tears with it
fn tears(
    self: *Howl,
    scene: Scene,
    off: fight_form_wolf_howl.Off,
    dir: @FieldType(Player, "dir"),
    lean: i3,
) void {
    const player = scene.player;
    const lane = HowlLane.from(off, player.gain, player.feet_middle(), dir, lean);
    self.lanes[self.next_lane] = lane;
    self.next_lane = (self.next_lane + 1) % lanes_most;
    const facing: wolf_pack.Facing = switch (dir) {
        .down => .down,
        .up => .up,
        .left, .right => .right,
    };
    const left = dir == .left;
    const plain: Leaned = .{ .flip = left, .strip = switch (off.kind) {
        .growl => if (self.next_lane & 1 == 0) .growl_a else .growl_b,
        .bark => .bark,
        .blast => ([_]Fx.Move{ .bark, .blast1, .blast2, .blast3 })[off.breaths],
        .ribs => .ribs,
        .howl => if (self.next_lane & 1 == 0) .howl else .howl_b,
        .ride => .ride,
    } };
    const drawn = if (off.kind == .howl and lean != 0)
        leaned("howl", facing, lean, left)
    else
        plain;
    const at = fixed.from_floats(lane.at) + fixed.from_px(dir.way() * pictures_ahead);
    self.torn.leave(scene, .{
        .strip = drawn.strip,
        .facing = facing,
        .flip = drawn.flip,
        .at = at,
    });
}

// the rags his breath is torn to between his jaws and the grass
fn blows_out(self: *Howl, scene: Scene, off: fight_form_wolf_howl.Off, lean: i3) void {
    const player = scene.player;
    const facing = facing_of(player);
    const left = player.dir == .left;
    const plain: Fx.Move = switch (off.kind) {
        .bark => .maw0,
        .blast => ([_]Fx.Move{ .maw0, .maw1, .maw2, .maw3 })[off.breaths],
        .ride => .maw1,
        .growl, .ribs, .howl => .maw,
    };
    const drawn: Leaned = if (off.kind == .howl)
        leaned("maw", facing, lean, left)
    else
        .{ .strip = plain, .flip = left };
    self.at_mouth.leave(scene, .{
        .strip = drawn.strip,
        .facing = facing,
        .flip = drawn.flip,
        .at = player.feet_middle(),
        .up = 0,
    });
}

// breath drawn in, out of who was bitten or out of the air before him
fn drinks(self: *Howl, scene: Scene, strip: Fx.Move) void {
    const player = scene.player;
    self.at_mouth.leave(scene, .{
        .strip = strip,
        .facing = facing_of(player),
        .flip = player.dir == .left,
        .at = player.feet_middle(),
        .up = 0,
    });
}

fn run(self: *Howl, context: Context) void {
    for (&self.lanes) |*lane| {
        if (!lane.live) continue;
        if (lane.age == 0) self.thrown = 0;
        self.meets(context, lane);
        lane.step();
    }
}

fn meets(self: *Howl, context: Context, lane: *HowlLane) void {
    switch (lane.off.kind) {
        .growl, .howl => return,
        .bark, .blast, .ribs, .ride => {},
    }
    const scene = context.scene;
    fight_hit.hit_objects_where(scene, .flown, @as(*const HowlLane, lane), HowlLane.over);
    for (0..scene.mobs.n) |i| {
        if (lane.met.isSet(i) or !scene.mobs.alive(i)) continue;
        if (!lane.over(ground(scene, i))) continue;
        lane.met.set(i);
        self.carries_off(context, lane, i);
    }
}

fn ground(scene: Scene, i: usize) [2]f32 {
    return fixed.to_float(.{ scene.mobs.middle(i)[0], scene.mobs.foot_y(i) });
}

// one breath shoves, two trip, three throw, and each it meets is stiff with fear after
fn carries_off(self: *Howl, context: Context, lane: *const HowlLane, i: usize) void {
    const scene = context.scene;
    const off = lane.off;
    const breaths: usize = off.breaths;
    const small = scene.mobs.row(i).heft == .small;
    // it goes on when he has another weapon already
    const own = fight_form_wolf.level_of(scene.player.beast.held.levels, .howl);
    const harm = fight_form_wolf_howl.harm_of(off, own - 1);
    if (harm > 0) {
        const from = fixed.from_floats(lane.at);
        const poise: u8 = @intCast(1 + breaths);
        _ = fight_hit.hit_mob(scene, i, .flown, harm, poise, from, null);
        if (!scene.mobs.alive(i)) return;
    }
    const nth = self.thrown;
    self.thrown +%= 1;
    const aside = ([4]f32{ -0.2, 0.2, 0, -0.1 })[nth & 3];
    if (off.kind == .ride) {
        if (!small) {
            self.plates(scene, i, 2);
            _ = context.knocks.hurl(scene, i, lane.carries(0), carry_big[2], 0);
            return;
        }
        const back = lane.carries(if (nth & 1 == 0) -1.4 else 1.4);
        self.lifts.up(i, scene.tick, ride_up, ride_ticks);
        context.knocks.hurl(scene, i, back, carry_small[1], harm / 2);
        return;
    }
    if (small) {
        const more = fixed.sub(0.25) * @as(i32, nth & 3);
        if (breaths > 1) self.lifts.up(i, scene.tick, up_px[breaths], up_ticks[breaths]);
        const speed = carry_small[breaths] + more;
        context.knocks.hurl(scene, i, lane.carries(aside), speed, harm / 2);
    } else {
        context.knocks.hurl(scene, i, lane.carries(0), carry_big[breaths], 0);
        if (breaths > 0) self.plates(scene, i, breaths);
    }
    if (breaths == 0) return;
    const most = Status.max_for(scene.mobs.kind[i], .fearshock);
    scene.statuses.shock(.mob(i), most, breaths);
}

// what is loose on a big one falls off it
fn plates(_: *Howl, scene: Scene, i: usize, count: usize) void {
    if (scene.mobs.row(i).bleeds == .blood) return;
    const foot = scene.mobs.foot_y(i);
    const at: @Vector(2, i32) = .{ scene.mobs.middle(i)[0], foot + fixed.one };
    const up: f32 = fixed.float_of(foot - scene.mobs.middle(i)[1]);
    scene.parts.burst(.scrap, at, up, 2 + 2 * count, 1.1, 1.4);
    scene.parts.burst(.spark, at, up, 3, 1.2, 1.2);
}

// the growl: who stands before him gives ground and does nothing else
fn pushes(_: *Howl, scene: Scene) void {
    const player = scene.player;
    const gain: usize = player.gain;
    const box = before(
        player,
        fight_form_wolf_howl.growl_reach(gain),
        fight_form_wolf_howl.growl_side,
    );
    const pace = fight_form_wolf_howl.growl_push[gain];
    const away = fixed.from_px(player.dir.way() * @as(@Vector(2, i32), @splat(16)));
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const at = fixed.px(fixed.from_floats(ground(scene, i)));
        if (at[0] < box[0] or at[0] >= box[0] + box[2]) continue;
        if (at[1] < box[1] or at[1] >= box[1] + box[3]) continue;
        const small = scene.mobs.row(i).heft == .small;
        const big: i32 = @intFromFloat(fight_form_wolf_howl.growl_big *
            @as(f32, @floatFromInt(pace)));
        foe.hold(scene, i, scene.mobs.middle(i) + away, if (small) pace else big);
        if (scene.tick % 18 == 0) scene.parts.burst(.dust, .{
            scene.mobs.middle(i)[0],
            scene.mobs.foot_y(i),
        }, 1, 2, 0.4, 0.2);
    }
}

// the long howl leans on all before it, far off less, and presses them together on its line
fn shoves(self: *Howl, scene: Scene, tick: u32) void {
    const player = scene.player;
    const gain: usize = player.gain;
    const lane = HowlLane.from(
        .{ .kind = .howl },
        gain,
        player.feet_middle(),
        player.dir,
        player.beast.how.lean,
    );
    const whole = fight_form_wolf_howl.howl_shoves(gain);
    const half = comptime @tan(std.math.degreesToRadians(@as(f32, fight_form_wolf_howl.howl_half)));
    const come = @as(f32, @floatFromInt(tick)) * lane.shape.pace;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const far, const across = lane.along(ground(scene, i));
        if (far < -4 or far > @min(come, lane.shape.far) or
            @abs(across) > lane.shape.foot + far * half) continue;
        const small = scene.mobs.row(i).heft == .small;
        const full = if (small)
            fight_form_wolf_howl.howl_push
        else
            fight_form_wolf_howl.howl_push_big;
        const pace = if (far < whole) full else @divTrunc(full, 8);
        const to = lane.carries(-std.math.clamp(across / 40, -0.4, 0.4));
        foe.hold(scene, i, scene.mobs.middle(i) + to * @as(@Vector(2, i32), @splat(16)), pace);
        if (!small and tick % 24 == 12) self.plates(scene, i, 1);
    }
}

// at rest a breath of steam comes in puffs, then none: a longer one the fuller he is
const steam_every = 13;
const cycle_ticks = 96;
const steam_from = 8;
const steam_until = [4]u32{ 34, 40, 52, 64 };

// what comes off him while he only stands or goes: more of it the fuller he is
fn breathes_out(self: *Howl, scene: Scene, breaths: u2) void {
    const player = scene.player;
    if (player.mode == .attack) return;
    const tick = scene.tick;
    const phase = tick % cycle_ticks;
    const moves = player.mode == .walk or player.mode == .run;
    const out = moves or (phase > steam_from and phase < steam_until[breaths]);
    const mouth = mark_of(player, .mouth);
    // no two puffs alike: end to end they would be a stick out of his nose
    const puff = Rng.hash(tick, 3) % 6;
    if (out and player.dir != .up and tick % steam_every == 0) self.adrift.leave(scene, .{
        .strip = ([_]Fx.Move{ .steam0, .steam1, .steam2, .steam3 })[breaths -| (puff & 1)],
        .facing = facing_of(player),
        .flip = player.dir == .left,
        .at = player.feet_middle() + fixed.from_px(.{ mouth[0], 0 }),
        .up = @as(i32, @intCast(puff >> 1)) - mouth[1],
    });
    const feet = player.feet_middle();
    switch (player.gain) {
        0 => {},
        1 => {
            if (tick % 18 == 0) self.drifts(scene, .flake, .{ spread(tick, 9), 1 }, 14, 26);
            if (tick % 26 == 0) self.torn.leave(scene, .{
                .strip = ([_]Fx.Move{ .rime0, .rime1, .rime2 })[Rng.hash(tick, 5) % 3],
                .at = feet + fixed.from_px(.{ spread(tick + 1, 10), spread(tick + 2, 4) }),
            });
        },
        2 => {
            if (tick % 6 == 0) self.wisps(scene, breaths);
            if (moves) return;
            if (tick % 20 == 0) self.drifts(scene, .mote, .{ spread(tick, 15), 1 }, 0, 4);
            if (phase == 24) self.torn.lie(scene, .laid, feet, player.dir);
        },
        3 => unreachable,
    }
}

// px to either side, up to `far`
fn spread(tick: u32, far: u32) i32 {
    return @as(i32, @intCast(Rng.hash(tick, 7) % (2 * far + 1))) - @as(i32, @intCast(far));
}

fn drifts(
    self: *Howl,
    scene: Scene,
    strip: Fx.Move,
    off: @Vector(2, i32),
    low: u32,
    high: u32,
) void {
    self.adrift.leave(scene, .{
        .strip = strip,
        .flip = scene.tick & 32 == 0,
        .at = scene.player.feet_middle() + fixed.from_px(off),
        .up = @intCast(low + Rng.hash(scene.tick, 9) % (high - low + 1)),
    });
}

// px from his feet, as he is seen: his breath and the dusk off him hurt nobody
fn mark_of(player: *const Player, which: wolf_pack.Mark) [2]i32 {
    const at = player_form_wolf.shown(player).look().mark(which);
    return .{ if (player.dir == .left) -@as(i32, at[0]) else at[0], at[1] };
}

// a lick of dusk off one of the ribs that broke through, between nape and tail
fn wisps(self: *Howl, scene: Scene, breaths: u2) void {
    const player = scene.player;
    const nape = mark_of(player, .nape);
    const tail = mark_of(player, .tail);
    const nth = scene.tick / 6 % 4;
    const share: i32 = @intCast(1 + nth);
    const x = nape[0] + @divTrunc((tail[0] - nape[0]) * share, 6);
    const y = nape[1] + @divTrunc((tail[1] - nape[1]) * share, 6);
    self.adrift.leave(scene, .{
        .strip = ([_]Fx.Move{ .wisp0, .wisp1, .wisp2, .wisp3 })[nth],
        .at = player.feet_middle() + fixed.from_px(.{ x, 0 }),
        // the tips of his ribs stand over his back, the higher the fuller he is
        .up = 11 + 4 * @as(i32, breaths) - y,
    });
}

test {
    _ = HowlLane;
    _ = @import("test_howl.zig");
}
