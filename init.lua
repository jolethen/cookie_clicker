local cookie_clicker = {}

-- Define Upgrades: { id, name, cost, cps (cookies per sec) }
local UPGRADES = {
    { id = "cursor",   name = "Auto-Clicker", cost = 15,      cps = 0.5 },
    { id = "grandma",  name = "Grandma",      cost = 100,     cps = 4.0 },
    { id = "farm",     name = "Cookie Farm",  cost = 1100,    cps = 32.0 },
    { id = "mine",     name = "Cookie Mine",  cost = 12000,   cps = 260.0 },
    { id = "factory",  name = "Factory",      cost = 130000,  cps = 1400.0 },
}

-- Store HUD element IDs per player
local player_huds = {}

--------------------------------------------------------------------------------
-- DATA HELPERS
--------------------------------------------------------------------------------
local function get_cookies(player)
    return player:get_meta():get_float("cookies") or 0.0
end

local function add_cookies(player, amount)
    local meta = player:get_meta()
    local current = get_cookies(player)
    meta:set_float("cookies", current + amount)
end

local function get_upgrade_count(player, upgrade_id)
    return player:get_meta():get_int("upg_" .. upgrade_id) or 0
end

-- Calculates total Cookies Per Second (CPS) based on owned upgrades
local function calculate_cps(player)
    local total_cps = 0.0
    for _, upg in ipairs(UPGRADES) do
        local count = get_upgrade_count(player, upg.id)
        total_cps = total_cps + (count * upg.cps)
    end
    return total_cps
end

-- Calculates dynamically scaling costs (Base * 1.15 ^ owned)
local function get_upgrade_cost(player, upg)
    local count = get_upgrade_count(player, upg.id)
    return math.floor(upg.cost * (1.15 ^ count))
end

--------------------------------------------------------------------------------
-- HUD SYSTEM (Live On-Screen Counter)
--------------------------------------------------------------------------------
local function update_hud(player)
    local name = player:get_player_name()
    local hud_id = player_huds[name]
    
    local cookies = math.floor(get_cookies(player))
    local cps = calculate_cps(player)
    local text = string.format("Cookies: %d | CPS: %.1f", cookies, cps)

    if hud_id then
        player:hud_change(hud_id, "text", text)
    end
end

minetest.register_on_joinplayer(function(player)
    local name = player:get_player_name()
    local hud_id = player:hud_add({
        hud_elem_type = "text",
        position      = { x = 0.5, y = 0.05 },
        offset        = { x = 0,   y = 0 },
        text          = "Cookies: 0 | CPS: 0.0",
        alignment     = { x = 0,   y = 0 },
        scale         = { x = 100, y = 100 },
        number        = 0xFFD700, -- Gold text color
    })
    player_huds[name] = hud_id
    update_hud(player)

    -- Auto-open menu when player joins
    cookie_clicker.show_ui(player)
end)

minetest.register_on_leaveplayer(function(player)
    player_huds[player:get_player_name()] = nil
end)

--------------------------------------------------------------------------------
-- FORMSPEC (The Cookie Clicker GUI)
--------------------------------------------------------------------------------
function cookie_clicker.show_ui(player)
    local name = player:get_player_name()
    local cookies = math.floor(get_cookies(player))
    local cps = calculate_cps(player)

    local formspec = {
        "size[9,8.5]",
        "label[2.8,0.3;=== COOKIE CLICKER ===]",
        string.format("label[0.5,0.9;Cookies: %d]", cookies),
        string.format("label[0.5,1.3;Cookies per sec: %.1f]", cps),
        
        -- Big Cookie Button (Text Cleaned)
        "button[0.5,1.8;3.5,6.0;btn_cookie;\n\n[ COOKIE ]\n\nCLICK ME!\n(+1 Cookie)]",
        "label[4.2,1.8;--- BAKERY STORE ---]"
    }

    -- Build Upgrade Buttons Dynamically
    local y_pos = 2.2
    for i, upg in ipairs(UPGRADES) do
        local count = get_upgrade_count(player, upg.id)
        local cost = get_upgrade_cost(player, upg)
        
        local btn_label = string.format("%s (%d) - Cost: %d [+%.1f/s]", upg.name, count, cost, upg.cps)
        table.insert(formspec, string.format("button[4.2,%.1f;4.5,0.8;btn_buy_%s;%s]", y_pos, upg.id, btn_label))
        
        y_pos = y_pos + 1.0
    end

    minetest.show_formspec(name, "cookie_clicker:main", table.concat(formspec))
end

-- Open menu with /cookie command
minetest.register_chatcommand("cookie", {
    description = "Open the Cookie Clicker menu",
    func = function(name)
        local player = minetest.get_player_by_name(name)
        if player then cookie_clicker.show_ui(player) end
    end
})

--------------------------------------------------------------------------------
-- BUTTON CLICK HANDLER
--------------------------------------------------------------------------------
minetest.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= "cookie_clicker:main" then return end

    -- 1. Main Cookie Click
    if fields.btn_cookie then
        add_cookies(player, 1.0)
        update_hud(player)
        cookie_clicker.show_ui(player)
        return
    end

    -- 2. Upgrade Purchases
    for _, upg in ipairs(UPGRADES) do
        if fields["btn_buy_" .. upg.id] then
            local current_cookies = get_cookies(player)
            local cost = get_upgrade_cost(player, upg)

            if current_cookies >= cost then
                add_cookies(player, -cost)
                
                -- Increment count
                local meta = player:get_meta()
                local count = get_upgrade_count(player, upg.id)
                meta:set_int("upg_" .. upg.id, count + 1)
            end
            
            update_hud(player)
            cookie_clicker.show_ui(player)
            return
        end
    end
end)

--------------------------------------------------------------------------------
-- GLOBALSTEP (Passive Income Loop)
--------------------------------------------------------------------------------
local timer = 0
minetest.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer >= 1.0 then -- Runs once per second
        timer = 0
        for _, player in ipairs(minetest.get_connected_players()) do
            local cps = calculate_cps(player)
            if cps > 0 then
                add_cookies(player, cps)
                update_hud(player)
            end
        end
    end
end)
