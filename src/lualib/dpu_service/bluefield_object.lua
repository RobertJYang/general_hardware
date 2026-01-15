-- Copyright (c) 2026 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
--
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.
local log = require 'mc.logging'
local class = require 'mc.class'
local PCIECARD_INTF<const> = 'bmc.kepler.Systems.PCIeDevices.PCIeCard'
local DPUCARD_INTF<const> = 'bmc.kepler.Systems.DPUCard'

local bluefield_obj = class()

function bluefield_obj:start()
    self:listen_and_update_property()
end

function bluefield_obj:stop()
    log:info('delete bluefield DPU, DeviceName: %s', self.pciecard['DeviceName'])
end

local function slotid_changed_cb(obj)
    obj.pciecard['NodeID'] = 'PCIeCard' .. obj.pciecard['SlotID']
end

local function serialnumber_changed_cb(obj)
    obj.pciecard['SerialNumber'] = string.gsub(obj.pciecard['SerialNumber'], '%s+$','')
end

local function partnumber_changed_cb(obj)
    obj.pciecard['PartNumber'] = string.gsub(obj.pciecard['PartNumber'], '%s+$','')
end

local function model_changed_cb(obj)
    obj.dpucard['Model'] = (obj.pciecard['Model'] == '') and obj.dpucard['Model'] or obj.pciecard['Model']
end

local listen_prop_map = {
    SlotID = slotid_changed_cb,
    SerialNumber = serialnumber_changed_cb,
    PartNumber = partnumber_changed_cb,
    Model = model_changed_cb
}

function bluefield_obj.new(object, position)
    return setmetatable({
        obj = object,
        pciecard = object[PCIECARD_INTF],
        dpucard = object[DPUCARD_INTF]
    }, bluefield_obj)
end

function bluefield_obj:listen_and_update_property()
    self.pciecard.property_changed:on(function(name, value)
        log:debug('[DPU] PropertiesChanged on %s', name)
        local cb = listen_prop_map[name]
        if cb then
            cb(self)
        end
    end)
    for _, cb in pairs(listen_prop_map) do
        cb(self)
    end
end

return bluefield_obj
