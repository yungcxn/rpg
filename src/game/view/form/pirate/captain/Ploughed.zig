//! the furrows her shots tear: each px worked out as the ball comes by, kept till it is grown over

const std = @import("std");
const number = @import("../../../../art/base/number.zig");
const Guns = @import("../../../../system/weapon/Captain/Guns.zig");
const Turf = @import("../../../../art/form/pirate/anchor/Turf.zig");
const broadside = @import("../../../../art/form/pirate/captain/broadside.zig");
const crumbs = @import("../../../../art/form/pirate/gun/piece/crumbs.zig");

const Ploughed = @This();

// a ball tears the turf on so many places a strip frame, so far apart along its way
const cuts = 3;
const cuts_apart = 0.27 / 0.8;
// so low it touches the ground
const touches = 3;
const widest = 1.3 + 0.3 * 3;
const hole_room = 5;
const life = 40;
const most_px = 900;

// strip frames a px is torn, from the frame the ball came by
const Px = struct { x: i16, y: i16, rank: u8, born: u8, dies: u8 };

const Furrow = struct {
    // whose it is: a slot is another ball's by its number, a loaded game another one's
    seed: u32 = 0,
    tick: u32 = 0,
    ball: broadside.Ball = undefined,
    // strip frames of it that are worked out
    reached: u32 = 0,
    count: usize = 0,
    // more of them than there is room for are left out: none has been seen to be
    px: [most_px]Px = undefined,

    fn is_of(furrow: *const Furrow, shot: *const Guns.Shot) bool {
        const ball = &shot.ball;
        return furrow.reached > 0 and furrow.seed == shot.seed and furrow.tick == shot.tick and
            std.meta.eql(furrow.ball.to, ball.to) and std.meta.eql(furrow.ball.from, ball.from) and
            furrow.ball.line == ball.line and furrow.ball.level == ball.level and
            furrow.ball.ploughs == ball.ploughs;
    }
};

list: [@typeInfo(@FieldType(Guns, "list")).array.len]Furrow = @splat(.{}),

/// all of shot `slot` that is torn at `age`, into a sheet that holds its whole way
pub fn tear(ploughed: *Ploughed, turf: *Turf, slot: usize, shot: *const Guns.Shot, age: u32) void {
    if (age <= broadside.flies) return;
    const furrow = &ploughed.list[slot];
    if (!furrow.is_of(shot)) {
        furrow.seed = shot.seed;
        furrow.tick = shot.tick;
        furrow.ball = shot.ball;
        furrow.reached = broadside.flies;
        furrow.count = 0;
    }
    const last = @min(age, shot.ball.life() - 1);
    while (furrow.reached < last) {
        furrow.reached += 1;
        cut(furrow, furrow.reached);
    }
    for (furrow.px[0..furrow.count]) |*px| {
        if (age < px.born or age >= px.dies) continue;
        const column = px.x - turf.corner[0];
        const row = px.y - turf.corner[1];
        if (column < 0 or row < 0 or column >= turf.size[0] or row >= turf.size[1]) continue;
        const own = &turf.px[@intCast(row)][@intCast(column)];
        own.* = @max(own.*, px.rank);
    }
}

// where it comes down in strip frame `born`: three small holes back along its way
fn cut(furrow: *Furrow, born: u32) void {
    const ball = &furrow.ball;
    const place = ball.at(born);
    if (place.up >= touches) return;
    const run = ball.speed();
    var rolls: number.Rolls = .init(crumbs.part_seed(furrow.seed, born));
    const back = [2]f64{ run[0] * cuts_apart * (cuts - 1), run[1] * cuts_apart * (cuts - 1) };
    const from = place.ground;
    var turf: Turf = undefined;
    turf.begin(.{
        @min(from[0], from[0] - back[0]) - hole_room,
        @min(from[1], from[1] - back[1]) - hole_room,
    }, .{
        @max(from[0], from[0] - back[0]) + hole_room,
        @max(from[1], from[1] - back[1]) + hole_room,
    });
    for (0..cuts) |i| {
        const share = @as(f64, @floatFromInt(i)) * cuts_apart;
        const at: [2]f64 = .{
            from[0] - run[0] * share + rolls.between(-1, 1),
            from[1] - run[1] * share,
        };
        const wide = rolls.between(0.7, 1.3 + 0.3 * @as(f64, @floatFromInt(ball.level)));
        turf.hole(at, wide, .{ .deep = .wine, .rim = .rust, .lip = .lime }, .{ .age = 0 });
    }
    for (turf.px[0..turf.size[1]], 0..) |*line, row| {
        for (line[0..turf.size[0]], 0..) |rank, column| {
            if (rank == 0 or furrow.count == most_px) continue;
            const x = turf.corner[0] + @as(i32, @intCast(column));
            const y = turf.corner[1] + @as(i32, @intCast(row));
            // as Turf has the grass take back what is no deep hole
            const lives = 0.55 + 0.55 * number.noise(@divFloor(x, 2), y, 4);
            const frames: u32 = @intFromFloat(@ceil(life * 0.85 * lives));
            furrow.px[furrow.count] = .{
                .x = @intCast(x),
                .y = @intCast(y),
                .rank = rank,
                .born = @intCast(born),
                .dies = @intCast(born + frames),
            };
            furrow.count += 1;
        }
    }
}

test "ploughed: kept or worked out anew, a furrow is the turf's own holes, frame by frame" {
    const t = std.testing;
    for ([_]f64{ 60, 150 }) |x| for (1..4) |level| {
        const shot: Guns.Shot = .{ .live = true, .tick = 9, .seed = 5, .ball = .{
            .level = @intCast(level),
            .from = .{ 100, 30 },
            .line = 34,
            .to = .{ x, 84 },
            .ploughs = 9,
        } };
        var kept: Ploughed = .{};
        var most: usize = 0;
        for (0..broadside.flies + 9 + broadside.earth_life) |frame| {
            const age: u32 = @intCast(frame);
            var anew: Ploughed = .{};
            var sheets: [3]Turf = undefined;
            for (&sheets) |*sheet| sheet.begin(.{ -30, 60 }, .{ 220, 200 });
            kept.tear(&sheets[0], 3, &shot, age);
            anew.tear(&sheets[1], 3, &shot, age);
            var born: u32 = broadside.flies + 1;
            while (born <= @min(age, shot.ball.life() - 1)) : (born += 1) {
                const place = shot.ball.at(born);
                if (place.up >= touches) continue;
                var rolls: number.Rolls = .init(crumbs.part_seed(5, born));
                for (0..cuts) |i| {
                    const share = @as(f64, @floatFromInt(i)) * cuts_apart;
                    const run = shot.ball.speed();
                    const at: [2]f64 = .{
                        place.ground[0] - run[0] * share + rolls.between(-1, 1),
                        place.ground[1] - run[1] * share,
                    };
                    const wide = rolls.between(0.7, 1.3 + 0.3 * @as(f64, @floatFromInt(level)));
                    try t.expect(wide <= widest);
                    sheets[2].hole(at, wide, .{ .deep = .wine, .rim = .rust, .lip = .lime }, .{
                        .age = age - born,
                    });
                }
            }
            for (0..sheets[0].size[1]) |row| {
                const long = sheets[0].size[0];
                try t.expectEqualSlices(u8, sheets[2].px[row][0..long], sheets[0].px[row][0..long]);
                try t.expectEqualSlices(u8, sheets[2].px[row][0..long], sheets[1].px[row][0..long]);
            }
            most = @max(most, kept.list[3].count);
        }
        try t.expect(most > 100 and most < most_px);

        // the next ball of that slot goes the same way, its holes are its own
        var next = shot;
        next.seed += 16;
        var anew: Ploughed = .{};
        var sheets: [2]Turf = undefined;
        for (&sheets, [2]*Ploughed{ &kept, &anew }) |*sheet, ploughed| {
            sheet.begin(.{ -30, 60 }, .{ 220, 200 });
            ploughed.tear(sheet, 3, &next, 14);
        }
        for (0..sheets[0].size[1]) |row| {
            const long = sheets[0].size[0];
            try t.expectEqualSlices(u8, sheets[1].px[row][0..long], sheets[0].px[row][0..long]);
        }
    };
}
