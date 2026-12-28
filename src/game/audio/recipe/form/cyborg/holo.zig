//! the wall of light in the wood: an old lamp's hum, a curtain of glass he walks through, a hard no

const machine = @import("engine:audio/made/machine.zig");

pub const sounds = machine.sounds("cyborg_holo", &.{
    .{ .line =
    \\hold hum until end loop 1200 db -20 = saw 98 5 16 lp 1500 1.2 dr .4
    \\ + noise bp 2900 2 rough 14 .5 v .4
    },
    // his own arm's chord opens, crumbs of it ring after him
    .{ .seconds = &.{0.65447}, .line =
    \\lets size 0 db -4 room .6 .22 3600 = noise bp 1800>5200@180 1.2 a 40 h 60 d 220 v .35
    \\ + saw 196>294@180 5 16 ph 700>3600@200 .8 5 .6 a 30 h 90 d 330
    \\ + modes 1176 1:1:240 1.5:.6:190 2.25:.4:120 at 90 v .4
    \\ + shards 46>8@420 2400 7200 22 at 110 d 420 v .4
    },
    .{ .seconds = &.{0.19109}, .line =
    \\holds size 0 db -7 = noise hp 2200 .7 d 10
    \\ + saw 147>98@60 5 22 lp 3200>700@160 1.2 gate 34 .7 h 50 d 170
    \\ + steel 420 16 .9 190 v .5
    \\ + sine 130>62@50 d 110 v .8
    },
});
