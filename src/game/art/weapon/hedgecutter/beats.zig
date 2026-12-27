//! the Hedgecutter's moves as beats: a dull edge jams and is torn out, a bright one goes through

// as the picked clips play them (agent/workfiles/art/picks/weapon-hedgecutter-*), their wind ups
// shorter: a light is out 8 ticks after its press
const std = @import("std");
const quick = @import("engine:quick.zig");
const BladeBeat = @import("../BladeBeat.zig");

pub const Id = enum {
    // dull: over the shoulder, it jams (or meets nothing); torn out backwards by the hook; the
    // whole edge pulled through the foe: that whets it
    hack,
    hack_air,
    tear,
    draw,
    // bright: flat, back, down from the shoulder
    flat,
    back,
    hook,
    // the heavies: dull it sticks, bright it falls through into the turf
    chop,
    chop_air,
    second,
    second_air,
    fells,
    // after three strokes of the stone
    charged,
    parry,
    // out of the roll, out of a run, into the open foe
    rise,
    run,
    lunge,
    riposte,
    back_cut,
    side_cut,
    late,
    finish,
};

/// how he carries it at his side, the way he looks right
pub const carried = [3]f64{ 62, -128, -146 };

/// `level` from 0
pub fn of(id: Id, level: u2) BladeBeat.Move {
    const own = if (level == 2) sawed.get(id) else null;
    return .{ .from = from(id, level), .beats = own orelse plain(id) };
}

// the third level's saw comes back through them
const Sawed = std.enums.EnumArray(Id, ?[]const BladeBeat);
const sawed: Sawed = blk: {
    var out: Sawed = .initFill(null);
    out.set(.flat, &flat_saw);
    out.set(.back, &back_saw);
    out.set(.hook, &hook_saw);
    out.set(.charged, &saws);
    break :blk out;
};

// named: a list built where its address is taken lies on the stack and is gone on return
const flat_saw = there_and_back(&flat, &flat_end);
const back_saw = there_and_back(&back, &back_end);
const hook_saw = there_and_back(&hook, &hook_end);
const flat_through = flat ++ goes_through(flat[2]) ++ flat_end;
const back_through = back ++ goes_through(back[2]) ++ back_end;
const hook_through = hook ++ goes_through(hook[2]) ++ hook_end;
const run = thrust(6, 8, 16);
const lunge = thrust(12, 6, 22);
const riposte = thrust(10, 6, 20);

fn plain(id: Id) []const BladeBeat {
    return switch (id) {
        .hack => &(hacked ++ jammed),
        .hack_air => &(hacked ++ swung_out),
        .tear => &tear,
        .draw => &draw,
        .flat => &flat_through,
        .back => &back_through,
        .hook => &hook_through,
        .chop => &(chop ++ chop_stuck),
        .chop_air => &(chop ++ chop_out),
        .second => &(second ++ second_stuck),
        .second_air => &(second ++ second_out),
        .fells => &fells,
        .charged => &(charged ++ charged_end),
        .parry => &parry,
        .rise => &rise,
        .run => &run,
        .lunge => &lunge,
        .riposte => &riposte,
        .back_cut => &back_cut,
        .side_cut => &side_cut,
        .late => &late,
        .finish => &finish,
    };
}

// the angle the move before it leaves the blade at
fn from(id: Id, level: u2) f64 {
    return switch (id) {
        .hack, .hack_air, .chop, .chop_air, .parry, .rise, .run, .riposte => carried[level],
        .tear => 2,
        .draw => -150,
        .flat => 26,
        .back => -44,
        .hook => -52,
        .second, .second_air, .fells => carried[level],
        .charged => 174,
        .lunge, .back_cut, .side_cut, .late, .finish => 16,
    };
}

const hacked = [_]BladeBeat{
    .{ .arc = .swing, .frame = 0, .ticks = 6, .degrees = -125, .how = .both },
    .{ .arc = .swing, .frame = 0, .ticks = 2, .degrees = -138, .hand = .{ -1, 0 } },
    .{
        .arc = .swing,
        .frame = 1,
        .ticks = 2,
        .degrees = -60,
        .how = .line,
        .ahead = 3,
        .out = true,
    },
    .{
        .arc = .swing,
        .frame = 1,
        .ticks = 2,
        .degrees = -8,
        .how = .line,
        .ahead = 3,
        .out = true,
    },
};
const jammed = [_]BladeBeat{
    .{ .arc = .thrust, .frame = 1, .ticks = 4, .degrees = 2 },
    .{ .arc = .thrust, .frame = 2, .ticks = 4, .degrees = -5, .hand = .{ -1, 0 } },
    .{ .arc = .thrust, .frame = 1, .ticks = 4, .degrees = 2 },
};
const swung_out = [_]BladeBeat{
    .{ .arc = .swing, .frame = 2, .ticks = 4, .degrees = 16 },
    .{ .arc = .swing, .frame = 3, .ticks = 8, .degrees = 20 },
};

const tear = [_]BladeBeat{
    .{ .arc = .rip_back, .frame = 0, .ticks = 4, .degrees = 8, .hand = .{ 1, 0 }, .turned = true },
    .{
        .arc = .rip_back,
        .frame = 1,
        .ticks = 2,
        .degrees = -35,
        .how = .line,
        .turned = true,
        .out = true,
    },
    .{ .arc = .rip_back, .frame = 2, .ticks = 4, .degrees = -120, .ahead = -9, .turned = true },
    .{ .arc = .rip_back, .frame = 3, .ticks = 8, .degrees = -150, .turned = true },
};

const draw = [_]BladeBeat{
    .{ .arc = .sweep, .frame = 0, .ticks = 6, .degrees = -60, .how = .both },
    .{
        .arc = .sweep,
        .frame = 1,
        .ticks = 2,
        .degrees = -34,
        .how = .line,
        .ahead = 3.5,
        .hand = .{ 3, 0 },
    },
    .{
        .arc = .sweep,
        .frame = 1,
        .ticks = 2,
        .degrees = -8,
        .how = .line,
        .ahead = 3.5,
        .hand = .{ 3, 0 },
        .out = true,
    },
} ++ pulled ++ [_]BladeBeat{
    .{ .arc = .back_reap, .frame = 1, .ticks = 6, .degrees = 22, .hand = .{ -2, 0 }, .bright = 1 },
    .{ .arc = .back_reap, .frame = 1, .ticks = 6, .degrees = 26, .how = .both, .bright = 1 },
};
// the blade runs back through his hand's height, whetted from hilt to tip; its end cuts
const pulled = blk: {
    var beats: [6]BladeBeat = undefined;
    for (&beats, 0..) |*beat, k| {
        const gone: f64 = @floatFromInt(k);
        beat.* = .{
            .arc = .sweep,
            .frame = if (k < 2) 1 else 2,
            .ticks = 2,
            .degrees = -8 + 4 * gone,
            .how = .line,
            .ahead = -1,
            .hand = .{ 3 - 2.4 * gone, 0 },
            .bright = (gone + 1) / 6,
            .out = true,
            .again = k == 5,
        };
    }
    break :blk beats;
};

const flat = bright(.broad_sweep, 165, 174, 6);
const flat_end = [_]BladeBeat{
    .{ .arc = .broad_sweep, .frame = 2, .ticks = 4, .degrees = -18 },
    .{ .arc = .broad_sweep, .frame = 3, .ticks = 10, .degrees = -44, .how = .both },
};
const back = bright(.back, 150, 160, 5);
const back_end = [_]BladeBeat{
    .{ .arc = .back, .frame = 2, .ticks = 4, .degrees = -21 },
    .{ .arc = .back, .frame = 3, .ticks = 10, .degrees = -52, .how = .both },
};
const hook = bright(.hook, -130, -142, 6);
const hook_end = [_]BladeBeat{
    .{ .arc = .hook, .frame = 2, .ticks = 4, .degrees = 6 },
    .{ .arc = .hook, .frame = 3, .ticks = 10, .degrees = 16, .how = .both },
};

fn bright(arc: @FieldType(BladeBeat, "arc"), wound: f64, held: f64, ahead: f64) [3]BladeBeat {
    const turned = wound > 0;
    return .{
        .{ .arc = arc, .frame = 0, .ticks = 6, .degrees = wound, .how = .both, .turned = turned },
        .{
            .arc = arc,
            .frame = 0,
            .ticks = 2,
            .degrees = held,
            .hand = .{ -1, 0 },
            .turned = turned,
        },
        .{
            .arc = arc,
            .frame = 1,
            .ticks = 2,
            .degrees = 0,
            .how = .line,
            .ahead = ahead,
            .turned = turned,
            .out = true,
        },
    };
}

fn goes_through(cut: BladeBeat) [1]BladeBeat {
    return .{.{
        .arc = cut.arc,
        .frame = cut.frame,
        .ticks = 6,
        .degrees = 0,
        .turned = cut.turned,
    }};
}

// the saw's teeth stand in them, then the way back
fn there_and_back(comptime cut: []const BladeBeat, comptime end: []const BladeBeat) [8]BladeBeat {
    const there = cut[cut.len - 1];
    return cut[0..].* ++ goes_through(there) ++ [2]BladeBeat{
        .{
            .arc = there.arc,
            .frame = there.frame,
            .ticks = 6,
            .degrees = 1,
            .hand = .{ 1, 0 },
            .turned = there.turned,
        },
        .{
            .arc = there.arc,
            .frame = there.frame,
            .ticks = 4,
            .degrees = -6,
            .hand = .{ -3, 0 },
            .turned = !there.turned,
            .out = true,
            .again = true,
        },
    } ++ end[0..].*;
}

const chop = [_]BladeBeat{
    .{ .arc = .chop, .frame = 0, .ticks = 8, .degrees = -112, .how = .both },
    .{ .arc = .chop, .frame = 0, .ticks = 6, .degrees = -128, .hand = .{ -1, -1 } },
    .{
        .arc = .chop,
        .frame = 1,
        .ticks = 2,
        .degrees = -60,
        .how = .line,
        .ahead = 4,
        .out = true,
    },
    .{ .arc = .chop, .frame = 1, .ticks = 2, .degrees = 4, .how = .line, .ahead = 5, .out = true },
};
const chop_stuck = [_]BladeBeat{
    .{ .arc = .chop, .frame = 2, .ticks = 4, .degrees = 16 },
    .{ .arc = .chop, .frame = 2, .ticks = 4, .degrees = 10, .hand = .{ -2, -1 } },
    .{ .arc = .chop, .frame = 2, .ticks = 4, .degrees = 16 },
    .{ .arc = .rip_back, .frame = 2, .ticks = 4, .degrees = -70, .ahead = -4 },
    .{ .arc = .rip_back, .frame = 3, .ticks = 6, .degrees = -40 },
};
const chop_out = [_]BladeBeat{
    .{ .arc = .chop, .frame = 2, .ticks = 12, .degrees = 18 },
    .{ .arc = .chop, .frame = 3, .ticks = 10, .degrees = 6, .how = .both },
};
const fells = chop ++ [_]BladeBeat{
    .{ .arc = .chop, .frame = 2, .ticks = 2, .degrees = 18, .how = .line, .ahead = 3, .out = true },
    .{ .arc = .chop, .frame = 2, .ticks = 12, .degrees = 20 },
    .{ .arc = .chop, .frame = 3, .ticks = 8, .degrees = 6, .how = .both },
};

const second = [_]BladeBeat{
    .{ .arc = .hook, .frame = 0, .ticks = 8, .degrees = -130, .how = .both },
    .{ .arc = .hook, .frame = 0, .ticks = 4, .degrees = -142, .hand = .{ -1, 0 } },
    .{
        .arc = .hook,
        .frame = 1,
        .ticks = 2,
        .degrees = -60,
        .how = .line,
        .ahead = 4,
        .out = true,
    },
    .{ .arc = .hook, .frame = 1, .ticks = 2, .degrees = 0, .how = .line, .ahead = 5, .out = true },
};
const second_stuck = [_]BladeBeat{
    .{ .arc = .hook, .frame = 1, .ticks = 4, .degrees = 12 },
    .{ .arc = .hook, .frame = 1, .ticks = 4, .degrees = 6, .hand = .{ -2, -1 } },
    .{ .arc = .hook, .frame = 1, .ticks = 4, .degrees = 12 },
    .{ .arc = .rip_back, .frame = 2, .ticks = 4, .degrees = -70, .ahead = -4 },
    .{ .arc = .rip_back, .frame = 3, .ticks = 8, .degrees = -40 },
};
const second_out = [_]BladeBeat{
    .{ .arc = .hook, .frame = 2, .ticks = 12, .degrees = 16 },
    .{ .arc = .hook, .frame = 3, .ticks = 12, .degrees = 10, .how = .both },
};

const charged = [_]BladeBeat{
    .{
        .arc = .broad_sweep,
        .frame = 0,
        .ticks = 4,
        .degrees = 174,
        .hand = .{ -1, 0 },
        .turned = true,
    },
    .{
        .arc = .broad_sweep,
        .frame = 1,
        .ticks = 2,
        .degrees = 0,
        .how = .line,
        .ahead = 9,
        .turned = true,
        .out = true,
    },
    .{ .arc = .broad_sweep, .frame = 1, .ticks = 8, .degrees = 0, .turned = true },
};
const charged_end = [_]BladeBeat{
    .{ .arc = .broad_sweep, .frame = 2, .ticks = 6, .degrees = -20 },
    .{ .arc = .broad_sweep, .frame = 3, .ticks = 12, .degrees = -35, .how = .both },
};
const saws = charged ++ [_]BladeBeat{
    .{
        .arc = .broad_sweep,
        .frame = 1,
        .ticks = 6,
        .degrees = 2,
        .hand = .{ 1, 0 },
        .turned = true,
    },
    .{
        .arc = .broad_sweep,
        .frame = 2,
        .ticks = 2,
        .degrees = -8,
        .how = .line,
        .out = true,
        .again = true,
    },
} ++ charged_end;

// the flat of it upright before him
const parry = [_]BladeBeat{
    .{ .arc = .swing, .frame = 0, .ticks = 4, .degrees = -72, .hand = .{ 5, 0 } },
    .{ .arc = .swing, .frame = 0, .ticks = 9, .degrees = -76, .hand = .{ 5, 0 } },
    .{ .arc = .swing, .frame = 3, .ticks = 18, .degrees = 40, .how = .both },
};

const rise = [_]BladeBeat{
    .{ .arc = .back, .frame = 0, .ticks = 4, .degrees = 160, .turned = true },
} ++ backhand(.back) ++ [_]BladeBeat{
    .{ .arc = .back, .frame = 3, .ticks = 12, .degrees = -52, .how = .both, .turned = true },
};
const back_cut = [_]BladeBeat{
    .{ .arc = .back_cut, .frame = 0, .ticks = 4, .degrees = 150, .turned = true },
} ++ backhand(.back_cut) ++ [_]BladeBeat{
    .{ .arc = .back_cut, .frame = 3, .ticks = 12, .degrees = -50, .how = .both, .turned = true },
};
const side_cut = [_]BladeBeat{
    .{ .arc = .turn, .frame = 0, .ticks = 6, .degrees = 160, .turned = true },
} ++ backhand(.turn) ++ [_]BladeBeat{
    .{ .arc = .turn, .frame = 3, .ticks = 12, .degrees = -40, .how = .both, .turned = true },
};

fn backhand(arc: @FieldType(BladeBeat, "arc")) [3]BladeBeat {
    var beats: [3]BladeBeat = undefined;
    for (&beats, [_]f64{ 60, 0, -34 }, [_]u8{ 1, 1, 2 }) |*beat, degrees, frame| beat.* = .{
        .arc = arc,
        .frame = frame,
        .ticks = 2,
        .degrees = degrees,
        .how = .line,
        .turned = true,
        .out = true,
    };
    return beats;
}

fn thrust(wound: u8, out: u8, after: u8) [4]BladeBeat {
    return .{
        .{
            .arc = .thrust,
            .frame = 0,
            .ticks = wound,
            .degrees = -14,
            .how = .both,
            .hand = .{ -3, 0 },
        },
        .{ .arc = .thrust, .frame = 1, .ticks = out, .degrees = 0, .hand = .{ 3, 0 }, .out = true },
        .{ .arc = .thrust, .frame = 2, .ticks = after / 2, .degrees = 4 },
        .{ .arc = .thrust, .frame = 3, .ticks = after - after / 2, .degrees = 20, .how = .both },
    };
}

const late = overhead(6) ++ [_]BladeBeat{
    .{ .arc = .chop, .frame = 2, .ticks = 6, .degrees = 18 },
    .{ .arc = .chop, .frame = 3, .ticks = 8, .degrees = 8, .how = .both },
};
const finish = overhead(10) ++ [_]BladeBeat{
    .{ .arc = .chop, .frame = 2, .ticks = 10, .degrees = 20 },
    .{ .arc = .chop, .frame = 3, .ticks = 12, .degrees = 8, .how = .both },
};

fn overhead(wound: u8) [4]BladeBeat {
    return .{
        .{ .arc = .chop, .frame = 0, .ticks = wound, .degrees = -128, .how = .both },
        .{ .arc = .chop, .frame = 1, .ticks = 2, .degrees = -60, .how = .line, .out = true },
        .{ .arc = .chop, .frame = 1, .ticks = 2, .degrees = 4, .how = .line, .out = true },
        .{ .arc = .chop, .frame = 2, .ticks = 2, .degrees = 14, .how = .line, .out = true },
    };
}

/// the stone run up the blade: which stroke, how far up it is, whether it is on the steel
pub const Stroke = struct {
    /// the strokes done
    done: u2,
    /// 0 at the hilt, 1 at the tip
    along: f64,
    on: bool,
    /// how far he draws the blade back under it
    pull: f64,

    pub const most = 3;

    /// `tick` since the first began, each `gap` ticks long
    pub fn at(tick: u32, gap: u32) Stroke {
        const stroke = quick.split(tick, gap);
        const nth = stroke.times;
        if (nth >= most) return .{ .done = most, .along = 1, .on = false, .pull = 0 };
        const film: f64 = @floatFromInt(stroke.rest / BladeBeat.film_ticks + 1);
        const goes = @as(f64, @floatFromInt(gap)) / BladeBeat.film_ticks - 3;
        const on = film <= goes;
        const along = if (on) into(film / goes) else @max(0, 1 - (film - goes) / 3);
        return .{ .done = @intCast(nth), .along = along, .on = on, .pull = along };
    }

    /// the tick of a stroke the stone comes to the tip on
    pub fn whets_at(gap: u32) u32 {
        return gap - 4 * BladeBeat.film_ticks;
    }

    fn into(share: f64) f64 {
        return share * share * share;
    }

    pub fn degrees(stroke: Stroke, walking: bool) f64 {
        return @as(f64, if (walking) -16 else -9) - 4 * stroke.pull;
    }
};

test "a light is out within 8 ticks, jammed or in the air it takes as long" {
    const t = std.testing;
    for (0..3) |level| {
        for ([_]Id{ .hack, .tear, .draw, .flat, .back, .hook }) |id| {
            try t.expect(of(id, @intCast(level)).strikes().from <= 8);
        }
        const pairs = [_][2]Id{
            .{ .hack, .hack_air }, .{ .chop, .chop_air }, .{ .second, .second_air },
        };
        for (pairs) |two| {
            const stuck = of(two[0], @intCast(level));
            const air = of(two[1], @intCast(level));
            try t.expectEqual(stuck.ticks(), air.ticks());
            try t.expectEqual(stuck.strikes(), air.strikes());
        }
    }
}

test "the stone runs to the tip on the steel, comes back lifted, three times" {
    const t = std.testing;
    for ([_]u32{ 16, 18 }) |gap| for (0..3) |nth| {
        const start: u32 = @intCast(nth * gap);
        try t.expect(Stroke.at(start, gap).along < 0.1);
        const end = Stroke.at(start + Stroke.whets_at(gap), gap);
        try t.expect(end.on and end.along == 1 and end.done == nth);
        try t.expect(!Stroke.at(start + Stroke.whets_at(gap) + 2, gap).on);
        try t.expectEqual(3, Stroke.at(3 * gap, gap).done);
    };
}
