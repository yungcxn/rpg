//! what hangs on the pole by its own weight: the bell's swing, the red ribbon behind it

const quick = @import("engine:quick.zig");

const Hang = @This();

/// the bell off the plumb line, radians, and how fast it goes, a film frame
angle: f32 = 0,
speed: f32 = 0,
// where the eye and the fist were, on the land, and how the eye went
last: [2]f32 = @splat(0),
fist: [2]f32 = @splat(0),
way: [2]f32 = @splat(0),
/// px from the fist
ribbon: [knots][2]f32 = @splat(@splat(0)),
beat: u16 = 0,

const knots = 12;
const apart = 2.1;
const farthest = 1.9;
const cords = [3]f32{ 5, 8, 12 };
// a jump of it is a new hold, no swing
const jump = 40;

/// a film frame on: `fist` on the land as he faces right, `eye` and `knot` px from it
pub fn step(self: *Hang, level: u2, fist: [2]f32, eye: [2]f32, knot: [2]f32, side: f32) void {
    self.beat +%= 1;
    const at = [2]f32{ fist[0] + eye[0], fist[1] + eye[1] };
    const went = [2]f32{ at[0] - self.last[0], at[1] - self.last[1] };
    const fresh = @abs(went[0]) + @abs(went[1]) > jump;
    var pull: [2]f32 = @splat(0);
    if (!fresh) for (&pull, went, self.way) |*p, now, before| {
        p.* = @max(-6, @min(6, now - before));
    };
    self.way = if (fresh) @splat(0) else went;
    const moved = [2]f32{ fist[0] - self.fist[0], fist[1] - self.fist[1] };
    self.last = at;
    self.fist = fist;
    const drive = (pull[0] * quick.cos(self.angle) - pull[1] * quick.sin(self.angle)) * 0.55;
    self.speed += (-0.55 * quick.sin(self.angle) - drive) / cords[level] * 1.5;
    self.speed *= 0.93;
    self.angle = @max(-farthest, @min(farthest, self.angle + self.speed));

    const beat: f32 = @floatFromInt(self.beat % 2048);
    self.ribbon[0] = knot;
    for (1..knots) |i| {
        const nth: f32 = @floatFromInt(i);
        const from = self.ribbon[i - 1];
        var to = self.ribbon[i];
        // it stays where it was on the land, the fist goes on
        if (!fresh) {
            to[0] -= moved[0];
            to[1] -= moved[1];
        }
        to[0] += -0.35 * side + quick.sin(beat * 0.35 - nth * 0.8) * 0.5;
        to[1] += 0.5 + quick.cos(beat * 0.3 - nth * 0.7) * 0.35;
        const off = [2]f32{ to[0] - from[0], to[1] - from[1] };
        const far = @max(0.01, @sqrt(off[0] * off[0] + off[1] * off[1]));
        const kept = @min(far, apart) / far;
        self.ribbon[i] = .{ from[0] + off[0] * kept, from[1] + off[1] * kept };
    }
}
