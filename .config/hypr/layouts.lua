-- Layouts and the per-workspace Super+Space cycle, in the order of the awesome layout list.

hl.config({
    master = {
        mfact      = 0.5,      -- awesome default master width factor
        new_status = "master", -- a new window becomes master, as in awesome
        -- centerwork: centre the master as soon as one other window exists
        slave_count_for_center_master = 1,
    },
})

-- awesome "termfair" (lain): equal columns, rows added when needed. Adapted from the official
-- example/layouts/grid.lua with a fixed column count, changed by the "colsinc"/"colsdec" messages.
local termfair = { cols = 3 }

hl.layout.register("termfair", {
    recalculate = function(ctx)
        for i, target in ipairs(ctx.targets) do
            target:place(ctx:grid_cell(i, termfair.cols))
        end
    end,

    layout_msg = function(ctx, msg)
        if msg == "colsinc" then
            termfair.cols = termfair.cols + 1
        elseif msg == "colsdec" then
            termfair.cols = math.max(1, termfair.cols - 1)
        else
            return false -- unknown message: reported as rejected
        end
    end,
})

local cycle = {
    { layout = "master",       layout_opts = { orientation = "left" } },   -- tile
    { layout = "lua:termfair" },                                         -- termfair
    { layout = "master",       layout_opts = { orientation = "center" } }, -- centerwork
    { layout = "monocle" },                                              -- max
    { layout = "master",       layout_opts = { orientation = "right" } },  -- tile.left
}
local current = {} -- workspace id -> position in cycle

-- A rule for the same workspace replaces the previous one; Hyprland re-matches the layout and
-- re-reads layout_opts.orientation (MasterAlgorithm::defaultOrientation) at once.
local function step(delta)
    local ws = hl.get_active_workspace()
    if not ws or not ws.id then
        return -- named and special workspaces have no numeric id
    end
    local i = ((current[ws.id] or 1) - 1 + delta) % #cycle + 1
    current[ws.id] = i
    hl.workspace_rule({ workspace = tostring(ws.id), layout = cycle[i].layout, layout_opts = cycle[i].layout_opts })
end

return { step = step }
