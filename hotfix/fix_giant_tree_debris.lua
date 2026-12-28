-- UM 6.2.1 在创建延迟任务时立即执行 SpawnDebris。只替换砍倒时的调度，
-- 保留原掉落表、生成函数和砍伐完成回调，普通砍击不受影响。
local G = GLOBAL
local HF = G.UMHOTFIX
local key = "giant_tree_debris"
local applied = false

local function PatchTree()
    local setup = HF.descend(HF.prefab_fn("um_giant_tree"), "SetupWorkable")
    local finish = HF.descend(setup, "on_chopped_down")
    local original = HF.descend(finish, "BringTheForestDown")
    local spawn = HF.descend(original, "SpawnDebris")
    local loot = HF.descend(original, "felloots")
    if G.type(spawn) ~= "function" or G.type(loot) ~= "table" then
        HF.report(key, false, "未找到巨树掉落函数或掉落表")
        return
    end

    local function DropLater(tree, worker)
        if tree:IsValid() then
            spawn(tree, worker and worker:IsValid() and worker or nil, loot)
        end
    end

    local function DropInStages(tree, worker)
        for i = 1, G.math.random(2, 3) do
            spawn(tree, worker, loot)
            tree:DoTaskInTime(G.math.random(1, 2), DropLater, worker)
            tree:DoTaskInTime(G.math.random(4, 5), DropLater, worker)
        end
    end

    applied = HF.replace_upvalue(finish, "BringTheForestDown", DropInStages)
    HF.report(key, applied)
end

-- 同一 prefab 的实例共享完成回调，再生后也沿用该回调。
AddPrefabPostInit("um_giant_tree", function()
    if not applied and HF.is_master() then
        HF.try(key, PatchTree)
    end
end)
