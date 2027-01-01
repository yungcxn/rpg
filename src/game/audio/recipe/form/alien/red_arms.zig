//! Red Arms: his limbs are pipes a flame sings in, a deeper one for each size of fire

const machine = @import("engine:audio/made/machine.zig");

pub const sounds = machine.sounds("alien_redarms", &.{
    .{
        .seconds = &.{ 0.198, 0.23547, 0.28 },
        .line =
        \\lash1 db -9 = noise bp 900>1700@110 1.2 dr .8 a 90 h 10 d 70 v .6
        \\ + tri 233 dr 1.1 drift 5 16 rough 31 .22 lp 2097 .8 a 60 h 50 d 130 v 0.8
        \\ + saw 237.0 3 20 hp 210 .8 lp 3900 1.3 dr 1 a 60 h 50 d 130 v 1.12
        \\ + noise lp 2563 .8 comb 233 .95 a 60 h 50 d 130 v 0.32
        ,
    },
    .{
        .seconds = &.{ 0.24766, 0.29688, 0.35306 },
        .line =
        \\lash2 db -8 = noise bp 700>1400@120 1.2 dr .8 a 95 h 12 d 80 v .6
        \\ + tri 174 dr 1.1 drift 5 16 rough 31 .22 lp 1566 .8 a 60 h 70 d 170 v 0.50
        \\ + saw 177.0 3 20 hp 210 .8 lp 3355 1.3 dr 1 a 60 h 70 d 170 v 1.26
        \\ + noise lp 1914 .8 comb 174 .95 a 60 h 70 d 170 v 0.36
        ,
    },
    .{
        .seconds = &.{ 0.32516, 0.38669, 0.45984 },
        .line =
        \\lash3 db -7 = noise bp 500>1100@130 1.2 dr .9 a 100 h 14 d 90 v .6
        \\ + tri 123 dr 1.1 drift 5 16 rough 31 .22 lp 1107 .8 a 70 h 100 d 220 v 0.40
        \\ + saw 125.1 3 20 hp 210 .8 lp 2576 1.3 dr 1 a 70 h 100 d 220 v 1.40
        \\ + noise lp 1353 .8 comb 123 .95 a 70 h 100 d 220 v 0.40
        ,
    },
    .{
        .seconds = &.{ 0.19166, 0.23284, 0.53947, 0.18984, 0.23797, 0.54856 },
        .line =
        \\hit1 db 0 = noise hp 1500 .7 dr 1 d 14
        \\ + noise lp 5200>900@60 .9 dr 2 d 130
        \\ + tri 277 dr 1.1 drift 5 16 rough 31 .22 lp 2493 .8 a 3 h 40 d 190 v 0.9
        \\ + saw 281.7 3 20 hp 210 .8 lp 3900 1.3 dr 1 a 3 h 40 d 190 v 1.26
        \\ + noise lp 3047 .8 comb 277 .95 a 3 h 40 d 190 v 0.36
        \\ + 2+ tri 415 dr 1.1 drift 5 16 rough 31 .22 lp 2600 .8 at 40 a 3 h 30 d 170 v 0.8
        \\ + 2+ saw 422.1 3 20 hp 210 .8 lp 3900 1.3 dr 1 at 40 a 3 h 30 d 170 v 1.12
        \\ + 2+ noise lp 3400 .8 comb 415 .95 at 40 a 3 h 30 d 170 v 0.32
        \\ + 3+ tri 138 dr 1.1 drift 5 16 rough 31 .22 lp 1242 .8 at 84 a 20 h 60 d 300 v 0.55
        \\ + 3+ saw 140.3 3 20 hp 210 .8 lp 2804 1.3 dr 1 at 84 a 20 h 60 d 300 v 1.40
        \\ + 3+ noise lp 1518 .8 comb 138 .95 at 84 a 20 h 60 d 300 v 0.40
        ,
    },
    .{
        .seconds = &.{ 0.25994, 0.30809, 0.69003, 0.25972, 0.30881, 0.69028 },
        .line =
        \\hit2 db 1.5 = noise hp 1500 .7 dr 1 d 14
        \\ + noise lp 5200>900@60 .9 dr 2 d 160
        \\ + tri 208 dr 1.1 drift 5 16 rough 31 .22 lp 1872 .8 a 3 h 60 d 250 v 1
        \\ + saw 211.5 3 20 hp 210 .8 lp 3872 1.3 dr 1 a 3 h 60 d 250 v 1.40
        \\ + noise lp 2288 .8 comb 208 .95 a 3 h 60 d 250 v 0.40
        \\ + 2+ tri 330 dr 1.1 drift 5 16 rough 31 .22 lp 2600 .8 at 46 a 3 h 40 d 220 v 0.8
        \\ + 2+ saw 335.6 3 20 hp 210 .8 lp 3900 1.3 dr 1 at 46 a 3 h 40 d 220 v 1.12
        \\ + 2+ noise lp 3400 .8 comb 330 .95 at 46 a 3 h 40 d 220 v 0.32
        \\ + 3+ tri 110 dr 1.1 drift 5 16 rough 31 .22 lp 990 .8 at 100 a 24 h 80 d 380 v 0.44
        \\ + 3+ saw 111.9 3 20 hp 210 .8 lp 2378 1.3 dr 1 at 100 a 24 h 80 d 380 v 1.54
        \\ + 3+ noise lp 1210 .8 comb 110 .95 at 100 a 24 h 80 d 380 v 0.44
        ,
    },
    .{
        .seconds = &.{ 0.34306, 0.40794, 0.88616, 0.34284, 0.40769, 0.88806 },
        .line =
        \\hit3 db 3.5 = noise hp 1500 .7 dr 1 d 14
        \\ + noise lp 4600>700@60 .9 dr 2 d 200
        \\ + tri 147 dr 1.1 drift 5 16 rough 31 .22 lp 1323 .8 a 3 h 90 d 320 v 0.61
        \\ + saw 149.5 3 20 hp 210 .8 lp 2942 1.3 dr 1 a 3 h 90 d 320 v 1.54
        \\ + noise lp 1617 .8 comb 147 .95 a 3 h 90 d 320 v 0.44
        \\ + 2+ tri 247 dr 1.1 drift 5 16 rough 31 .22 lp 2223 .8 at 54 a 3 h 60 d 280 v 0.8
        \\ + 2+ saw 251.2 3 20 hp 210 .8 lp 3900 1.3 dr 1 at 54 a 3 h 60 d 280 v 1.12
        \\ + 2+ noise lp 2717 .8 comb 247 .95 at 54 a 3 h 60 d 280 v 0.32
        \\ + 3+ tri 82 dr 1.1 drift 5 16 rough 31 .22 lp 738 .8 at 120 a 30 h 120 d 480 v 0.48
        \\ + 3+ saw 83.4 3 20 hp 210 .8 lp 2200 1.3 dr 1 at 120 a 30 h 120 d 480 v 1.68
        \\ + 3+ noise lp 902 .8 comb 82 .95 at 120 a 30 h 120 d 480 v 0.48
        ,
    },
    .{
        .seconds = &.{ 0.32584, 0.3875, 0.46084 },
        .line =
        \\grow2 db -7 = noise hp 1800 .8 a 6 d 30 v .4
        \\ + tri 174 dr 1.1 drift 5 16 rough 31 .22 lp 1566 .8 a 90 h 80 d 220 v 0.55
        \\ + saw 177.0 3 20 hp 210 .8 lp 3355 1.3 dr 1 a 90 h 80 d 220 v 1.40
        \\ + noise lp 1914 .8 comb 174 .95 a 90 h 80 d 220 v 0.40
        ,
    },
    .{
        .seconds = &.{ 0.444, 0.528, 0.62787 },
        .line =
        \\grow3 db -5 = noise hp 1600 .8 a 6 d 34 v .4
        \\ + tri 123 dr 1.1 drift 5 16 rough 31 .22 lp 1107 .8 a 110 h 120 d 300 v 0.40
        \\ + saw 125.1 3 20 hp 210 .8 lp 2576 1.3 dr 1 a 110 h 120 d 300 v 1.40
        \\ + noise lp 1353 .8 comb 123 .95 a 110 h 120 d 300 v 0.40
        \\ + tri 185 dr 1.1 drift 5 16 rough 31 .22 lp 1665 .8 at 120 a 60 h 60 d 200 v 0.22
        \\ + saw 188.1 3 20 hp 210 .8 lp 3521 1.3 dr 1 at 120 a 60 h 60 d 200 v 0.56
        \\ + noise lp 2035 .8 comb 185 .95 at 120 a 60 h 60 d 200 v 0.16
        ,
    },
    .{
        .seconds = &.{ 0.18066, 0.21475, 0.25538 },
        .line =
        \\hand db -13 = tri 262 dr 1.1 drift 5 16 rough 31 .22 lp 2358 .8 a 24 h 24 d 80 v 1
        \\ + saw 266.5 3 20 hp 210 .8 lp 3900 1.3 dr 1 a 24 h 24 d 80 v 1.40
        \\ + noise lp 2882 .8 comb 262 .95 a 24 h 24 d 80 v 0.60
        \\ + tri 207 dr 1.1 drift 5 16 rough 31 .22 lp 1863 .8 at 70 a 24 h 24 d 100 v 1
        \\ + saw 210.5 3 20 hp 210 .8 lp 3857 1.3 dr 1 at 70 a 24 h 24 d 100 v 1.40
        \\ + noise lp 2277 .8 comb 207 .95 at 70 a 24 h 24 d 100 v 0.60
        ,
    },
    .{
        .seconds = &.{ 0.19941, 0.23716, 0.2825 },
        .line =
        \\wind db -5 = noise lp 1500>3200@170 .8 comb 98 .97 dr 1.4 a 140 h 40 d 60
        \\ + noise lp 1500>3000@170 .8 comb 139 .96 dr 1.2 a 150 h 30 d 60 v .7
        \\ + noise bp 500>1900@160 1 a 140 h 20 d 60 v .5
        ,
    },
    .{
        .line =
        \\hold fly until skip loop 610 db -9 = tri 139 dr 1.2 lp 1400 .8 rough 23 .4 v 0.55
        \\ + saw 144 3 20 hp 210 .8 lp 3000 1.3 v 1.40
        \\ + noise lp 2100 .8 comb 139 .97 v .5
        \\ + noise bp 1900 1 rough 21 .6 v .3
        ,
    },
    .{
        .seconds = &.{ 0.88175, 0.88794, 1.48297 },
        .line =
        \\land! db 6 room .8 .24 2600 = noise hp 1100 .7 dr 1 d 24
        \\ + noise lp 8200>800@150 .85 dr 2.6 d 300
        \\ + modes 88 1:1:260 1.5:.7:160 v .9
        \\ + tri 98 dr 1.8 drift 5 16 rough 31 .22 lp 882 .8 a 4 h 90 d 460 v 0.40
        \\ + saw 99.7 3 20 hp 210 .8 lp 2200 1.3 dr 1 a 4 h 90 d 460 v 1.40
        \\ + noise lp 1078 .8 comb 98 .95 a 4 h 90 d 460 v 0.70
        \\ + tri 139 dr 1.6 drift 5 16 rough 31 .22 lp 1251 .8 at 20 a 4 h 60 d 380 v 0.39
        \\ + saw 141.4 3 20 hp 210 .8 lp 2821 1.3 dr 1 at 20 a 4 h 60 d 380 v 0.98
        \\ + noise lp 1529 .8 comb 139 .95 at 20 a 4 h 60 d 380 v 0.49
        \\ + 2+ tri 208 dr 1.6 drift 5 16 rough 31 .22 lp 1872 .8 at 96 a 4 h 60 d 420 v 0.8
        \\ + 2+ saw 211.5 3 20 hp 210 .8 lp 3872 1.3 dr 1 at 96 a 4 h 60 d 420 v 1.12
        \\ + 2+ noise lp 2288 .8 comb 208 .95 at 96 a 4 h 60 d 420 v 0.48
        \\ + 2+ noise lp 6000>900@100 .9 dr 2.2 at 96 d 170 v .8
        \\ + 3+ tri 65.4 dr 2 drift 5 16 rough 31 .22 lp 589 .8 at 220 a 40 h 200 d 700 v 0.52
        \\ + 3+ saw 66.5 3 20 hp 210 .8 lp 2200 1.3 dr 1 at 220 a 40 h 200 d 700 v 1.82
        \\ + 3+ noise lp 719 .8 comb 65.4 .95 at 220 a 40 h 200 d 700 v 0.78
        \\ + 3+ noise lp 7000>700@160 .9 dr 2.4 at 220 d 320 v .9
        ,
    },
    .{
        .seconds = &.{ 0.31569, 0.37544, 0.44647 },
        .line =
        \\skip db 2 = noise hp 1500 .7 dr 1 d 14
        \\ + noise lp 5200>900@60 .9 dr 2 d 180
        \\ + tri 156 dr 1.5 drift 5 16 rough 31 .22 lp 1404 .8 a 3 h 60 d 320 v 0.55
        \\ + saw 158.7 3 20 hp 210 .8 lp 3080 1.3 dr 1 a 3 h 60 d 320 v 1.40
        \\ + noise lp 1716 .8 comb 156 .95 a 3 h 60 d 320 v 0.60
        \\ + tri 221 dr 1.5 drift 5 16 rough 31 .22 lp 1989 .8 at 20 a 3 h 40 d 240 v 0.6
        \\ + saw 224.8 3 20 hp 210 .8 lp 3900 1.3 dr 1 at 20 a 3 h 40 d 240 v 0.84
        \\ + noise lp 2431 .8 comb 221 .95 at 20 a 3 h 40 d 240 v 0.36
        ,
    },
    .{
        .seconds = &.{ 0.49597, 0.65303, 0.9835 },
        .line =
        \\plant db -3 = noise lp 1800>500@50 1 dr 1.5 d 70
        \\ + tri 196 dr 1.1 drift 5 16 rough 31 .22 lp 1764 .8 a 30 h 50 d 220 v 0.7
        \\ + saw 199.3 3 20 hp 210 .8 lp 3689 1.3 dr 1 a 30 h 50 d 220 v 0.98
        \\ + noise lp 2156 .8 comb 196 .95 a 30 h 50 d 220 v 0.28
        \\ + noise lp 1800>500@50 1 dr 1.5 at 92 d 70 v .8
        \\ + tri 165 dr 1.1 drift 5 16 rough 31 .22 lp 1485 .8 at 92 a 30 h 50 d 240 v 0.39
        \\ + saw 167.8 3 20 hp 210 .8 lp 3217 1.3 dr 1 at 92 a 30 h 50 d 240 v 0.98
        \\ + noise lp 1815 .8 comb 165 .95 at 92 a 30 h 50 d 240 v 0.28
        \\ + noise lp 1700>450@50 1 dr 1.5 at 214 d 80 v .9
        \\ + tri 131 dr 1.1 drift 5 16 rough 31 .22 lp 1179 .8 at 214 a 30 h 70 d 280 v 0.44
        \\ + saw 133.2 3 20 hp 210 .8 lp 2697 1.3 dr 1 at 214 a 30 h 70 d 280 v 1.12
        \\ + noise lp 1441 .8 comb 131 .95 at 214 a 30 h 70 d 280 v 0.32
        \\ + 2+ tri 117 dr 1.1 drift 5 16 rough 31 .22 lp 1053 .8 at 278 a 30 h 70 d 280 v 0.32
        \\ + 2+ saw 119.0 3 20 hp 210 .8 lp 2485 1.3 dr 1 at 278 a 30 h 70 d 280 v 1.12
        \\ + 2+ noise lp 1287 .8 comb 117 .95 at 278 a 30 h 70 d 280 v 0.32
        \\ + 3+ tri 82 dr 1.1 drift 5 16 rough 31 .22 lp 738 .8 at 350 a 30 h 110 d 340 v 0.40
        \\ + 3+ saw 83.4 3 20 hp 210 .8 lp 2200 1.3 dr 1 at 350 a 30 h 110 d 340 v 1.40
        \\ + 3+ noise lp 902 .8 comb 82 .95 at 350 a 30 h 110 d 340 v 0.40
        ,
    },
    .{
        .line =
        \\hold ring until up loop 1130 db -13 gl .6>1.2 = tri 131 dr 1 lp 1100 .8 v 0.55
        \\ + saw [134.6|134.6|117] 3 20 hp 210 .8 lp 2400 1.3 v 1.60
        \\ + tri [196|175|156] lp 1300 .8 v 0.22
        \\ + tri [131|92|82] dr 1.3 lp 1000 .8 v 0.32
        \\ + noise lp 1700 .8 comb 131 .97 v .5
        ,
    },
    .{
        .seconds = &.{ 0.28447, 0.34087, 0.677, 0.28506, 0.33922, 0.67644 },
        .line =
        \\post db 1 = tri 175 dr 1.1 drift 5 16 rough 31 .22 lp 1575 .8 a 40 h 10 d 50 v 0.22
        \\ + saw 178.0 3 20 hp 210 .8 lp 3370 1.3 dr 1 a 40 h 10 d 50 v 0.56
        \\ + noise lp 1925 .8 comb 175 .95 a 40 h 10 d 50 v 0.16
        \\ + noise hp 1500 .7 dr 1 at 60 d 14
        \\ + noise lp 5200>1000@60 .9 dr 2 at 60 d 150
        \\ + tri 247 dr 1.1 drift 5 16 rough 31 .22 lp 2223 .8 at 60 a 3 h 50 d 230 v 1
        \\ + saw 251.2 3 20 hp 210 .8 lp 3900 1.3 dr 1 at 60 a 3 h 50 d 230 v 1.40
        \\ + noise lp 2717 .8 comb 247 .95 at 60 a 3 h 50 d 230 v 0.40
        \\ + 2+ tri 370 dr 1.1 drift 5 16 rough 31 .22 lp 2600 .8 at 100 a 3 h 40 d 200 v 0.8
        \\ + 2+ saw 376.3 3 20 hp 210 .8 lp 3900 1.3 dr 1 at 100 a 3 h 40 d 200 v 1.12
        \\ + 2+ noise lp 3400 .8 comb 370 .95 at 100 a 3 h 40 d 200 v 0.32
        \\ + 3+ tri 123 dr 1.1 drift 5 16 rough 31 .22 lp 1107 .8 at 146 a 20 h 70 d 340 v 0.44
        \\ + 3+ saw 125.1 3 20 hp 210 .8 lp 2576 1.3 dr 1 at 146 a 20 h 70 d 340 v 1.54
        \\ + 3+ noise lp 1353 .8 comb 123 .95 at 146 a 20 h 70 d 340 v 0.44
        ,
    },
    .{
        .seconds = &.{ 0.32863, 0.41128, 0.48909 },
        .line =
        \\up db -7 = tri 131 dr 1.1 drift 5 16 rough 31 .22 lp 1179 .8 a 4 h 30 d 150 v 0.55
        \\ + saw 133.2 3 20 hp 210 .8 lp 2697 1.3 dr 1 a 4 h 30 d 150 v 1.40
        \\ + noise lp 1441 .8 comb 131 .95 a 4 h 30 d 150 v 0.40
        \\ + tri 175 dr 1.1 drift 5 16 rough 31 .22 lp 1575 .8 at 70 a 10 h 20 d 130 v 0.44
        \\ + saw 178.0 3 20 hp 210 .8 lp 3370 1.3 dr 1 at 70 a 10 h 20 d 130 v 1.12
        \\ + noise lp 1925 .8 comb 175 .95 at 70 a 10 h 20 d 130 v 0.32
        \\ + tri 233 dr 1.1 drift 5 16 rough 31 .22 lp 2097 .8 at 130 a 10 h 20 d 120 v 0.6
        \\ + saw 237.0 3 20 hp 210 .8 lp 3900 1.3 dr 1 at 130 a 10 h 20 d 120 v 0.84
        \\ + noise lp 2563 .8 comb 233 .95 at 130 a 10 h 20 d 120 v 0.24
        \\ + noise hp 2300 .7 at 60 a 30 h 60 d 300 v .3
        ,
    },
    .{
        .line =
        \\hold feed until burst loop 890 db -8 gl .45>1.5 bend -2>1 = tri 87 dr 1.8 rough 27 .35
        \\    lp 1200 .8 v 0.40
        \\ + saw 90.5 3 22 hp 210 .8 lp 2600 1.3 dr 1.2 v 1.80
        \\ + 2+ saw 136 3 20 hp 210 .8 lp 2800 1.3 v 1.20
        \\ + 3+ saw 55 3 18 hp 210 .8 lp 2400 1.3 dr 1.4 v 1.80
        \\ + tri 127 dr 1.3 lp 1500 .8 v 0.24
        \\ + tri 185 dr 1.3 rough 9 .5 lp 1900 .8 v 0.19
        \\ + noise lp 2100 .8 comb 87 .98 v .7
        ,
    },
    .{
        .seconds = &.{ 0.29666, 0.35259, 0.41956 },
        .line =
        \\call db -5 = noise hp 1900 .7 d 16 v .7
        \\ + tri 294 dr 1.1 drift 5 16 rough 31 .22 lp 2600 .8 a 10 h 40 d 90 v 1
        \\ + saw 299.0 3 20 hp 210 .8 lp 3900 1.3 dr 1 a 10 h 40 d 90 v 1.40
        \\ + noise lp 3234 .8 comb 294 .95 a 10 h 40 d 90 v 0.40
        \\ + tri 247 dr 1.1 drift 5 16 rough 31 .22 lp 2223 .8 at 96 a 10 h 30 d 90 v 0.9
        \\ + saw 251.2 3 20 hp 210 .8 lp 3900 1.3 dr 1 at 96 a 10 h 30 d 90 v 1.26
        \\ + noise lp 2717 .8 comb 247 .95 at 96 a 10 h 30 d 90 v 0.36
        \\ + tri 208 dr 1.1 drift 5 16 rough 31 .22 lp 1872 .8 at 186 a 10 h 40 d 120 v 1
        \\ + saw 211.5 3 20 hp 210 .8 lp 3872 1.3 dr 1 at 186 a 10 h 40 d 120 v 1.40
        \\ + noise lp 2288 .8 comb 208 .95 at 186 a 10 h 40 d 120 v 0.40
        ,
    },
    .{
        .seconds = &.{ 0.33378, 0.39691, 0.472 },
        .line =
        \\take db -3 = tri 87 dr 1.7 drift 5 16 rough 31 .22 lp 783 .8 a 30 h 70 d 300 v 0.44
        \\ + saw 88.5 3 20 hp 210 .8 lp 2200 1.3 dr 1 a 30 h 70 d 300 v 1.54
        \\ + noise lp 957 .8 comb 87 .95 a 30 h 70 d 300 v 0.66
        \\ + tri 131 dr 1.1 drift 5 16 rough 31 .22 lp 1179 .8 at 36 a 30 h 40 d 240 v 0.39
        \\ + saw 133.2 3 20 hp 210 .8 lp 2697 1.3 dr 1 at 36 a 30 h 40 d 240 v 0.98
        \\ + noise lp 1441 .8 comb 131 .95 at 36 a 30 h 40 d 240 v 0.28
        \\ + modes 104 1:1:160 1.5:.6:90 at 20 v .6
        ,
    },
    .{
        .seconds = &.{ 0.98234, 1.09084, 1.90037 },
        .line =
        \\burst! db 7 room .9 .26 2600 = noise hp 1000 .7 dr 1.1 d 30
        \\ + noise lp 9000>900@240 .85 dr 2.8 h 30 d 420
        \\ + modes 76 1:1:360 1.5:.7:200 v .8
        \\ + tri 73.4 dr 2.2 drift 5 16 rough 31 .22 lp 661 .8 a 4 h 160 d 560 v 0.48
        \\ + saw 74.6 3 20 hp 210 .8 lp 2200 1.3 dr 1 a 4 h 160 d 560 v 1.68
        \\ + noise lp 807 .8 comb 73.4 .95 a 4 h 160 d 560 v 0.84
        \\ + tri 104 dr 2 drift 5 16 rough 31 .22 lp 936 .8 at 24 a 4 h 120 d 460 v 0.36
        \\ + saw 105.8 3 20 hp 210 .8 lp 2287 1.3 dr 1 at 24 a 4 h 120 d 460 v 1.26
        \\ + noise lp 1144 .8 comb 104 .95 at 24 a 4 h 120 d 460 v 0.63
        \\ + tri 156 dr 1.8 drift 5 16 rough 31 .22 lp 1404 .8 at 60 a 4 h 80 d 400 v 0.33
        \\ + saw 158.7 3 20 hp 210 .8 lp 3080 1.3 dr 1 at 60 a 4 h 80 d 400 v 0.84
        \\ + noise lp 1716 .8 comb 156 .95 at 60 a 4 h 80 d 400 v 0.42
        \\ + 2+ tri 233 dr 1.7 drift 5 16 rough 31 .22 lp 2097 .8 at 130 a 4 h 60 d 420 v 0.7
        \\ + 2+ saw 237.0 3 20 hp 210 .8 lp 3900 1.3 dr 1 at 130 a 4 h 60 d 420 v 0.98
        \\ + 2+ noise lp 2563 .8 comb 233 .95 at 130 a 4 h 60 d 420 v 0.49
        \\ + 2+ noise lp 6500>900@130 .9 dr 2.3 at 130 d 220 v .7
        \\ + 3+ tri 55 dr 2.4 drift 5 16 rough 31 .22 lp 495 .8 at 300 a 60 h 320 d 800 v 0.56
        \\ + 3+ saw 55.9 3 20 hp 210 .8 lp 2200 1.3 dr 1 at 300 a 60 h 320 d 800 v 1.96
        \\ + 3+ noise lp 605 .8 comb 55 .95 at 300 a 60 h 320 d 800 v 0.98
        \\ + 3+ noise lp 7500>600@240 .85 dr 2.5 at 300 a 40 d 460 v .9
        ,
    },
    .{
        .seconds = &.{ 0.35866, 0.4265, 0.50831 },
        .line =
        \\second db 0 = noise hp 1500 .7 dr 1 d 14 v .7
        \\ + noise lp 5200>1000@140 .9 dr 2 d 200
        \\ + tri 117 dr 1.6 drift 5 16 rough 31 .22 lp 1053 .8 a 4 h 50 d 380 v 0.40
        \\ + saw 119.0 3 20 hp 210 .8 lp 2485 1.3 dr 1 a 4 h 50 d 380 v 1.40
        \\ + noise lp 1287 .8 comb 117 .95 a 4 h 50 d 380 v 0.60
        \\ + tri 165 dr 1.5 drift 5 16 rough 31 .22 lp 1485 .8 at 30 a 4 h 40 d 320 v 0.39
        \\ + saw 167.8 3 20 hp 210 .8 lp 3217 1.3 dr 1 at 30 a 4 h 40 d 320 v 0.98
        \\ + noise lp 1815 .8 comb 165 .95 at 30 a 4 h 40 d 320 v 0.42
        ,
    },
    .{
        .seconds = &.{ 0.26469, 0.31475, 0.37431 },
        .line =
        \\home db -3 = tri 208 dr 1.1 drift 5 16 rough 31 .22 lp 1872 .8 a 30 h 50 d 80 v 1
        \\ + saw 211.5 3 20 hp 210 .8 lp 3872 1.3 dr 1 a 30 h 50 d 80 v 1.40
        \\ + noise lp 2288 .8 comb 208 .95 a 30 h 50 d 80 v 0.40
        \\ + tri 247 dr 1.1 drift 5 16 rough 31 .22 lp 2223 .8 at 84 a 30 h 50 d 70 v 0.9
        \\ + saw 251.2 3 20 hp 210 .8 lp 3900 1.3 dr 1 at 84 a 30 h 50 d 70 v 1.26
        \\ + noise lp 2717 .8 comb 247 .95 at 84 a 30 h 50 d 70 v 0.36
        \\ + tri 294 dr 1.1 drift 5 16 rough 31 .22 lp 2600 .8 at 168 a 30 h 50 d 70 v 0.9
        \\ + saw 299.0 3 20 hp 210 .8 lp 3900 1.3 dr 1 at 168 a 30 h 50 d 70 v 1.26
        \\ + noise lp 3234 .8 comb 294 .95 at 168 a 30 h 50 d 70 v 0.36
        ,
    },
    .{
        .seconds = &.{ 0.46363, 0.55137, 0.65572 },
        .line =
        \\leap db -4 = tri 147 dr 1.1 drift 5 16 rough 31 .22 lp 1323 .8 a 60 h 110 d 180 v 0.55
        \\ + saw 149.5 3 20 hp 210 .8 lp 2942 1.3 dr 1 a 60 h 110 d 180 v 1.40
        \\ + noise lp 1617 .8 comb 147 .95 a 60 h 110 d 180 v 0.40
        \\ + tri 220 dr 1.1 drift 5 16 rough 31 .22 lp 1980 .8 at 130 a 60 h 50 d 160 v 0.6
        \\ + saw 223.7 3 20 hp 210 .8 lp 3900 1.3 dr 1 at 130 a 60 h 50 d 160 v 0.84
        \\ + noise lp 2420 .8 comb 220 .95 at 130 a 60 h 50 d 160 v 0.24
        \\ + noise lp 1700>450@50 1 dr 1.5 at 330 d 90 v .8
        \\ + tri 117 dr 1.1 drift 5 16 rough 31 .22 lp 1053 .8 at 330 a 6 h 20 d 200 v 0.28
        \\ + saw 119.0 3 20 hp 210 .8 lp 2485 1.3 dr 1 at 330 a 6 h 20 d 200 v 0.98
        \\ + noise lp 1287 .8 comb 117 .95 at 330 a 6 h 20 d 200 v 0.28
        ,
    },
    .{
        .seconds = &.{ 0.41913, 0.49625, 0.58878 },
        .line =
        \\out db -4 = tri 196 dr 1.1 drift 5 16 rough 31 .22 lp 1764 .8 a 4 h 20 d 120 v 1
        \\ + saw 199.3 3 20 hp 210 .8 lp 3689 1.3 dr 1 a 4 h 20 d 120 v 1.40
        \\ + noise lp 2156 .8 comb 196 .95 a 4 h 20 d 120 v 0.40
        \\ + tri 139 dr 1.1 drift 5 16 rough 31 .22 lp 1251 .8 at 100 a 4 h 10 d 160 v 0.44
        \\ + saw 141.4 3 20 hp 210 .8 lp 2821 1.3 dr 1 at 100 a 4 h 10 d 160 v 1.12
        \\ + noise lp 1529 .8 comb 139 .95 at 100 a 4 h 10 d 160 v 0.32
        \\ + noise hp 2000 .7 dr 1 at 30 a 8 h 80 d 420 v .7
        ,
    },
});
