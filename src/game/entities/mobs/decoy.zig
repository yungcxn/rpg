//! Decoy Parcel: a thing thrown into the pigeonhole's open V is caught and filed, back turned

const kinds = @import("kinds.zig");
const types = @import("types.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const Mobs = @import("../Mobs.zig");

pub fn mouth(mobs: *const Mobs, i: usize, decoy: kinds.Decoy) @Vector(2, f32) {
    const mid = mobs.middle(i);
    const out = decoy.mouth_out;
    return .{ mid[0] + mobs.face[i][0] * out, mid[1] + mobs.face[i][1] * out };
}

pub fn in_mouth(mobs: *const Mobs, i: usize, at: @Vector(2, f32)) bool {
    const decoy = mobs.row(i).decoy orelse return false;
    if (!mobs.alive(i) or mobs.state[i] != .windup) return false;
    return engine_vecmath.distance(at, mouth(mobs, i, decoy)) < decoy.mouth_px;
}

// a thing at `at` thrown from `from`: caught and filed when it flies into the open V
pub fn catches(mobs: *Mobs, i: usize, at: @Vector(2, f32), from: @Vector(2, f32)) ?types.Event {
    if (!in_mouth(mobs, i, at)) return null;
    return file(mobs, i, mobs.row(i).decoy.?, from);
}

// the rule: filing for its whole time, the back to the thrower, standing still
pub fn file(mobs: *Mobs, i: usize, decoy: kinds.Decoy, from: @Vector(2, f32)) types.Event {
    const mid = mobs.middle(i);
    const away = engine_vecmath.unit(mid - from);
    mobs.state[i] = .file;
    mobs.timer[i] = decoy.file;
    mobs.aim[i] = .{ 0, 0 };
    if (away[0] != 0 or away[1] != 0) mobs.face[i] = away;
    return .caught;
}

pub fn filing(mobs: *Mobs, i: usize) ?types.Event {
    if (mobs.timer[i] == 0) mobs.state[i] = .chase;
    return null;
}

// a knocked mob flying into the V is too big to file: it jams the tongs
pub fn flying_in(mobs: *const Mobs, i: usize, decoy: kinds.Decoy) ?usize {
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j) or mobs.row(j).decoy != null) continue;
        const knocked = switch (mobs.state[j]) {
            .stagger, .open, .flipped, .blind => true,
            else => false,
        };
        const speed = engine_vecmath.len(mobs.aim[j]);
        const thrown_in = knocked and speed >= decoy.knocked and in_mouth(mobs, i, mobs.middle(j));
        if (thrown_in) return j;
    }
    return null;
}

pub fn jam(mobs: *Mobs, i: usize, decoy: kinds.Decoy) types.Event {
    mobs.state[i] = .open;
    mobs.timer[i] = decoy.jam;
    mobs.aim[i] = .{ 0, 0 };
    return .jammed;
}
