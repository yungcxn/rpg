//! Decoy Parcel: a thing thrown into the pigeonhole's open V is caught and filed, back turned

const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");
const fixed = @import("engine:fixed.zig");
const Mobs = @import("../Mobs.zig");

pub fn mouth(mobs: *const Mobs, i: usize, decoy: mob_kind.Decoy) @Vector(2, i32) {
    return mobs.middle(i) + fixed.scale(mobs.face[i], decoy.mouth_out);
}

fn in_mouth(mobs: *const Mobs, i: usize, at: @Vector(2, i32)) bool {
    const decoy = mobs.row(i).decoy orelse return false;
    if (!mobs.alive(i) or mobs.state[i] != .windup) return false;
    const off = at - mouth(mobs, i, decoy);
    return fixed.squared(off) < @as(i64, decoy.mouth) * decoy.mouth;
}

// a thing at `at` thrown from `from`: caught and filed when it flies into the open V
pub fn catches(
    mobs: *Mobs,
    i: usize,
    at: @Vector(2, i32),
    from: @Vector(2, i32),
) ?entity_mob.Event {
    if (!in_mouth(mobs, i, at)) return null;
    return file(mobs, i, mobs.row(i).decoy.?, from);
}

// the rule: filing for its whole time, the back to the thrower, standing still
pub fn file(mobs: *Mobs, i: usize, decoy: mob_kind.Decoy, from: @Vector(2, i32)) entity_mob.Event {
    const mid = mobs.middle(i);
    const away = fixed.unit(mid - from);
    mobs.state[i] = .file;
    mobs.timer[i] = decoy.file;
    mobs.aim[i] = .{ 0, 0 };
    if (away[0] != 0 or away[1] != 0) mobs.face[i] = away;
    // the pigeonhole's own way: its mouth filled
    mobs.shield[i].crack();
    return .caught;
}

pub fn filing(mobs: *Mobs, i: usize) ?entity_mob.Event {
    if (mobs.timer[i] == 0) mobs.state[i] = .chase;
    return null;
}

// a knocked mob flying into the V is too big to file: it jams the tongs
pub fn flying_in(mobs: *const Mobs, i: usize, decoy: mob_kind.Decoy) ?usize {
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j) or mobs.row(j).decoy != null) continue;
        const knocked = switch (mobs.state[j]) {
            .stagger, .open, .flipped, .blind => true,
            else => false,
        };
        const fast = fixed.squared(mobs.aim[j]) >= @as(i64, decoy.knocked) * decoy.knocked;
        const thrown_in = knocked and fast and in_mouth(mobs, i, mobs.middle(j));
        if (thrown_in) return j;
    }
    return null;
}

pub fn jam(mobs: *Mobs, i: usize, decoy: mob_kind.Decoy) entity_mob.Event {
    mobs.state[i] = .open;
    mobs.timer[i] = decoy.jam;
    mobs.aim[i] = .{ 0, 0 };
    mobs.shield[i].crack();
    return .jammed;
}
