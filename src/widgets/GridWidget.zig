//! A scrollable grid widget for displaying tabular data. Also known as a
//! table, TableWidget for grepping purposes.
//!
//! Useful to implement spreadsheet style interactions.
//!
//! Use `layout_only` if you only want to layout widgets.
const std = @import("std");
const dvui = @import("../dvui.zig");

const GridWidget = @This();

pub var defaults: dvui.Options = .{
    .name = "Grid",
    // role based on layout_only in init
    .corners = .{
        .tl = .square,
        .tr = .square,
        .br = .default,
        .bl = .default,
    },
    .style = .content,
    .background = true,
    .border = .all(1),
};

pub const InitOptions = struct {
    /// Scroll options for the grid body
    scroll_opts: dvui.ScrollAreaWidget.InitOpts = .{},

    /// How many cols in the grid.  If null use the max cell col we saw last
    /// frame.  Required to use `colsVisible`.
    cols: ?usize = null,

    /// How many rows in the grid.  If null use the max cell row we saw last
    /// frame.  Required to use `rowsVisible`.
    rows: ?usize = null,

    /// Use solely for laying out child widgets.
    /// * disables keyboard navigation
    /// * implies autoSize always
    layout_only: bool = false,
};

pub const Cell = struct {
    col: usize,
    row: usize,
};

pub const SortDirection = enum {
    unsorted,
    ascending,
    descending,
};

pub const AutoSize = enum {
    rows,
    cols,
    both,
};

pub const COL_MIN_WIDTH = 6;
pub const COL_MIN_START = 26;
pub const ROW_MIN_HEIGHT = 6;

const RowHeight = struct {
    row: usize,
    height: f32,

    pub fn lower(r: usize, item: RowHeight) bool {
        return item.row < r;
    }

    pub fn order(r: usize, item: RowHeight) std.math.Order {
        return std.math.order(r, item.row);
    }
};

/// Used to cache offsets of rows (only for a single frame)
const RowOffset = struct {
    const gap = 1000;

    row: usize,
    offset: f32,

    pub fn lowerRow(r: usize, item: RowOffset) bool {
        return item.row <= r;
    }

    pub fn lowerOffset(ry: f32, item: RowOffset) bool {
        return item.offset <= ry;
    }
};

// if the cursor is a cell that wasn't run, this is how to pick the "nearest"
const NavDir = enum {
    mouse, // visually nearest
    next, // "next" (tab) or leave grid
    prev, // "prev" (shift-tab) or leave grid
    left, // highest col <= cursor in row
    right, // lowest col => cursor in row
    up, // highest row <= cursor in col
    down, // lowest row => cursor in col
};

wd: dvui.WidgetData,
layout_only: bool,
last_focus: dvui.Id = .zero,
cols: usize,
rows: usize,
cols_provided: bool = false,
rows_provided: bool = false,
max_seen_col: isize = -1,
max_seen_row: isize = -1,
row_offsets: std.ArrayList(RowOffset) = .empty,
cursor: Cell = .{ .col = 0, .row = 0 },
cell_widget: CellWidget,

// used to navigate across non-run cells
cell_found: bool = false,
cell_nearest: ?struct { col: usize, row: usize, dist: f32 } = null,
cell_dir: *NavDir,

auto_size: ?AutoSize = null,
default_min: dvui.Size,

shrink: bool = false,
col_widths: []f32 = &.{},
col_expands: []bool = &.{},
col_expands_new: []bool = &.{},
col_resizable: []bool = &.{},
col_resize: ?usize = null,
col_resize_amount: f32 = 0,
col_expand: f32 = 0,
col_widths_auto: std.ArrayList(f32) = .empty,
col_header_height: *f32,
col_header_height_auto: f32 = 0,
col_header_group: dvui.FocusGroupWidget,

row_height_default: *?f32,
row_heights: []RowHeight = &.{},
row_heights_auto: std.ArrayList(RowHeight) = .empty,
// AccessKit support
ak_row_ids: std.array_hash_map.Auto(usize, dvui.Id) = .empty,

msi: *dvui.ScrollInfo, // main scroll info
scroll: dvui.ScrollAreaWidget, // main scroll area
csi: dvui.ScrollInfo = .{ .horizontal = .auto, .vertical = .none }, // column header scroll info
cscroll: ?dvui.ScrollAreaWidget = null, // column header scroll area
rscroll: ?dvui.ScrollAreaWidget = null, // row header scroll area
bscroll: ?dvui.ScrollContainerWidget = null, // body scroll container
frame_viewport: dvui.Point = .{}, // Fixed scroll viewport for this frame
scroll_to_cursor: bool = false,

sort_dir: SortDirection = .unsorted,
sort_col: usize = 0,

focus_touch: bool = false, // true if the grid was focused by a touch event

mouse_mode: *bool = undefined, // if false, cellHovered uses grid cursor instead of mouse .position
focus_in_grid: *bool = undefined,
focus_on_widget: ?dvui.Id = null,
move_by_row: bool = false, // if true (from focusOnWidget), tab moves up/down a row, instead of right/left

pub fn init(self: *GridWidget, src: std.builtin.SourceLocation, init_opts: InitOptions, opts: dvui.Options) void {
    var defs = defaults;
    if (!init_opts.layout_only) defs.role = .grid;
    const options = defs.override(opts);

    const default_m = options.fontGet().sizeM(4, 1).pad(dvui.TextLayoutWidget.defaults.paddingGet());

    self.* = .{
        .wd = dvui.WidgetData.init(src, .{ .scroll_when_focused = false }, options),
        .layout_only = init_opts.layout_only,
        .default_min = default_m,
        .cell_widget = undefined,
        .cols = undefined,
        .rows = undefined,
        .col_header_group = undefined,
        .row_height_default = dvui.dataGetPtrDefault(null, self.data().id, "_row_height_default", ?f32, null),
        .col_header_height = dvui.dataGetPtrDefault(null, self.data().id, "_col_header_height", f32, default_m.h),
        .scroll = undefined,
        .msi = undefined,
        .mouse_mode = dvui.dataGetPtrDefault(null, self.data().id, "_mouse_mode", bool, false),
        .focus_in_grid = dvui.dataGetPtrDefault(null, self.data().id, "_focus_in_grid", bool, false),
        .cell_dir = dvui.dataGetPtrDefault(null, self.data().id, "_cell_dir", NavDir, .mouse),
    };

    if (self.data().id == dvui.focusedWidgetId()) self.focus_in_grid.* = true;

    for (dvui.events()) |*e| {
        // exempt modifier keys from turning off mouse mode
        if (e.evt == .key and e.evt.key.action == .down and !e.evt.key.code.isModifier()) {
            self.mouse_mode.* = false;
        } else if (e.evt == .mouse and e.evt.mouse.action != .position) {
            self.mouse_mode.* = true;
        }
    }

    self.data().register();
    dvui.parentSet(self.widget());
    self.data().borderAndBackground(.{});

    if (dvui.dataGet(null, self.data().id, "_auto_size", AutoSize)) |which| {
        self.auto_size = which;
        dvui.dataRemove(null, self.data().id, "_auto_size");
    }

    self.cols = init_opts.cols orelse dvui.dataGet(null, self.data().id, "_cols", usize) orelse 0;
    self.rows = init_opts.rows orelse dvui.dataGet(null, self.data().id, "_rows", usize) orelse 0;
    if (init_opts.cols) |_| self.cols_provided = true;
    if (init_opts.rows) |_| self.rows_provided = true;

    self.col_widths = dvui.dataGetSlice(null, self.data().id, "_col_widths", []f32) orelse &.{};
    if (self.cols != self.col_widths.len) {
        dvui.dataSetSliceCopies(null, self.data().id, "_col_widths", @as([]const f32, &.{100.0}), self.cols);
        const old = self.col_widths;
        self.col_widths = dvui.dataGetSlice(null, self.data().id, "_col_widths", []f32).?;
        const len = @min(old.len, self.col_widths.len);
        @memcpy(self.col_widths[0..len], old[0..len]);
    }

    self.col_resizable = dvui.dataGetSlice(null, self.data().id, "_col_resizable", []bool) orelse &.{};
    if (self.cols != self.col_resizable.len) {
        dvui.dataSetSliceCopies(null, self.data().id, "_col_resizable", @as([]const bool, &.{true}), self.cols);
        const old = self.col_resizable;
        self.col_resizable = dvui.dataGetSlice(null, self.data().id, "_col_resizable", []bool).?;
        const len = @min(old.len, self.col_resizable.len);
        @memcpy(self.col_resizable[0..len], old[0..len]);
    }

    self.col_expands = dvui.dataGetSlice(null, self.data().id, "_col_expands", []bool) orelse &.{};
    self.col_expands_new = dvui.currentWindow().arena().alloc(bool, self.cols) catch &.{};
    @memset(self.col_expands_new, false);

    self.row_heights = dvui.dataGetSlice(null, self.data().id, "_row_heights", []RowHeight) orelse &.{};

    self.cursor = dvui.dataGet(null, self.data().id, "_cursor", Cell) orelse .{ .col = 0, .row = 0 };
    // maybe the rows/cols changed, try to keep the cursor on a valid cell
    self.cursor.col = @min(self.cols -| 1, self.cursor.col);
    self.cursor.row = @min(self.rows -| 1, self.cursor.row);

    self.scroll_to_cursor = dvui.dataGet(null, self.data().id, "_scroll_to_cursor", bool) orelse false;

    self.sort_dir = dvui.dataGet(null, self.data().id, "_sort_dir", SortDirection) orelse .unsorted;
    self.sort_col = dvui.dataGet(null, self.data().id, "_sort_col", usize) orelse 0;

    self.focus_touch = dvui.dataGet(null, self.data().id, "_focus_touch", bool) orelse false;

    if (self.layout_only or dvui.firstFrame(self.data().id)) {
        self.autoSize(.both);
    }

    if (dvui.dataGet(null, self.data().id, "_csi", dvui.ScrollInfo)) |stored| self.csi = stored;

    var scroll_opts = init_opts.scroll_opts;
    scroll_opts.frame_viewport_out = scroll_opts.frame_viewport_out orelse &self.frame_viewport;
    scroll_opts.container = false;

    self.scroll.init(
        @src(),
        scroll_opts,
        .{
            .name = "GridScrollArea",
            .role = .none,
            .expand = .both,
            .background = false,
        },
    );

    self.msi = self.scroll.si;
    self.frame_viewport = scroll_opts.frame_viewport_out.?.*; // noop unless frame_viewport_out was passed into us

    // expand or shrink horizontally
    var any_expanded = false;
    for (self.col_expands) |ce| any_expanded |= ce;
    if ((any_expanded or self.msi.horizontal == .none) and self.cols > 0) {
        var total: f32 = 0;
        for (self.col_widths) |w| total += w;

        if (self.msi.viewport.w < total) {
            // This makes colWeight return values for all columns, not just expanded ones
            self.shrink = true;
        }

        var total_weight: f32 = 0;
        for (0..self.cols) |col| total_weight += self.colWeight(col);
        if (total_weight > 0) {
            self.col_expand = (self.msi.viewport.w - total) / total_weight;
        }

        if (self.msi.horizontal != .none) {
            // horizontal scroll available, so don't shrink
            self.col_expand = @max(0, self.col_expand);
        }

        if (!any_expanded) {
            // not expanding, so only shrink
            self.col_expand = @min(0, self.col_expand);
        }

        // can never shrink to nothing (protects against factor calculation when resizing)
        self.col_expand = @max(-0.99, self.col_expand);
    }
}

/// Focus the grid if neither it nor any widget inside has focus.
pub fn ensureFocus(self: *GridWidget) void {
    if (!self.focus_in_grid.*) {
        dvui.focusWidget(self.data().id, null, null);
    }
}

pub const AutoSizeOptions = struct {
    auto: AutoSize,
    min_width: ?f32 = null,
    min_height: ?f32 = null,
    max_width: ?f32 = null,
    max_height: ?f32 = null,
};

/// Resize cols/rows to fit the contents.
///
/// If not working, try adding min_size_content/max_size_content to cells.
///
/// autoSize goes multiple frames until all run cells are settled.
pub fn autoSize(self: *GridWidget, auto: AutoSize) void {
    self.auto_size = auto;
}

/// Return first/last row in the viewport.  Must pass `.rows` to `init`.
pub fn rowsVisible(self: *GridWidget) struct { usize, usize } {
    if (!self.rows_provided) {
        dvui.log.err("GridWidget: {x} rowsVisible() requires InitOptions.rows", .{self.data().id});
        dvui.Debug.errorOutline(self.data().rectScale().r);
        return .{ 0, self.rows };
    }

    if (self.msi.viewport.h == 0) {
        // First frame, run the rows we are likely to see.
        return .{ 0, @min(50, self.rows) };
    }

    // expand the visible rows by this on each side so keyboard navigation
    // works to unseen rows
    const extra: usize = 1;
    const start_y: f32 = @max(0, self.frame_viewport.y);
    const end_y: f32 = self.frame_viewport.y + self.msi.viewport.h;

    var r: usize = 0;
    var y: f32 = 0;
    var rh: f32 = self.rowHeight(r);

    // find first row where bottom is visible
    while (r < self.rows and (y + rh) <= start_y) {
        r += 1;
        y += rh;
        rh = self.rowHeight(r);
    }

    // back up for extra
    for (0..extra) |_| {
        if (r == 0) continue;
        r -= 1;
        rh = self.rowHeight(r);
        y -= rh;
    }

    const start = r;
    self.row_offsets = .empty; // just making sure
    if (y > RowOffset.gap) {
        //dvui.log.debug("rowsVisible appending RowOffset {d} {d}", .{ r, y });
        self.row_offsets.append(dvui.currentWindow().arena(), .{ .row = r, .offset = y }) catch {};
    }

    // go until first non-visible row (because last is exclusive)
    while (r < self.rows and y < end_y) {
        r += 1;
        y += rh;
        rh = self.rowHeight(r);
    }

    //std.debug.print("first {d} {d} to {d} {d} start {d} {d}\n", .{ self.first_visible_row, self.first_visible_row_y, r, y, start_y, end_y });

    return .{ start, @min(r + extra, self.rows) };
}

/// Return first/last col in the viewport.  Must pass `.cols` to `init`.
pub fn colsVisible(self: *GridWidget) struct { usize, usize } {
    if (!self.cols_provided) {
        dvui.log.err("GridWidget: {x} colsVisible() requires InitOptions.cols", .{self.data().id});
        dvui.Debug.errorOutline(self.data().rectScale().r);
        return .{ 0, self.cols };
    }

    if (self.msi.viewport.w == 0) {
        // First frame, run the cols we are likely to see.
        return .{ 0, @min(10, self.cols) };
    }

    // expand the visible cols by this on each side so keyboard navigation
    // works to unseen cols
    const extra: usize = 1;
    const start_x: f32 = @max(0, self.frame_viewport.x);
    const end_x: f32 = self.frame_viewport.x + self.msi.viewport.w;

    var c: usize = 0;
    var x: f32 = 0;
    var cw: f32 = self.colWidth(c);

    // find first col where right edge is visible
    while (c < self.cols and (x + cw) <= start_x) {
        c += 1;
        x += cw;
        cw = self.colWidth(c);
    }

    // back up for extra
    for (0..extra) |_| {
        if (c == 0) continue;
        c -= 1;
        cw = self.colWidth(c);
        x -= cw;
    }

    const start = c;

    // go until first non-visible col (because last is exclusive)
    while (c < self.cols and x < end_x) {
        c += 1;
        x += cw;
        cw = self.colWidth(c);
    }

    //std.debug.print("colsVisible {d} to {d}\n", .{ start, @min(c + extra, self.cols) });
    return .{ start, @min(c + extra, self.cols) };
}

pub fn widget(self: *GridWidget) dvui.Widget {
    return dvui.Widget.init(self, data, rectFor, screenRectScale, minSizeForChild);
}

pub fn data(self: *GridWidget) *dvui.WidgetData {
    return self.wd.validate();
}

pub fn rectFor(self: *GridWidget, id: dvui.Id, min_size: dvui.Size, e: dvui.Options.Expand, g: dvui.Options.Gravity) dvui.Rect {
    _ = id;
    return dvui.placeIn(self.data().contentRect().justSize(), min_size, e, g);
}

pub fn screenRectScale(self: *GridWidget, rect: dvui.Rect) dvui.RectScale {
    return self.data().contentRectScale().rectToRectScale(rect);
}

pub fn minSizeForChild(self: *GridWidget, s: dvui.Size) void {
    self.data().minSizeMax(self.data().options.padSize(s));
}

pub const CellWidget = struct {
    grid: *GridWidget,
    col: usize,
    row: usize,
    grid_focus: bool,
    wd: dvui.WidgetData,
    layout: dvui.BasicLayout = .{},

    pub const InitOptions = struct {
        grid: *GridWidget,
        col: usize,
        row: usize,
        grid_focus: bool,
        draw_focus: bool = true,
        fade: ?f32 = 0.0,
    };

    pub fn init(self: *CellWidget, src: std.builtin.SourceLocation, init_opts: CellWidget.InitOptions, opts: dvui.Options) void {
        if (init_opts.col < init_opts.grid.col_expands_new.len and opts.expandGet().isHorizontal()) {
            init_opts.grid.col_expands_new[init_opts.col] = true;
        }

        // expand is used to control col/row stuff but turn it off here - we
        // are given an explicit rect anyway
        var local_opts = opts;
        local_opts.expand = .none;

        const defs: dvui.Options = .{ .name = "Cell" };
        self.* = .{
            .grid = init_opts.grid,
            .col = init_opts.col,
            .row = init_opts.row,
            .grid_focus = init_opts.grid_focus,
            .wd = dvui.WidgetData.init(src, .{}, defs.override(local_opts)),
        };

        dvui.parentSet(self.widget());
        self.data().register();
        self.data().borderAndBackground(.{ .fade = init_opts.fade });

        if (self.grid_focus and init_opts.draw_focus) {
            const t = dvui.hoverFade(self.data().id, true);
            const rs = self.data().backgroundRectScale();
            if (!rs.r.empty()) {
                const fill = (dvui.themeGet().text_select orelse dvui.themeGet().color(.highlight, .fill)).opacity(0.75 * t);
                rs.r.fill(self.data().options.cornersGet().scale(rs.s, dvui.CornerRect.Physical), .{ .color = .{ .color = fill } });
            }
        }
    }

    pub const FocusOnWidgetOptions = struct {
        /// Widget id to focus if this grid cell is selected.
        id: dvui.Id,

        /// Focus id if any cell in the row is selected.
        row: bool = false,
    };

    /// Tie grid cell focus to a widget:
    /// * focus the widget if the cell is selected
    /// * when widget is focused, select this cell
    pub fn focusOnWidget(self: *CellWidget, opts: FocusOnWidgetOptions) void {
        if (self.grid_focus) {
            dvui.focusWidget(opts.id, null, null);
        }

        if (self.grid.focus_in_grid.*) {
            if (opts.row and self.row == self.grid.cursor.row) {
                self.grid.cursor.row = self.row;
                self.grid.cursor.col = self.col;

                // Need to defer this, because focus_in_grid can be true for 1
                // frame after the user clicks outside the grid.
                self.grid.focus_on_widget = opts.id;
            }
        }

        if (opts.id == dvui.focusedWidgetId()) {
            self.grid.cursor.row = self.row;
            self.grid.cursor.col = self.col;
            if (opts.row) self.grid.move_by_row = true;
        }
    }

    pub fn widget(self: *CellWidget) dvui.Widget {
        return dvui.Widget.init(self, CellWidget.data, CellWidget.rectFor, CellWidget.screenRectScale, CellWidget.minSizeForChild);
    }

    pub fn data(self: *CellWidget) *dvui.WidgetData {
        return self.wd.validate();
    }

    pub fn rectFor(self: *CellWidget, id: dvui.Id, min_size: dvui.Size, e: dvui.Options.Expand, g: dvui.Options.Gravity) dvui.Rect {
        return self.layout.rectFor(self.data().contentRect().justSize(), id, min_size, e, g);
    }

    pub fn screenRectScale(self: *CellWidget, rect: dvui.Rect) dvui.RectScale {
        return self.data().contentRectScale().rectToRectScale(rect);
    }

    pub fn minSizeForChild(self: *CellWidget, s: dvui.Size) void {
        const ms = self.layout.minSizeForChild(s);
        self.data().minSizeMax(self.data().options.padSize(ms));
    }

    pub fn deinit(self: *CellWidget) void {
        defer self.* = undefined;

        self.wd.min_size = self.wd.min_size.min(self.wd.options.max_sizeGet());
        self.grid.cellMinSize(self.col, self.row, self.wd.min_size);

        dvui.parentReset(self.data().id, self.data().parent);
    }

    pub const EditableInitOptions = struct {
        text: []const u8,

        /// When editing, this is passed to TextEntryWidget.filterIn.
        filter_in: []const u8 = &.{},

        /// Limit number of bytes when editing.
        limit: usize = 10_000,
    };

    /// If the user edits the value and presses enter or clicks away, we return
    /// the edited value.
    ///
    /// If the user makes no change or presses escape, return null.
    pub fn editable(self: *CellWidget, init_opts: EditableInitOptions, options: dvui.Options) ?[]u8 {
        const defs: dvui.Options = .{ .name = "Cell.editable", .margin = .{}, .border = .{}, .corners = .{}, .min_size_content = .{}, .expand = .both, .background = false };
        const opts = defs.override(options);
        var ret: ?[]u8 = null;

        const src = @src();
        const id = dvui.parentGet().extendId(src, opts.idExtra());
        const editing = dvui.dataGet(null, id, "_editing", bool) orelse false;

        if (!editing) {
            var tl: dvui.TextLayoutWidget = undefined;
            tl.init(src, .{ .process_events_in_deinit = false }, opts);
            // specifically not calling touchEditing or processEvents
            tl.addText(init_opts.text, .{});
            tl.deinit();

            if (self.grid_focus) {
                // On desktop we enable text events so the user can start
                // typing to transition to editing.  But phones show the on
                // screen keyboard, so don't if the grid was focused by touch.
                if (!self.grid.focus_touch) {
                    dvui.wantTextInput(self.data().borderRectScale().r.toNatural());
                }

                const evts = dvui.events();
                for (evts) |*e| {
                    if (!dvui.eventMatch(e, .{ .id = self.grid.data().id, .r = self.data().rectScale().r })) continue;

                    switch (e.evt) {
                        .mouse => |me| {
                            if (dvui.captured(self.grid.data().id)) {
                                // grid itself already handled the press and
                                // motion parts, but since grid has capture we
                                // need to check against our rect here
                                if (me.action == .release and me.button.pointer() and self.data().rectScale().r.contains(me.p)) {
                                    e.handle(@src(), self.data());
                                    dvui.captureMouse(null, e.num);
                                    if (dvui.dragging(me, null)) |_| {
                                        dvui.dragEnd(me.button);
                                    } else {
                                        dvui.dataSet(null, id, "_editing", true);
                                        dvui.dataSet(null, id, "_editing_first_frame", true);
                                        dvui.focusWidget(id, null, e.num);
                                        dvui.refresh(null, @src(), self.data().id);
                                    }
                                }
                            }
                        },
                        .key => |ke| {
                            if (ke.action == .down and ke.code == .enter) {
                                e.handle(@src(), self.data());
                                dvui.dataSet(null, id, "_editing", true);
                                dvui.dataSet(null, id, "_editing_first_frame", true);
                                dvui.focusWidget(id, null, e.num);
                                dvui.refresh(null, @src(), self.data().id);
                            } else if (ke.action == .down and (ke.code == .backspace or ke.code == .delete)) {
                                e.handle(@src(), self.data());
                                dvui.refresh(null, @src(), self.data().id);
                                return &.{};
                            }
                        },
                        .text => |te| {
                            if (te.action == .value) {
                                e.handle(@src(), self.data());
                                dvui.dataSet(null, id, "_editing", true);
                                dvui.dataSet(null, id, "_editing_first_frame", true);
                                dvui.focusWidget(id, null, e.num);
                                dvui.refresh(null, @src(), self.data().id);

                                dvui.dataSetSlice(null, id, "_editing_first_frame_text", te.action.value.txt);
                            }
                        },
                        else => {},
                    }
                }
            }
        } else {
            var te: dvui.TextEntryWidget = undefined;
            te.init(src, .{ .text = .{ .internal = .{ .limit = init_opts.limit } }, .multiline = true, .break_lines = true }, opts);

            var escape = false;
            var enter = false;
            var enter_shift = false;
            const evts = dvui.events();
            for (evts) |*e| {
                if (!te.matchEvent(e)) continue;

                switch (e.evt) {
                    .key => |*ke| {
                        if (ke.action == .down and ke.code == .escape) {
                            e.handle(@src(), te.data());
                            dvui.dataRemove(null, id, "_editing");
                            dvui.focusWidget(self.grid.data().id, null, e.num);
                            dvui.refresh(null, @src(), id);
                            escape = true;
                        } else if (ke.action == .down and ke.code == .tab) {
                            e.handle(@src(), te.data());
                            dvui.dataRemove(null, id, "_editing");
                            dvui.focusWidget(self.grid.data().id, null, e.num);
                            _ = self.grid.moveCursorTab(ke.mod.shift());
                            dvui.refresh(null, @src(), id);
                        } else if ((ke.action == .down or ke.action == .repeat) and ke.code == .enter) {
                            if (ke.mod.matchBind("ctrl/cmd")) {
                                // text entry will process enter like normal
                            } else {
                                e.handle(@src(), te.data());
                                enter = true;
                                if (ke.mod.shift()) enter_shift = true;
                            }
                        }
                    },
                    else => {},
                }
            }

            te.processEvents();

            if (dvui.dataGet(null, id, "_editing_first_frame", bool) orelse false) {
                dvui.dataRemove(null, id, "_editing_first_frame");
                if (dvui.dataGetSlice(null, id, "_editing_first_frame_text", []u8)) |txt| {
                    te.textTyped(txt, false);
                } else {
                    te.textTyped(init_opts.text, false);
                }
            }

            te.filterIn(init_opts.filter_in);

            te.draw();

            if (!escape and id != dvui.focusedWidgetIdInCurrentSubwindow()) {
                // we lost focus
                if (!std.mem.eql(u8, init_opts.text, te.textGet())) ret = te.textGet();
                dvui.dataRemove(null, id, "_editing");
                dvui.refresh(null, @src(), id);
            }

            if (enter) {
                if (!std.mem.eql(u8, init_opts.text, te.textGet())) ret = te.textGet();
                dvui.dataRemove(null, id, "_editing");
                dvui.focusWidget(self.grid.data().id, null, 0);
                dvui.refresh(null, @src(), id);
                if (enter_shift) {
                    self.grid.moveCursor(self.grid.cursor.col, self.grid.cursor.row -| 1);
                } else {
                    self.grid.moveCursor(self.grid.cursor.col, self.grid.cursor.row + 1);
                }
            }

            te.deinit();
        }

        return ret;
    }

    pub fn headerSortable(self: *CellWidget, text: []const u8, options: dvui.Options) ?SortDirection {
        const defs: dvui.Options = .{ .name = "Cell.headerSortable", .margin = .{}, .border = .{}, .corners = .{}, .min_size_content = .{}, .expand = .both };
        const opts = defs.override(options);

        const sort: SortDirection = if (self.col == self.grid.sort_col) self.grid.sort_dir else .unsorted;
        const src = @src();
        const sort_changed = switch (sort) {
            // Use same src for each button so they get the same id and can retain focus accross frames.
            .unsorted => blk: {
                const clicked = dvui.button(src, text, .{}, opts);

                // bump up cell min size to account for possible icon
                const h = opts.fontGet().textHeight();
                const w = dvui.iconWidth("chevron_small_up", dvui.entypo.chevron_small_up, h) catch h;
                self.data().min_size.w += w;

                break :blk clicked;
            },
            .ascending => dvui.buttonLabelAndIcon(src, .{
                .label = text,
                .icon_label = "sorted ascending",
                .tvg_bytes = dvui.entypo.chevron_small_up,
            }, opts),
            .descending => dvui.buttonLabelAndIcon(src, .{
                .label = text,
                .icon_label = "sorted descending",
                .tvg_bytes = dvui.entypo.chevron_small_down,
            }, opts),
        };

        if (sort_changed) {
            if (self.col == self.grid.sort_col) {
                self.grid.sort_dir = if (self.grid.sort_dir == .ascending) .descending else .ascending;
            } else {
                self.grid.sort_col = self.col;
                self.grid.sort_dir = .ascending;
            }

            return self.grid.sort_dir;
        }

        return null;
    }
};

fn colWeight(self: *GridWidget, col: usize) f32 {
    if (col >= self.cols) return 0;

    if (self.shrink and (col >= self.col_resizable.len or !self.col_resizable[col])) return 0;

    if (self.shrink or (col < self.col_expands.len and self.col_expands[col])) {
        const w = self.col_widths[col];
        if (w <= COL_MIN_WIDTH) return 0 else return w;
    }

    return 0;
}

pub fn colWidth(self: *GridWidget, col: usize) f32 {
    if (col < self.cols) {
        return @max(COL_MIN_WIDTH, self.col_widths[col] + self.col_expand * self.colWeight(col));
    }
    return 100;
}

pub fn colOffset(self: *GridWidget, col: usize) f32 {
    var x: f32 = 0;
    for (0..col) |i| x += self.colWidth(i);
    return x;
}

pub fn rowHeight(self: *GridWidget, row: usize) f32 {
    if (std.sort.binarySearch(RowHeight, self.row_heights, row, RowHeight.order)) |idx| {
        return self.row_heights[idx].height;
    }

    return self.row_height_default.* orelse self.default_min.h;
}

pub fn rowOffset(self: *GridWidget, row: usize) f32 {
    return self.rowOffsetInternal(row, true);
}

fn rowOffsetInternal(self: *GridWidget, row: usize, add_row_offsets: bool) f32 {
    var idx = std.sort.partitionPoint(RowOffset, self.row_offsets.items, row, RowOffset.lowerRow);
    var r: usize = 0;
    var ry: f32 = 0;
    if (idx == 0) {
        // none were before row, start at the beginning
    } else {
        // idx is the first one past row (or items.len)
        r = self.row_offsets.items[idx - 1].row;
        ry = self.row_offsets.items[idx - 1].offset;
    }

    // idx is first RowOffset with greater row and offset than where we are, might be items.len

    var last = ry;
    while (r < row) {
        ry += self.rowHeight(r);
        r += 1;

        // we'll never run into an existing RowOffset, because we would have started there instead

        if (add_row_offsets and ry > last + RowOffset.gap) {
            last = ry;
            if (idx == self.row_offsets.items.len) {
                //dvui.log.debug("{d} appending RowOffset {d} {d}", .{ row, r, ry });
                self.row_offsets.append(dvui.currentWindow().arena(), .{ .row = r, .offset = ry }) catch {};
            } else {
                //dvui.log.debug("{d} inserting at {d} RowOffset {d} {d}", .{ row, idx, r, ry });
                self.row_offsets.insert(dvui.currentWindow().arena(), idx, .{ .row = r, .offset = ry }) catch {};
            }
            idx += 1;
        }
    }

    return ry;
}

pub const ColHeaderInitOptions = struct {
    col: usize,
    /// Whether to set resizable bit for this column.  Default is true.
    resizable: ?bool = null,
};

pub fn colHeader(self: *GridWidget, init_opts: ColHeaderInitOptions, opts: dvui.Options) *CellWidget {
    if (self.cscroll == null) {
        if (self.bscroll != null) {
            dvui.log.debug("GridWidget {x} colHeader called after cell", .{self.data().id});
            dvui.Debug.errorOutline(self.bscroll.?.data().rectScale().r);
        } else {
            if (dvui.parentGet().data().id != self.scroll.vbox.data().id) {
                dvui.log.err("{s}:{d} grid column header scrollArea is not direct child of grid scrollArea, did you try to wrap a grid colHeader in another widget? grid.colHeader must be a direct child of grid", .{ @src().file, @src().line });
                var iter = dvui.currentWindow().current_parent.data().iterator();
                while (iter.next()) |wd| {
                    dvui.log.debug("  {s}:{d} {s} {x}", .{
                        wd.src.file,
                        wd.src.line,
                        wd.options.name orelse "???",
                        wd.id,
                    });
                    dvui.Debug.errorOutline(wd.rectScale().r);
                }
                @panic("grid column header scrollArea bad parent");
            }

            self.cscroll = @as(dvui.ScrollAreaWidget, undefined);
            self.cscroll.?.init(@src(), .{
                .horizontal_bar = .hide,
                .vertical_bar = .hide,
                .scroll_info = &self.csi,
                .frame_viewport = .{ .x = self.frame_viewport.x },
                .process_events_after = false,
            }, .{
                .name = "GridColumnHeaderScroll",
                .role = .header,
                .expand = .horizontal,
            });
            if (!self.layout_only) {
                self.col_header_group.init(@src(), .{ .nav_key_dir = .horizontal }, .{ .tab_index = self.data().options.tab_index });
            }
        }
    }

    self.max_seen_col = @max(self.max_seen_col, @as(isize, @intCast(init_opts.col)));
    var hash = dvui.Hasher.init(0);
    hash.update("col");
    hash.update(std.mem.asBytes(&init_opts.col));
    hash.update("header");

    const rect: dvui.Rect = .{
        .x = self.colOffset(init_opts.col),
        .y = 0,
        .w = self.colWidth(init_opts.col),
        .h = self.col_header_height.*,
    };

    const defs: dvui.Options = .{ .rect = rect, .id_extra = @truncate(hash.final()) };

    self.cell_widget.init(@src(), .{ .grid = self, .col = init_opts.col, .row = std.math.maxInt(usize), .grid_focus = false }, defs.override(opts));

    if (init_opts.resizable) |r| {
        if (init_opts.col < self.col_resizable.len) self.col_resizable[init_opts.col] = r;
    }

    if (init_opts.resizable orelse true) {
        // column resizing
        var rs = self.cell_widget.data().rectScale();
        rs.r.x = rs.r.x + rs.r.w - COL_MIN_WIDTH * rs.s;
        rs.r.w = COL_MIN_WIDTH * rs.s;
        const wd = self.cell_widget.data();
        const evts = dvui.events();
        for (evts) |*e| {
            if (!dvui.eventMatch(e, .{ .id = wd.id, .r = rs.r })) continue;

            switch (e.evt) {
                .mouse => |me| {
                    if (me.action == .focus) {
                        e.handle(@src(), wd);
                    } else if (me.action == .press and me.button.pointer()) {
                        e.handle(@src(), wd);
                        dvui.captureMouse(wd, e.num);
                        dvui.dragPreStart(me.button, me.p, .{});
                    } else if (me.action == .release and me.button.pointer() and dvui.captured(wd.id)) {
                        e.handle(@src(), wd);
                        dvui.captureMouse(null, e.num);
                        dvui.dragEnd(me.button);
                    } else if (me.action == .motion) {
                        if (dvui.captured(wd.id)) {
                            e.handle(@src(), wd);
                            if (dvui.dragging(me, null)) |dp| {
                                const dx = dp.x / rs.s;
                                self.col_resize = init_opts.col;
                                self.col_resize_amount += dx;
                                dvui.refresh(null, @src(), wd.id);
                            }
                        }
                    } else if (me.action == .position) {
                        dvui.cursorSet(.arrow_w_e);
                    }
                },
                else => {},
            }
        }
    }

    return &self.cell_widget;
}

pub fn ensureBodyScroll(self: *GridWidget) void {
    if (self.cscroll) |*cscroll| {
        if (!self.layout_only) {
            self.col_header_group.deinit();
        }

        var tw: f32 = 0;
        for (self.col_widths) |w| tw += w;
        const s: dvui.Size = .{ .w = tw, .h = self.col_header_height.* };
        cscroll.scroll.?.minSizeForChild(s);

        cscroll.deinit();
        self.cscroll = null;
    }

    if (self.bscroll == null) {
        if (dvui.parentGet().data().id != self.scroll.vbox.data().id) {
            dvui.log.err("{s}:{d} grid body scrollContainer is not direct child of grid scrollArea, did you try to wrap a grid cell in another widget? grid.cell must be a direct child of grid", .{ @src().file, @src().line });
            var iter = dvui.currentWindow().current_parent.data().iterator();
            while (iter.next()) |wd| {
                dvui.log.debug("  {s}:{d} {s} {x}", .{
                    wd.src.file,
                    wd.src.line,
                    wd.options.name orelse "???",
                    wd.id,
                });
                dvui.Debug.errorOutline(wd.rectScale().r);
            }
            @panic("grid body scrollContainer bad parent");
        }

        self.bscroll = @as(dvui.ScrollContainerWidget, undefined);
        self.bscroll.?.init(@src(), self.msi, .{
            .scroll_area = &self.scroll,
            .frame_viewport = self.frame_viewport,
            .event_rect = self.scroll.data().borderRectScale().r,
        }, .{
            .name = "GridBodyScroll",
            .expand = .both,
            .background = false,
        });
        self.bscroll.?.processEvents();

        // record last_focus here so it doesn't cover the column headers
        self.last_focus = dvui.lastFocusedIdInFrame();

        if (!self.layout_only) {
            // do this here so the body of the grid comes after the headers
            dvui.tabIndexSet(self.data().id, self.data().options.tab_index, self.data().rectScale().r);
        }
    }
}

pub const CellOptions = struct {
    col: usize,
    row: usize,
    draw_focus: bool = true,

    /// Whether to mark this column resizable bit.  Default true.
    col_resizable: ?bool = null,
};

pub fn cell(self: *GridWidget, cell_opts: CellOptions, opts: dvui.Options) *CellWidget {
    self.ensureBodyScroll();

    self.max_seen_col = @max(self.max_seen_col, @as(isize, @intCast(cell_opts.col)));
    self.max_seen_row = @max(self.max_seen_row, @as(isize, @intCast(cell_opts.row)));

    const rect: dvui.Rect = .{
        .x = self.colOffset(cell_opts.col),
        .y = self.rowOffset(cell_opts.row),
        .w = self.colWidth(cell_opts.col),
        .h = self.rowHeight(cell_opts.row),
    };

    if (cell_opts.col_resizable) |r| {
        if (cell_opts.col < self.col_resizable.len) self.col_resizable[cell_opts.col] = r;
    }

    const at_cursor = cell_opts.col == self.cursor.col and cell_opts.row == self.cursor.row;
    if (at_cursor) self.cell_found = true;
    if (!self.cell_found) {
        var dist: ?f32 = null;
        switch (self.cell_dir.*) {
            .mouse => {
                dist = @abs(@as(f32, @floatFromInt(self.cursor.col)) - @as(f32, @floatFromInt(cell_opts.col))) + @abs(@as(f32, @floatFromInt(self.cursor.row)) - @as(f32, @floatFromInt(cell_opts.row)));
            },

            .next => {
                if (cell_opts.row > self.cursor.row or (cell_opts.row == self.cursor.row and cell_opts.col > self.cursor.col))
                    dist = @floatFromInt(cell_opts.row * self.cols + cell_opts.col);
            },
            .prev => {
                if (cell_opts.row < self.cursor.row or (cell_opts.row == self.cursor.row and cell_opts.col < self.cursor.col)) {
                    const rowdiff = self.cursor.row - cell_opts.row; // >= 0
                    dist = @floatFromInt(rowdiff * self.cols + (self.cols - cell_opts.col));
                }
            },
            .left => {
                if (cell_opts.row == self.cursor.row)
                    dist = @floatFromInt(if (cell_opts.col < self.cursor.col) self.cursor.col - cell_opts.col else cell_opts.col);
            },
            .right => {
                if (cell_opts.row == self.cursor.row)
                    dist = @floatFromInt(if (cell_opts.col < self.cursor.col) self.cols + self.cursor.col - cell_opts.col else cell_opts.col);
            },
            .up => {
                if (cell_opts.col == self.cursor.col)
                    dist = @floatFromInt(if (cell_opts.row < self.cursor.row) self.cursor.row - cell_opts.row else cell_opts.row);
            },
            .down => {
                if (cell_opts.col == self.cursor.col)
                    dist = @floatFromInt(if (cell_opts.row < self.cursor.row) self.rows + self.cursor.row - cell_opts.row else cell_opts.row);
            },
        }

        if (dist) |d| {
            if (self.cell_nearest == null or d < self.cell_nearest.?.dist)
                self.cell_nearest = .{ .col = cell_opts.col, .row = cell_opts.row, .dist = d };
        }
    }

    const grid_focus = self.data().id == dvui.focusedWidgetId() and at_cursor;

    if (grid_focus and self.scroll_to_cursor) {
        self.scroll_to_cursor = false;
        dvui.scrollTo(.{ .screen_rect = self.bscroll.?.screenRectScale(rect).r });
    }

    if (dvui.accesskit_enabled and !self.layout_only) {
        // If this is a new row, then create an accessible row node to parent all the cells
        // grid_cell_row must be set before the cell's box widget is created.
        if (self.ak_row_ids.get(cell_opts.row)) |row_id| {
            dvui.currentWindow().accesskit.grid_cell_row = row_id;
        } else {
            const rowrect: dvui.Rect = .{
                .x = 0,
                .y = self.rowOffset(cell_opts.row),
                .w = self.colOffset(self.cols),
                .h = self.rowHeight(cell_opts.row),
            };
            var vp = dvui.overlay(@src(), .{ .role = .row, .name = "GridRow", .id_extra = cell_opts.row, .rect = rowrect });
            defer vp.deinit();
            self.ak_row_ids.put(dvui.currentWindow().arena(), cell_opts.row, vp.data().id) catch {};
            dvui.currentWindow().accesskit.grid_cell_row = vp.data().id;
        }
    }

    const id_extra: usize = (cell_opts.col << (@bitSizeOf(usize) / 2)) | cell_opts.row;
    const defs: dvui.Options = .{ .role = .grid_cell, .rect = rect, .id_extra = id_extra };

    self.cell_widget.init(@src(), .{ .grid = self, .col = cell_opts.col, .row = cell_opts.row, .grid_focus = grid_focus, .draw_focus = cell_opts.draw_focus }, defs.override(opts));

    // now that cell_widget has done init/register, we can reset grid_cell_row
    dvui.currentWindow().accesskit.grid_cell_row = .zero;
    if (!self.layout_only) {
        if (self.cell_widget.data().accesskit_node()) |ak_node| {
            dvui.AccessKit.nodeSetRowIndex(ak_node, cell_opts.row);
            dvui.AccessKit.nodeSetColumnIndex(ak_node, cell_opts.col);
        }
    }

    return &self.cell_widget;
}

pub fn cellMinSize(self: *GridWidget, col: usize, row: usize, min_size: dvui.Size) void {
    while (col >= self.col_widths_auto.items.len) {
        self.col_widths_auto.append(dvui.currentWindow().arena(), 10) catch {};
    }
    if (col < self.col_widths_auto.items.len) {
        self.col_widths_auto.items[col] = @max(self.col_widths_auto.items[col], COL_MIN_WIDTH, min_size.w);
    }

    if (row == std.math.maxInt(usize)) {
        self.col_header_height_auto = @max(self.col_header_height_auto, min_size.h);
    } else {
        const h = @max(ROW_MIN_HEIGHT, min_size.h);
        const pp = std.sort.partitionPoint(RowHeight, self.row_heights_auto.items, row, RowHeight.lower);
        if (pp == self.row_heights_auto.items.len or self.row_heights_auto.items[pp].row > row) {
            self.row_heights_auto.insert(dvui.currentWindow().arena(), pp, .{ .row = row, .height = h }) catch {};
        } else {
            self.row_heights_auto.items[pp].height = @max(self.row_heights_auto.items[pp].height, h);
        }
    }
}

pub fn cellFromPoint(self: *GridWidget, p: dvui.Point.Physical) ?Cell {
    self.ensureBodyScroll();

    const logical = self.bscroll.?.pointFromPhysical(p);
    if (logical.x < 0 or logical.y < 0) return null;

    var col: usize = 0;
    var x: f32 = 0;
    while (x < logical.x) {
        x += self.colWidth(col);
        col += 1;
    }

    const idx = std.sort.partitionPoint(RowOffset, self.row_offsets.items, logical.y, RowOffset.lowerOffset);

    var row: usize = 0;
    var y: f32 = 0;
    if (idx == 0) {
        // none were before y, start at the beginning
    } else if (idx > 0) {
        // idx is the first one past y (or items.len)
        row = self.row_offsets.items[idx - 1].row;
        y = self.row_offsets.items[idx - 1].offset;
    }

    while (y < logical.y) {
        y += self.rowHeight(row);
        row += 1;
    }

    return .{
        .col = col -| 1,
        .row = row -| 1,
    };
}

/// If mouse is being used, return the grid cell under mouse if any. If
/// keyboard is being used and focus is in the grid, return the grid cursor.
pub fn cellHovered(self: *GridWidget) ?Cell {
    self.ensureBodyScroll();

    if (self.mouse_mode.*) {
        const evts = dvui.events();
        for (evts) |*e| {
            if (!dvui.eventMatchSimple(e, self.data())) continue;

            if (e.evt == .mouse and e.evt.mouse.action == .position) {
                return self.cellFromPoint(e.evt.mouse.p);
            }
        }
    } else if (self.focus_in_grid.*) {
        return self.cursor;
    }

    return null;
}

pub const CellActivatedReturn = struct {
    cell: Cell,
    event: dvui.Event,
};

pub fn cellActivated(self: *GridWidget) ?CellActivatedReturn {
    var ret: ?CellActivatedReturn = null;

    self.ensureBodyScroll();
    for (dvui.events()) |*e| {
        if (!dvui.eventMatchSimple(e, self.data())) continue;

        switch (e.evt) {
            .mouse => |me| {
                // press and motion already handled in deinit
                if (me.action == .release and me.button.pointer()) {
                    if (dvui.captured(self.data().id)) {
                        e.handle(@src(), self.data());
                        dvui.captureMouse(null, e.num);
                        if (dvui.dragging(me, null)) |_| {
                            dvui.dragEnd(me.button);
                            continue;
                        }

                        if (self.cellFromPoint(me.p)) |cel| {
                            // need to focus ourselves again because
                            // focusOnWidget could have stolen focus
                            // during mouse down
                            dvui.focusWidget(self.data().id, null, e.num);
                            self.moveCursor(cel.col, cel.row);
                            dvui.refresh(null, @src(), self.data().id);
                            ret = .{ .cell = cel, .event = e.* };
                            continue;
                        }
                    }
                }
            },
            .key => |ke| {
                if (ke.action == .down or ke.action == .repeat) {
                    if (ke.matchBind("activate")) {
                        e.handle(@src(), self.data());
                        ret = .{ .cell = self.cursor, .event = e.* };
                        dvui.refresh(null, @src(), self.data().id);
                        continue;
                    }
                }
            },
            else => {},
        }
    }

    return ret;
}

pub fn matchEvent(self: *GridWidget, e: *dvui.Event) bool {
    return dvui.eventMatchSimple(e, self.data());
}

pub fn moveCursor(self: *GridWidget, col: usize, row: usize) void {
    self.cursor.col = @min(self.cols -| 1, col);
    self.cursor.row = @min(self.rows -| 1, row);
    self.scroll_to_cursor = true;
}

/// False if trying to move past the last cell (or backwards past the first).
///
/// If move_by_row is true, moves by whole rows.
pub fn moveCursorTab(self: *GridWidget, shift: bool) bool {
    if (self.move_by_row) {
        if (shift) {
            self.cell_dir.* = .up;
            if (self.cursor.row == 0) {
                // at the first row, nowhere to go
                return false;
            } else {
                self.moveCursor(self.cursor.col, self.cursor.row - 1);
            }
        } else {
            self.cell_dir.* = .down;
            if (self.cursor.row + 1 == self.rows) {
                // at the final row, nowhere to go
                return false;
            } else {
                self.moveCursor(self.cursor.col, self.cursor.row + 1);
            }
        }

        return true;
    }

    if (shift) {
        // move backwards
        self.cell_dir.* = .prev;
        if (self.cursor.col == 0) {
            if (self.cursor.row == 0) {
                // at the first cell, nowhere to go
                return false;
            } else {
                self.moveCursor(self.cols -| 1, self.cursor.row - 1);
            }
        } else {
            self.moveCursor(self.cursor.col - 1, self.cursor.row);
        }
    } else {
        self.cell_dir.* = .next;
        if (self.cursor.col + 1 == self.cols) {
            if (self.cursor.row + 1 == self.rows) {
                // at the final cell, nowhere to go
                return false;
            } else {
                self.moveCursor(0, self.cursor.row + 1);
            }
        } else {
            self.moveCursor(self.cursor.col + 1, self.cursor.row);
        }
    }

    return true;
}

fn colExpanded(self: *GridWidget, col: usize) bool {
    return col < self.col_expands.len and self.col_expands[col];
}

pub fn deinit(self: *GridWidget) void {
    defer if (dvui.widgetIsAllocated(self)) dvui.widgetFree(self);
    defer self.* = undefined;

    self.ensureBodyScroll();

    const focus_id = dvui.lastFocusedIdInFrameSince(self.last_focus);
    if (self.data().id != dvui.focusedWidgetId()) {
        if (focus_id != null) {
            if (self.focus_in_grid.* == false) dvui.refresh(null, @src(), self.data().id);
            self.focus_in_grid.* = true;

            if (self.focus_on_widget) |id| {
                dvui.focusWidget(id, null, null);
            }
        } else {
            if (self.focus_in_grid.* == true) dvui.refresh(null, @src(), self.data().id);
            self.focus_in_grid.* = false;
        }
    }

    if (!self.layout_only) {
        if (self.max_seen_row > 0 and self.max_seen_col > 0 and !self.cell_found) {
            if (self.cell_nearest) |cn| {
                self.moveCursor(cn.col, cn.row);
            } else if (self.cell_dir.* == .next) {
                dvui.tabIndexNext(null); // exit the grid
            } else if (self.cell_dir.* == .prev) {
                dvui.tabIndexPrev(null); // exit the grid
            }

            self.cell_dir.* = .mouse;
            dvui.refresh(null, @src(), self.data().id);
        }

        var focused_this_frame = false;
        const wd = self.data();
        const evts = dvui.events();
        for (evts) |*e| {
            if (!dvui.eventMatch(e, .{ .id = wd.id, .focus_id = focus_id, .r = wd.borderRectScale().r })) continue;

            switch (e.evt) {
                .mouse => |me| {
                    if (me.action == .focus) {
                        e.handle(@src(), wd);
                        if (!self.focus_in_grid.*) {
                            focused_this_frame = true;
                            if (self.cellFromPoint(me.p)) |cel| {
                                self.moveCursor(cel.col, cel.row);
                            }
                        }
                        // focus so that we can receive keyboard input
                        dvui.focusWidget(wd.id, null, e.num);
                        dvui.dataSet(null, wd.id, "_focus_touch", me.button.touch());
                    } else if (me.action == .press and me.button.pointer()) {
                        e.handle(@src(), wd);
                        // ignore the press if we just got focus, prevents:
                        // * last-focused cell from flashing
                        // * editing if you happened to click on the last-focused cell
                        if (!focused_this_frame) {
                            dvui.captureMouse(wd, e.num);
                            dvui.dragPreStart(me.button, me.p, .{});
                        }
                    } else if (me.action == .motion and me.button.touch()) {
                        if (dvui.captured(wd.id)) {
                            if (dvui.dragging(me, null)) |_| {
                                // touch: overcame drag threshold, user wanted to scroll
                                dvui.captureMouse(null, e.num);
                                dvui.dragEnd(me.button);
                            }
                        }
                    } else if (me.action == .release and me.button.pointer()) {
                        if (dvui.captured(wd.id)) {
                            e.handle(@src(), wd);
                            dvui.captureMouse(null, e.num);
                            if (dvui.dragging(me, null)) |_| {
                                dvui.dragEnd(me.button);
                            } else {
                                // only process click if we didn't start a drag
                                if (self.cellFromPoint(me.p)) |cel| {
                                    // need to focus ourselves again because
                                    // focusOnWidget could have stolen focus
                                    // during mouse down
                                    dvui.focusWidget(wd.id, null, e.num);
                                    self.moveCursor(cel.col, cel.row);
                                    self.cell_dir.* = .mouse;
                                    dvui.refresh(null, @src(), wd.id);
                                }
                            }
                        }
                    }
                },
                .key => |ke| {
                    if (ke.action == .down or ke.action == .repeat) {
                        if (ke.matchBind("char_up")) {
                            e.handle(@src(), self.data());
                            self.moveCursor(self.cursor.col, self.cursor.row -| 1);
                            self.cell_dir.* = .up;
                            dvui.focusWidget(self.data().id, null, e.num);
                            dvui.refresh(null, @src(), self.data().id);
                            continue;
                        }
                        if (ke.matchBind("char_down")) {
                            e.handle(@src(), self.data());
                            self.moveCursor(self.cursor.col, self.cursor.row + 1);
                            self.cell_dir.* = .down;
                            dvui.focusWidget(self.data().id, null, e.num);
                            dvui.refresh(null, @src(), self.data().id);
                            continue;
                        }
                        if (ke.matchBind("char_left")) {
                            e.handle(@src(), self.data());
                            self.moveCursor(self.cursor.col -| 1, self.cursor.row);
                            self.cell_dir.* = .left;
                            dvui.focusWidget(self.data().id, null, e.num);
                            dvui.refresh(null, @src(), self.data().id);
                            continue;
                        }
                        if (ke.matchBind("char_right")) {
                            e.handle(@src(), self.data());
                            self.moveCursor(self.cursor.col + 1, self.cursor.row);
                            self.cell_dir.* = .right;
                            dvui.focusWidget(self.data().id, null, e.num);
                            dvui.refresh(null, @src(), self.data().id);
                            continue;
                        }
                        if (ke.matchBind("text_start")) {
                            e.handle(@src(), self.data());
                            self.moveCursor(0, 0);
                            // force scroll in case user is using rowsVisible, we only scroll to cursor if we run that cell
                            self.bscroll.?.si.scrollToFraction(.vertical, 0.0);
                            dvui.focusWidget(self.data().id, null, e.num);
                            dvui.refresh(null, @src(), self.data().id);
                            continue;
                        }
                        if (ke.matchBind("text_end")) {
                            e.handle(@src(), self.data());
                            self.moveCursor(self.cols -| 1, self.rows -| 1);
                            // force scroll in case user is using rowsVisible, we only scroll to cursor if we run that cell
                            self.bscroll.?.si.scrollToFraction(.vertical, 1.0);
                            dvui.focusWidget(self.data().id, null, e.num);
                            dvui.refresh(null, @src(), self.data().id);
                            continue;
                        }
                        if (ke.matchBind("line_start")) {
                            e.handle(@src(), self.data());
                            self.moveCursor(0, self.cursor.row);
                            self.cell_dir.* = .left;
                            dvui.focusWidget(self.data().id, null, e.num);
                            dvui.refresh(null, @src(), self.data().id);
                            continue;
                        }
                        if (ke.matchBind("line_end")) {
                            e.handle(@src(), self.data());
                            self.moveCursor(self.cols -| 1, self.cursor.row);
                            self.cell_dir.* = .right;
                            dvui.focusWidget(self.data().id, null, e.num);
                            dvui.refresh(null, @src(), self.data().id);
                            continue;
                        }
                        if (ke.code == .tab) {
                            if (self.moveCursorTab(ke.mod.shift())) {
                                e.handle(@src(), self.data());
                                dvui.focusWidget(self.data().id, null, e.num);
                                dvui.refresh(null, @src(), self.data().id);
                            } else {
                                // let dvui move focus outside the grid
                                //
                                // focus the grid in case we were focused on a
                                // widget inside the grid without a tab index
                                // so the focus moves predictably (otherwise
                                // dvui assumes focus was lost and restarts
                                // from the mouse position)
                                dvui.focusWidget(self.data().id, null, e.num);
                                self.focus_in_grid.* = false;
                            }
                            continue;
                        }
                    }
                },
                else => {},
            }

            if (!e.handled) {
                self.bscroll.?.processEventAfter(e);
            }
        }
    }

    var tw: f32 = 0;
    for (self.col_widths) |w| tw += w;
    // rowOffsetInternal: no need to cache at this point
    const s: dvui.Size = .{ .w = tw, .h = self.rowOffsetInternal(self.rows, false) };
    self.bscroll.?.minSizeForChild(s);
    self.bscroll.?.deinit();

    self.scroll.deinit();

    // sync header and main scroll info
    if (self.csi.viewport.x != self.frame_viewport.x) self.msi.viewport.x = self.csi.viewport.x;
    if (self.msi.viewport.x != self.frame_viewport.x) self.csi.viewport.x = self.msi.viewport.x;

    dvui.dataSet(null, self.data().id, "_cols", @as(usize, @intCast(self.max_seen_col + 1)));
    dvui.dataSet(null, self.data().id, "_rows", @as(usize, @intCast(self.max_seen_row + 1)));
    if (!self.layout_only) {
        if (self.data().accesskit_node()) |ak_node| {
            dvui.AccessKit.nodeSetRowCount(ak_node, self.rows);
            dvui.AccessKit.nodeSetColumnCount(ak_node, self.cols);
        }
    }

    if (self.auto_size) |which| {
        var auto_size_next_frame = false;

        if (which == .cols or which == .both) {
            for (self.col_widths_auto.items, 0..) |w, col| {
                if (col >= self.col_widths.len or w != self.col_widths[col]) {
                    //std.debug.print("col {d} prev {d} new {d}\n", .{ col, if (col >= self.col_widths.len) -1 else self.col_widths[col], w });
                    auto_size_next_frame = true;
                }
            }

            dvui.dataSetSlice(null, self.data().id, "_col_widths", self.col_widths_auto.items);
        }

        if (which == .rows or which == .both) {
            // set default to most common row height
            var heights: std.AutoHashMapUnmanaged(u32, u32) = .empty;

            for (self.row_heights_auto.items) |rh| {
                if (rh.height != self.rowHeight(rh.row)) {
                    //std.debug.print("row {d} prev {d} new {d}\n", .{ rh.row, self.rowHeight(rh.row), rh.height });
                    auto_size_next_frame = true;
                }

                const gop = heights.getOrPut(dvui.currentWindow().arena(), @bitCast(rh.height)) catch null;
                if (gop) |gp| {
                    if (gp.found_existing) {
                        gp.value_ptr.* += 1;
                    } else {
                        gp.value_ptr.* = 0;
                    }
                }
            }

            var most_h: ?f32 = null;
            var most_c: u32 = 0;
            var it = heights.iterator();
            while (it.next()) |kv| {
                if (kv.value_ptr.* > most_c) {
                    most_c = kv.value_ptr.*;
                    most_h = @bitCast(kv.key_ptr.*);
                }
            }

            if (most_h) |h| {
                if (most_c > 1) {
                    self.row_height_default.* = h;
                    //std.debug.print("setting row height default to {d}\n", .{h});
                }
            }

            // merge existing row heights into ones we saw this frame
            for (self.row_heights) |rh| {
                const pp = std.sort.partitionPoint(RowHeight, self.row_heights_auto.items, rh.row, RowHeight.lower);
                if (pp == self.row_heights_auto.items.len or self.row_heights_auto.items[pp].row > rh.row) {
                    self.row_heights_auto.insert(dvui.currentWindow().arena(), pp, rh) catch {};
                }
            }
            dvui.dataSetSlice(null, self.data().id, "_row_heights", self.row_heights_auto.items);
            self.col_header_height.* = self.col_header_height_auto;
        }

        if (auto_size_next_frame) {
            //std.debug.print("auto sizing next frame\n", .{});
            dvui.dataSet(null, self.data().id, "_auto_size", which);
            dvui.refresh(null, @src(), self.data().id);
        }
    }

    if (self.auto_size == null or self.auto_size.? == .rows) {
        if (self.col_resize) |col| {
            // We are not autosizing columns, and the user is manually resizing col
            const factor = 1 + self.col_expand;
            var resize_expanded: f32 = 0;

            if (self.col_resize_amount < 0) {
                // shrinking this column (and possibly columns to the left)
                var resize = self.col_resize_amount;
                var col_left = col;
                while (true) : (col_left -= 1) {
                    if (col_left < self.col_resizable.len and !self.col_resizable[col_left]) {
                        if (col_left == 0) break else continue;
                    }

                    const weight = self.colWeight(col_left) > 0;
                    var amt = resize;
                    if (weight) amt /= factor;
                    amt = @max(amt, COL_MIN_WIDTH - self.col_widths[col_left]);
                    self.col_widths[col_left] += amt;
                    if (weight) amt *= factor;
                    resize -= amt;

                    if (!self.shrink and self.colExpanded(col_left)) resize_expanded += amt;

                    if (col_left == 0 or resize > -0.01) break;
                }
            } else {
                // expanding this column
                const col_weight = self.colWeight(col) > 0;
                self.col_widths[col] += if (col_weight) self.col_resize_amount / factor else self.col_resize_amount;
                if (!self.shrink and self.colExpanded(col)) resize_expanded += self.col_resize_amount;
            }

            if (resize_expanded != 0) blk: {
                // need to give resize_expanded space to other expanded cols
                var col_right = (col + 1) % self.cols;
                while (col_right != col) : (col_right = (col_right + 1) % self.cols) {
                    if (self.colExpanded(col_right)) {
                        const old = self.col_widths[col_right];
                        self.col_widths[col_right] = @max(COL_MIN_WIDTH, self.col_widths[col_right] - resize_expanded / factor);
                        resize_expanded -= (old - self.col_widths[col_right]) * factor;
                        if (@abs(resize_expanded) < 0.01) break :blk;
                    }
                }

                // couldn't find enough expanded ones, distribute weighted by column size
                var total: f32 = 0;
                for (self.col_widths, 0..) |cw, i| {
                    if (i >= self.col_resizable.len or !self.col_resizable[i]) continue;
                    total += cw;
                }

                col_right = (col + 1) % self.cols;
                while (col_right != col) : (col_right = (col_right + 1) % self.cols) {
                    if (col_right < self.col_resizable.len and !self.col_resizable[col_right]) continue;
                    const old = self.col_widths[col_right];
                    const r = resize_expanded * old / total;
                    self.col_widths[col_right] = @max(COL_MIN_WIDTH, self.col_widths[col_right] - r);
                    resize_expanded -= (old - self.col_widths[col_right]);
                    if (@abs(resize_expanded) < 0.01) break :blk;
                }
            }

            dvui.refresh(null, @src(), self.data().id);
        }

        if (self.max_seen_col >= self.cols) {
            // if we saw any new columns, use the auto size for them
            for (self.col_widths, 0..) |w, i| {
                self.col_widths_auto.items[i] = w;
            }
            dvui.dataSetSlice(null, self.data().id, "_col_widths", self.col_widths_auto.items);
        } else {
            dvui.dataSetSlice(null, self.data().id, "_col_widths", self.col_widths);
        }
    }

    if (self.auto_size == null or self.auto_size.? == .cols) {
        dvui.dataSetSlice(null, self.data().id, "_row_heights", self.row_heights);
    }

    dvui.dataSetSlice(null, self.data().id, "_col_expands", self.col_expands_new);

    dvui.dataSet(null, self.data().id, "_cursor", self.cursor);
    dvui.dataSet(null, self.data().id, "_scroll_to_cursor", self.scroll_to_cursor);

    dvui.dataSet(null, self.data().id, "_sort_dir", self.sort_dir);
    dvui.dataSet(null, self.data().id, "_sort_col", self.sort_col);

    dvui.dataSet(null, self.data().id, "_csi", self.csi);

    self.data().minSizeSetAndRefresh();
    self.data().minSizeReportToParent();
    dvui.parentReset(self.data().id, self.data().parent);
}
