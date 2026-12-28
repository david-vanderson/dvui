pub fn applets() void {
    var vbox = dvui.box(@src(), .{}, .{ .expand = .both });
    defer vbox.deinit();

    var tabs = dvui.tabs(@src(), .{ .dir = .horizontal }, .{ .expand = .horizontal });

    const active_tab = dvui.dataGetPtrDefault(null, vbox.data().id, "active_tab", usize, 0);

    if (tabs.addTabLabel(active_tab.* == 0, "calculator", .{})) {
        active_tab.* = 0;
    }
    if (tabs.addTabLabel(active_tab.* == 1, "drawing", .{})) {
        active_tab.* = 1;
    }
    if (tabs.addTabLabel(active_tab.* == 2, "texture drawing", .{})) {
        active_tab.* = 2;
    }
    if (tabs.addTabLabel(active_tab.* == 3, "sub rect", .{})) {
        active_tab.* = 3;
    }
    if (tabs.addTabLabel(active_tab.* == 4, "uv_rect", .{})) {
        active_tab.* = 4;
    }
    if (tabs.addTabLabel(active_tab.* == 5, "blur", .{})) {
        active_tab.* = 5;
    }
    if (tabs.addTabLabel(active_tab.* == 6, "pixel formats", .{})) {
        active_tab.* = 6;
    }

    tabs.deinit();

    switch (active_tab.*) {
        0 => calculator(),
        1 => draw(),
        2 => textureDraw(),
        3 => textureSubRect(),
        4 => uvRect(),
        5 => blur(),
        6 => pixelFormats(),
        else => {},
    }
}

var calculation: f64 = 0;
var calculand: ?f64 = null;
var active_op: ?u8 = null;
var next_op: ?u8 = null;
var digits_after_dot: f64 = 0;
var reset_on_digit: bool = false;

/// ![image](Examples-calculator.png)
pub fn calculator() void {
    var vbox = dvui.box(@src(), .{}, .{});
    defer vbox.deinit();

    const loop_labels = [_]u8{ 'C', 'N', '%', '/', '7', '8', '9', 'x', '4', '5', '6', '-', '1', '2', '3', '+', '0', '.', '=' };
    dvui.label(@src(), "{d}", .{if (calculand) |val| round(val) else round(calculation)}, .{ .gravity_x = 1.0 });

    for (0..5) |row_i| {
        var b = dvui.box(@src(), .{ .dir = .horizontal }, .{ .min_size_content = .{ .w = 110 }, .id_extra = row_i });
        defer b.deinit();

        for (row_i * 4..(row_i + 1) * 4) |i| {
            if (i >= loop_labels.len) continue;
            const letter = loop_labels[i];

            var opts = dvui.ButtonWidget.defaults.min_sizeM(3, 1);
            if (letter == '0') {
                const extra_space = opts.padSize(.{}).w;
                opts.min_size_content.?.w *= 2; // be twice as wide as normal
                opts.min_size_content.?.w += extra_space; // add the extra space between 2 buttons
            }
            if (dvui.button(@src(), &[_]u8{letter}, .{}, opts.override(.{ .id_extra = letter }))) {
                blk: switch (letter) {
                    'C' => {
                        calculation = 0;
                        calculand = null;
                        active_op = null;
                        next_op = null;
                        digits_after_dot = 0;
                    },
                    '/' => {
                        next_op = '/';
                        continue :blk '=';
                    },
                    'x' => {
                        next_op = 'x';
                        continue :blk '=';
                    },
                    '-' => {
                        next_op = '-';
                        continue :blk '=';
                    },
                    '+' => {
                        next_op = '+';
                        continue :blk '=';
                    },
                    '.' => digits_after_dot = 1,
                    'N' => {
                        calculation = -calculation;
                        active_op = null;
                        reset_on_digit = true;
                    },
                    '%' => {
                        calculation /= 100;
                        active_op = null;
                        reset_on_digit = true;
                    },
                    '0'...'9' => {
                        if (active_op == null) {
                            if (reset_on_digit) {
                                calculation = 0.0;
                                reset_on_digit = false;
                            }
                            const letterDigit: f32 = letter - '0';

                            if (digits_after_dot > 0) {
                                calculation += letterDigit / @exp(@log(10.0) * digits_after_dot);
                                digits_after_dot += 1;
                            } else {
                                calculation *= 10;
                                calculation += letterDigit;
                            }
                        } else {
                            if (calculand == null) calculand = 0.0;
                            const letterDigit: f64 = letter - '0';
                            if (digits_after_dot > 0) {
                                calculand.? += letterDigit / @exp(@log(10.0) * digits_after_dot);
                                digits_after_dot += 1;
                            } else {
                                calculand.? *= 10;
                                calculand.? += letterDigit;
                            }
                        }
                    },
                    '=' => if (active_op != null) {
                        if (calculand) |val| {
                            if (active_op == '/') calculation /= val;
                            if (active_op == '-') calculation -= val;
                            if (active_op == '+') calculation += val;
                            if (active_op == 'x') calculation *= val;
                        }
                        active_op = next_op;
                        if (active_op == null) {
                            // User pressed equals. Start a new calc from here if a digit is pressed.
                            reset_on_digit = true;
                        }
                        next_op = null;
                        calculand = null;
                        digits_after_dot = 0;
                    } else {
                        digits_after_dot = 0;
                    },
                    else => unreachable,
                }
                if (active_op == null and next_op != null) {
                    active_op = next_op;
                    next_op = null;
                }
            }
        }
    }
}

pub fn round(val: f64) f64 {
    const dec_places = 1_000_000;
    return @round(val * dec_places) / dec_places;
}

const Tools = enum {
    pencil,
    eraser,
};

pub fn draw() void {
    dvui.label(@src(), "Draws a slice of points every frame.", .{}, .{});
    const uniqId = dvui.parentGet().extendId(@src(), 0);
    const active_tool = dvui.dataGetPtrDefault(null, uniqId, "active_tool", Tools, .pencil);
    {
        var hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{});
        defer hbox.deinit();

        var group = dvui.radioGroup(@src(), .{}, .{ .label = .{ .text = "Drawing Tools" } });
        defer group.deinit();

        if (dvui.radio(@src(), active_tool.* == .pencil, "Pencil", .{})) {
            active_tool.* = .pencil;
        }

        if (dvui.radio(@src(), active_tool.* == .eraser, "Eraser", .{})) {
            active_tool.* = .eraser;
        }
    }

    var points: std.ArrayList(dvui.Point) = .empty;
    if (dvui.dataGetSlice(null, uniqId, "points", []dvui.Point)) |pts| {
        points.appendSlice(dvui.currentWindow().arena(), pts) catch @panic("OOM");
    }

    var canvas = dvui.box(@src(), .{}, .{ .expand = .both });
    defer canvas.deinit();
    const rs = canvas.data().contentRectScale();

    const events = dvui.events();
    for (events) |*e| {
        if (!dvui.eventMatchSimple(e, canvas.data())) continue;

        switch (e.evt) {
            .mouse => |m| {
                if (m.action == .press and m.button.pointer()) {
                    dvui.captureMouse(canvas.data(), e.num);
                }

                if (dvui.captured(canvas.data().id)) {
                    e.handle(@src(), canvas.data());

                    if (m.action == .release) {
                        dvui.captureMouse(null, e.num);
                    } else {
                        const newp = rs.pointFromPhysical(m.p);
                        if (active_tool.* == .pencil) {
                            points.append(dvui.currentWindow().arena(), newp) catch @panic("OOM");
                            dvui.refresh(null, @src(), canvas.data().id);
                        } else if (active_tool.* == .eraser) {
                            var i: usize = 0;
                            while (i < points.items.len) {
                                const p = points.items[i];
                                const dx = p.x - newp.x;
                                const dy = p.y - newp.y;
                                if ((dx * dx + dy * dy) < 5 * rs.s * 5 * rs.s) {
                                    _ = points.swapRemove(i);
                                } else {
                                    i += 1;
                                }
                            }
                        }
                    }
                }
            },
            else => {},
        }
    }

    for (points.items) |p| {
        dvui.Path.stroke(&.{.{ .start = rs.pointToPhysical(p) }}, .{
            .color = .{ .color = .{ .b = 120, .g = 12, .r = 212 } },
            .thickness = 10 * rs.s,
            .endcap_style = .round,
        });
    }

    dvui.dataSetSlice(null, uniqId, "points", points.items);
}

pub fn appletTargetDestroy(ptr: *anyopaque) void {
    dvui.log.debug("appletTargetDestroy()", .{});
    const tt: dvui.Texture.Target = @as(*dvui.Texture.Target, @ptrCast(@alignCast(ptr))).*;
    tt.destroyLater();
}

pub fn textureDraw() void {
    dvui.label(@src(), "Accumulates points into a target texture.", .{}, .{});

    var vbox = dvui.box(@src(), .{}, .{});
    defer vbox.deinit();

    var clear = false;
    var destroy = false;
    {
        var hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{ .gravity_x = 1 });
        defer hbox.deinit();

        if (dvui.button(@src(), "Clear", .{}, .{})) {
            clear = true;
        }

        if (dvui.button(@src(), "Destroy", .{}, .{})) {
            destroy = true;
        }
    }

    const size = 200;
    const scale: f32 = vbox.data().contentRectScale().s;

    var hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{});
    defer hbox.deinit();

    const tex: dvui.Texture.Target = dvui.dataGet(null, hbox.data().id, "tex", dvui.Texture.Target) orelse blk: {
        const t = dvui.Texture.Target.create(.{ .width = @trunc(scale * size), .height = @trunc(scale * size) }) catch {
            dvui.log.debug("Can't create target texture", .{});
            return;
        };
        dvui.dataSet(null, hbox.data().id, "tex", t);
        dvui.dataSetDeinitFunction(null, hbox.data().id, "tex", &appletTargetDestroy);
        break :blk t;
    };

    if (clear) tex.clear();
    if (destroy or tex.lost()) {
        // only need to dataRemove because that will run our deinit func appletTargetDestroy()
        dvui.dataRemove(null, hbox.data().id, "tex");
    }

    {
        var box = dvui.box(@src(), .{}, .{});
        defer box.deinit();
        dvui.label(@src(), "Draw Here", .{}, .{ .gravity_x = 0.5 });
        var input = dvui.box(@src(), .{}, .{ .min_size_content = .all(size), .border = .all(1) });
        defer input.deinit();

        if (!destroy) {
            const target = dvui.renderTarget(.{ .texture = tex, .offset = input.data().contentRectScale().r.topLeft() });
            defer _ = dvui.renderTarget(target);

            for (dvui.events()) |*e| {
                if (!dvui.eventMatchSimple(e, input.data())) continue;
                switch (e.evt) {
                    .mouse => |m| {
                        if (m.action == .press and m.button.pointer()) {
                            dvui.captureMouse(input.data(), e.num);
                        }

                        if (dvui.captured(input.data().id)) {
                            e.handle(@src(), input.data());

                            if (m.action == .release) {
                                dvui.captureMouse(null, e.num);
                            } else {
                                dvui.Path.stroke(&.{.{ .start = e.evt.mouse.p }}, .{ .thickness = 10 * scale, .color = .red, .endcap_style = .round });
                                dvui.refresh(null, @src(), input.data().id);
                            }
                        }
                    },
                    else => {},
                }
            }
        }
    }

    _ = dvui.spacer(@src(), .{ .min_size_content = .width(6) });

    {
        var box = dvui.box(@src(), .{}, .{});
        defer box.deinit();
        dvui.label(@src(), "Texture", .{}, .{ .gravity_x = 0.5 });
        var output = dvui.box(@src(), .{}, .{ .min_size_content = .all(size), .border = .all(1) });
        defer output.deinit();

        if (!destroy) {
            // drawable is temporary, we don't need to destroy it
            const drawable = dvui.Texture.fromTargetTemp(tex) catch {
                dvui.log.debug("textureFromTargetTemp errored", .{});
                return;
            };
            dvui.renderTexture(drawable, output.data().contentRectScale(), .{}) catch {};
        }
    }
}

pub fn appletTextureDestroy(ptr: *anyopaque) void {
    dvui.log.debug("appletTextureDestroy()", .{});
    const tt: dvui.Texture = @as(*dvui.Texture, @ptrCast(@alignCast(ptr))).*;
    tt.destroyLater();
}

pub fn textureSubRect() void {
    dvui.label(@src(), "Randomly updates portions of a texture", .{}, .{});

    const uniqueId = dvui.parentGet().extendId(@src(), 0);
    const zoom = dvui.dataGetPtrDefault(null, uniqueId, "zoom", f32, 1.0);
    const init_checkerboard = dvui.dataGetPtrDefault(null, uniqueId, "init", bool, false);

    var vbox = dvui.box(@src(), .{}, .{});
    defer vbox.deinit();

    const size = 200;
    const scale: f32 = dvui.windowNaturalScale();

    var tex: *dvui.Texture = dvui.dataGetPtr(null, uniqueId, "tex", dvui.Texture) orelse blk: {
        const pixels = dvui.currentWindow().arena().alloc(dvui.Color.PMA, @trunc(size * size * scale * scale)) catch @panic("OOM");
        if (init_checkerboard.*) {
            for (pixels, 0..) |*p, i| {
                const row = i / @as(usize, @trunc(size * scale));
                const col = i - row * @as(usize, @trunc(size * scale));
                if ((row + col) % 2 == 0) {
                    p.* = .white;
                } else {
                    p.* = .black;
                }
            }
        } else {
            for (pixels) |*p| p.* = .black;
        }
        const t = dvui.Texture.create(pixels, .{ .width = @trunc(scale * size), .height = @trunc(scale * size) }) catch {
            dvui.log.debug("Can't create texture", .{});
            return;
        };
        dvui.dataSet(null, uniqueId, "tex", t);
        dvui.dataSetDeinitFunction(null, uniqueId, "tex", &appletTextureDestroy);
        break :blk dvui.dataGetPtr(null, uniqueId, "tex", dvui.Texture).?;
    };

    if (tex.lost()) dvui.dataRemove(null, uniqueId, "tex");

    {
        var hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{});
        defer hbox.deinit();

        if (dvui.button(@src(), "Random SubRect", .{}, .{})) {
            var rng: std.Random.DefaultPrng = .init(@intCast(dvui.frameTimeNS()));
            var r = rng.random();
            const x = r.intRangeLessThan(u32, 0, @trunc(size * scale));
            const y = r.intRangeLessThan(u32, 0, @trunc(size * scale));
            const w = r.intRangeLessThan(u32, 0, @as(u32, @trunc(size * scale)) - x);
            const h = r.intRangeLessThan(u32, 0, @as(u32, @trunc(size * scale)) - y);

            const pixels = dvui.currentWindow().arena().alloc(dvui.Color.PMA, @trunc(size * size * scale * scale)) catch @panic("OOM");
            var newp: dvui.Color.PMA = .{};
            newp.r = r.intRangeLessThan(u8, 0, 255);
            newp.g = r.intRangeLessThan(u8, 0, 255);
            newp.b = r.intRangeLessThan(u8, 0, 255);
            for (pixels) |*p| {
                p.* = newp;
            }
            tex.updateSubRect(@ptrCast(pixels.ptr), x, y, w, h) catch |err| {
                dvui.logError(@src(), err, "Could not updateSubRect", .{});
            };
        }

        if (dvui.checkbox(@src(), init_checkerboard, "Init Checker", .{ .gravity_y = 0.5 })) {
            dvui.dataRemove(null, uniqueId, "tex");
        }

        _ = dvui.sliderEntry(@src(), "Zoom {d:0.2}", .{ .value = zoom, .min = 0.1, .max = 2, .interval = 0.01 }, .{ .gravity_y = 0.5 });

        if (dvui.button(@src(), "Update Checker", .{}, .{})) {
            const pixels = dvui.currentWindow().arena().alloc(dvui.Color.PMA, @trunc(size * size * scale * scale)) catch @panic("OOM");
            for (pixels, 0..) |*p, i| {
                const row = i / @as(usize, @trunc(size * scale));
                const col = i - row * @as(usize, @trunc(size * scale));
                if ((row + col) % 2 == 0) {
                    p.* = .white;
                } else {
                    p.* = .black;
                }
            }
            tex.update(pixels) catch |err| {
                dvui.logError(@src(), err, "Could not updateSubRect", .{});
            };
        }
    }

    {
        var box = dvui.box(@src(), .{}, .{ .min_size_content = .all(size * zoom.*) });
        defer box.deinit();
        dvui.renderTexture(tex.*, box.data().contentRectScale(), .{}) catch {};
    }
}

pub fn uvRect() void {
    const uniqueId = dvui.parentGet().extendId(@src(), 0);
    const tex_size = dvui.dataGetPtrDefault(null, uniqueId, "tex_size", f32, 300);
    const wrapu = dvui.dataGetPtrDefault(null, uniqueId, "wrapu", dvui.enums.TextureWrap, .clamp);
    const wrapv = dvui.dataGetPtrDefault(null, uniqueId, "wrapv", dvui.enums.TextureWrap, .clamp);

    {
        var hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{});
        defer hbox.deinit();

        dvui.label(@src(), "Window over texture", .{}, .{ .gravity_y = 0.5 });

        _ = dvui.spacer(@src(), .{ .min_size_content = .width(10) });

        _ = dvui.sliderEntry(@src(), "Size {d:0.0}", .{ .value = tex_size, .min = 8, .max = 600, .interval = 1 }, .{ .gravity_y = 0.5 });
    }

    {
        var hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{});
        defer hbox.deinit();

        dvui.label(@src(), "Wrap U", .{}, .{ .gravity_y = 0.5 });
        _ = dvui.dropdownEnum(@src(), dvui.enums.TextureWrap, .{ .choice = wrapu }, .{}, .{});

        _ = dvui.spacer(@src(), .{ .min_size_content = .width(10) });

        dvui.label(@src(), "Wrap V", .{}, .{ .gravity_y = 0.5 });
        _ = dvui.dropdownEnum(@src(), dvui.enums.TextureWrap, .{ .choice = wrapv }, .{}, .{});
    }

    const fracx = dvui.dataGetPtrDefault(null, uniqueId, "shiftx", f32, 0.4);
    const fracy = dvui.dataGetPtrDefault(null, uniqueId, "shifty", f32, 0.4);

    const pixels = dvui.dataGetPtrDefault(null, uniqueId, "pixels", [4]dvui.Color.PMA, .{ .yellow, .cyan, .red, .magenta });
    const tex = dvui.dataGetPtr(null, uniqueId, "texture", dvui.Texture) orelse blk: {
        const t = dvui.Texture.create(pixels, .{ .width = 2, .height = 2, .interpolation = .nearest, .wrap_u = wrapu.*, .wrap_v = wrapv.* }) catch @panic("couldn't make texture");
        dvui.dataSet(null, uniqueId, "texture", t);
        break :blk dvui.dataGetPtr(null, uniqueId, "texture", dvui.Texture).?;
    };

    if (tex.lost() or wrapu.* != tex.wrap_u or wrapv.* != tex.wrap_v) {
        dvui.Texture.destroyLater(tex.*);
        tex.* = dvui.Texture.create(pixels, .{ .width = 2, .height = 2, .interpolation = .nearest, .wrap_u = wrapu.*, .wrap_v = wrapv.* }) catch @panic("couldn't make texture");
    }

    var texBox = dvui.box(@src(), .{}, .{ .expand = .both });
    defer texBox.deinit();

    // texture is logically this big
    const tRectLogical = dvui.placeIn(texBox.data().contentRect().justSize(), .all(tex_size.*), .none, .{ .x = 0.5, .y = 0.5 });
    const rs = texBox.data().contentRectScale();
    const tRect = rs.rectToPhysical(tRectLogical);
    tRect.stroke(.{}, .{ .thickness = 1 * rs.s, .color = .gray });

    // render texture faded in background
    const a = dvui.alpha(0.3);
    dvui.renderTexture(tex.*, texBox.data().contentRectScale(), .{
        .uv_rect = tRect,
    }) catch @panic("couldn't render texture");
    dvui.alphaSet(a);

    // we are going to only show this part
    const size = 100;
    var windowBox = dvui.box(@src(), .{}, .{
        .gravity_x = fracx.*,
        .gravity_y = fracy.*,
        .min_size_content = .all(size),
        .corners = .all(12),
        .border = .all(1),
    });
    defer windowBox.deinit();

    dvui.renderTexture(
        tex.*,
        windowBox.data().contentRectScale(),
        .{
            .corners = windowBox.data().options.cornersGet(),
            .uv_rect = tRect,
        },
    ) catch @panic("couldn't render texture");

    const events = dvui.events();
    for (events) |*e| {
        if (!dvui.eventMatchSimple(e, texBox.data())) continue;

        switch (e.evt) {
            .mouse => |m| {
                switch (m.action) {
                    .press, .motion => {
                        if (m.action == .press and m.button.pointer()) {
                            dvui.captureMouse(texBox.data(), e.num);
                        }

                        if (dvui.captured(texBox.data().id)) {
                            e.handle(@src(), texBox.data());
                            const r = texBox.data().contentRectScale().r.insetAll(size);
                            fracx.* = std.math.clamp((m.p.x - r.x) / r.w, 0, 1);
                            fracy.* = std.math.clamp((m.p.y - r.y) / r.h, 0, 1);
                            dvui.refresh(null, @src(), texBox.data().id);
                        }
                    },
                    .release => {
                        if (dvui.captured(texBox.data().id)) {
                            dvui.captureMouse(null, e.num);
                        }
                    },
                    .position => {
                        dvui.cursorSet(.hand);
                    },
                    else => {},
                }
            },
            else => {},
        }
    }
}

/// Showcase for `dvui.BlurBackdrop`: a cached, dual-Kawase-blurred backdrop
/// standing in for CSS `backdrop-filter: blur(radius_px)`
pub fn blur() void {
    {
        const uniqueId = dvui.parentGet().extendId(@src(), 0);
        const show_window = dvui.dataGetPtrDefault(null, uniqueId, "show_window", bool, false);

        if (dvui.button(@src(), "Floating Window with Blurred Background", .{}, .{})) {
            show_window.* = !show_window.*;
        }

        if (show_window.*) {
            var win = dvui.floatingWindow(@src(), .{ .modal = false, .open_flag = show_window }, .{ .min_size_content = .{ .w = 400, .h = 300 }, .background = false });
            defer win.deinit();

            // TODO: How does this work?

            win.dragAreaSet(dvui.windowHeader("Blurred Background", "", show_window));
        }
    }

    {
        const stage = dvui.box(@src(), .{}, .{ .min_size_content = .{ .w = 300, .h = 250 } });
        defer stage.deinit();

        const backdrop = dvui.BlurBackdrop.get(@src());

        _ = dvui.sliderEntry(@src(), "radius: {d:0.1}", .{ .value = &backdrop.radius_px, .min = 2, .max = 20 }, .{ .tag = "blur_radius_slider" });

        // Own box for the checkerboard/panel, below the slider - the
        // checkerboard positions its cells with absolute `.rect` coordinates,
        // which would otherwise land on top of (and hide) the slider if both
        // shared the same parent box.
        const canvas = dvui.box(@src(), .{}, .{ .min_size_content = .{ .w = 300, .h = 220 }, .tag = "blur_canvas" });
        defer canvas.deinit();

        // Local (canvas-relative) coordinates for the checkerboard and the panel
        // that will show the blurred version of it. captureBegin/FloatingWidget
        // both want window-absolute natural coordinates, so convert once here.
        const canvas_rs = canvas.data().contentRectScale();
        const local_panel: dvui.Rect = .{ .x = 40, .y = 40, .w = 220, .h = 140 };
        const panel_abs = dvui.windowRectScale().rectFromPhysical(canvas_rs.rectToPhysical(local_panel));

        // Witness only needs `radius_px` - rect is already covered by
        // captureBegin's own hash, and nothing else here changes frame to frame.
        backdrop.init(panel_abs, .{backdrop.radius_px});
        defer backdrop.deinit();
        checkerboard();

        {
            var fw: dvui.FloatingWidget = undefined;
            fw.init(@src(), .{}, .{ .rect = panel_abs });
            defer fw.deinit();
            backdrop.draw();
            dvui.label(@src(), "backdrop-filter: blur()", .{}, .{ .color_text = .white, .gravity_x = 0.5, .gravity_y = 0.5 });
        }
    }
}

/// Showcase for different texture pixel formats
pub fn pixelFormats() void {
    dvui.label(@src(), "Shows the same 2x2 image via several different texture formats.", .{}, .{});

    var vbox = dvui.box(@src(), .{}, .{ .gravity_x = 0.5 });
    defer vbox.deinit();

    // TODO: all 32-bit RGBA formats below use a `const pixels: [16]u8 align(4)` in a labeled block.
    // This is a workaround for UB in SDL: https://github.com/libsdl-org/SDL/issues/17039
    // The UB doesn't miscompile in practice, but it triggers UBSan if SDL is built in debug mode.

    {
        const hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{ .gravity_x = 0.5 });
        defer hbox.deinit();
        drawOnePixelFormat("RGBA32", .rgba_32, 2, 2, &.{
            .{ .stride = 8, .pixels = pixels: {
                const pixels: [16]u8 align(4) = .{
                    255, 0,   0,   255,
                    0,   255, 0,   255,
                    0,   0,   255, 255,
                    255, 255, 255, 255,
                };
                break :pixels &pixels;
            } },
        });
        drawOnePixelFormat("ARGB32", .argb_32, 2, 2, &.{
            .{ .stride = 8, .pixels = pixels: {
                const pixels: [16]u8 align(4) = .{
                    255, 255, 0,   0,
                    255, 0,   255, 0,
                    255, 0,   0,   255,
                    255, 255, 255, 255,
                };
                break :pixels &pixels;
            } },
        });
        drawOnePixelFormat("BGRA32", .bgra_32, 2, 2, &.{
            .{ .stride = 8, .pixels = pixels: {
                const pixels: [16]u8 align(4) = .{
                    0,   0,   255, 255,
                    0,   255, 0,   255,
                    255, 0,   0,   255,
                    255, 255, 255, 255,
                };
                break :pixels &pixels;
            } },
        });
        drawOnePixelFormat("ABGR32", .abgr_32, 2, 2, &.{
            .{ .stride = 8, .pixels = pixels: {
                const pixels: [16]u8 align(4) = .{
                    255, 0,   0,   255,
                    255, 0,   255, 0,
                    255, 255, 0,   0,
                    255, 255, 255, 255,
                };
                break :pixels &pixels;
            } },
        });
    }

    {
        const hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{ .gravity_x = 0.5 });
        defer hbox.deinit();
        drawOnePixelFormat("RGBX32", .rgbx_32, 2, 2, &.{
            .{ .stride = 8, .pixels = pixels: {
                const pixels: [16]u8 align(4) = .{
                    255, 0,   0,   0,
                    0,   255, 0,   0,
                    0,   0,   255, 0,
                    255, 255, 255, 0,
                };
                break :pixels &pixels;
            } },
        });
        drawOnePixelFormat("XRGB32", .xrgb_32, 2, 2, &.{
            .{ .stride = 8, .pixels = pixels: {
                const pixels: [16]u8 align(4) = .{
                    0, 255, 0,   0,
                    0, 0,   255, 0,
                    0, 0,   0,   255,
                    0, 255, 255, 255,
                };
                break :pixels &pixels;
            } },
        });
        drawOnePixelFormat("BGRX32", .bgrx_32, 2, 2, &.{
            .{ .stride = 8, .pixels = pixels: {
                const pixels: [16]u8 align(4) = .{
                    0,   0,   255, 0,
                    0,   255, 0,   0,
                    255, 0,   0,   0,
                    255, 255, 255, 0,
                };
                break :pixels &pixels;
            } },
        });
        drawOnePixelFormat("XBGR32", .xbgr_32, 2, 2, &.{
            .{ .stride = 8, .pixels = pixels: {
                const pixels: [16]u8 align(4) = .{
                    0, 0,   0,   255,
                    0, 0,   255, 0,
                    0, 255, 0,   0,
                    0, 255, 255, 255,
                };
                break :pixels &pixels;
            } },
        });
    }

    {
        const hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{ .gravity_x = 0.5 });
        defer hbox.deinit();
        drawOnePixelFormat("RGB24", .rgb_24, 2, 2, &.{
            .{ .stride = 6, .pixels = &.{
                255, 0,   0,
                0,   255, 0,
                0,   0,   255,
                255, 255, 255,
            } },
        });
        drawOnePixelFormat("BGR24", .bgr_24, 2, 2, &.{
            .{ .stride = 6, .pixels = &.{
                0,   0,   255,
                0,   255, 0,
                255, 0,   0,
                255, 255, 255,
            } },
        });
    }

    {
        const hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{ .gravity_x = 0.5 });
        defer hbox.deinit();
        // YUV420P is 4x4 so that we can have 4 quadrants despite chroma subsampling.
        drawOnePixelFormat("YUV420P", .yuv420p, 4, 4, &.{
            .{ .stride = 4, .pixels = &.{
                81, 81, 143, 143,
                81, 81, 143, 143,
                40, 40, 235, 235,
                40, 40, 235, 235,
            } },
            .{ .stride = 2, .pixels = &.{
                89,  53,
                240, 128,
            } },
            .{ .stride = 2, .pixels = &.{
                240, 34,
                109, 128,
            } },
        });
        // YUV422P is 4x2 so that we can have 4 quadrants despite chroma subsampling.
        drawOnePixelFormat("YUV422P", .yuv422p, 4, 2, &.{
            .{ .stride = 4, .pixels = &.{
                81, 81, 143, 143,
                40, 40, 235, 235,
            } },
            .{ .stride = 2, .pixels = &.{
                89,  53,
                240, 128,
            } },
            .{ .stride = 2, .pixels = &.{
                240, 34,
                109, 128,
            } },
        });
        // YUV444P is not subsampled so we can use a 2x2 texture.
        drawOnePixelFormat("YUV444P", .yuv444p, 2, 2, &.{
            .{ .stride = 2, .pixels = &.{
                81, 143,
                40, 235,
            } },
            .{ .stride = 2, .pixels = &.{
                89,  53,
                240, 128,
            } },
            .{ .stride = 2, .pixels = &.{
                240, 34,
                109, 128,
            } },
        });
    }

    {
        const hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{ .gravity_x = 0.5 });
        defer hbox.deinit();
        // The YUYV formats are 4:2:2 subsampled, so we make them 4x2 instead of 2x2.
        drawOnePixelFormat("YUYV422", .yuyv422, 4, 2, &.{
            .{ .stride = 8, .pixels = &.{
                81,  89,  81,  240,
                143, 53,  143, 34,
                40,  240, 40,  109,
                235, 128, 235, 128,
            } },
        });
        drawOnePixelFormat("YVYU422", .yvyu422, 4, 2, &.{
            .{ .stride = 8, .pixels = &.{
                81,  240, 81,  89,
                143, 34,  143, 53,
                40,  109, 40,  240,
                235, 128, 235, 128,
            } },
        });
        drawOnePixelFormat("UYVY422", .uyvy422, 4, 2, &.{
            .{ .stride = 8, .pixels = &.{
                89,  81,  240, 81,
                53,  143, 34,  143,
                240, 40,  109, 40,
                128, 235, 128, 235,
            } },
        });
        drawOnePixelFormat("VYUY422", .vyuy422, 4, 2, &.{
            .{ .stride = 4, .pixels = &.{
                240, 81,  89,  81,
                34,  143, 53,  143,
                109, 40,  240, 40,
                128, 235, 128, 235,
            } },
        });
    }

    {
        const hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{ .gravity_x = 0.5 });
        defer hbox.deinit();
        // The NV formats are 4:2:0 subsampled, so we make them 4x4 instead of 2x2.
        drawOnePixelFormat("NV12", .nv12, 4, 4, &.{
            .{ .stride = 4, .pixels = &.{
                81, 81, 143, 143,
                81, 81, 143, 143,
                40, 40, 235, 235,
                40, 40, 235, 235,
            } },
            .{ .stride = 4, .pixels = &.{
                89,  240, 53,  34,
                240, 109, 128, 128,
            } },
        });
        drawOnePixelFormat("NV21", .nv21, 4, 4, &.{
            .{ .stride = 4, .pixels = &.{
                81, 81, 143, 143,
                81, 81, 143, 143,
                40, 40, 235, 235,
                40, 40, 235, 235,
            } },
            .{ .stride = 4, .pixels = &.{
                240, 89,  34,  53,
                109, 240, 128, 128,
            } },
        });
    }
}
fn drawOnePixelFormat(
    name: []const u8,
    pixel_format: dvui.enums.TexturePixelFormat,
    width: u32,
    height: u32,
    planes: []const dvui.Texture.PlaneUpdate,
) void {
    const id_extra: u32 = @truncate(std.hash.Wyhash.hash(0, name));
    const unique_id = dvui.parentGet().extendId(@src(), id_extra);
    const TextureOrError = union(enum) {
        texture: dvui.Texture,
        create_err: []const u8,
        update_err: []const u8,
        fn destroy(ptr: *anyopaque) void {
            const texture_or_error: *@This() = @ptrCast(@alignCast(ptr));
            switch (texture_or_error.*) {
                .texture => |texture| texture.destroyLater(),
                .create_err, .update_err => {},
            }
        }
    };
    const maybe_texture: TextureOrError = maybe_texture: {
        if (dvui.dataGet(null, unique_id, "texture", TextureOrError)) |maybe_texture| {
            break :maybe_texture maybe_texture;
        }
        const maybe_texture: TextureOrError = new: {
            var texture = dvui.Texture.create(null, .{
                .width = width,
                .height = height,
                .format = pixel_format,
                .interpolation = .nearest,
            }) catch |err| {
                break :new .{ .create_err = @errorName(err) };
            };
            texture.updatePlanar(planes) catch |err| {
                texture.destroyLater();
                break :new .{ .update_err = @errorName(err) };
            };
            break :new .{ .texture = texture };
        };
        dvui.dataSet(null, unique_id, "texture", maybe_texture);
        dvui.dataSetDeinitFunction(null, unique_id, "texture", &TextureOrError.destroy);
        break :maybe_texture maybe_texture;
    };

    const box = dvui.box(@src(), .{}, .{
        .id_extra = id_extra,
        .margin = .all(5),
        .padding = .all(5),
        .color_fill = .silver,
        .background = true,
    });
    defer box.deinit();

    dvui.labelNoFmt(@src(), name, .{}, .{
        .id_extra = id_extra,
        .gravity_x = 0.5,
        .padding = .{ .h = 2 },
    });

    const tex_box = dvui.box(@src(), .{}, .{
        .id_extra = id_extra,
        .min_size_content = .all(80),
        .gravity_x = 0.5,
    });
    defer tex_box.deinit();

    const err_text_options: dvui.Options = .{
        .gravity_x = 0.5,
        .color_text = .red,
        .padding = .all(1),
    };

    switch (maybe_texture) {
        .texture => |texture| dvui.renderTexture(
            texture,
            tex_box.data().contentRectScale(),
            .{},
        ) catch |err| {
            dvui.label(@src(), "render error:", .{}, err_text_options);
            dvui.label(@src(), "{t}", .{err}, err_text_options);
        },

        .create_err => |err_str| {
            dvui.label(@src(), "create error:", .{}, err_text_options);
            dvui.label(@src(), "{s}", .{err_str}, err_text_options);
        },

        .update_err => |err_str| {
            dvui.label(@src(), "update error:", .{}, err_text_options);
            dvui.label(@src(), "{s}", .{err_str}, err_text_options);
        },
    }
}

fn checkerboard() void {
    const swatches = [_]dvui.Color{
        .fromHex("#7c5cff"),
        .fromHex("#5ce1e6"),
        .fromHex("#ff9f43"),
    };
    const cell: f32 = 20;
    var y: f32 = 0;
    var row: usize = 0;
    while (y + cell <= 220) : (y += cell) {
        var x: f32 = 0;
        var col: usize = 0;
        while (x + cell <= 300) : (x += cell) {
            const on = (row + col) % 2 == 0;
            var b = dvui.box(@src(), .{}, .{
                .id_extra = row * 1000 + col,
                .rect = .{ .x = x, .y = y, .w = cell, .h = cell },
                .background = true,
                .color_fill = .{ .color = if (on) swatches[col % swatches.len] else .black },
            });
            b.deinit();
            col += 1;
        }
        row += 1;
    }
}

test {
    @import("std").testing.refAllDecls(@This());
}

test "DOCIMG calculator" {
    var t = try dvui.testing.init(.{ .window_size = .{ .w = 250, .h = 250 } });
    defer t.deinit();

    const frame = struct {
        fn frame() !dvui.App.Result {
            var box = dvui.box(@src(), .{}, .{ .expand = .both, .background = true, .style = .window });
            defer box.deinit();
            calculator();
            return .ok;
        }
    }.frame;

    try dvui.testing.settle(frame);
    try t.saveImage(frame, null, "Examples-calculator.png");
}

const dvui = @import("../dvui.zig");
const std = @import("std");
