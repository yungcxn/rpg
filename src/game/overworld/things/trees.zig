//! the great tree at the start, the weeping cherry, the stump hill

const Site = @import("Site.zig");
const land_pack = @import("../../art/land/pack.zig");
const land_iron = @import("../../art/land/iron.zig");
const land_drawn = @import("../../art/land/drawn.zig");

/// a giant's root: the ground it takes from its middle and foot row
const root_foot: Site.Rect = .{ .x = -40, .y = -32, .w = 80, .h = 32 };

// three giants grown together, the last one in front (land.txt great tree)
const great = [_][2]i32{ .{ -52, 0 }, .{ 52, 0 }, .{ 0, 14 } };
// its front root ends where the three roads come together
const great_at: Site.Point = .{ .x = 510 * Site.tile + 8, .y = 584 * Site.tile - 14 };

pub fn start(site: *Site) Site.Error!void {
    const root = land_pack.of(land_drawn.land.root_red);
    const middle = land_pack.of(land_drawn.land.mid_red);
    // the three share ground: all is looked at before the first takes it
    for (great) |off| {
        const at: Site.Point = .{ .x = great_at.x + off[0], .y = great_at.y + off[1] };
        _ = try site.found("the great tree", at, &.{root_foot}, .hub, 0);
    }
    for (great) |off| {
        const x = great_at.x + off[0];
        const foot = great_at.y + off[1];
        site.block(Site.from(.{ .x = x, .y = foot }, root_foot), .hides);
        try site.stand(foot, Site.on_foot(root, x, foot));
        try site.out.rising.append(site.gpa, .{
            .x = x,
            .foot = foot,
            .step = @as(i32, middle.h) * Site.tile,
            .middle = Site.piece(middle, x - @as(i32, middle.w) * 8, 0),
        });
    }
}

// the one grass tile beside the road where no crown stands before its trunk
const cherry_at = Site.foot_of(744, 558);
const Tail = struct { land_pack.Piece, i32, i32, i32, i32 };
// piece, its box's middle and lowest row in its tiles, where they lie from the tree's foot
const tails = [_]Tail{
    .{ land_drawn.cherry.tail0, 8, 80, -52, -11 }, .{ land_drawn.cherry.tail1, 8, 64, -42, -31 },
    .{ land_drawn.cherry.tail2, 8, 32, -33, -47 }, .{ land_drawn.cherry.tail3, 8, 32, -21, -50 },
    .{ land_drawn.cherry.tail4, 8, 16, 16, -49 },  .{ land_drawn.cherry.tail5, 8, 32, 23, -49 },
    .{ land_drawn.cherry.tail6, 8, 32, 34, -41 },  .{ land_drawn.cherry.tail7, 8, 48, 43, -35 },
    .{ land_drawn.cherry.tail8, 8, 80, 52, -17 },
};

pub fn cherry(site: *Site) Site.Error!void {
    const at = cherry_at;
    const foot: Site.Rect = .{ .x = -8, .y = -16, .w = 16, .h = 16 };
    try site.claim("the weeping cherry", Site.from(at, foot), .land, .hides);
    const whole = land_pack.of(land_drawn.cherry.weeping);
    try site.stand(at.y, Site.piece(whole, at.x + 1 - 48, at.y - 1 - whole.stands.?));
    inline for (tails) |tail| {
        const x = at.x + tail[3] - tail[1];
        const y = at.y - 1 + tail[4] - (tail[2] - 1);
        try site.stand(at.y, Site.piece(land_pack.of(tail[0]), x, y));
    }
}

const Stump = struct { tile: [2]i32, giant: bool };
// the sketch's three sizes: the two big ones are felled giants, the small ones his own stump
const stump_table = [_]Stump{
    .{ .tile = .{ 492, 282 }, .giant = true },  .{ .tile = .{ 546, 291 }, .giant = true },
    .{ .tile = .{ 459, 297 }, .giant = true },  .{ .tile = .{ 432, 327 }, .giant = true },
    .{ .tile = .{ 577, 320 }, .giant = true },  .{ .tile = .{ 522, 307 }, .giant = false },
    .{ .tile = .{ 486, 336 }, .giant = false }, .{ .tile = .{ 585, 285 }, .giant = false },
};
// how far a stump may move off a road, tiles
const stump_reach = 9;
const disc_up = 26;

pub fn stumps(site: *Site) Site.Error!void {
    const root = land_pack.of(land_drawn.land.root_red);
    const disc = land_pack.of(land_drawn.land.disc);
    const small: Site.Rect = .{ .x = -8, .y = -16, .w = 16, .h = 16 };
    for (stump_table) |stump| {
        const wanted = Site.foot_of(stump.tile[0], stump.tile[1]);
        // the roots' tips reach out of the ground it takes: no road under them either
        const room: Site.Rect =
            if (stump.giant) .{ .x = -64, .y = -40, .w = 128, .h = 48 } else small;
        const at = try site.found("a stump", wanted, &.{room}, .land, stump_reach);
        if (stump.giant) {
            try site.claim("a stump", Site.from(at, root_foot), .land, .hides);
            try site.stand(at.y, Site.on_foot(root, at.x, at.y));
            const y = at.y - disc_up - @as(i32, disc.h) * Site.tile;
            try site.stand(at.y, Site.piece(disc, at.x - @as(i32, disc.w) * 8, y));
        } else {
            try site.claim("a small stump", Site.from(at, small), .land, .low);
            const x: f32 = @floatFromInt(at.x - 8);
            try site.stand(at.y, land_iron.Old.stump.sprite(x, @floatFromInt(at.y - Site.tile)));
        }
    }
}
