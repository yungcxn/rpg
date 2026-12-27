//! the lights: blade and pistol at once, whom the ball finds and the cut meets, the steps he takes

const fixed = @import("engine:fixed.zig");
const input_control = @import("../../../input/control.zig");
const fight_form_pirate_cutlass = @import("../../../fight/form/pirate/cutlass.zig");
const fight_hit = @import("../../fight/hit.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Gun = @import("../Gun.zig");
const Zone = @import("../Gun/Zone.zig");
const Cutlass = @import("../Cutlass.zig");
const BladeInHands = @import("BladeInHands.zig");
const Flip = @import("Flip.zig");
const ball_hits = @import("ball_hits.zig");

const About = fight_form_pirate_cutlass.About;
const Stroke = fight_form_pirate_cutlass.Stroke;
const harm = fight_form_pirate_cutlass.harm;

/// what the running stroke has found: its first at the shot, all struck from the cut on
pub const Press = struct {
    found: ball_hits.Lined = .{},
    struck: Gun.Struck = .{},
};

const line_px = 12;
const cut_line_px = 10;
// ticks before the cut the wind up ends and the sweep begins
const sweeps = 6;

/// a light begins: the one behind him, if the stick goes there or he has just turned to it
pub fn begins(state: *Cutlass, scene: Scene) void {
    const player = scene.player;
    state.press = .{};
    if (player.move != .light1 and player.move != .light2 and player.move != .light3) return;
    const gain = player.gain;
    const ahead: ball_hits.Aim = .of(scene);
    const far = fight_form_pirate_cutlass.throws_px[gain];
    const turned = if (state.turned_at) |at| scene.tick - at <= About.turned_for else false;
    const round: ball_hits.Aim = .{
        .feet = ahead.feet,
        .ahead = .{ -ahead.ahead[0], -ahead.ahead[1] },
    };
    if (pushes_back(scene) and ball_hits.lined(scene, round, 1, line_px, far).count > 0) {
        player.dir = player.dir.opposite();
    } else if (!turned or ball_hits.lined(scene, ahead, 1, line_px, far).count == 0) return;
    player.move = if (gain > 0) fight_form_pirate_cutlass.about else .light1;
}

// the stick against his look
fn pushes_back(scene: Scene) bool {
    const x = input_control.axis(scene.held, .empty, .left, .right);
    const y = input_control.axis(scene.held, .empty, .up, .down);
    return @reduce(.Add, scene.player.dir.way() * @Vector(2, i32){ x, y }) < 0;
}

pub fn goes(state: *Cutlass, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    strides(scene);
    const now = fight_form_pirate_cutlass.strip_tick(player.move, player.mode_ticks);
    for (fight_form_pirate_cutlass.strokes(player.move)) |stroke| {
        if (stroke.shot == now) shoots(state, scene, stroke);
        if (stroke.cut) |cut| sweep(state, scene, now, cut);
        if (now >= stroke.lands()) meets(state, context, stroke, now - stroke.lands());
    }
}

/// the px his move takes him this tick
pub fn strides(scene: Scene) void {
    const player = scene.player;
    const px = fight_form_pirate_cutlass.stride(player.move, player.mode_ticks);
    if (px == 0) return;
    const ahead = player.dir.ahead();
    const off = [2]f32{ ahead[0] * px, ahead[1] * px };
    player.move_by(fixed.from_floats(off), scene.solid);
}

fn sweep(state: *Cutlass, scene: Scene, now: u32, cut: u32) void {
    if (now + sweeps < cut or now >= cut or (cut - now) % 2 != 0) return;
    const hands = BladeInHands.of(scene.player, state, scene.tick) orelse return;
    const blade = hands.cutlass orelse hands.halfway(scene.player.gain + 1) orelse return;
    if (now + sweeps == cut) state.swept.begin(blade.level, blade.left, blade.turned);
    state.swept.goes(scene.tick, BladeInHands.way(blade));
}

/// a cut out of a hand that held nothing a strip frame ago: the blade came into it at `degrees`
pub fn sweeps_from(state: *Cutlass, scene: Scene, degrees: f64) void {
    const empty = BladeInHands.before(scene.player, state, scene.tick) orelse return;
    const hands = BladeInHands.of(scene.player, state, scene.tick) orelse return;
    const blade = hands.cutlass orelse return;
    state.swept.begin(blade.level, blade.left, blade.turned);
    var came = blade;
    came.hand = empty.hands[0];
    came.degrees = if (blade.left) 180 - degrees else degrees;
    came.long = 1;
    state.swept.goes(scene.tick, BladeInHands.way(came));
    state.swept.goes(scene.tick, BladeInHands.way(blade));
}

/// and on with the blade, a piece a strip frame until the cut is over
pub fn sweeps_on(state: *Cutlass, scene: Scene, cut: u32) void {
    const ticks = scene.player.mode_ticks;
    if (ticks > cut or (cut - ticks) % 2 != 0) return;
    const hands = BladeInHands.of(scene.player, state, scene.tick) orelse return;
    state.swept.goes(scene.tick, BladeInHands.way(hands.cutlass orelse return));
}

fn finds(scene: Scene, stroke: Stroke) ball_hits.Lined {
    const gain = scene.player.gain;
    const most: usize = switch (stroke.kind) {
        .flick => fight_form_pirate_cutlass.lined[gain],
        .third, .slash, .shot => 1,
    };
    const far = switch (stroke.kind) {
        .flick => fight_form_pirate_cutlass.reach[gain],
        .third, .slash, .shot => fight_form_pirate_cutlass.throws_px[gain],
    };
    return ball_hits.lined(scene, .of(scene), most, line_px, far);
}

fn shoots(state: *Cutlass, scene: Scene, stroke: Stroke) void {
    const player = scene.player;
    const aim: ball_hits.Aim = .of(scene);
    if (stroke.kind != .shot) {
        state.press = .{ .found = finds(scene, stroke) };
        if (player.move == fight_form_pirate_cutlass.holds) scene.vitals.spend(
            if (stroke.kind == .third)
                fight_form_pirate_cutlass.stamina.third
            else
                fight_form_pirate_cutlass.stamina.light,
        );
    }
    const takes: u8 = if (stroke.kind == .flick) 3 else 2;
    const size: f32 = switch (stroke.kind) {
        .flick => 1,
        .third, .slash => 1.15,
        .shot => 1.2,
    };
    const holds = player.move == fight_form_pirate_cutlass.holds;
    state.din.says(scene, switch (stroke.kind) {
        .flick, .slash => .cut,
        .third => if (holds) .cutfull_great else .cutfull,
        .shot => .shot,
    });
    const found = state.press.found.all();
    if (found.len > 0) {
        const last = ball_hits.spot_of(state, scene, found[found.len - 1]);
        return ball_hits.fires(state, scene, 1, .{ .to = last, .takes = takes, .size = size });
    }
    const free = aim.field(fight_form_pirate_cutlass.misses_px);
    const to = ball_hits.wall_between(scene.solid, aim.feet, free) orelse free;
    const spot: Flip.Spot = .{ .at = to, .up = 1 };
    ball_hits.fires(state, scene, 1, .{ .to = spot, .takes = takes, .size = size });
    state.leaves(scene, 2 * @as(u32, takes), .{ .what = .{ .scar = .ball }, .at = to });
}

// the first as the cut lands, the ones behind it one after the other
fn meets(state: *Cutlass, context: Context, stroke: Stroke, since: u32) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    const press = &state.press;
    if (since == 0) {
        // who came before the blade after the shot
        if (press.found.count == 0) press.found = finds(scene, stroke);
        if (stroke.cut != null) cuts_things(scene, press, gain);
    }
    const each = fight_form_pirate_cutlass.behind_wait;
    if (since % each != 0 or since / each >= press.found.count) return;
    const nth = since / each;
    const i = press.found.foes[nth];
    switch (stroke.kind) {
        .flick => flicked(state, context, i, nth == 0),
        .slash => hits(state, context, i, harm.light[gain], .{
            .way = scene.player.dir.ahead(),
            .px = 2.5,
            .lies = 36,
        }, 2, true),
        .shot => hits(state, context, i, harm.light[gain], .{
            .way = scene.player.dir.ahead(),
            .px = 6.5,
            .up = 5.4,
            .ticks = 20,
            .lies = 40,
        }, 4, false),
        .third => {
            hits(state, context, i, harm.third[gain], .{
                .way = scene.player.dir.ahead(),
                .px = 22,
                .up = 4,
                .ticks = 18,
                .lies = 42,
            }, 4, true);
            cuts_others(state, context, i);
        },
    }
}

fn flicked(state: *Cutlass, context: Context, i: usize, first: bool) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    hits(state, context, i, harm.light[gain], .{
        .way = scene.player.dir.ahead(),
        .px = if (ball_hits.wears_x(scene, i)) 11.5 else 3.5,
        .lies = if (first) 28 else 24,
    }, 2, first);
}

// who else stands before the blade of the third light
fn cuts_others(state: *Cutlass, context: Context, first: usize) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    const aim: ball_hits.Aim = .of(scene);
    const zone: Zone = .lane(aim.ahead, 0, fight_form_pirate_cutlass.cuts_px[gain], cut_line_px);
    for (0..scene.mobs.n) |i| {
        if (i == first or !scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const at = fixed.px_float(scene.mobs.feet(i));
        const off = [2]f32{ at[0] - aim.feet[0], at[1] - aim.feet[1] };
        if (!zone.meets(off, Zone.stout(scene.mobs, i))) continue;
        if (ball_hits.wall_between(scene.solid, aim.feet, at) != null) continue;
        hits(state, context, i, harm.third[gain], .{
            .way = aim.ahead,
            .px = 12,
            .up = 1,
            .ticks = 10,
            .lies = 38,
        }, 4, true);
    }
}

fn hits(
    state: *Cutlass,
    context: Context,
    i: usize,
    hp: u16,
    push: ball_hits.Push,
    stop: u8,
    cut: bool,
) void {
    const scene = context.scene;
    if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) return;
    const at = ball_hits.spot_of(state, scene, i);
    const lives = ball_hits.strikes(state, context, i, hp, 2, push);
    if (!lives and scene.mobs.alive(i)) return;
    ball_hits.stops(scene, stop);
    if (cut) {
        state.leaves(scene, 0, .{ .what = .spray, .at = at.at, .up = at.up });
        state.din.there(scene, .hit, at.at);
    }
    if (lives) ball_hits.takes_part(state, scene, i);
}

// what the blade cuts beside: bushes, pots, a rock rings once a press; the dummy
fn cuts_things(scene: Scene, press: *Press, gain: usize) void {
    const aim: ball_hits.Aim = .of(scene);
    const blade: Zone = .lane(aim.ahead, 0, fight_form_pirate_cutlass.cuts_px[gain], cut_line_px);
    fight_hit.hit_objects(scene, blade.box(aim.feet), &press.struck.rock);
    if (press.struck.dummy) return;
    const lane: Zone = .lane(aim.ahead, 0, fight_form_pirate_cutlass.reach[gain], line_px);
    press.struck.dummy = ball_hits.strikes_dummy(scene, aim, lane, harm.light[gain]);
    if (press.struck.dummy) ball_hits.stops(scene, 2);
}
