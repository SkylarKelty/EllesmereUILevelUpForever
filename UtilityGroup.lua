if EUI_CLIENT_BLOCKED then return end
local _, ns = ...
local EUI = EllesmereUI
ns.utilityID = "ForeverUtilityExtensions"

-- Each addon can be installed alone. The first copy collects the enabled
-- modules until login, when EUI can take a single snapshot of the group.
if not ForeverUtilityExtensions_Register then
    local pages, ready = {}, {}
    function ForeverUtilityExtensions_Register(module, callback)
        pages[module.key] = module
        ready[module.key] = callback
    end

    local loader = CreateFrame("Frame")
    loader:RegisterEvent("PLAYER_LOGIN")
    loader:SetScript("OnEvent", function(self)
        self:UnregisterEvent("PLAYER_LOGIN")
        if not EUI.RegisterPlugin then return end
        local modules = {}
        for _, key in ipairs({"Appraiser", "Specs", "Report"}) do
            if pages[key] then modules[#modules+1] = pages[key] end
        end
        if #modules == 0 then return end
        local id = ns.utilityID
        EUI.RegisterPlugin(id, { label="Utility Extensions", modules=modules })
        for key, callback in pairs(ready) do
            callback(EUI.GetPluginModuleKey(id, key))
        end
    end)
end
ns.RegisterUtility = ForeverUtilityExtensions_Register
