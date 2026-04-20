-- ============================================================================
-- main.lua  ·  羊了个羊 · 入口（薄层调度器）
-- 只负责事件路由，业务逻辑全部委托给 Board / Renderer
-- ============================================================================

require "LuaScripts/Utilities/Sample"

local Board    = require "yang.Board"
local Renderer = require "yang.Renderer"

---@type userdata
local vg_
local LW_, LH_, DPR_

-- ── 渲染 ─────────────────────────────────────────────────────────────────────

function HandleRender(eventType, eventData)
    Renderer.render(vg_, LW_, LH_, DPR_)
end

-- ── 逻辑更新 ─────────────────────────────────────────────────────────────────

function HandleUpdate(eventType, eventData)
    Board.update(eventData["TimeStep"]:GetFloat())
end

-- ── 鼠标输入 ─────────────────────────────────────────────────────────────────

function HandleMouseDown(eventType, eventData)
    if eventData["Button"]:GetInt() ~= MOUSEB_LEFT then return end
    local mx = eventData["X"]:GetInt() / DPR_
    local my = eventData["Y"]:GetInt() / DPR_

    if Board.state == "menu" then
        for _, btn in ipairs(Renderer.menuBtns) do
            if mx >= btn.x and mx <= btn.x + btn.w and
               my >= btn.y and my <= btn.y + btn.h then
                Board.newGame(btn.lvl); break
            end
        end
        return
    end
    if Board.state == "win" or Board.state == "lose" then Board.state = "menu"; return end

    -- 动画期间封锁所有游戏点击
    if Board.shuffleAnim or Board.undoAnim or #Board.moveAnims > 0 then return end

    -- 检测移出按钮点击
    local mob = Renderer.moveOutBtn
    if mob and mx >= mob.x and mx <= mob.x + mob.w and my >= mob.y and my <= mob.y + mob.h then
        Board.moveOutCards(); return
    end

    -- 检测撤回按钮点击
    local ub = Renderer.undoBtn
    if ub and mx >= ub.x and mx <= ub.x + ub.w and my >= ub.y and my <= ub.y + ub.h then
        Board.undoCard(); return
    end

    -- 检测打乱按钮点击
    local sb = Renderer.shuffleBtn
    if sb and mx >= sb.x and mx <= sb.x + sb.w and my >= sb.y and my <= sb.y + sb.h then
        Board.shuffleCards(); return
    end

    -- 检测暂存区顶牌点击（飞回槽位）
    for colIdx = 1, 3 do
        local col = Board.overflowCols[colIdx]
        if #col > 0 then
            local cx = Board.overflowColX(colIdx)
            local cy = Board.overflowCardY(#col)
            if mx >= cx and mx <= cx + Board.SLOT_CW and
               my >= cy and my <= cy + Board.SLOT_CH then
                Board.clickOverflowCard(colIdx)
                return
            end
        end
    end

    local card = Board.hitA(mx, my) or Board.hitB(mx, my)
    if card then Board.onCardClick(card) end
end

-- ── 键盘输入 ─────────────────────────────────────────────────────────────────

function HandleKeyDown(eventType, eventData)
    local key = eventData["Key"]:GetInt()
    if key == KEY_ESCAPE then
        Board.state = "menu"
    elseif key == KEY_R then
        if Board.state == "playing" or Board.state == "lose" then
            Board.newGame(Board.curLvl)
        end
    end
end

-- ── 入口 ─────────────────────────────────────────────────────────────────────

function Start()
    local g = GetGraphics()
    DPR_ = g:GetDPR()
    LW_  = g:GetWidth()  / DPR_
    LH_  = g:GetHeight() / DPR_

    Board.setScreen(LW_, LH_)
    Board.init()

    math.randomseed(os.time())
    SampleStart()
    SampleInitMouseMode(MM_FREE)

    vg_ = nvgCreate(1)
    Renderer.init(vg_)

    SubscribeToEvent(vg_, "NanoVGRender", "HandleRender")
    SubscribeToEvent("Update",            "HandleUpdate")
    SubscribeToEvent("MouseButtonDown",   "HandleMouseDown")
    SubscribeToEvent("KeyDown",           "HandleKeyDown")

    print(string.format("[羊了个羊] 启动  LW=%.0f LH=%.0f DPR=%.1f", LW_, LH_, DPR_))
end

function Stop()
    if vg_ then Renderer.destroy(vg_); vg_ = nil end
end
