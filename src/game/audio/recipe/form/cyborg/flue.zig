//! the cyborg's body: hollow iron pipes, wind in a chimney; his soot goes out as one hollow cough

const machine = @import("engine:audio/made/machine.zig");

// a level is another pipe: body 1 a bare foot of iron, body 2 it booms, body 3 a second answers
pub const sounds = machine.sounds("cyborg_body", &.{
    .{ .seconds = &.{ 0.06084, 0.21553, 0.33597 }, .line =
    \\step size 0 db -16.5 = modes [235|172|126] 1:1:[60|95|140] 2.9:.4:[30|44|60]
    \\ + noise lp [1500|1200|950] .8 dr .8 d [46|60|80] v .8
    \\ + 2+ noise bp [150|150|112] 4 dr .8 at 25 a 20 h 30 d [100|170|280] v .7
    \\ + 3+ noise bp 224 5 dr .8 at 120 a 20 h 30 d 160 v .5
    },
    .{ .seconds = &.{ 0.21294, 0.33919, 0.44863 }, .line =
    \\dash size 0 db -6 = noise lp 1900>500@160 .9 dr 1.2 a 8 h 60 d [150|170|200]
    \\ + modes [210|160|118] 1:1:[90|130|180] v .8
    \\ + 2+ noise bp [150|150|112] 4 dr 1.6 at 30 a 20 h 80 d [100|220|320] v 1.1
    \\ + 3+ noise bp 224 5 dr 1.6 at 130 a 20 h 60 d 260 v .9
    },
    .{ .seconds = &.{ 0.09028, 0.28169, 0.41734 }, .line =
    \\land size 0 db -15 = modes [180|132|98] 1:1:[90|150|230] 2.9:.4:60
    \\ + noise lp [1300|1000|800] .8 dr 1.1 d [80|110|150]
    \\ + 2+ noise bp [150|150|112] 4 at 20 a 20 h 40 d [120|220|380] v .8
    \\ + 3+ noise bp 224 5 dr 1 at 130 a 20 h 40 d 240 v .7
    },
    .{ .line =
    \\hold draw until full loop 620 db -15 = noise bp [150|150|112] 9 dr 1.2
    \\ + noise bp [410|410|305] 8 v .35
    \\ + noise lp 900 .8 v .2
    \\ + 3+ noise bp 121 9 dr 1.2 v .9
    },
    .{ .seconds = &.{ 0.29647, 0.29647, 0.29659 }, .line =
    \\full size 0 db -17 = noise bp [150|150|112] 12 a 30 h 110 d 160
    \\ + modes [620|620|470] 1:1:70 v .4
    },
    .{ .seconds = &.{ 0.77469, 0.77481, 0.97225 }, .line =
    \\out size 0 db -3 room .7 .25 900 = noise bp [150|150|112] 5 dr 1.8 a 22 h 130 d [300|330|520]
    \\ + noise lp 1300>320@300 .8 dr 1.3 a 14 h 60 d [240|300|420] v .7
    \\ + noise bp [410|410|305] 6 a 30 h 90 d 240 v .4
    \\ + 3+ noise bp 122 5 dr 1.8 at 70 a 22 h 130 d 460 v .8
    \\ + noise hp 2600 .8 at 120 a 60 h 60 d 260 v .12
    \\ + 3+ noise bp 224 5 dr 2 at 300 a 20 h 90 d 300 v .8
    \\ + 3+ modes 470 1:1:70 2.3:.5:40 at 296 v .3
    },
    .{ .seconds = &.{ 0.82900, 0.82909, 0.94684 }, .line =
    \\out! size 0 db 0 room .8 .25 1000 = noise hp 1200 .7 d 18 v .6
    \\ + noise bp [150|150|112] 4 dr 2.4 a 5 h 150 d [360|400|620]
    \\ + noise lp 2600>300@260 .8 dr 2 a 4 h 60 d [300|360|520]
    \\ + sine [90|82|64] d [160|200|300] v .8
    \\ + 3+ noise bp 224 4 dr 2.4 at 170 a 6 h 110 d 420 v .9
    },
});
