//! a form's pack: assets/<form>'s pictures into the body store, their marks into its tables

const std = @import("std");
const blob = @import("blob");
const png = @import("png");
const form_pack = @import("form_pack");
const BodyPacker = @import("BodyPacker.zig");

pub const Files = struct { clips: []const u8, frames: []const u8 };

const Clip = struct { first: usize = 0, count: usize = 0 };
const Picture = struct { x: usize, y: usize, w: usize, h: usize };

// `<layer>:<picture>,<x>,<y>`: the picture's top left px in the cell
fn piece_of(word: []const u8) !struct { []const u8, usize, [2]i32 } {
    const colon = std.mem.indexOfScalar(u8, word, ':') orelse return error.FormMark;
    var numbers = std.mem.splitScalar(u8, word[colon + 1 ..], ',');
    const picture = try std.fmt.parseInt(usize, numbers.next() orelse "", 10);
    const x = try std.fmt.parseInt(i32, numbers.next() orelse "", 10);
    const y = try std.fmt.parseInt(i32, numbers.next() orelse "", 10);
    return .{ word[0..colon], picture, .{ x, y } };
}

/// the packer of the form whose names and layout `pack` holds (src/game/art/form/form_pack.zig)
pub fn Packer(comptime pack: type) type {
    const Tables = pack.Tables;
    return struct {
        /// one png and its marks, for one sheet: the weapon's level, and that of the body it is
        /// drawn on
        pub const Source = struct { of: Named, img: png.Rgba, marks: []const u8 };
        pub const Named = struct { sheet: pack.Sheet, level: usize, body: usize };

        /// what a file is named after: `<sheet>_<level>`, or for a body of a higher level
        /// `<sheet>_<weapon's level>_<body's level>`; a weapon above his body is no name: the
        /// level rule (kb/design/forms.txt)
        pub fn named(path: []const u8) ?Named {
            var words = std.mem.splitScalar(u8, std.fs.path.stem(path), '_');
            const sheet = std.meta.stringToEnum(pack.Sheet, words.first()) orelse return null;
            const level = level_of(words.next() orelse return null) orelse return null;
            const other = words.next() orelse
                return .{ .sheet = sheet, .level = level, .body = level };
            const body = level_of(other) orelse return null;
            const wanted = body > level and sheet.on_bodies() and words.next() == null;
            return if (wanted) .{ .sheet = sheet, .level = level, .body = body } else null;
        }

        fn level_of(word: []const u8) ?usize {
            const level = std.fmt.parseInt(usize, word, 10) catch return null;
            return if (level >= 1 and level <= pack.levels) level else null;
        }

        const no_clips: [pack.levels][form_pack.facings]Clip = @splat(@splat(.{}));

        /// a move: its frames, and its looks on the bodies of the higher levels
        const Move = struct {
            clips: [pack.levels][form_pack.facings]Clip = no_clips,
            looks: [pack.levels][pack.levels][form_pack.facings]Clip = @splat(no_clips),
        };

        /// what is read so far of one sheet, over its levels
        const Names = struct {
            moves: std.StringArrayHashMapUnmanaged(Move) = .empty,
            layers: std.StringArrayHashMapUnmanaged(void) = .empty,
            marks: std.StringArrayHashMapUnmanaged(void) = .empty,
            hits: std.StringArrayHashMapUnmanaged(void) = .empty,

            // the marks every sheet has stand first, in their order
            fn begin(arena: std.mem.Allocator) !Names {
                var names: Names = .{};
                for (pack.mark_words) |word| try names.marks.put(arena, word, {});
                return names;
            }
        };

        const Lists = struct {
            frames: std.ArrayList(Tables.Frame) = .empty,
            looks: std.ArrayList(Tables.Look) = .empty,
            pieces: std.ArrayList(form_pack.Piece) = .empty,
            holes: std.ArrayList(u8) = .empty,
            // where the same pieces, the same hole lie already
            known_pieces: std.StringHashMapUnmanaged(u32) = .empty,
            known_holes: std.StringHashMapUnmanaged(u32) = .empty,
        };

        /// every source's pictures into `bodies`; the two files of his tables
        pub fn lay(arena: std.mem.Allocator, bodies: *BodyPacker, sources: []const Source) !Files {
            var by_sheet: [pack.sheets]Names = undefined;
            for (&by_sheet) |*names| names.* = try .begin(arena);
            var lists: Lists = .{};
            for (std.enums.values(pack.Sheet)) |sheet| for (1..pack.levels + 1) |level| {
                if (level > 1 and only_one(sheet)) continue;
                const of: Named = .{ .sheet = sheet, .level = level, .body = level };
                const source = try source_of(sources, of);
                const names = &by_sheet[@backingInt(sheet)];
                const shown = try read(arena, bodies, names, &lists, source);
                try keep(arena, names, &lists, source, shown);
            };
            // after them all: the pictures of like levels keep their numbers
            for (std.enums.values(pack.Sheet)) |sheet| {
                if (!sheet.on_bodies()) continue;
                const names = &by_sheet[@backingInt(sheet)];
                for (1..pack.levels + 1) |level| for (level + 1..pack.levels + 1) |body| {
                    const of: Named = .{ .sheet = sheet, .level = level, .body = body };
                    const source = try source_of(sources, of);
                    const shown = try read(arena, bodies, names, &lists, source);
                    keep_looks(arena, names, &lists, of, shown) catch |err| {
                        const wrong = .{ sheet, level, body, sheet, level };
                        std.log.err("{t}_{d}_{d}: not as {t}_{d}", wrong);
                        return err;
                    };
                };
            }
            return .{
                .clips = try write_clips(arena, by_sheet, lists.frames.items),
                .frames = try write_frames(arena, lists),
            };
        }

        // its pictures are of the ground: they are kept as they look off the grass too
        fn on_ground(sheet: pack.Sheet) bool {
            return @hasDecl(pack.Sheet, "on_ground") and sheet.on_ground();
        }

        // what looks alike at every level has the first one's file alone
        fn only_one(sheet: pack.Sheet) bool {
            return @hasDecl(pack.Sheet, "at_one_level") and sheet.at_one_level();
        }

        fn source_of(sources: []const Source, of: Named) !Source {
            for (sources) |source| if (std.meta.eql(source.of, of)) return source;
            std.log.err(pack.name ++ ": no sheet {t}, weapon {d}, body {d}", .{
                of.sheet, of.level, of.body,
            });
            return error.FormSheetMissing;
        }

        /// a line of the marks: whose frame it is, its pieces in the list
        const Shown = struct {
            move: []const u8,
            facing: form_pack.Facing,
            index: usize,
            frame: Tables.Frame,
        };

        fn keep(
            arena: std.mem.Allocator,
            names: *Names,
            lists: *Lists,
            source: Source,
            shown: []const Shown,
        ) !void {
            for (shown) |*one| {
                const entry = try names.moves.getOrPutValue(arena, one.move, .{});
                const clip = &entry.value_ptr.clips[source.of.level - 1][@backingInt(one.facing)];
                try follow(clip, one.index, lists.frames.items.len);
                try lists.frames.append(arena, one.frame);
            }
        }

        fn follow(clip: *Clip, index: usize, end: usize) !void {
            if (index != clip.count) return error.FormFrameOrder;
            if (index == 0) clip.first = end;
            if (clip.first + index != end) return error.FormFrameOrder;
            clip.count += 1;
        }

        // each move that is on other bodies too, as the one `of` names wears it
        fn keep_looks(
            arena: std.mem.Allocator,
            names: *Names,
            lists: *Lists,
            of: Named,
            shown: []const Shown,
        ) !void {
            const from = lists.looks.items.len;
            var worn: std.ArrayList(Tables.Frame) = .empty;
            for (shown) |*one| {
                const move = names.moves.getPtr(one.move) orelse return error.FormPairMove;
                if (!of.sheet.moves_on_bodies(one.move)) return error.FormPairMove;
                const clip = &move.looks[of.level - 1][of.body - 1][@backingInt(one.facing)];
                try follow(clip, one.index, lists.looks.items.len);
                try lists.looks.append(arena, one.frame.look());
                try worn.append(arena, one.frame);
            }
            for (names.moves.keys(), names.moves.values()) |name, *move| {
                if (!of.sheet.moves_on_bodies(name)) continue;
                const looks = &move.looks[of.level - 1][of.body - 1];
                for (&move.clips[of.level - 1], looks, 0..) |own, clip, facing| {
                    const other = worn.items[clip.first -| from..][0..clip.count];
                    if (tells_alike(lists.frames.items[own.first..][0..own.count], other)) continue;
                    const side: form_pack.Facing = @fromBackingInt(@intCast(facing));
                    std.log.err("{s} {t}: other ticks, hits, lift or way", .{ name, side });
                    return error.FormPairTiming;
                }
            }
        }

        // equal pictures in a row are one frame that stands longer: the frames may be cut
        // otherwise, what they say at each tick may not. the way ahead is held together where both
        // begin a frame, it is rounded to a tenth in each
        fn tells_alike(own: []const Tables.Frame, other: []const Tables.Frame) bool {
            const ticks = Timing.of(own).ticks;
            if (ticks != Timing.of(other).ticks) return false;
            var one: Walk = .{ .frames = own };
            var two: Walk = .{ .frames = other };
            for (0..ticks) |_| {
                if (one.lift() != two.lift() or one.hits() != two.hits()) return false;
                one.step();
                two.step();
                if (one.into + two.into > 0) continue;
                const rounded = one.at + two.at;
                if (2 * @abs(one.gone - two.gone) > rounded) return false;
            }
            return true;
        }

        /// a strip tick by tick
        const Walk = struct {
            frames: []const Tables.Frame,
            at: usize = 0,
            into: u8 = 0,
            /// tenths of a px he went in the frames before
            gone: i32 = 0,

            fn lift(self: *const Walk) u8 {
                return self.frames[self.at].lift;
            }

            fn hits(self: *const Walk) u8 {
                return if (self.into == 0) self.frames[self.at].hit else 0;
            }

            fn step(self: *Walk) void {
                self.into += 1;
                if (self.into < self.frames[self.at].ticks) return;
                self.gone += self.frames[self.at].go;
                self.at += 1;
                self.into = 0;
            }
        };

        fn write_clips(
            arena: std.mem.Allocator,
            by_sheet: [pack.sheets]Names,
            frames: []const Tables.Frame,
        ) ![]const u8 {
            var clips: Tables.Clips = undefined;
            var moves: std.ArrayList(form_pack.Name) = .empty;
            var first: std.ArrayList(u32) = .empty;
            var count: std.ArrayList(u8) = .empty;
            var ticks: std.ArrayList(u16) = .empty;
            var lands: std.ArrayList(u16) = .empty;
            var leaps: std.ArrayList(u16) = .empty;
            var look_first: std.ArrayList(u32) = .empty;
            var look_count: std.ArrayList(u8) = .empty;
            clips.layers = std.mem.zeroes(@TypeOf(clips.layers));
            clips.marks = std.mem.zeroes(@TypeOf(clips.marks));
            clips.hits = std.mem.zeroes(@TypeOf(clips.hits));
            for (by_sheet, 0..) |names, sheet| {
                clips.move_from[sheet] = @intCast(moves.items.len);
                clips.look_from[sheet] = @intCast(look_first.items.len);
                for (names.moves.keys(), names.moves.values()) |name, *move| {
                    try moves.append(arena, try fitted(name));
                    for (move.clips) |by_facing| for (by_facing) |clip| {
                        try first.append(arena, @intCast(clip.first));
                        try count.append(arena, @intCast(clip.count));
                        const timing: Timing = .of(frames[clip.first..][0..clip.count]);
                        try ticks.append(arena, timing.ticks);
                        try lands.append(arena, timing.lands);
                        try leaps.append(arena, timing.leaps);
                    };
                    if (!@as(pack.Sheet, @fromBackingInt(@intCast(sheet))).on_bodies()) continue;
                    for (move.looks) |by_body| for (by_body) |by_facing| for (by_facing) |clip| {
                        try look_first.append(arena, @intCast(clip.first));
                        try look_count.append(arena, @intCast(clip.count));
                    };
                }
                for (names.layers.keys(), 0..) |name, i| clips.layers[sheet][i] = try fitted(name);
                clips.layer_count[sheet] = @intCast(names.layers.count());
                for (names.marks.keys(), 0..) |name, i| clips.marks[sheet][i] = try fitted(name);
                clips.mark_count[sheet] = @intCast(names.marks.count());
                for (names.hits.keys(), 0..) |name, i| clips.hits[sheet][i] = try fitted(name);
                clips.hit_count[sheet] = @intCast(names.hits.count());
            }
            clips.move_from[pack.sheets] = @intCast(moves.items.len);
            clips.moves = moves.items;
            clips.first = first.items;
            clips.count = count.items;
            clips.ticks = ticks.items;
            clips.lands = lands.items;
            clips.leaps = leaps.items;
            clips.look_first = look_first.items;
            clips.look_count = look_count.items;
            return blob.with_stamp(arena, clips);
        }

        const Timing = struct {
            ticks: u16 = 0,
            lands: u16 = form_pack.never,
            leaps: u16 = form_pack.never,

            fn of(frames: []const Tables.Frame) Timing {
                var out: Timing = .{};
                for (frames) |frame| {
                    if (frame.hit > 0 and out.lands == form_pack.never) out.lands = out.ticks;
                    if (frame.lift > 0 and out.leaps == form_pack.never) out.leaps = out.ticks;
                    out.ticks += frame.ticks;
                }
                return out;
            }
        };

        fn write_frames(arena: std.mem.Allocator, lists: Lists) ![]const u8 {
            const header: form_pack.Header = .{
                .stamp = Tables.stamp,
                .frames = @intCast(lists.frames.items.len),
                .looks = @intCast(lists.looks.items.len),
                .pieces = @intCast(lists.pieces.items.len),
                .holes = @intCast(lists.holes.items.len),
            };
            return std.mem.concat(arena, u8, &.{
                std.mem.asBytes(&header),
                std.mem.sliceAsBytes(lists.frames.items),
                std.mem.sliceAsBytes(lists.looks.items),
                std.mem.sliceAsBytes(lists.pieces.items),
                lists.holes.items,
            });
        }

        fn fitted(name: []const u8) !form_pack.Name {
            if (name.len >= form_pack.name_bytes) return error.FormNameTooLong;
            var out: form_pack.Name = @splat(0);
            @memcpy(out[0..name.len], name);
            return out;
        }

        // `body <i> <x> <y> <w> <h>`: picture i of the png; then a line a frame, `<move> <facing>
        // <frame> ..` (Line)
        fn read(
            arena: std.mem.Allocator,
            bodies: *BodyPacker,
            names: *Names,
            lists: *Lists,
            source: Source,
        ) ![]const Shown {
            const feet = source.of.sheet.feet();
            var shown: std.ArrayList(Shown) = .empty;
            var pictures: std.ArrayList(Picture) = .empty;
            var lines = std.mem.tokenizeScalar(u8, source.marks, '\n');
            while (lines.next()) |text| {
                var words = std.mem.tokenizeScalar(u8, text, ' ');
                const name = words.next() orelse return error.FormMark;
                if (std.mem.eql(u8, name, "body")) {
                    var numbers: [5]usize = undefined;
                    for (&numbers) |*number| {
                        number.* = try std.fmt.parseInt(usize, words.next() orelse "", 10);
                    }
                    const i, const x, const y, const w, const h = numbers;
                    if (i != pictures.items.len) return error.FormPictureOrder;
                    if (x + w > source.img.w or y + h > source.img.h) return error.FormPngSize;
                    try pictures.append(arena, .{ .x = x, .y = y, .w = w, .h = h });
                    continue;
                }

                const side = words.next() orelse "";
                const facing = std.meta.stringToEnum(form_pack.Facing, side) orelse
                    return error.FormFacing;
                const index = try std.fmt.parseInt(usize, words.next() orelse "", 10);
                var line: Line = try .parse(arena, names, &words, feet);
                const first = lists.pieces.items.len;
                while (words.next()) |word| {
                    const layer, const picture, const at = try piece_of(word);
                    const known = try names.layers.getOrPut(arena, layer);
                    if (known.index >= form_pack.most_layers) return error.FormTooManyLayers;
                    const drawn = pictures.items[picture];
                    line.frame.pieces += 1;
                    if (std.mem.eql(u8, layer, form_pack.hole)) {
                        try lists.pieces.append(arena, .{
                            .body = try write_hole(arena, lists, source.img, drawn),
                            .foot = .{ @intCast(at[0] - feet[0]), @intCast(at[1] - feet[1]) },
                            .layer = @intCast(known.index),
                        });
                        continue;
                    }
                    const placed = try bodies.add_far(
                        source.img,
                        .{ .x = drawn.x, .y = drawn.y, .w = drawn.w, .h = drawn.h },
                        .{ feet[0] - at[0], feet[1] - at[1] },
                    ) orelse return error.FormPictureEmpty;
                    const lawn = if (on_ground(source.of.sheet))
                        try bodies.add_bare(placed)
                    else
                        null;
                    try lists.pieces.append(arena, .{
                        .body = (lawn orelse placed).body,
                        .foot = .{ placed.feet_x, placed.feet_up },
                        .layer = @intCast(known.index),
                        .turf = lawn != null,
                    });
                }
                line.frame.first_piece = try once(arena, lists, first);
                try shown.append(arena, .{
                    .move = name,
                    .facing = facing,
                    .index = index,
                    .frame = line.frame,
                });
            }
            return shown.items;
        }

        // where the pieces from `first` on lie: the same ones lie there once
        fn once(arena: std.mem.Allocator, lists: *Lists, first: usize) !u32 {
            const key = try arena.dupe(u8, std.mem.sliceAsBytes(lists.pieces.items[first..]));
            const entry = try lists.known_pieces.getOrPut(arena, key);
            if (entry.found_existing) {
                lists.pieces.shrinkRetainingCapacity(first);
            } else entry.value_ptr.* = @intCast(first);
            return entry.value_ptr.*;
        }

        fn write_hole(arena: std.mem.Allocator, lists: *Lists, img: png.Rgba, drawn: Picture) !u32 {
            const holes = &lists.holes;
            const first = holes.items.len;
            try holes.appendSlice(arena, &.{ @intCast(drawn.w), @intCast(drawn.h) });
            const bits = try holes.addManyAsSlice(arena, (drawn.w * drawn.h + 7) / 8);
            @memset(bits, 0);
            for (0..drawn.h) |y| for (0..drawn.w) |x| {
                const alpha = img.px[((drawn.y + y) * img.w + drawn.x + x) * 4 + 3];
                const bit = y * drawn.w + x;
                if (alpha > 0) bits[bit / 8] |= @as(u8, 1) << @intCast(bit % 8);
            };
            const key = try arena.dupe(u8, holes.items[first..]);
            const entry = try lists.known_holes.getOrPut(arena, key);
            if (entry.found_existing) {
                holes.shrinkRetainingCapacity(first);
            } else entry.value_ptr.* = @intCast(first);
            return entry.value_ptr.*;
        }

        /// `ticks <n> <mark> <x,y> .. [lift <px>] [go <px>] [hit <word>] at`: what
        /// stands before a frame's pieces; a frame that shows nothing ends before the `at`
        const Line = struct {
            frame: Tables.Frame,

            const Words = std.mem.TokenIterator(u8, .scalar);

            fn parse(
                arena: std.mem.Allocator,
                names: *Names,
                words: *Words,
                feet: [2]i32,
            ) !Line {
                var frame = std.mem.zeroes(Tables.Frame);
                frame.marks = @splat(pack.no_mark);
                while (words.next()) |word| {
                    if (std.mem.eql(u8, word, "at")) break;
                    const value = words.next() orelse return error.FormMark;
                    if (std.mem.eql(u8, word, "ticks")) {
                        frame.ticks = try std.fmt.parseInt(u8, value, 10);
                    } else if (std.mem.eql(u8, word, "lift")) {
                        frame.lift = try std.fmt.parseInt(u8, value, 10);
                    } else if (std.mem.eql(u8, word, "go")) {
                        frame.go = @intFromFloat(@round(10 * try std.fmt.parseFloat(f64, value)));
                    } else if (std.mem.eql(u8, word, "hit")) {
                        const known = try names.hits.getOrPut(arena, value);
                        if (known.index >= form_pack.most_hits) return error.FormTooManyHits;
                        frame.hit = @intCast(known.index + 1);
                    } else {
                        const known = try names.marks.getOrPut(arena, word);
                        if (known.index >= pack.marks) return error.FormMark;
                        const comma = std.mem.indexOfScalar(u8, value, ',') orelse
                            return error.FormMark;
                        frame.marks[known.index] = .{
                            try off(value[0..comma], feet[0]),
                            try off(value[comma + 1 ..], feet[1]),
                        };
                    }
                }
                if (frame.ticks == 0) return error.FormMark;
                return .{ .frame = frame };
            }

            fn off(px: []const u8, foot: i32) !i8 {
                const at = try std.fmt.parseInt(i32, px, 10) - foot;
                return std.math.cast(i8, at) orelse error.FormMarkTooFar;
            }
        };
    };
}

const wolf_pack = @import("wolf_pack");
const wolf = Packer(wolf_pack);

test "a line of marks: ticks, his marks round his feet, the way ahead, a hit, and its pieces" {
    const t = std.testing;
    const text = "ticks 3 rh 58,89 lh 73,86 mouth 65,82 nape 64,75 tail 64,84 lift 4 go -0.3 " ++
        "hit light1 at smear:355,43,68";
    var words = std.mem.tokenizeScalar(u8, text, ' ');
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var names: wolf.Names = try .begin(arena.allocator());
    const frame = (try wolf.Line.parse(arena.allocator(), &names, &words, .{ 64, 88 })).frame;
    try t.expectEqual([2]u8{ 3, 4 }, [2]u8{ frame.ticks, frame.lift });
    try t.expectEqualStrings("light1", names.hits.keys()[frame.hit - 1]);
    try t.expectEqual(-3, frame.go);
    try t.expectEqual([2]i8{ -6, 1 }, frame.mark(.right_hand));
    try t.expectEqual([2]i8{ 0, -4 }, frame.mark(.tail));
    const layer, const picture, const at = try piece_of(words.next().?);
    try t.expectEqualStrings("smear", layer);
    try t.expectEqual(355, picture);
    try t.expectEqual([2]i32{ 43, 68 }, at);

    for ([_][]const u8{ "ticks 3 paw 1,2 at", "rh 1,2 at", "ticks 3 rh 12 at" }) |wrong| {
        var bad = std.mem.tokenizeScalar(u8, wrong, ' ');
        const line = wolf.Line.parse(arena.allocator(), &names, &bad, .{ 64, 88 });
        try t.expectError(error.FormMark, line);
    }
}

test "a form without words of its own: each sheet's marks are named by its files, none is none" {
    const t = std.testing;
    const alien_pack = @import("alien_pack");
    const alien = Packer(alien_pack);
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var names: alien.Names = try .begin(arena.allocator());
    const lines = [_][]const u8{ "ticks 2 fire1 89,112 back2 93,102 at", "ticks 2 fire2 90,112" };
    var frames: [lines.len]alien_pack.Tables.Frame = undefined;
    for (lines, &frames) |text, *frame| {
        var words = std.mem.tokenizeScalar(u8, text, ' ');
        const line = try alien.Line.parse(arena.allocator(), &names, &words, .{ 104, 124 });
        frame.* = line.frame;
    }
    try t.expectEqualStrings("back2", names.marks.keys()[1]);
    try t.expectEqual([2]i8{ -11, -22 }, frames[0].marks[1]);
    try t.expectEqual(alien_pack.no_mark, frames[1].marks[0]);
    try t.expectEqual([2]i8{ -14, -12 }, frames[1].marks[2]);

    var far = std.mem.tokenizeScalar(u8, "ticks 2 fire1 300,112", ' ');
    const wrong = alien.Line.parse(arena.allocator(), &names, &far, .{ 104, 124 });
    try t.expectError(error.FormMarkTooFar, wrong);
}

test "a source is named by its sheet, its level, a higher body's level, never a lower one's" {
    const t = std.testing;
    const own: wolf.Named = .{ .sheet = .howl, .level = 2, .body = 2 };
    try t.expectEqual(own, wolf.named("assets/wolf/howl_2.png"));
    const other: wolf.Named = .{ .sheet = .howl, .level = 2, .body = 3 };
    try t.expectEqual(other, wolf.named("assets/wolf/howl_2_3.png"));
    const wrong = [_][]const u8{
        "howl",       "howl_4",   "mane_1",   "howl_2_2",
        "howl_2_3_1", "base_1_2", "howl_2_1", "howl_3_2",
    };
    for (wrong) |name| try t.expectEqual(null, wolf.named(name));
}

test "what falls off him at a change is his weapon's, no other body's sheet has it" {
    const t = std.testing;
    try t.expect(!wolf_pack.Sheet.swap.moves_on_bodies("loose_howl"));
    try t.expect(!wolf_pack.Sheet.swap.moves_on_bodies("left_jaw"));
    try t.expect(wolf_pack.Sheet.swap.moves_on_bodies("off_howl"));
    try t.expect(wolf_pack.Sheet.swapfx.moves_on_bodies("flash_on_jaw"));
    try t.expect(!wolf_pack.Sheet.swapfx.moves_on_bodies("furrow"));
    try t.expect(!wolf_pack.Sheet.base.moves_on_bodies("idle"));
}

test "another body's frames may be cut otherwise, they say the same at every tick" {
    const t = std.testing;
    var own: [2]wolf_pack.Frame = @splat(std.mem.zeroes(wolf_pack.Frame));
    for (&own, [_]u8{ 6, 4 }, [_]i16{ 13, 4 }) |*frame, ticks, go| {
        frame.ticks = ticks;
        frame.go = go;
    }
    own[1].hit = 1;
    var cut = [3]wolf_pack.Frame{ own[0], own[0], own[1] };
    cut[0].ticks = 2;
    cut[0].go = 5;
    cut[1].ticks = 4;
    cut[1].go = 9;
    try t.expect(wolf.tells_alike(&own, &cut) and wolf.tells_alike(&cut, &own));

    const Change = enum { ticks, hit_late, lift, go };
    for (std.enums.values(Change)) |change| {
        var wrong = cut;
        switch (change) {
            .ticks => wrong[2].ticks += 1,
            .hit_late => {
                wrong[1].ticks += 1;
                wrong[2].ticks -= 1;
            },
            .lift => wrong[1].lift = 1,
            .go => wrong[1].go += 3,
        }
        try t.expect(!wolf.tells_alike(&own, &wrong));
    }
}

test "a clip's length, the tick its first blow lands, the tick he leaves the ground" {
    const t = std.testing;
    var frames: [3]wolf_pack.Frame = @splat(std.mem.zeroes(wolf_pack.Frame));
    for (&frames, [_]u8{ 4, 2, 6 }) |*frame, ticks| frame.ticks = ticks;
    try t.expectEqual(wolf.Timing{ .ticks = 12 }, wolf.Timing.of(&frames));
    frames[1].hit = 1;
    frames[2].lift = 3;
    frames[2].hit = 2;
    try t.expectEqual(wolf.Timing{ .ticks = 12, .lands = 4, .leaps = 6 }, wolf.Timing.of(&frames));
}
