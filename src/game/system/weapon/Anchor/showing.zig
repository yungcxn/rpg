//! what the drawing reads: how the anchor lies on the screen, its chain, its smear, its furrow

const std = @import("std");
const trig = @import("engine:trig.zig");
const ease = @import("engine:ease.zig");
const fight_form_pirate_anchor = @import("../../../fight/form/pirate/anchor.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const Anchor = @import("../Anchor.zig");
const Frame = @import("Frame.zig");
const Whereabouts = @import("Whereabouts.zig");
const leads = @import("leads.zig");
const chain = @import("../../../art/form/pirate/anchor/chain.zig");
const Turf = @import("../../../art/form/pirate/anchor/Turf.zig");
const forged = @import("../../../art/form/pirate/anchor/forged.zig");
const Turn = @import("../../../art/form/pirate/anchor/forged/Turn.zig");

const Swing = fight_form_pirate_anchor.Swing;
const Haul = fight_form_pirate_anchor.Haul;
const Over = fight_form_pirate_anchor.Over;
const Home = fight_form_pirate_anchor.Home;
const Sink = fight_form_pirate_anchor.Sink;
const Spring = fight_form_pirate_anchor.Spring;
const done = fight_form_pirate_anchor.done;

// from one way of showing it into the next
const slips_ticks = 14;
// never seen from its end, it would be a cross
const shortest = 0.3;
const furrows = [fight_form_pirate_anchor.levels]f32{ 1.2, 2, 2.9 };
const under_wide = [3]f32{ 2.3, 3, 4 };
// of chain at rest
const short_px = [fight_form_pirate_anchor.levels]f64{ 8, 10, 13 };

/// before the anchor goes: his hand is where the chain is held
pub fn takes_hand(anchor: *Anchor, player: *const Player, frame: Frame) void {
    const fist = player_form_pirate.fist(player_form_pirate.shown(player));
    // lower on the screen than his feet it is nearer to us, not in the ground
    anchor.fist_at = .{ frame.feet[0] + fist[0], frame.feet[1] + 0.5 + @max(0, fist[1]) };
    anchor.fist_up = @max(0, -fist[1]);
}

/// a tick of it; what goes by strip frames on every second one
pub fn step(anchor: *Anchor, scene: Scene, frame: Frame) void {
    const player = scene.player;
    const gain = player.gain;
    lays(anchor, player, frame);
    player.niche.anchor.home = if (anchor.phase == .home) @intCast(anchor.age) else null;

    const beat = if (player.mode == .attack) player.mode_ticks else scene.tick;
    if (beat % 2 != 0) return;
    chains(anchor, frame, gain);
    if (anchor.iron.smears) remembers(anchor) else anchor.iron.pasts = 0;
    tears(anchor, scene, frame, gain);
    sheds(anchor, scene, gain + 1);
}

// rust, drops, pale lights, its puddle, the spray before the hump
fn sheds(anchor: *Anchor, scene: Scene, level: u2) void {
    const iron = &anchor.iron;
    const t = scene.tick / 2;
    const up: f64 = iron.up;
    const lies: forged.Anchor = .{
        .level = level,
        .at = .{ iron.at[0], iron.at[1] },
        .up = up,
        .turn = iron.turn,
        .left = iron.left,
        .sinks = !iron.marked,
    };
    const shed = &anchor.shed;
    if (!anchor.sheds) shed.begin(forged.crown(lies));
    anchor.sheds = true;
    if (iron.where != .under) return shed.step(lies, .{
        .held = iron.where == .hand,
        .ploughs = iron.ploughs,
    }, t, 0);
    const dive = if (anchor.dive) |*one| one else return;
    shed.swim(.{
        .level = level,
        .stage = dive.stage,
        .at = .{ iron.at[0], iron.at[1] },
        .way = .{ dive.way[0], dive.way[1] },
        .hump = dive.hump,
        .swell = dive.swell,
        .t = t,
    }, t, 0);
}

fn lays(anchor: *Anchor, player: *const Player, frame: Frame) void {
    const iron = &anchor.iron;
    iron.where = switch (anchor.phase) {
        .back => .back,
        .swings, .slung, .sinks => .hand,
        .hauled, .flung, .falls, .lies, .home, .stands => .out,
        .towed => .towed,
        .under, .spring, .flat => .under,
        .risen => .risen,
    };
    iron.ploughs = ploughs(anchor, player);
    iron.smears = smears(anchor, player);
    if (anchor.phase == .lies and anchor.shown.phase == .lies) {
        // dragged after him it is seen where it goes
        if (!iron.marked) {
            iron.at = anchor.ground;
            iron.up = anchor.high;
        }
        return;
    }

    const marked = frame.upright() and switch (anchor.phase) {
        .swings, .hauled, .flung, .sinks, .slung, .risen, .home => true,
        .lies => iron.marked,
        .back, .falls, .stands, .towed, .under, .spring, .flat => false,
    };
    var at = anchor.ground;
    var up = anchor.high;
    iron.left = frame.dir == .left;
    iron.turn = .{ .yaw = if (iron.left) 180 - anchor.yaw else anchor.yaw, .pitch = anchor.pitch };
    iron.behind = behind(anchor, player, frame);
    if (anchor.phase == .towed) iron.turn.roll = 90 * leads.on_its_back(anchor);
    if (marked) {
        const mark = marks(anchor, player, frame);
        at = mark.at;
        up = 0;
        iron.turn = mark.turn;
        iron.behind = mark.behind;
    }
    const goes_under = iron.where == .under;
    if (goes_under) up = 0;
    const screen = [2]f32{ at[0], at[1] - up };
    const last = &anchor.shown;
    if (last.phase != anchor.phase or last.marked != marked) {
        const same = !last.marked and !marked;
        last.slip = if (goes_under or same) .{ 0, 0 } else .{
            last.screen[0] - screen[0],
            last.screen[1] - screen[1],
        };
        last.spin = if (last.marked and iron.where == .back) broadside(iron.turn.yaw) else 0;
        last.since = 0;
    }
    const left = 1 - ease.smoothstep(done(last.since, 0, slips_ticks));
    iron.turn.yaw += last.spin * left;
    if (anchor.phase == .stands) iron.turn.roll = last.roll * left else last.roll = iron.turn.roll;
    last.since +|= 1;
    iron.at = .{ at[0] + last.slip[0] * left, at[1] + last.slip[1] * left };
    iron.up = up;
    iron.marked = marked;
    last.screen = .{ iron.at[0], iron.at[1] - iron.up };
    last.phase = anchor.phase;
    last.marked = marked;
}

// the bodies' marks show both its arms: so many degrees it hangs turned from there
fn broadside(yaw: f64) f32 {
    const turned: f32 = @floatCast(yaw);
    return 180 * @round(turned * (1.0 / 180.0)) - turned;
}

const Mark = struct { at: [2]f32, turn: Turn, behind: bool };

// up and down the field the bodies' own marks say how it looks, never its end alone
fn marks(anchor: *const Anchor, player: *const Player, frame: Frame) Mark {
    const attacks = player.mode == .attack;
    const whirls = attacks and player.move == fight_form_pirate_anchor.whirls;
    const homes = anchor.phase == .home;
    const one = if (homes)
        player_form_pirate.posed_to(player, .home, anchor.age, frame.dir)
    else
        player_form_pirate.shown(player);
    const fist = if (homes)
        placed(frame, player_form_pirate.fist(one))
    else
        [2]f32{ anchor.fist_at[0], anchor.fist_at[1] - 0.5 - anchor.fist_up };
    const true_at = [2]f32{ anchor.ground[0], anchor.ground[1] - anchor.high };
    const looks = if (whirls) by_yaw(anchor) else by_marks(player, one, was: {
        if (homes and anchor.age > 0)
            break :was player_form_pirate.posed_to(player, .home, anchor.age - 1, frame.dir);
        const second = attacks and player.mode_ticks > 0;
        break :was if (second) player_form_pirate.fighting(player, player.mode_ticks - 1) else one;
    });
    const way = pointed(looks.degrees, looks.long);
    const short: f32 = @floatCast(2 * chain.gaps[player.gain] + leads.ring_px);
    const swung = anchor.phase == .swings or anchor.phase == .hauled or anchor.phase == .flung;
    var far = if (swung) reach(anchor, player, frame) else short;
    if (anchor.phase == .slung) far = 1;
    const held = [2]f32{ fist[0] + way[0] * far, fist[1] + way[1] * far };
    // it leaves his hand for its own place: into the ground, out of it, behind him
    const ticks = player.mode_ticks;
    var own: f32 = if (anchor.phase == .risen) 1 else 0;
    if (anchor.phase == .sinks and ticks >= Sink.lifted)
        own = done(ticks, Sink.lifted, Sink.ticks);
    if (homes and anchor.age >= Home.lands) own = done(anchor.age, Home.lands, Home.ticks);
    return .{
        .at = leads.mixed(held, true_at, own),
        .turn = .seen(looks.degrees, looks.long),
        .behind = looks.behind,
    };
}

fn placed(frame: Frame, off: [2]f32) [2]f32 {
    return .{ frame.feet[0] + off[0], frame.feet[1] + off[1] };
}

// px from his fist to its ring as it truly swings
fn reach(anchor: *const Anchor, player: *const Player, frame: Frame) f32 {
    const fist = leads.hand(player);
    const own = frame.own(anchor.ground);
    const x = own[0] - fist.ahead;
    const z = anchor.high - fist.up;
    return @max(1, @sqrt(x * x + own[1] * own[1] + z * z));
}

const Looks = struct { degrees: f64, long: f64, behind: bool };

fn by_marks(
    player: *const Player,
    one: player_form_pirate.Shown,
    was: player_form_pirate.Shown,
) Looks {
    const none: player_form_pirate.Grip = .{
        .fist = .{ 0, 0 },
        .degrees = if (one.dir == .up) -66 else 90,
        .long = 0.6,
        .behind = one.dir == .up,
    };
    const now = player_form_pirate.gripped(player, one) orelse none;
    // half way there on the first of a body's two ticks
    const last = player_form_pirate.gripped(player, was) orelse now;
    const turned = leads.round(@floatCast(now.degrees - last.degrees));
    return .{
        .degrees = now.degrees - turned / 2,
        .long = (now.long + last.long) / 2,
        .behind = now.behind,
    };
}

// the whirl by its true turn: six bodies are too few for its way
fn by_yaw(anchor: *const Anchor) Looks {
    const way = leads.along(anchor.yaw, anchor.pitch);
    const x: f64 = way[0];
    const y: f64 = way[1] * Frame.flat - way[2];
    return .{
        .degrees = std.math.radiansToDegrees(trig.atan2(y, x)),
        .long = std.math.clamp(trig.hypot(x, y), shortest, 1),
        .behind = way[1] < 0,
    };
}

fn behind(anchor: *const Anchor, player: *const Player, frame: Frame) bool {
    const over_him = anchor.phase == .swings or anchor.phase == .home;
    // over his hat it is behind it, as his body says
    if (over_him) if (player_form_pirate.grip(player)) |held| return held.behind;
    return anchor.ground[1] < frame.feet[1] - 0.5;
}

fn ploughs(anchor: *const Anchor, player: *const Player) bool {
    if (anchor.phase == .hauled) return player.mode_ticks >= Haul.from;
    return anchor.phase == .towed or anchor.phase == .flung;
}

fn smears(anchor: *const Anchor, player: *const Player) bool {
    const ticks = player.mode_ticks;
    const deep = player.gain > 0;
    return switch (anchor.phase) {
        .swings => switch (fight_form_pirate_anchor.deeds.get(player.move)) {
            .whirl => true,
            .over => ticks >= Over.falls or (deep and ticks >= 12),
            .none, .swing, .haul, .end, .drive, .spring, .torn => ticks >= Swing.flies and
                ticks < Swing.reaches,
        },
        .flung => player.gain > 0 and ticks < 6,
        .home => anchor.age >= 5 and anchor.age < Home.lands,
        .sinks => deep and ticks >= Sink.lifted,
        .risen => anchor.age < Spring.ticks,
        .back, .hauled, .falls, .lies, .stands, .towed, .slung, .under, .spring, .flat => false,
    };
}

fn remembers(anchor: *Anchor) void {
    const iron = &anchor.iron;
    const most = iron.past.len;
    if (iron.pasts == most) {
        for (iron.past[0 .. most - 1], iron.past[1..]) |*to, from| to.* = from;
    } else iron.pasts += 1;
    iron.past[iron.pasts - 1] = .{
        .at = iron.at,
        .up = iron.up,
        .turn = iron.turn,
        .hand = if (iron.where == .hand)
            .{ anchor.fist_at[0], anchor.fist_at[1], anchor.fist_up }
        else
            null,
    };
}

fn chains(anchor: *Anchor, frame: Frame, gain: usize) void {
    const iron = &anchor.iron;
    if (iron.where == .back) anchor.lit = 0;
    const from = [3]f64{ anchor.fist_at[0], anchor.fist_at[1], anchor.fist_up };
    const to = ring(anchor, frame);
    const across = to[0] - from[0];
    const down = to[1] - from[1];
    const far = trig.hypot(across, down);
    const long: f64 = switch (anchor.phase) {
        .back => short_px[gain],
        .towed => @max(fight_form_pirate_anchor.tow_px[gain], anchor.chain + 2),
        // its bow hangs while it is slack
        .under, .spring => under: {
            const dive = &anchor.dive.?;
            const slack: f64 = if (dive.taut) 0 else 5;
            break :under @max(9, far - 9 + slack);
        },
        .lies, .falls => far + 4,
        .swings, .hauled, .flung, .home, .stands, .slung, .sinks, .risen, .flat => @max(8, far),
    };
    if (anchor.rope) |*rope| {
        rope.long = long;
        rope.step(from, to);
    } else anchor.rope = .init(from, to, long);
}

// where the chain ends: at the ring, or in the grass behind the hump on his side
fn ring(anchor: *const Anchor, frame: Frame) [3]f64 {
    const iron = &anchor.iron;
    if (iron.where == .under) {
        const off = Frame.plane(iron.at, frame.feet);
        const far = @max(1, Frame.long(off));
        const px = @min(far * 0.5, 10) / far;
        return .{ iron.at[0] + off[0] * px, iron.at[1] + off[1] * px * Frame.flat, 1.5 };
    }
    const axes = iron.turn.spread().along;
    const side: f64 = if (iron.left) -1 else 1;
    const back = -@as(f64, leads.ring_px);
    if (iron.marked) {
        const at = seen_on(iron, back);
        return .{ at[0], at[1], 0 };
    }
    return .{
        iron.at[0] + side * axes[0] * back,
        iron.at[1] + axes[1] * back * Turn.flat,
        @max(0, iron.up + axes[2] * back),
    };
}

// a place on its shank as the bodies' marks lay it on the screen, px from its ring
fn seen_on(iron: *const Whereabouts, px: f64) [2]f32 {
    const way = pointed(-iron.turn.pitch, px * iron.turn.long);
    return .{ iron.at[0] + way[0], iron.at[1] + way[1] };
}

// so many px on the screen along an angle, 0 right and 90 down
fn pointed(degrees: f64, px: f64) [2]f32 {
    const angle = std.math.degreesToRadians(degrees);
    return .{ @floatCast(trig.cos(angle) * px), @floatCast(trig.sin(angle) * px) };
}

/// where the field shows what its crown breaks: up the field his hat hides the true place and the
/// iron is seen beside it, so it breaks most of the way there
pub fn breaks_at(anchor: *const Anchor, frame: Frame, gain: usize) [2]f32 {
    const crown = leads.on_shank(anchor, gain, 1);
    if (frame.dir != .up or !anchor.iron.marked) return crown;
    return leads.mixed(crown, crown_seen(anchor, gain), 0.62);
}

/// its crown as the bodies' marks lay it on the screen, a place of the field there
pub fn crown_seen(anchor: *const Anchor, gain: usize) [2]f32 {
    return seen_on(&anchor.iron, fight_form_pirate_anchor.long[gain]);
}

// what it ploughs, on the field: its crown's way, or the hump's
fn tears(anchor: *Anchor, scene: Scene, frame: Frame, gain: usize) void {
    const under = anchor.phase == .under;
    if (!under and !anchor.iron.ploughs) {
        anchor.furrow = null;
        return;
    }
    const at = if (under) anchor.ground else breaks_at(anchor, frame, gain);
    if (anchor.furrow == null) anchor.furrow = .{ .to = at };
    const furrow = &anchor.furrow.?;
    const last = furrow.to;
    const far = Frame.long(Frame.plane(last, at));
    if (far <= 0.4) return;
    furrow.to = at;
    // on its way over his head it tears nothing
    if (far > 40 or (!under and anchor.high > 12)) return;
    const level: f32 = @floatFromInt(gain + 1);
    const stage: u2 = if (under) anchor.dive.?.stage else 1;
    const from = [2]f32{ last[0], last[1] + 1 };
    const to = [2]f32{ at[0], at[1] + 1 };
    anchor.track.lay(scene.tick, .{
        .kind = .rip,
        .from = from,
        .to = to,
        .wide = if (under) under_wide[stage - 1] + 0.3 * level else furrows[gain],
        .run = furrow.run,
        .gone = furrow.gone,
        .stage = stage,
    });
    furrow.run +%= 1;
    furrow.gone +%= Turf.steps(.{
        .from = .{ from[0], from[1] },
        .to = .{ to[0], to[1] },
        .wide = 1,
        .run = 0,
    });
    if (!under or stage < 2) return;
    anchor.track.lay(scene.tick, .{
        .kind = .pool,
        .from = last,
        .to = .{ last[0], last[1] + 0.5 },
        .wide = ([2]f32{ 5.5, 10.5 })[stage - 2] + 0.6 * level,
        .stage = stage,
        .life = ([2]u16{ 24, 40 })[stage - 2],
    });
}
