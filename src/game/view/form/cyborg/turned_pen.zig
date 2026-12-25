//! a pen for what is drawn going right: turned about a point the way he faces, or mirrored alone

const SheetStrip = @import("engine:sheet/Strip.zig");
const palette = @import("palette");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");

pub fn Turned(comptime Pen: type) type {
    return struct {
        pen: Pen,
        at: [2]f64,
        dir: SheetStrip.Dir,

        const Self = @This();

        pub fn put(self: Self, x: f64, y: f64, color: palette.Color) void {
            const dx = @round(x) - @round(self.at[0]);
            const dy = @round(y) - @round(self.at[1]);
            const ox = @round(self.at[0]);
            const oy = @round(self.at[1]);
            switch (self.dir) {
                .right => self.pen.put(ox + dx, oy + dy, color),
                .left => self.pen.put(ox - 1 - dx, oy + dy, color),
                .down => self.pen.put(ox - dy, oy + dx, color),
                .up => self.pen.put(ox + dy, oy - dx, color),
            }
        }

        pub fn kept(self: Self, x: f64, y: f64, share: f64) bool {
            return self.pen.kept(x, y, share);
        }

        pub fn in_light(self: Self, burning: []const palette.Color) Self {
            var out = self;
            out.pen = cyborg_ink.in_light(self.pen, burning);
            return out;
        }
    };
}

pub fn turned(pen: anytype, at: [2]f64, dir: SheetStrip.Dir) Turned(@TypeOf(pen)) {
    return .{ .pen = pen, .at = at, .dir = dir };
}

/// what falls and rises keeps up as up: from the side mirrored, else as it is
pub fn mirrored(pen: anytype, at: [2]f64, dir: SheetStrip.Dir) Turned(@TypeOf(pen)) {
    return .{ .pen = pen, .at = at, .dir = if (dir == .left) .left else .right };
}
