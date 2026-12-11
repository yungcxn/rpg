//! Decoy Parcel: a thing thrown into the pigeonhole's open V is caught and filed, back turned

const rows = @import("kinds.zig");
const types = @import("types.zig");
const vecmath = @import("engine").vecmath;

pub fn mouth(r: anytype, i: usize, d: rows.Decoy) @Vector(2, f32) {
    const m = r.middle(i);
    return .{ m[0] + r.face[i][0] * d.mouth_out, m[1] + r.face[i][1] * d.mouth_out };
}

pub fn in_mouth(r: anytype, i: usize, at: @Vector(2, f32)) bool {
    const d = r.row(i).decoy orelse return false;
    if (!r.alive(i) or r.state[i] != .windup) return false;
    return vecmath.distance(at, mouth(r, i, d)) < d.mouth_px;
}

// a thing at `at` thrown from `from`: caught and filed when it flies into the open V
pub fn catches(r: anytype, i: usize, at: @Vector(2, f32), from: @Vector(2, f32)) ?types.Event {
    if (!in_mouth(r, i, at)) return null;
    return file(r, i, r.row(i).decoy.?, from);
}

// the rule: filing for its whole time, the back to the thrower, standing still
pub fn file(r: anytype, i: usize, d: rows.Decoy, from: @Vector(2, f32)) types.Event {
    const m = r.middle(i);
    const away = vecmath.unit(m - from);
    r.state[i] = .file;
    r.timer[i] = d.file;
    r.aim[i] = .{ 0, 0 };
    if (away[0] != 0 or away[1] != 0) r.face[i] = away;
    return .caught;
}

pub fn filing(r: anytype, i: usize) ?types.Event {
    if (r.timer[i] == 0) r.state[i] = .chase;
    return null;
}

// a knocked mob flying into the V is too big to file: it jams the tongs
pub fn flying_in(r: anytype, i: usize, d: rows.Decoy) ?usize {
    for (0..r.n) |j| {
        if (j == i or !r.alive(j) or r.row(j).decoy != null) continue;
        const knocked = switch (r.state[j]) {
            .stagger, .open, .flipped, .blind => true,
            else => false,
        };
        const speed = vecmath.len(r.aim[j]);
        if (knocked and speed >= d.knocked and in_mouth(r, i, r.middle(j))) return j;
    }
    return null;
}

pub fn jam(r: anytype, i: usize, d: rows.Decoy) types.Event {
    r.state[i] = .open;
    r.timer[i] = d.jam;
    r.aim[i] = .{ 0, 0 };
    return .jammed;
}
