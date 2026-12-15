//! where a pose lands on the canvas: the root's ground point on the feet, the body scaled, turned

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const bvh = @import("../bvh.zig");

const View = @This();

yaw: f64,
ground: [2]f64,
floor: f64,
scale: f64,
feet: [2]f64,

pub const Facing = enum { down, up, right, left };

// depth toward the viewer shows at this share (the game's 3/4 view draws bodies upright)
const depth_squash = 0.5;

// the view of frames `from` to `to` turned to `facing`: forward is the mean over those
// frames (a swing turns the hips through its target), the scale from the rest skeleton,
// the floor and the root's ground point from frame `from`
pub fn of(
    gpa: std.mem.Allocator,
    motion: bvh.Motion,
    from: usize,
    to: usize,
    facing: Facing,
    height: f64,
    feet: [2]f64,
) !View {
    var fwd = [2]f64{ 0, 0 };
    for (from..to + 1) |f| {
        const pos = try bvh.positions(gpa, motion, f);
        defer gpa.free(pos);
        const d = bvh.forward(motion, pos);
        fwd = .{ fwd[0] + d[0], fwd[1] + d[1] };
    }
    const want: [2]f64 = switch (facing) {
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
    };
    const ref = try bvh.positions(gpa, motion, from);
    defer gpa.free(ref);
    const tall = try bvh.rest_height(gpa, motion);
    const v: View = .{
        .yaw = std.math.atan2(want[1], want[0]) - std.math.atan2(fwd[1], fwd[0]),
        .ground = .{ 0, 0 },
        .floor = bvh.floor(ref),
        .scale = if (tall > 0) height / tall else 1,
        .feet = feet,
    };
    return v.anchored(ref[0]);
}

// the same view with the ground point under `root` on the feet (a cycle in place)
pub fn anchored(self: View, root: [3]f64) View {
    const turned = self.turn(root);
    var out = self;
    out.ground = .{ turned[0], turned[2] };
    return out;
}

// a point turned about the vertical axis by the view's yaw
fn turn(self: View, p: [3]f64) [3]f64 {
    const c = @cos(self.yaw);
    const s = @sin(self.yaw);
    return .{ p[0] * c - p[2] * s, p[1], p[0] * s + p[2] * c };
}

// canvas x, y of a world point, and its depth (larger: nearer the viewer)
pub fn project(self: View, p: [3]f64) [3]f64 {
    const t = self.turn(p);
    const gx = (t[0] - self.ground[0]) * self.scale;
    const gy = (t[2] - self.ground[1]) * self.scale * depth_squash;
    const h = (t[1] - self.floor) * self.scale;
    return .{ self.feet[0] + gx, self.feet[1] + gy - h, t[2] };
}

pub const Colors = struct {
    left: palette.Color,
    right: palette.Color,
    center: palette.Color,
    hand: palette.Color,
};

// the bones (parent to joint) far to near in their side's color, the right hand marked;
// `screen` holds every joint projected
pub fn draw(
    gpa: std.mem.Allocator,
    grid: art.Grid,
    m: bvh.Motion,
    screen: []const [3]f64,
    colors: Colors,
) !void {
    const order = try gpa.alloc(usize, m.joints.len);
    defer gpa.free(order);
    for (order, 0..) |*o, i| o.* = i;
    const Depth = struct {
        fn nearer(s: []const [3]f64, a: usize, b: usize) bool {
            return s[a][2] < s[b][2];
        }
    };
    std.mem.sort(usize, order, screen, Depth.nearer);
    for (order) |i| {
        const p = m.joints[i].parent orelse continue;
        var s = bvh.side(m.joints[i].name);
        if (s == .center) s = bvh.side(m.joints[p].name);
        const color = switch (s) {
            .left => colors.left,
            .right => colors.right,
            .center => colors.center,
        };
        grid.line(px_middle(screen[p]), px_middle(screen[i]), color, 1);
    }
    if (bvh.find(m, "RightHand")) |i| {
        grid.line(px_middle(screen[i]), px_middle(screen[i]), colors.hand, 1);
    }
}

// a canvas point moved so the grid's floor lands it on its nearest px
fn px_middle(p: [3]f64) [2]f32 {
    return .{ @floatCast(p[0] + 0.5), @floatCast(p[1] + 0.5) };
}

test "view: feet on the canvas spot, the body scaled to the height, facing turned" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();
    const motion = try bvh.parse(allocator, bvh.sample);
    const pos = try bvh.positions(allocator, motion, 1);
    const feet = [2]f64{ 24, 40 };
    const down = try of(allocator, motion, 1, 1, .down, 30, feet);
    const foot = down.project(pos[2]);
    try std.testing.expectApproxEqAbs(@as(f64, 40), foot[1], 1e-9);
    const right = try of(allocator, motion, 1, 1, .right, 30, feet);
    // facing right, the arm held forward reaches right of the hips
    const hand = right.project(pos[bvh.find(motion, "RightHand").?]);
    try std.testing.expect(hand[0] > feet[0] + 8);
    const head = down.project(pos[bvh.find(motion, "Head_end").?]);
    try std.testing.expectApproxEqAbs(@as(f64, 10), head[1], 1e-9);
    // in place: the hips moved 5 forward (down on screen), anchored they stay put
    var moved = pos[0];
    moved[2] += 5;
    try std.testing.expect(down.project(moved)[1] > down.project(pos[0])[1] + 3);
    const still = down.anchored(moved).project(moved);
    try std.testing.expectApproxEqAbs(down.project(pos[0])[1], still[1], 1e-9);
}
