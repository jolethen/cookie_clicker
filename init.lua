local cookie_clicker = {}

--------------------------------------------------------------------------------
-- UPGRADES & BUILDINGS DATABASE (Classic Cookie Clicker Roster)
--------------------------------------------------------------------------------
local BUILDINGS = {
    { id = "cursor",        name = "Auto-Clicker",     cost = 15,          cps = 0.1 },
    { id = "grandma",       name = "Grandma",          cost = 100,         cps = 1.0 },
    { id = "farm",          name = "Cookie Farm",      cost = 1100,        cps = 8.0 },
    { id = "mine",          name = "Cookie Mine",      cost = 12000,       cps = 47.0 },
    { id = "factory",       name = "Factory",          cost = 130000,      cps = 260.0 },
    { id = "bank",          name = "Bank",             cost = 1400000,     cps = 1400.0 },
    { id = "temple",        name = "Temple",           cost = 20000000,    cps = 7800.0 },
    { id = "wizard_tower",  name = "Wizard Tower",     cost = 330000000,   cps = 44000.0 },
    { id = "shipment",      name = "Shipment",         cost = 5100000000,  cps = 260000.0 },
    { id = "alchemy_lab",   name = "Alchemy Lab",      cost = 75000000000, cps = 1600000.0 },
    { id = "portal",        name = "Portal",           cost = 1000000000000, cps = 10000000.0 },
    { id = "time_machine",  name = "Time Machine",     cost = 14000000000000, cps = 65000000.0 },
    { id = "antimatter",    name = "Antimatter Cond.", cost = 170000000000000, cps = 430000000.0 },
    { id = "prism",         name = "Prism",            cost = 2100000000000000, cps = 2900000000.0 },
    { id = "chancemaker",   name = "Chancemaker",      cost = 26000000000000000, cps = 21000000000.0 },
    { id = "fractal",       name = "Fractal Engine",   cost = 310000000000000000, cps = 150000000000.0 },
    { id = "javascript",    name = "JS Console",       cost = 7100000000000000000, cps = 1100000000000.0 },
    { id = "idleverse",     name = "Idleverse",        cost = 120000000000000000000, cps = 8300000000000.0 },
    { id = "cortex",        name = "Cortex Baker",     cost = 1900000000000000000000, cps = 64000000000000.0 },
    { id = "you",           name = "You",              cost = 54000000000000000000000, cps = 510000000000000.0 },
}

-- Click power upgrades
local CLICK_UPGRADES = {
    { id = "click_2x", name = "Reinforced Index", cost = 100, multiplier = 2 },
    { id = "click_5x", name = "Carpal Tunnel Cure", cost = 500, multiplier = 5 },
    { id = "click_10x", name = "Ambidextrous", cost = 10000, multiplier = 10 },
}

local player_huds = {}

--------------------------------------------------------------------------------
-- HELPER FUNCTIONS FOR BIG NUMBER FORMATTING & DATA
--------------------------------------------------------------------------------
local function format_num(val)
    if val >= 1e18 then return string.format("%.2fe", val)
    elseif val >= 1e15 then return string.format("%.2f Quad", val / 1e15)
    elseif val >= 1e12 then return string.format("%.2f Tril", val / 1e12)
    elseif val >= 1e9 then return string.format("%.2f Bil", val / 1e9)
    elseif val >= 1e6 then return string.format("%.2f Mil", val / 1e6)
    elseif val >= 1e3 then return string.format("%.1fK", val / 1e3)
    else return string.format("%d", math.floor(val)) end
end

local function get_cookies(player)
    return player:get_meta():get_float("cookies") or 0.0
end

local function add_cookies(player, amount)
    local meta = player:get_meta()
    meta:set_float("cookies", get_cookies(player) + amount)
end

local function get_building_count(player, b_id)
    return player:get_meta():get_int("bld_" .. b_id) or 0
end

local function get_building_cost(player, bld)
    local count = get_building_count(player, bld.id)
    return math.floor(bld.cost * (1.15 ^ count))
end

local function get_click_power(player)
    local base = 1.0
    local meta = player:get_meta()
    for _, upg in ipairs(CLICK_UPGRADES) do
        if meta:get_int("upg_" .. upg.id) == 1 then
            base = base * upg.multiplier
        end
    end
    return base
end

local function calculate_cps(player)
    local total_cps = 0.0
    for _, bld in ipairs(BUILDINGS) do
        local count = get_building_count(player, bld.id)
        total_cps = total_cps + (count * bld.cps)
    end
    return total_cps
end

--------------------------------------------------------------------------------
-- HUD OVERLAY (Resized & Positioned Cleanly at Top-Left)
--------------------------------------------------------------------------------
local function update_hud(player)
    local name = player:get_player_name()
    local hud_id = player_huds[name]
    
    local cookies = get_cookies(player)
    local cps = calculate_cps(player)
    local text = string.format("Cookies: %s  |  CPS: %s  |  Click: +%s", 
        format_num(cookies), format_num(cps), format_num(get_click_power(player)))

    if hud_id then
        player:hud_change(hud_id, "text", text)
    end
end

--------------------------------------------------------------------------------
-- AUTO-CLICKING NPC ENTITY
--------------------------------------------------------------------------------
minetest.register_entity("cookie_clicker:cookie_npc", {
    hp_max = 100,
    physical = false,
    collisionbox = {-0.3, 0, -0.3, 0.3, 1.7, 0.3},
    visual = "upright_sprite",
    textures = {"cookie.png"},
    nametag = "Auto-Clicker NPC",
    nametag_color = "#FFD700",
    timer = 0,
    
    on_step = function(self, dtime)
        self.timer = self.timer + dtime
        if self.timer >= 0.5 then -- Auto clicks twice per second
            self.timer = 0
            for _, player in ipairs(minetest.get_connected_players()) do
                add_cookies(player, get_click_power(player))
                update_hud(player)
            end
        end
    end,
})

-- Chat command to spawn the Auto-Clicking NPC in the 3D world
minetest.register_chatcommand("spawn_cookie_npc", {
    description = "Spawn an auto-clicking Cookie NPC at your position",
    func = function(name)
        local player = minetest.get_player_by_name(name)
        if player then
            local pos = player:get_pos()
            minetest.add_entity(pos, "cookie_clicker:cookie_npc")
            minetest.chat_send_player(name, "Auto-Clicker NPC spawned!")
        end
    end
})

minetest.register_on_joinplayer(function(player)
    local name = player:get_player_name()
    local hud_id = player:hud_add({
        hud_elem_type = "text",
        position      = { x = 0.02, y = 0.02 }, -- Clean top-left overlay
        offset        = { x = 0, y = 0 },
        text          = "Cookies: 0 | CPS: 0.0",
        alignment     = { x = 1, y = 1 },
        scale         = { x = 120, y = 120 },
        number        = 0xFFD700,
    })
    player_huds[name] = hud_id
    update_hud(player)

    cookie_clicker.show_ui(player)
end)

minetest.register_on_leaveplayer(function(player)
    player_huds[player:get_player_name()] = nil
end)

--------------------------------------------------------------------------------
-- FULLSCREEN SCROLLABLE FORMSPEC (Modern Spec v4)
--------------------------------------------------------------------------------
function cookie_clicker.show_ui(player)
    local name = player:get_player_name()
    local cookies = get_cookies(player)
    local cps = calculate_cps(player)
    local click_pow = get_click_power(player)
    local meta = player:get_meta()

    local fs = {
        "formspec_version[4]",
        "size[16,10]",
        "no_prepend[]",
        "bgcolor[#151008;true]", -- Dark bakery theme

        -- TOP HEADER PANEL
        "style_type[label;font_size=20]",
        "label[0.8,0.6;=== BAKERY DASHBOARD ===]",
        "style_type[label;font_size=16]",
        string.format("label[0.8,1.3;Cookies: %s]", format_num(cookies)),
        string.format("label[0.8,1.8;Per Second (CPS): %s]", format_num(cps)),
        string.format("label[0.8,2.3;Click Power: +%s]", format_num(click_pow)),

        -- GIANT MAIN COOKIE BUTTON WITH TEXTURE (Left Side)
        string.format("image_button[0.8,3.2;6.0,6.0;cookie.png;btn_cookie;]"),

        -- RIGHT SIDE STORE PANEL (Scrollable Area)
        "label[7.5,0.6;=== BAKERY STORE & UPGRADES ===]",
        
        -- Start Scroll Container for Mobile/Ease of Use
        "scroll_container[7.5,1.2;8.0,8.2;store_scrollbar;vertical;0.1]",
        "style_type[button;font_size=13]"
    }

    local y_pos = 0.2

    -- 1. Render Click Multiplier Upgrades
    for _, upg in ipairs(CLICK_UPGRADES) do
        local bought = meta:get_int("upg_" .. upg.id) == 1
        if not bought then
            local label = string.format("[UPGRADE] %s (Cost: %s) -> %dx Click", 
                upg.name, format_num(upg.cost), upg.multiplier)
            table.insert(fs, string.format("button[0.0,%.1f;7.5,0.9;btn_upg_%s;%s]", y_pos, upg.id, label))
            y_pos = y_pos + 1.0
        end
    end

    -- 2. Render Buildings List
    for _, bld in ipairs(BUILDINGS) do
        local count = get_building_count(player, bld.id)
        local cost = get_building_cost(player, bld)
        
        local btn_label = string.format("%s (%d) - Cost: %s [+%s/s]", 
            bld.name, count, format_num(cost), format_num(bld.cps))
        
        table.insert(fs, string.format("button[0.0,%.1f;7.5,0.9;btn_buy_%s;%s]", y_pos, bld.id, btn_label))
        y_pos = y_pos + 1.0
    end

    table.insert(fs, "scroll_container_end[]")
    
    -- Explicit Scrollbar Widget attached to container
    table.insert(fs, string.format("scrollbar[15.4,1.2;0.4,8.2;vertical;store_scrollbar;0]"))

    minetest.show_formspec(name, "cookie_clicker:main", table.concat(fs))
end

-- Command trigger
minetest.register_chatcommand("cookie", {
    description = "Open the Cookie Clicker menu",
    func = function(name)
        local player = minetest.get_player_by_name(name)
        if player then cookie_clicker.show_ui(player) end
    end
})

--------------------------------------------------------------------------------
-- INTERACTION HANDLER
--------------------------------------------------------------------------------
minetest.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= "cookie_clicker:main" then return end

    -- 1. Click Main Cookie
    if fields.btn_cookie then
        add_cookies(player, get_click_power(player))
        update_hud(player)
        cookie_clicker.show_ui(player)
        return
    end

    -- 2. Buy Click Upgrades
    for _, upg in ipairs(CLICK_UPGRADES) do
        if fields["btn_upg_" .. upg.id] then
            local cookies = get_cookies(player)
            if cookies >= upg.cost then
                add_cookies(player, -upg.cost)
                player:get_meta():set_int("upg_" .. upg.id, 1)
            end
            update_hud(player)
            cookie_clicker.show_ui(player)
            return
        end
    end

    -- 3. Buy Buildings
    for _, bld in ipairs(BUILDINGS) do
        if fields["btn_buy_" .. bld.id] then
            local cookies = get_cookies(player)
            local cost = get_building_cost(player, bld)

            if cookies >= cost then
                add_cookies(player, -cost)
                local meta = player:get_meta()
                local count = get_building_count(player, bld.id)
                meta:set_int("bld_" .. bld.id, count + 1)
            end
            
            update_hud(player)
            cookie_clicker.show_ui(player)
            return
        end
    end
end)

--------------------------------------------------------------------------------
-- GLOBALSTEP (1-Second Passive Tick Loop)
--------------------------------------------------------------------------------
local timer = 0
minetest.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer >= 1.0 then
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
