//! what his crew shouts: each cry sound by sound, the mouth it needs, and how its pitch goes

const std = @import("std");

pub const knots = 8;

/// how wide the tube stands from the folds to the lips, solved from the peaks a man's vowel has
pub const Mouth = [knots]f32;

pub const mouth = struct {
    const a: Mouth = .{ 0.54, 0.38, 0.32, 0.62, 1.50, 3.12, 2.94, 2.06 };
    const ah: Mouth = .{ 0.90, 0.40, 0.25, 0.75, 1.43, 4.13, 3.19, 1.38 };
    pub const o: Mouth = .{ 2.05, 0.58, 0.23, 0.83, 1.30, 4.40, 2.25, 0.57 };
    pub const u: Mouth = .{ 4.57, 1.02, 0.29, 1.00, 1.01, 3.66, 1.19, 0.24 };
    pub const i: Mouth = .{ 0.41, 1.15, 3.02, 1.57, 0.65, 0.31, 0.60, 1.82 };
    pub const e: Mouth = .{ 0.41, 0.60, 1.06, 1.13, 0.93, 0.87, 1.38, 2.15 };
    const r: Mouth = .{ 2.73, 0.46, 0.90, 2.33, 0.51, 1.16, 2.72, 0.53 };
    const l: Mouth = .{ 2.51, 1.46, 0.57, 0.68, 1.44, 1.84, 0.75, 0.42 };
    const f: Mouth = .{ 0.60, 0.50, 0.50, 0.70, 1.30, 2.40, 1.60, 0.09 };
    const d: Mouth = .{ 0.60, 0.80, 1.10, 1.30, 1.30, 1.10, 0.05, 1.00 };
};

/// neither open nor shut: where every mouth of a man with an accent leans to
pub const plain_mouth: Mouth = .{ 0.91, 0.59, 0.45, 0.77, 1.29, 2.23, 1.93, 1.22 };

/// one sound of speech: the mouth it needs, how long, what the folds and the air do
pub const Phone = struct {
    mouth: Mouth,
    ms: f32,
    voiced: f32 = 1,
    // air through the folds
    air: f32 = 0.12,
    // air that hisses at the teeth
    hiss: f32 = 0,
    // the tongue's tip beats against the palate
    roll: f32 = 0,
    loud: f32 = 1,
};

pub const Cry = struct {
    phones: []const Phone,
    // share of the cry, times his own hz
    pitch: []const [2]f32,

    pub fn seconds(cry: Cry, slow: f32) f32 {
        var whole: f32 = 0;
        for (cry.phones) |phone| whole += phone.ms / 1000 * slow;
        return whole;
    }

    pub fn phone_at(cry: Cry, now: f32) Phone {
        var from: f32 = 0;
        for (cry.phones) |phone| {
            from += phone.ms / 1000;
            if (now < from) return phone;
        }
        return cry.phones[cry.phones.len - 1];
    }

    pub fn pitch_at(cry: Cry, share: f32) f32 {
        const points = cry.pitch;
        if (share <= points[0][0]) return points[0][1];
        for (points[1..], points[0 .. points.len - 1]) |to, from| {
            if (share > to[0]) continue;
            const part = (share - from[0]) / (to[0] - from[0]);
            return from[1] + (to[1] - from[1]) * part * part * (3 - 2 * part);
        }
        return points[points.len - 1][1];
    }
};

pub const aye: Cry = .{
    .phones = &.{
        .{ .mouth = mouth.ah, .ms = 130, .air = 0.2 },
        .{ .mouth = mouth.e, .ms = 40 },
        .{ .mouth = mouth.i, .ms = 90, .loud = 0.7 },
    },
    .pitch = &.{ .{ 0, 0.84 }, .{ 0.3, 1.12 }, .{ 0.6, 1.0 }, .{ 1, 0.66 } },
};
pub const arr: Cry = .{
    .phones = &.{
        .{ .mouth = mouth.a, .ms = 150, .air = 0.3 },
        .{ .mouth = mouth.r, .ms = 90 },
        .{ .mouth = mouth.r, .ms = 130, .roll = 0.7, .loud = 0.8 },
    },
    .pitch = &.{ .{ 0, 0.8 }, .{ 0.24, 1.08 }, .{ 0.6, 0.86 }, .{ 1, 0.6 } },
};
pub const raah: Cry = .{
    .phones = &.{
        .{ .mouth = mouth.r, .ms = 40, .air = 0.3, .roll = 0.4 },
        .{ .mouth = mouth.a, .ms = 260, .air = 0.3 },
        .{ .mouth = mouth.ah, .ms = 160, .air = 0.35 },
        .{ .mouth = plain_mouth, .ms = 90, .air = 0.4, .loud = 0.5 },
    },
    .pitch = &.{ .{ 0, 0.74 }, .{ 0.18, 1.12 }, .{ 0.5, 1.2 }, .{ 0.75, 0.98 }, .{ 1, 0.6 } },
};
pub const yah: Cry = .{
    .phones = &.{
        .{ .mouth = mouth.i, .ms = 34 },
        .{ .mouth = mouth.a, .ms = 160, .air = 0.25 },
        .{ .mouth = plain_mouth, .ms = 60, .air = 0.5, .loud = 0.5 },
    },
    .pitch = &.{ .{ 0, 0.8 }, .{ 0.4, 1.25 }, .{ 0.7, 1.0 }, .{ 1, 0.6 } },
};
pub const hoy: Cry = .{
    .phones = &.{
        // breath drawn in before it
        .{ .mouth = plain_mouth, .ms = 45, .voiced = 0, .air = 0.75 },
        .{ .mouth = mouth.o, .ms = 170 },
        .{ .mouth = mouth.e, .ms = 40 },
        .{ .mouth = mouth.i, .ms = 90, .loud = 0.6 },
    },
    .pitch = &.{ .{ 0, 0.8 }, .{ 0.4, 1.02 }, .{ 0.75, 1.24 }, .{ 1, 0.9 } },
};
pub const away: Cry = .{
    .phones = &.{
        .{ .mouth = plain_mouth, .ms = 60, .loud = 0.6 },
        .{ .mouth = mouth.u, .ms = 46, .loud = 0.6 },
        .{ .mouth = mouth.e, .ms = 170 },
        .{ .mouth = mouth.i, .ms = 100, .loud = 0.7 },
    },
    .pitch = &.{ .{ 0, 0.8 }, .{ 0.3, 0.9 }, .{ 0.5, 1.2 }, .{ 0.75, 1.0 }, .{ 1, 0.7 } },
};
pub const hah: Cry = .{
    .phones = &.{
        .{ .mouth = plain_mouth, .ms = 50, .voiced = 0, .air = 0.9 },
        .{ .mouth = mouth.a, .ms = 85, .air = 0.35 },
        .{ .mouth = plain_mouth, .ms = 40, .air = 0.6, .loud = 0.4 },
    },
    .pitch = &.{ .{ 0, 0.95 }, .{ 0.4, 1.06 }, .{ 1, 0.62 } },
};
/// under the breath, no word to be made out
pub const mutter: Cry = .{
    .phones = &.{
        .{ .mouth = plain_mouth, .ms = 90, .loud = 0.8 },
        .{ .mouth = mouth.d, .ms = 34, .loud = 0.2 },
        .{ .mouth = mouth.e, .ms = 80 },
        .{ .mouth = mouth.r, .ms = 90, .loud = 0.7 },
        .{ .mouth = mouth.f, .ms = 40, .voiced = 0.4, .hiss = 0.25, .loud = 0.3 },
        .{ .mouth = mouth.o, .ms = 110, .loud = 0.9 },
        .{ .mouth = mouth.l, .ms = 60, .loud = 0.5 },
        .{ .mouth = plain_mouth, .ms = 90, .loud = 0.6 },
    },
    .pitch = &.{ .{ 0, 1.0 }, .{ 0.2, 1.12 }, .{ 0.45, 0.94 }, .{ 0.62, 1.05 }, .{ 1, 0.76 } },
};
/// the long vowel of a drowned man: it opens, and shuts again
pub const moan: Cry = .{
    .phones = &.{
        .{ .mouth = mouth.u, .ms = 160, .loud = 0.4 },
        .{ .mouth = mouth.o, .ms = 150, .loud = 0.8 },
        .{ .mouth = mouth.a, .ms = 190 },
        .{ .mouth = mouth.o, .ms = 110, .loud = 0.6 },
    },
    .pitch = &.{ .{ 0, 0.7 }, .{ 0.45, 1.0 }, .{ 0.7, 1.3 }, .{ 1, 0.7 } },
};
pub const heave: Cry = .{
    .phones = &.{
        // breath drawn in before it
        .{ .mouth = plain_mouth, .ms = 45, .voiced = 0, .air = 0.75 },
        .{ .mouth = mouth.e, .ms = 40 },
        .{ .mouth = mouth.i, .ms = 170 },
        .{ .mouth = mouth.f, .ms = 60, .voiced = 0.7, .hiss = 0.3, .loud = 0.5 },
    },
    .pitch = &.{ .{ 0, 0.8 }, .{ 0.3, 0.98 }, .{ 0.62, 1.16 }, .{ 1, 0.74 } },
};

test "a cry goes through its sounds in turn, its pitch through its points" {
    const t = std.testing;
    try t.expectApproxEqAbs(0.37, arr.seconds(1), 1e-6);
    try t.expectApproxEqAbs(0.185, arr.seconds(0.5), 1e-6);
    try t.expectEqual(mouth.a, arr.phone_at(0).mouth);
    try t.expectEqual(0.7, arr.phone_at(0.3).roll);
    try t.expectEqual(0.7, arr.phone_at(9).roll);
    try t.expectEqual(0.8, arr.pitch_at(0));
    try t.expectApproxEqAbs(1.08, arr.pitch_at(0.24), 1e-6);
    try t.expectEqual(0.6, arr.pitch_at(2));
}
