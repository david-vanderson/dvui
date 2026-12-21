const builtin = @import("builtin");
const std = @import("std");
const dvui = @import("dvui.zig");
const enums_backend = @import("enums_backend.zig");

pub const Backend = enums_backend.Backend;
pub const RenderBackend = enums_backend.RenderBackend;

pub const DialogButtonOrder = enum {
    cancel_ok,
    ok_cancel,
};

/// Set by backend through `Window.addEventMouseWheel`.  Usually a best-effort
/// guess from scroll deltas (smooth trackpad-style vs discrete wheel ticks).
/// See `dvui.mouseType`.
pub const MouseType = enum {
    unknown,
    /// Classic mouse wheel-style quantization (within the accuracy of OS-reported deltas).
    mouse,
    /// Smooth scrolling (trackpad-like) per the heuristic shared with the web backend.
    trackpad,
};

pub const Units = enum {
    /// None is the logical units. It's used for relative placements
    /// and other non-pixel use cases
    none,
    /// Natural pixels is the unit for subwindows. It differs from
    /// physical pixels on hidpi screens or with content scaling.
    natural,
    /// Physical pixels is the units for rendering and dvui events.
    /// Regardless of dpi or content scaling, physical pixels always
    /// matches the output screen.
    physical,
};

pub const TextureInterpolation = enum {
    nearest,
    linear,
};

pub const TextureWrap = enum {
    clamp,
    repeat,
};

pub const TexturePixelFormat = enum {
    /// This is the native format of Color.PMA.  On little endian this is the
    /// same as abgr_8_8_8_8, on big endian it is rgba_8_8_8_8.
    rgba_32,
    argb_32,
    bgra_32,
    abgr_32,
    rgbx_32,
    xrgb_32,
    bgrx_32,
    xbgr_32,
    rgb_24,
    bgr_24,
    rgba_8_8_8_8,
    argb_8_8_8_8,
    bgra_8_8_8_8,
    abgr_8_8_8_8,
    rgbx_8_8_8_8,
    xrgb_8_8_8_8,
    bgrx_8_8_8_8,
    xbgr_8_8_8_8,

    /// YUV format, 2x2 chroma subsampling, 3 planes (Y, Cb, Cr)
    yuv420p,
    /// YUV format, 2x1 chroma subsampling, 3 planes (Y, Cb, Cr)
    yuv422p,
    /// YUV format, no chroma subsampling, 3 planes (Y, Cb, Cr)
    yuv444p,

    /// YUV format, 2x1 chroma subsampling, single-plane packed [Y0,Cb0,Y1,Cr0,...]
    yuyv422,
    /// YUV format, 2x1 chroma subsampling, single-plane packed [Y0,Cr0,Y1,Cb0,...]
    yvyu422,
    /// YUV format, 2x1 chroma subsampling, single-plane packed [Cb0,Y0,Cr0,Y1,...]
    uyvy422,
    /// YUV format, 2x1 chroma subsampling, single-plane packed [Cr0,Y0,Cb0,Y1,...]
    vyuy422,

    /// YUV format, 2x1 chroma subsampling, 2 planes ([Y0,Y1,...], [Cb0,Cr0,...])
    nv12,
    /// YUV format, 2x1 chroma subsampling, 2 planes ([Y0,Y1,...], [Cr0,Cb0,...])
    nv21,
};

pub const TextureColorSpace = enum {
    /// Non-linear RGB space as defined by IEC 61966-2-1:1999.
    srgb,
    /// Non-linear YUV space as defined by ITU-R BT.601, with limited-range components.
    bt601_limited,
    /// Non-linear YUV space as defined by ITU-R BT.601, with full-range components.
    bt601_full,
    /// Non-linear YUV space as defined by ITU-R BT.709, with limited-range components.
    bt709_limited,
    /// Non-linear YUV space as defined by ITU-R BT.709, with full-range components.
    bt709_full,

    pub const rgb_default: TextureColorSpace = .srgb;
    pub const yuv_default: TextureColorSpace = .bt601_limited;

    pub fn default(pixel_format: TexturePixelFormat) TextureColorSpace {
        return switch (pixel_format) {
            .rgba_32,
            .argb_32,
            .bgra_32,
            .abgr_32,
            .rgbx_32,
            .xrgb_32,
            .bgrx_32,
            .xbgr_32,
            .rgb_24,
            .bgr_24,
            .rgba_8_8_8_8,
            .argb_8_8_8_8,
            .bgra_8_8_8_8,
            .abgr_8_8_8_8,
            .rgbx_8_8_8_8,
            .xrgb_8_8_8_8,
            .bgrx_8_8_8_8,
            .xbgr_8_8_8_8,
            => .rgb_default,

            .yuv420p,
            .yuv422p,
            .yuv444p,
            .yuyv422,
            .yvyu422,
            .uyvy422,
            .vyuy422,
            .nv12,
            .nv21,
            => .yuv_default,
        };
    }
};

pub const Button = enum {
    // used for mouse motion/wheel/position events, but never for press/release
    none,

    left,
    right,
    middle,
    four,
    five,
    six,
    seven,
    eight,

    touch0,
    touch1,
    touch2,
    touch3,
    touch4,
    touch5,
    touch6,
    touch7,
    touch8,
    touch9,

    pub const FINGERS = 11;

    // All mouse buttons are the same "finger" - 0, touch0-touch9 is 1-10
    // * used in captures and dragging
    pub fn finger(self: Button) usize {
        return if (self.touch()) 1 + @backingInt(self) - @backingInt(Button.touch0) else 0;
    }

    pub fn touch(self: Button) bool {
        const s = @backingInt(self);
        const start = @backingInt(Button.touch0);
        const end = @backingInt(Button.touch9);
        return (s >= start and s <= end);
    }

    pub fn pointer(self: Button) bool {
        return (self == .left or self.touch());
    }
};

pub const Keybind = struct {
    shift: ?bool = null,
    control: ?bool = null,
    alt: ?bool = null,
    command: ?bool = null,
    altgr: ?bool = null,
    key: ?Key = null,
    also: ?[]const u8 = null,

    pub fn format(self: *const Keybind, writer: *std.Io.Writer) !void {
        var needs_space = false;
        if (self.altgr) |ag| {
            if (needs_space) try writer.writeByte(' ') else needs_space = true;
            if (!ag) try writer.writeByte('!');
            try writer.writeAll("altgr");
        }

        if (self.control) |ctrl| {
            if (needs_space) try writer.writeByte(' ') else needs_space = true;
            if (!ctrl) try writer.writeByte('!');
            try writer.writeAll("ctrl");
        }

        if (self.command) |cmd| {
            if (needs_space) try writer.writeByte(' ') else needs_space = true;
            if (!cmd) try writer.writeByte('!');
            try writer.writeAll("cmd");
        }

        if (self.alt) |alt| {
            if (needs_space) try writer.writeByte(' ') else needs_space = true;
            if (!alt) try writer.writeByte('!');
            try writer.writeAll("alt");
        }

        if (self.shift) |shift| {
            if (needs_space) try writer.writeByte(' ') else needs_space = true;
            if (!shift) try writer.writeByte('!');
            try writer.writeAll("shift");
        }

        if (self.key) |key| {
            if (needs_space) try writer.writeByte(' ') else needs_space = true;
            try writer.writeAll(@tagName(key));
        }
    }
};

pub const Mod = enum(u16) {
    none = 0,

    lshift = 0b00000001,
    rshift = 0b00000010,

    lcontrol = 0b00000100,
    rcontrol = 0b00001000,

    // on mac this is the option key
    lalt = 0b00010000,
    ralt = 0b00100000,

    lcommand = 0b01000000,
    rcommand = 0b10000000,

    altgr = 0b100000000,

    // make non-exhaustive so that we can take combinations of the values
    _,

    pub fn has(self: Mod, other: Mod) bool {
        const s: u16 = @backingInt(self);
        const t: u16 = @backingInt(other);
        return (s & t) != 0;
    }

    //returns whether shift is the only modifier
    pub fn shiftOnly(self: Mod) bool {
        if (self == .none) return false;
        const lsh = @backingInt(Mod.lshift);
        const rsh = @backingInt(Mod.rshift);
        const mask = lsh | rsh;
        const input = @backingInt(self);
        return (input & mask) == input;
    }

    pub fn shift(self: Mod) bool {
        return self.has(.lshift) or self.has(.rshift);
    }

    pub fn control(self: Mod) bool {
        return self.has(.lcontrol) or self.has(.rcontrol);
    }

    pub fn alt(self: Mod) bool {
        return self.has(.lalt) or self.has(.ralt);
    }

    pub fn command(self: Mod) bool {
        return self.has(.lcommand) or self.has(.rcommand);
    }

    ///combine two modifiers
    pub fn combine(self: *Mod, other: Mod) void {
        const s: u16 = @backingInt(self.*);
        const t: u16 = @backingInt(other);
        self.* = @fromBackingInt(@intCast(s | t));
    }

    ///remove modifier
    pub fn unset(self: *Mod, other: Mod) void {
        const s: u16 = @backingInt(self.*);
        const t: u16 = @backingInt(other);
        self.* = @fromBackingInt(@intCast(s & (~t)));
    }

    /// True if matches the named keybind ignoring Keybind.key (follows
    /// Keybind.also).  See `matchKeyBind`.
    pub fn matchBind(self: Mod, keybind_name: []const u8) bool {
        const cw = dvui.currentWindow();

        var name = keybind_name;
        while (true) {
            if (cw.keybinds.get(name)) |kb| {
                if (self.matchKeyBind(kb)) {
                    return true;
                } else if (kb.also) |also_name| {
                    name = also_name;
                    continue;
                } else {
                    return false;
                }
            } else {
                return false;
            }
        }
    }

    /// True if matches the named keybind ignoring Keybind.key (ignores
    /// Keybind.also).   Usually you want `matchBind`.
    pub fn matchKeyBind(self: Mod, kb: Keybind) bool {
        return ((kb.shift == null or kb.shift.? == self.shift()) and
            (kb.control == null or kb.control.? == self.control()) and
            (kb.alt == null or kb.alt.? == self.alt()) and
            (kb.altgr == null or kb.altgr.? == self.has(.altgr)) and
            (kb.command == null or kb.command.? == self.command()));
    }

    pub fn format(self: *const Mod, writer: *std.Io.Writer) !void {
        try writer.writeAll("mod(");
        var needs_separator = false;

        if (self.* == .none) {
            try writer.writeAll("none");
        } else {
            const mod_fields = comptime std.meta.fieldNames(Mod);
            inline for (mod_fields[0..10]) |field_name| {
                if (self.has(@field(Mod, field_name))) {
                    if (needs_separator) try writer.writeAll(", ") else needs_separator = true;
                    try writer.writeAll(field_name);
                }
            }
        }

        try writer.writeAll(")");
    }
};

pub const Key = enum {
    a,
    b,
    c,
    d,
    e,
    f,
    g,
    h,
    i,
    j,
    k,
    l,
    m,
    n,
    o,
    p,
    q,
    r,
    s,
    t,
    u,
    v,
    w,
    x,
    y,
    z,

    zero,
    one,
    two,
    three,
    four,
    five,
    six,
    seven,
    eight,
    nine,

    f1,
    f2,
    f3,
    f4,
    f5,
    f6,
    f7,
    f8,
    f9,
    f10,
    f11,
    f12,
    f13,
    f14,
    f15,
    f16,
    f17,
    f18,
    f19,
    f20,
    f21,
    f22,
    f23,
    f24,
    f25,

    kp_divide,
    kp_multiply,
    kp_subtract,
    kp_add,
    kp_0,
    kp_1,
    kp_2,
    kp_3,
    kp_4,
    kp_5,
    kp_6,
    kp_7,
    kp_8,
    kp_9,
    kp_decimal,
    kp_equal,
    kp_enter,

    enter,
    escape,
    tab,
    left_shift,
    right_shift,
    left_control,
    right_control,
    left_alt,
    right_alt,
    left_command,
    right_command,
    menu, // querty: key between right alt and right ctrl
    num_lock,
    caps_lock,
    print,
    scroll_lock,
    pause,
    delete,
    home,
    end,
    page_up,
    page_down,
    insert,
    left,
    right,
    up,
    down,
    backspace,
    space,
    minus,
    equal,
    left_bracket,
    right_bracket,
    backslash,
    semicolon,
    apostrophe,
    comma,
    period,
    slash,
    grave,
    altgr, // azerty: just right of space bar, sometimes called shift-3 or mode or modeswitch
    exclaim, // azerty: just left of right shift
    dollar, // azerty: 1 up, 1 left from enter
    asterisk, // azerty: just above from enter
    colon, // azerty: 2 left of right shift
    less_than, // azerty: between altgr and left key
    squared, // azerty: just left of the 1 key
    plus, // norwegian: just right of the 0 key in the number row

    unknown,

    /// True if the key is any shift/control/alt/command/altgr key.
    pub fn isModifier(self: Key) bool {
        switch (self) {
            .left_shift,
            .right_shift,
            .left_control,
            .right_control,
            .left_alt,
            .right_alt,
            .left_command,
            .right_command,
            .altgr,
            => return true,
            else => return false,
        }
    }
};

pub const Direction = enum {
    horizontal,
    vertical,

    pub fn invert(self: Direction) Direction {
        return switch (self) {
            .horizontal => .vertical,
            .vertical => .horizontal,
        };
    }
};

pub const DialogResponse = enum(u8) {
    cancel,
    ok,
    _,
};

pub const Cursor = enum(u8) {
    arrow,
    ibeam,
    wait,
    wait_arrow,
    crosshair,
    arrow_nw_se,
    arrow_ne_sw,
    arrow_w_e,
    arrow_n_s,
    arrow_all,
    bad,
    hand,
    hidden,
};

pub const ColorScheme = enum { light, dark };

pub const WindowState = enum { normal, fullscreen, maximize };

test {
    @import("std").testing.refAllDecls(@This());
}
