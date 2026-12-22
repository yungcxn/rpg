//! Batcall's full charge: his body gone into thirty bats that tear along his way and reform it

live: bool = false,
// the tick it was let go; where from, which way (the body turns round as it lands), its level
let_go: u32 = 0,
from: [2]f32 = .{ 0, 0 },
way: @FieldType(Player, "dir") = .right,
level: u8 = 1,
struck: Mobs.Set = .empty,
dummy_struck: bool = false,
// px it has dashed (a wall ends it early) and the tick it stood again, null: still out
dashed: f32 = 0,
landed: ?u32 = null,

const Rush = @This();

const fixed = @import("engine:fixed.zig");
const Bats = @import("../Bats.zig");
const Bites = @import("Bites.zig");
const Ward = @import("Ward.zig");
const Context = @import("../Context.zig");
const Knocks = @import("../Knocks.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Dummy = @import("../../../entity/Dummy.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const combat = @import("../../../fight/combat.zig");
const class = @import("../../../fight/class.zig");
const fight_hit = @import("../../fight/hit.zig");
const game_overworld = @import("../../../overworld.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");

const spec = class.spec(.bats, .charged);
/// the bats drawn in to the body, gone on this tick; the dash; ticks from its end to the spiral,
/// to the body growing back and to it whole again
pub const drawn_in = 6;
pub const dash_from: u32 = spec.windup;
const dash_end: u32 = spec.windup + spec.active;
pub const reform_after = 4;
pub const body_after = 8;
pub const whole_after = 14;
/// ticks after the landing the scar and ribbon are gone
const trace_ticks = 60;
const throw_speed = fixed.sub(3.2);
// half the colony's breadth by level, its length behind its tip, px
const half_broad = [3]i32{ 11, 14, 18 };
const tip = 8;
const tail = 16;
// the wounds' drops leave once he stands again
const drink_after = 16;
const drop_hp = 2;
// the dusk focus: from half the charge on, held till the body stands
const focus_from = 0.5;
const focus_after = 12;
const focus_up = 12;

pub fn step(self: *Rush, bats: *Bats, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const attacks = context.held == .bats and player.mode == .attack;
    if (attacks and player.move == .charge) dim(bats, scene);
    const rushing = attacks and player.move == .charged;
    // a hold lets go past the wind up: the bats still have to be drawn in
    const out = self.live and self.landed == null;
    if (rushing and !out and player.mode_ticks == dash_from) self.begin(bats, scene);
    if (!self.live) return;
    self.focus(scene);
    if (self.landed) |landed| {
        const age = scene.tick -% landed;
        if (rushing and age < whole_after) player.niche.gone = true;
        if (age == reform_after) scene.play_at(.vamp_rush_whole, player.feet_middle()[0]);
        if (age >= trace_ticks) self.live = false;
        return;
    }
    // out of the move before its end (a ledge taken): he stands where he is
    if (!rushing) return self.land(scene);
    const ticks = player.mode_ticks;
    player.niche.gone = ticks >= drawn_in;
    if (ticks <= dash_from) return;
    self.tear(bats, context);
    if (ticks < dash_end) return;
    self.land(scene);
    player.dir = player.dir.opposite();
}

// held past its half the dusk closes in on him
fn dim(bats: *const Bats, scene: Scene) void {
    const filled = bats.ward.filled(scene.player.mode_ticks);
    const strength = vampire_ink.ease_in((filled - focus_from) / (1 - focus_from));
    const feet = fixed.to_float(scene.player.feet_middle());
    if (strength > 0) {
        scene.juice.focus.hold(.dusk, .{ feet[0], feet[1] - focus_up }, @floatCast(strength));
    }
}

// let go at full by its time but short of bats (the mana ran out) it is the ward it grew
fn begin(self: *Rush, bats: *Bats, scene: Scene) void {
    const player = scene.player;
    if (bats.ward.ringed() < Ward.most) {
        player.move = .heavy;
        player.mode_ticks = player.spec().windup;
        return;
    }
    player.mode_ticks = 0;
    bats.ward.empty();
    self.* = .{
        .live = true,
        .let_go = scene.tick,
        .from = fixed.to_float(player.feet_middle()),
        .way = player.dir,
        .level = @as(u8, player.gain) + 1,
    };
    scene.play_at(.vamp_rush, player.feet_middle()[0]);
}

fn land(self: *Rush, scene: Scene) void {
    self.landed = scene.tick;
}

fn focus(self: *const Rush, scene: Scene) void {
    if (self.landed) |landed| if (scene.tick -% landed >= focus_after) return;
    const feet = fixed.to_float(scene.player.feet_middle());
    scene.juice.focus.hold(.dusk, .{ feet[0], feet[1] - focus_up }, 1);
}

// all the colony swept over this tick: every body once, thrown on and opened
fn tear(self: *Rush, bats: *Bats, context: Context) void {
    const scene = context.scene;
    const was = self.dashed;
    const feet = fixed.to_float(scene.player.feet_middle());
    self.dashed = @abs(feet[0] - self.from[0]) + @abs(feet[1] - self.from[1]);
    const damage = combat.leveled(spec.damage, @intCast(self.level - 1));
    const box = self.swept(was);
    self.shred(scene, box, damage);
    const way = self.way.way() * @as(@Vector(2, i32), @splat(fixed.one));
    const from = fixed.from_floats(self.from);
    var met = scene.mobs.meet(box, .body, &self.struck);
    while (met.next()) |i| {
        const wounds = Bites.wounds(scene, i);
        const at = Bats.target(scene.mobs, i, from, 0);
        const taken = bats.bites.land(scene, i, at, from, .{
            .damage = damage,
            .poise = spec.poise,
            .sound = .vamp_rush_tear,
            .seed = i * 9 + 5,
        });
        if (taken == 0) continue;
        if (self.struck.count() == 1) fight_hit.jar(scene, .heavy);
        bats.bites.drink(scene, i, at, wounds, drop_hp, drink_after);
        Bites.wound(scene, i);
        bats.bites.toss(scene, i);
        context.knocks.hurl(scene, i, way, throw_speed, Knocks.slam_harm(damage));
    }
}

// the ground between the dash's last place and its tip, whole px
fn swept(self: *const Rush, was: f32) [4]i32 {
    const back = Bats.beside(self.from, self.way, @max(0, was - tail), 0);
    const front = Bats.beside(self.from, self.way, self.dashed + tip, 0);
    const a = fixed.px(fixed.from_floats(.{ @min(back[0], front[0]), @min(back[1], front[1]) }));
    const b = fixed.px(fixed.from_floats(.{ @max(back[0], front[0]), @max(back[1], front[1]) }));
    const broad = half_broad[self.level - 1];
    const across: @Vector(2, i32) = switch (self.way) {
        .left, .right => .{ 0, broad },
        .up, .down => .{ broad, 0 },
    };
    const corner = a - across;
    const size = b - a + across + across;
    return .{ corner[0], corner[1], size[0], size[1] };
}

// the grass, pots and the dummy on the way
fn shred(self: *Rush, scene: Scene, box: [4]i32, damage: u16) void {
    if (!self.dummy_struck and fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) {
        self.dummy_struck = true;
        fight_hit.hit_dummy(scene, if (self.way == .left) -1 else 1, damage, .heavy);
    }
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        if (scene.progress.gone.isSet(i) or game_overworld.built.obj_kind[i] == .rock) continue;
        if (fixed.overlaps(box, fight_hit.object_box(spot))) _ = fight_hit.hit_object(scene, i);
    }
}
