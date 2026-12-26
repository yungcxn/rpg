//! called: the arm falls out of the sky onto him; the game's own drawing (art/form/cyborg/change)

const palette = @import("palette");
const art = @import("art");
const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const stage = @import("stage.zig");

const Cast = kit.Cast;
const change = cyborg_drawn.change.called;
const poses = cyborg_drawn.change.poses;

const place: change.Stage = .{ .feet = .{ stage.middle, kit.ground } };

pub fn draw(cast: Cast, out: []Canvas) anyerror!void {
    const cells: Cells = .{ .cast = cast };
    for (out, 0..) |c, t| {
        if (t >= stage.in and t < stage.back) change.into_ground(c, place, t - stage.in);
        stage.shade(c, 7);
        if (t >= stage.changed and t < stage.back) {
            stage.idle(c, cast, t);
        } else if (t < stage.in or t >= stage.undone) {
            stage.whole(c, cast, stage.man(stage.breath(t)), .{ 0, 0 });
        } else if (t < stage.changed) {
            const now = t - stage.in;
            shown(c, cast, change.into_shown(now), change.into_aside(now));
            change.into_arm(c, cells, place, now);
        } else {
            const now = t - stage.back;
            shown(c, cast, change.back_shown(now), change.back_aside(now));
            change.back_seam(c, cells, place, now);
            change.back_arm(c, cells, place, now);
        }
        if (t >= stage.back) change.back_over(c, place, t - stage.back);
        if (t < stage.in or t >= stage.back) continue;
        const now = t - stage.in;
        change.into_over(c, cells, place, now);
        const stands = if (t >= stage.changed) [2]f64{ 5, -14 } else null;
        const lens = change.lens(.right, now) orelse stands orelse continue;
        change.boot(c, .{ place.feet[0] + lens[0], place.feet[1] + lens[1] }, now);
    }
}

fn shown(c: Canvas, cast: Cast, body: change.Shown, aside: f64) void {
    const pose = switch (body) {
        .man => |man| stage.man(switch (man) {
            .looks_up => 6,
            .braces => 10,
            .sets_feet => 5,
            .stands => 0,
        }),
        .bare => |spot| pose_of(spot),
    };
    stage.whole(c, cast, pose, .{ aside, 0 });
}

fn pose_of(spot: usize) kit.Pose {
    var left = spot;
    for (poses) |pose| {
        if (left < pose.frames.len) return stage.at(pose.name, pose.frames[left]);
        left -= pose.frames.len;
    }
    unreachable;
}

const Cells = struct {
    cast: Cast,

    pub fn at(cells: Cells, spot: usize, column: usize, row: usize) palette.Color {
        const pose = pose_of(spot);
        const rig = cells.cast.rig(pose.move);
        if (row >= rig.frames[pose.frame].len) return .clear;
        const index = rig.frames[pose.frame][row][column];
        return if (index == art.Grid.hole) .clear else @fromBackingInt(@as(u4, @intCast(index)));
    }
};
