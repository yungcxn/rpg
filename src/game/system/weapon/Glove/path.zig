//! where the glove is and how it looks, tick by tick: a pure function of its act

// the choreography of agent/scratch/glove/mock10.py (round log workfiles/art/rounds/glove.txt) at
// two ticks a mockup frame; spots measure out from the target's body box (the crab's gives the
// mockup's px), so every mob is slapped at its own flank and face
const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const art_glove = @import("../../../art/glove.zig");
const fight_weapon_glove = @import("../../../fight/weapon/glove.zig");

/// the target as the glove measures it: its feet, half its width, its face's height over them
pub const Body = struct {
    feet: @Vector(2, f32),
    half: f32,
    face: f32,

    /// a body box (x, y, w, h) standing on `feet`
    pub fn of(box: [4]i32, feet: @Vector(2, f32)) Body {
        const top: f32 = @floatFromInt(box[1]);
        const half = @as(f32, @floatFromInt(box[2])) / 2 + flank_px;
        return .{ .feet = feet, .half = half, .face = feet[1] - top + face_px };
    }

    fn at(body: Body, side: f32, out: f32, height: f32) @Vector(3, f32) {
        return .{ body.feet[0] + side * out, body.feet[1], height };
    }
};
// px past a body box's side its flank is drawn, and its face over the box's top
const flank_px = 4;
const face_px = 2;

/// x, the ground's y under the glove and its height over that ground (the palm's middle)
/// what the drawn glove does now: the view adds its smears, stars and puffs by it
pub const Phase = enum {
    hover,
    fly,
    turn,
    cock,
    swing,
    contact,
    push,
    through,
    follow,
    load,
    flicked,
    knock,
    rise,
    drop,
    landed,
    lift,
    // gone in a puff after the stomp
    gone,
    // the full count's stomp waits out the cut in unseen
    hidden,
    // then a little cloud puffs up over the mob and the hand forms in it as it parts
    form,
    count,
};

pub const Place = struct {
    at: @Vector(3, f32),
    look: EngineSheetStrip,
    frame: u8 = 0,
    flip: bool = false,
    phase: Phase,
    // ticks into the phase
    into: u16 = 0,
};

/// the glove's act as the path reads it
pub const Act = enum(u8) { home, count, slap, flick, stomp };

pub const State = struct {
    act: Act,
    ticks: u16,
    side: f32,
    count: u2,
    // where the act began (the last act's place as it was left)
    from: @Vector(3, f32),
    // the act before this one (the slaps turn on the level from one into the next)
    was: Act,
    cut_in: bool,
};

/// what the path reads around the glove this tick
pub const Around = struct {
    body: Body,
    // the glove's rest by the player's shoulder and its spot over the head while counting
    hover: @Vector(3, f32),
    head: @Vector(3, f32),
    // the hold's ticks (the count's fingers pop as each is reached)
    held: u32,
    tick: u32,
    // the target's full clap stack waits: the glove shows its back
    waiting: bool,
};

// ticks: the flight out, the cock held, the return home
const fly_ticks = 8;
const cock_ticks = 4;
const return_ticks = 16;
// px an arcing flight lifts in its middle
const fly_lift = 6;
// the hover's bob: px up and down, ticks a radian
const bob_px = 1.5;
const bob_ticks = 8;
pub const hover_height = 24;
pub const head_height = 42;

// the Backpfeife: px out from the body's middle (past its half) and over its face per phase
const cock_out = 20;
const swing_out = 6;
const hit_out = -5;
const push_x = -2;
const through_out = 2;
const follow_out = 12;
const contact_ticks = 6;
const push_ticks = 2;
const through_ticks = 2;
const follow_ticks = 2;
/// ticks past the contact the slap is out: pushed through and followed out
pub const slap_after = contact_ticks + push_ticks + through_ticks + follow_ticks;

// the flick: px out past the half, held at contact, knocked back over the watch
const flick_out = 23;
const flick_pull = 2;
const flicked_ticks = 8;
const knock_ticks = 24;
const knock_big_ticks = 8;
pub const flick_after = flicked_ticks + knock_ticks;

// the stomp by the count reached: its height risen over the mob and as it drops
const rise_height = [4]f32{ 42, 45, 48, 48 };
const drop_height = [4]f32{ 28, 30, 32, 32 };
const drop_low = 12;
const rise_ticks = 16;
// the full count's hand forms this high over the mob after the cut in (the big hand on screen)
const form_height = 40;
const landed_ticks = 4;
const lift_ticks = 12;
const puff_ticks = 6;
/// ticks past the contact the stomp is out: landed, lifted, gone in a puff
pub const stomp_after = landed_ticks + lift_ticks + puff_ticks;

// the count: ticks it flies over the head, ticks a finger pops up a px
const count_rise_ticks = 8;
const count_pop_ticks = 4;

/// the double clap's ticks: the two gloves pop in, lean, meet at the contact, part
pub const clap_ticks = 22;

/// the glove's place now
pub fn place(state: State, around: Around) Place {
    return switch (state.act) {
        .home => home(state, around),
        .count => count(state, around),
        .slap => slap(state, around.body),
        .flick => flick(state, around.body),
        .stomp => stomp(state, around.body),
    };
}

fn ease(t: f32) f32 {
    const clamped = std.math.clamp(t, 0, 1);
    return clamped * clamped * (3 - 2 * clamped);
}

fn share(ticks: u16, of: u16) f32 {
    return @as(f32, @floatFromInt(ticks)) / @as(f32, @floatFromInt(of));
}

// an arc from `a` to `b`, `e` of the way (eased), lifted in its middle
fn arc(a: @Vector(3, f32), b: @Vector(3, f32), e: f32, lift: f32) @Vector(3, f32) {
    const out = a + (b - a) * @as(@Vector(3, f32), @splat(e));
    return out + @Vector(3, f32){ 0, 0, lift * @sin(std.math.pi * e) };
}

// the knife hand along the screen's way from `a` to `b`: a fly frame, 22.5 deg a step
fn heading(a: @Vector(3, f32), b: @Vector(3, f32)) u8 {
    const dx = b[0] - a[0];
    const dy = (b[1] - b[2]) - (a[1] - a[2]);
    if (dx == 0 and dy == 0) return 0;
    const deg = std.math.radiansToDegrees(std.math.atan2(-dx, -dy));
    // atan2 spans -180..180: one add, not an fmodf call
    const turned = if (deg < 0) deg + 360 else deg;
    const step: i32 = @intFromFloat(@round(turned / 22.5));
    return @intCast(@mod(step, 16));
}

// a flight `ticks` into `of` from `a` to `b`: the knife hand turned along it
fn flight(a: @Vector(3, f32), b: @Vector(3, f32), ticks: u16, of: u16, lift: f32) Place {
    const now = arc(a, b, ease(share(ticks, of)), lift);
    const way = if (ticks == 0)
        heading(now, arc(a, b, ease(share(@min(ticks + 1, of), of)), lift))
    else
        heading(arc(a, b, ease(share(ticks - 1, of)), lift), now);
    return .{ .at = now, .look = art_glove.fly, .frame = way, .phase = .fly, .into = ticks };
}

fn hovering(around: Around) @Vector(3, f32) {
    const bob = @sin(@as(f32, @floatFromInt(around.tick)) / bob_ticks) * bob_px;
    return around.hover + @Vector(3, f32){ 0, 0, bob };
}

fn home(state: State, around: Around) Place {
    const rest = hovering(around);
    const back = state.ticks < return_ticks;
    switch (state.was) {
        .slap, .flick => if (back) {
            return flight(state.from, rest, state.ticks, return_ticks, fly_lift);
        },
        // the count let go stays over the head for the stomp it sends
        .count => if (back) return .{
            .at = state.from,
            .look = art_glove.count,
            .frame = state.count,
            .phase = .count,
            .into = count_pop_ticks,
        },
        .home, .stomp => {},
    }
    const look = if (around.waiting) art_glove.back else art_glove.open;
    return .{ .at = rest, .look = look, .phase = .hover };
}

/// the ticks into its count the hold has reached (the count's own ticks at count 0)
fn count_into(held: u32) u16 {
    var at: u32 = 0;
    for (fight_weapon_glove.count_starts) |start| {
        if (held >= start) at = start;
    }
    return @intCast(@min(held - at, std.math.maxInt(u16)));
}

fn count(state: State, around: Around) Place {
    const e = ease(share(@min(state.ticks, count_rise_ticks), count_rise_ticks));
    const into = count_into(around.held);
    const pop: f32 = if (state.count > 0 and into < count_pop_ticks) 1 else 0;
    const at = state.from + (around.head - state.from) * @as(@Vector(3, f32), @splat(e));
    return .{
        .at = at + @Vector(3, f32){ 0, 0, pop },
        .look = art_glove.count,
        .frame = state.count,
        .phase = .count,
        .into = into,
    };
}

// a swing's travel to `to`: on the level out of the slap before (the old swing's through, edge
// on, then `look`'s first frame on its own side: no hop), or an arc flown
fn travel(state: State, to: @Vector(3, f32), look: EngineSheetStrip) Place {
    if (state.was != .slap) return flight(state.from, to, state.ticks, fly_ticks, fly_lift);
    const e = ease(share(state.ticks + 1, fly_ticks));
    const at = state.from + (to - state.from) * @as(@Vector(3, f32), @splat(e));
    // the slap before came from the other side
    const old_flip = state.side > 0;
    return switch (state.ticks * 4 / fly_ticks) {
        0 => .{ .at = at, .look = art_glove.slap, .frame = 3, .flip = old_flip, .phase = .turn },
        1 => .{ .at = at, .look = art_glove.turn, .flip = old_flip, .phase = .turn },
        else => .{ .at = at, .look = look, .flip = state.side < 0, .phase = .turn },
    };
}

fn slap(state: State, body: Body) Place {
    const s = state.side;
    const flip = s < 0;
    const contact = fight_weapon_glove.slap_contact;
    const cock_at = body.at(s, body.half + cock_out, body.face + 1);
    const t = state.ticks;
    if (t < fly_ticks) return travel(state, cock_at, art_glove.slap);
    if (t < fly_ticks + cock_ticks) {
        const back: f32 = @floatFromInt((t - fly_ticks) / 2);
        const wound = cock_at + @Vector(3, f32){ s * back, 0, 0 };
        return .{ .at = wound, .look = art_glove.slap, .flip = flip, .phase = .cock };
    }
    if (t < contact) return .{
        .at = body.at(s, body.half + swing_out, body.face),
        .look = art_glove.slap,
        .frame = 2,
        .flip = flip,
        .phase = .swing,
        .into = t - fly_ticks - cock_ticks,
    };
    const after = t - contact;
    if (after < contact_ticks) return .{
        .at = body.at(s, body.half + hit_out, body.face - 2),
        .look = art_glove.contact,
        .flip = flip,
        .phase = .contact,
        .into = after,
    };
    if (after < contact_ticks + push_ticks) return .{
        .at = body.at(s, push_x, body.face - 1),
        .look = art_glove.slap,
        .frame = 1,
        .flip = flip,
        .phase = .push,
    };
    if (after < contact_ticks + push_ticks + through_ticks) return .{
        .at = body.at(-s, body.half + through_out, body.face),
        .look = art_glove.slap,
        .frame = 3,
        .flip = flip,
        .phase = .through,
    };
    return .{
        .at = body.at(-s, body.half + follow_out, body.face + 2),
        .look = art_glove.followed,
        .flip = flip,
        .phase = .follow,
    };
}

fn flick(state: State, body: Body) Place {
    const s = state.side;
    const flip = s < 0;
    const contact = fight_weapon_glove.flick_contact;
    const aim = body.at(s, body.half + flick_out, body.face + 1);
    const t = state.ticks;
    if (t < fly_ticks) return travel(state, aim, art_glove.flick);
    if (t < contact) return .{ .at = aim, .look = art_glove.flick, .flip = flip, .phase = .load };
    const after = t - contact;
    const pulled = aim - @Vector(3, f32){ s * flick_pull, 0, 0 };
    if (after < flicked_ticks) return .{
        .at = pulled,
        .look = art_glove.flick,
        .frame = 1,
        .flip = flip,
        .phase = .flicked,
        .into = after,
    };
    const knock = after - flicked_ticks;
    const back: f32 = @floatFromInt(@min(knock / 2, 3));
    const big = knock < knock_big_ticks;
    return .{
        .at = pulled + @Vector(3, f32){ s * back, 0, 0 },
        .look = if (big) art_glove.flick else art_glove.knocked,
        .frame = @intFromBool(big),
        .flip = flip,
        .phase = .knock,
        .into = knock,
    };
}

/// the stomp's look at the count reached: the full count lands at the biggest world size
fn stomp_look(reached: u2) EngineSheetStrip {
    return switch (reached) {
        0 => art_glove.stomp.none,
        1 => art_glove.stomp.one,
        2, 3 => art_glove.stomp.two,
    };
}

fn stomp(state: State, body: Body) Place {
    const n = state.count;
    const look = stomp_look(n);
    const over = body.at(0, 0, 0);
    if (state.cut_in) return .{ .at = over, .look = look, .phase = .hidden };
    const t = state.ticks;
    const contact = fight_weapon_glove.stomp_contact;
    const full = n == 3;
    if (full and t < rise_ticks) {
        const at = over + @Vector(3, f32){ 0, 0, form_height };
        return .{ .at = at, .look = look, .phase = .form, .into = t };
    }
    if (t < rise_ticks) {
        const e = ease(share(t, rise_ticks));
        const risen = over + @Vector(3, f32){ 0, 0, rise_height[n] };
        const at = state.from + (risen - state.from) * @as(@Vector(3, f32), @splat(e));
        const small = e <= 0.5;
        return .{ .at = at, .look = if (small) art_glove.back else look, .phase = .rise };
    }
    if (t < contact) {
        const high = t < rise_ticks + (contact - rise_ticks) / 2;
        const height = if (high) drop_height[n] else drop_low;
        const at = over + @Vector(3, f32){ 0, 0, height };
        return .{ .at = at, .look = look, .frame = 1, .phase = .drop };
    }
    const after = t - contact;
    if (after < landed_ticks) {
        const first = after < landed_ticks / 2;
        const height: f32 = if (first) (if (full) 6 else 4) else 8;
        return .{
            .at = over + @Vector(3, f32){ 0, 0, height },
            .look = look,
            .frame = if (first) 2 else 1,
            .phase = .landed,
            .into = after,
        };
    }
    if (after < landed_ticks + lift_ticks) {
        const k: f32 = @floatFromInt((after - landed_ticks) / 2);
        const climb: f32 = if (full) 6 else 4;
        return .{
            .at = over + @Vector(3, f32){ 0, 0, 8 + climb * k },
            .look = look,
            .frame = 1,
            .phase = .lift,
            .into = after - landed_ticks,
        };
    }
    return .{ .at = over, .look = look, .phase = .gone, .into = after - landed_ticks - lift_ticks };
}

/// one of the double clap's two gloves `ticks` into it (`left`: the mirrored one), null while
/// they pop in and part in puffs
pub fn clapping(body: Body, ticks: u16, left: bool) ?Place {
    // mockup frames: out wide 1 to 4, closing 5, met from 6 (the contact) to 9
    const frame = ticks / 2;
    const out: f32 = switch (frame) {
        0, 10...std.math.maxInt(u16) => return null,
        1...4 => 10,
        5 => 0,
        6...9 => -5,
    };
    const side: f32 = if (left) -1 else 1;
    return .{
        .at = body.at(side, body.half + out, body.face + 1),
        .look = art_glove.clap,
        .frame = @intFromBool(frame >= 6),
        .flip = left,
        .phase = .contact,
        .into = ticks,
    };
}

test "the slap's spots: cocked out on its side, through the body, followed out the far side" {
    const body: Body = .{ .feet = .{ 100, 50 }, .half = 14, .face = 13 };
    var state: State = .{
        .act = .slap,
        .ticks = fly_ticks,
        .side = 1,
        .count = 0,
        .from = .{ 140, 50, 24 },
        .was = .home,
        .cut_in = false,
    };
    try std.testing.expectEqual(@Vector(3, f32){ 134, 50, 14 }, slap(state, body).at);
    state.ticks = fight_weapon_glove.slap_contact;
    try std.testing.expectEqual(Phase.contact, slap(state, body).phase);
    try std.testing.expectEqual(@Vector(3, f32){ 109, 50, 11 }, slap(state, body).at);
    state.ticks += slap_after - 1;
    try std.testing.expectEqual(@Vector(3, f32){ 74, 50, 15 }, slap(state, body).at);
}

test "the double clap: gone while popping in and parting, met at the contact, either side" {
    const body: Body = .{ .feet = .{ 100, 50 }, .half = 14, .face = 13 };
    try std.testing.expectEqual(null, clapping(body, 1, false));
    try std.testing.expectEqual(null, clapping(body, clap_ticks, true));
    const right = clapping(body, 12, false).?;
    const left = clapping(body, 12, true).?;
    try std.testing.expectEqual(@Vector(3, f32){ 109, 50, 14 }, right.at);
    try std.testing.expectEqual(@Vector(3, f32){ 91, 50, 14 }, left.at);
    try std.testing.expect(left.flip and right.frame == 1);
}
