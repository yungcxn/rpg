//! the flying sword: the swings it is called to, what they cut, its way home

live: bool = false,
tap: blades.Tap = .over,
// the level it was called at
level: u2 = 1,
// called with no blood to pay it: pale, it cuts half as deep
dry: bool = false,
dir: SheetStrip.Dir = .right,
// ticks into its swing; let go, or home, the ticks it has faded
k: u16 = 0,
fading: u8 = 0,
// how far off its way it was at frame `since`: called again in the air, or out of the circle
off: [2]f32 = .{ 0, 0 },
since: f32 = 0,
struck: Shots.Struck = .empty,

const Sword = @This();

const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_vampire_bloodslash = @import("../../../fight/form/vampire/bloodslash.zig");
const Player = @import("../../../Player.zig");
const Shots = @import("../../../entity/Shots.zig");
const blades = @import("../../../art/form/vampire/blades.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Forge = @import("Forge.zig");
const Bloodslash = @import("../Bloodslash.zig");

const float = vampire_ink.float;

pub const fade_ticks = 8;

/// the frame of its flight
pub fn time(self: Sword) f64 {
    return self.time_in(0);
}

fn time_in(self: Sword, ticks: u16) f64 {
    const k = float(self.k + ticks);
    return switch (self.tap) {
        .over => 5 + 0.75 * k,
        .back, .back_thrust => 16 + 0.65 * k,
    };
}

/// its way in px round `origin`, facing left drawn as if right
pub fn flight(self: Sword, origin: [2]f64) blades.Flight {
    const side: blades.Side = switch (self.dir) {
        .right, .left => .side,
        .down => .down,
        .up => .up,
    };
    return .{
        .keys = blades.keys_of(side, self.tap),
        .origin = origin,
        .off = .{ self.off[0], self.off[1] },
        .since = self.since,
    };
}

// called to a new swing from `spot`
fn from(self: *Sword, spot: [2]f64) void {
    const start = self.time();
    const way = self.flight(.{ 0, 0 }).at(start);
    self.since = @floatCast(start);
    self.off = .{ @floatCast(spot[0] - way[0]), @floatCast(spot[1] - way[1]) };
}

// a tick on its way; `let_go`: no swing holds it any more
fn fly(self: *Sword, let_go: bool) void {
    self.k += 1;
    const keys = self.flight(.{ 0, 0 }).keys;
    const nears_home = self.time_in(fade_ticks) >= keys[keys.len - 1].t;
    if (let_go or nears_home or self.fading > 0) self.fading += 1;
    if (self.fading >= fade_ticks) self.live = false;
}

// the ticks of the backhand level 3's thrust is out
const thrust_from = 15;
const thrust_to = 20;

/// his taps call it and it cuts as it passes in front of him; none under way it flies home
pub fn swinging(run: *Bloodslash, context: Context, motion: ?combat.Motion) void {
    const scene = context.scene;
    const player = scene.player;
    const sword = &run.sword;
    const swings = motion == .blood_sword or motion == .blood_sword_back;
    if (!swings) {
        if (run.forge.open) sword.live = false;
        // his move over it flies on home; another move, a roll or a blow taken lets it go
        if (sword.live) sword.fly(player.mode == .attack or sword.k < cut_over);
        return;
    }
    const ticks = player.mode_ticks;
    const free = motion == .blood_sword_back or player.move == .riposte;
    // the backhand is what its first swing was
    var dry = sword.dry;
    if (ticks == 0) {
        run.paid = 0;
        if (!free) dry = !run.pay(scene, fight_form_vampire_bloodslash.swing_stacks);
    }
    if (ticks == 0 or run.forge.open) call(run, player, motion.?) else sword.fly(false);
    sword.dry = dry;
    if (player.move == .riposte) return;

    const spec = player.spec();
    const x = player.feet_middle()[0];
    if (ticks == spec.windup - swish_lead) {
        const over = motion == .blood_sword;
        scene.play_pitched(.vamp_blade_over, x, Mixer.full, if (over) 0 else back_pitch);
    }
    if (ticks == spec.windup) sword.struck = .empty;
    if (spec.out(ticks)) {
        const reach = fight_form_vampire_bloodslash.swing_reach[sword.level - 1];
        sweep(run, scene, spec, reach, spec.damage, .cut);
    }
    if (sword.tap != .back_thrust) return;
    if (ticks == thrust_from) {
        sword.struck = .empty;
        scene.play_at(.vamp_blade_thrust, x);
    }
    if (ticks > thrust_from and ticks <= thrust_to) {
        const damage = fight_form_vampire_bloodslash.thrust_damage;
        sweep(run, scene, spec, fight_form_vampire_bloodslash.thrust_reach, damage, .thrust);
    }
}

// ticks before the cut its swish starts, and into a swing its cut is over
const swish_lead = 4;
// the backhand sings lower
const back_pitch = -24;
const cut_over = 14;

// the sword called to a swing: out of the air where it flies, out of the forge's circle, or new
fn call(run: *Bloodslash, player: *const Player, motion: combat.Motion) void {
    const was = run.sword;
    const level = Bloodslash.level_of(player);
    const back: blades.Tap = if (level == thrust_level) .back_thrust else .back;
    run.sword = .{
        .live = true,
        .tap = if (motion == .blood_sword) .over else back,
        .level = level,
        .dir = player.dir,
        .k = @intCast(player.mode_ticks),
    };
    if (run.forge.open) {
        run.sword.from(Forge.circle_spot(player.dir));
    } else if (was.live and was.dir == player.dir) {
        run.sword.from(was.flight(.{ 0, 0 }).at(was.time()));
    }
}

const thrust_level = 3;

// the sword's cut in front of him, each body once: the dummy, mobs, things that stand
fn sweep(
    run: *Bloodslash,
    scene: Scene,
    spec: combat.Spec,
    reach: i32,
    damage: u16,
    kind: Bloodslash.Mark.Kind,
) void {
    const player = scene.player;
    var reaching = spec;
    reaching.reach = reach;
    const box = player.reach_box(reaching);
    const struck = &run.sword.struck;
    const whole = combat.leveled(damage, player.gain);
    const hurt: Bloodslash.Hurt = .{
        .kind = kind,
        .damage = if (run.sword.dry) whole / fight_form_vampire_bloodslash.dry_share else whole,
        .poise = spec.poise,
        .from = player.feet_middle(),
        .sound = .vamp_blade_cut,
    };
    if (player.mode_ticks == spec.windup) Bloodslash.cut_things(scene, box);
    run.strike(scene, box, struck, hurt);
}
