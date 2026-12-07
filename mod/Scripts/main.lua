--[[
    DGRenameExterminator
    把游戏 UI 里的「灭杀员」等文本替换成你自己想要的词。

    做法：定时扫描场景里所有 UMG TextBlock，读到文本里含 search_text 就改写。
    纯运行期替换，不碰游戏文件、不写 pak。

    为什么不用 hook：SetText 每帧调用极频繁，hook 会明显掉帧；
    定时扫描只处理「文本里含目标词」的那几条，开销小得多。
]]

local MOD_NAME = "DGRenameExterminator"

local function out(msg)
    print("[" .. MOD_NAME .. "] " .. tostring(msg) .. "\n")
end

-- ---------------------------------------------------------------- config

local DEFAULTS = {
    enabled = true,
    search_text = "灭杀员",
    replace_text = "管理员",
    replace_mode = "word",      -- "word" = 只换词；"full" = 整句换成 replace_text
    case_sensitive = false,
    dry_run = true,
    scan_interval_ms = 1500,
    max_text_length = 200,
    debug = true,
}

local cfg = DEFAULTS
do
    local ok, loaded = pcall(require, "config")
    if ok and type(loaded) == "table" then
        local merged = {}
        for k, v in pairs(DEFAULTS) do merged[k] = v end
        for k, v in pairs(loaded) do merged[k] = v end
        cfg = merged
    else
        local ok2, loaded2 = pcall(dofile, "Mods/" .. MOD_NAME .. "/Scripts/config.lua")
        if ok2 and type(loaded2) == "table" then
            local merged = {}
            for k, v in pairs(DEFAULTS) do merged[k] = v end
            for k, v in pairs(loaded2) do merged[k] = v end
            cfg = merged
        else
            out("config not loaded, using defaults")
        end
    end
end

local function dbg(msg)
    if cfg.debug then out(msg) end
end

-- ---------------------------------------------------------------- helpers

local function validObj(o)
    if not o then return false end
    local ok, v = pcall(function() return o:IsValid() end)
    return ok and v == true
end

local ktlCache = nil
local function getKTL()
    if ktlCache and validObj(ktlCache) then return ktlCache end
    local ok, o = pcall(function()
        return StaticFindObject("/Script/Engine.Default__KismetTextLibrary")
    end)
    if ok and validObj(o) then
        ktlCache = o
        return o
    end
    return nil
end

local function textToString(ft)
    if ft == nil then return nil end
    local ktl = getKTL()
    if ktl then
        local ok, s = pcall(function() return ktl:Conv_TextToString(ft) end)
        if ok and type(s) == "string" then return s end
    end
    local ok2, s2 = pcall(function() return ft:ToString() end)
    if ok2 and type(s2) == "string" then return s2 end
    return nil
end

local function stringToText(s)
    local ktl = getKTL()
    if not ktl then return nil end
    local ok, ft = pcall(function() return ktl:Conv_StringToText(s) end)
    if ok then return ft end
    return nil
end

-- 纯文本替换（不解释 Lua 模式字符，中文安全）
local function plainReplace(s, from, to)
    if from == "" then return s end
    local parts = {}
    local pos = 1
    while true do
        local i, j = string.find(s, from, pos, true)
        if not i then break end
        parts[#parts + 1] = string.sub(s, pos, i - 1)
        parts[#parts + 1] = to
        pos = j + 1
    end
    parts[#parts + 1] = string.sub(s, pos)
    return table.concat(parts)
end

local function contains(hay, needle)
    if type(hay) ~= "string" or type(needle) ~= "string" then return false end
    if needle == "" then return false end
    if cfg.case_sensitive then
        return string.find(hay, needle, 1, true) ~= nil
    end
    return string.find(string.lower(hay), string.lower(needle), 1, true) ~= nil
end

-- ---------------------------------------------------------------- scan

local seen = {}              -- 原始文本 -> true（MATCH 只报一次）
local replacedCount = 0
local lastReported = -1

local function tryReadText(tb)
    local ok, t = pcall(function() return tb:GetText() end)
    if ok and t ~= nil then
        local s = textToString(t)
        if s and s ~= "" then return s end
    end
    local ok2, t2 = pcall(function() return tb.Text end)
    if ok2 and t2 ~= nil then
        local s2 = textToString(t2)
        if s2 and s2 ~= "" then return s2 end
    end
    return nil
end

local function buildNewText(orig)
    if cfg.replace_mode == "full" then
        return cfg.replace_text
    end
    return plainReplace(orig, cfg.search_text, cfg.replace_text)
end

local function scanOnce()
    local ok, blocks = pcall(function() return FindAllOf("TextBlock") end)
    if not ok or type(blocks) ~= "table" then
        dbg("FindAllOf(TextBlock) failed")
        return
    end

    local nBlocks = #blocks
    local nReadable = 0

    for i = 1, nBlocks do
        local tb = blocks[i]
        if validObj(tb) then
            local s = tryReadText(tb)
            if s then
                nReadable = nReadable + 1
                if #s <= cfg.max_text_length and contains(s, cfg.search_text) then
                    if not seen[s] then
                        seen[s] = true
                        out("MATCH: " .. s)
                    end

                    local newText = buildNewText(s)
                    if newText ~= s then
                        if cfg.dry_run then
                            dbg("DRYRUN [" .. i .. "]: " .. s .. "  =>  " .. newText)
                        else
                            local ft = stringToText(newText)
                            if ft then
                                local okA = pcall(function() tb:SetText(ft) end)
                                if not okA then
                                    pcall(function() tb.Text = ft end)
                                end
                                replacedCount = replacedCount + 1
                                if cfg.debug then
                                    out("RENAMED [" .. i .. "]: " .. s .. "  =>  " .. newText)
                                end
                            else
                                out("stringToText failed for: " .. newText)
                            end
                        end
                    end
                end
            end
        end
    end

    if replacedCount ~= lastReported then
        lastReported = replacedCount
        out(string.format("scan: blocks=%d readable=%d total_replaced=%d", nBlocks, nReadable, replacedCount))
    end
end

-- ---------------------------------------------------------------- boot

out(string.format("loaded. '%s' -> '%s' mode=%s dry_run=%s interval=%dms",
    cfg.search_text, cfg.replace_text, cfg.replace_mode,
    tostring(cfg.dry_run), cfg.scan_interval_ms))

if cfg.search_text == cfg.replace_text then
    out("WARN: search_text == replace_text, nothing will change")
end

if not cfg.enabled then
    out("disabled in config, idle")
    return
end

LoopAsync(cfg.scan_interval_ms, function()
    if cfg.enabled then
        local ok, err = pcall(scanOnce)
        if not ok then
            out("scan error: " .. tostring(err))
        end
    end
    return false
end)
