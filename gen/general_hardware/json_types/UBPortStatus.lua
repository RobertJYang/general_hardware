-- Copyright (c) 2026 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at:
--          http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.
local validate = require 'mc.validate'
local utils = require 'mc.utils'
local mdb = require 'mc.mdb'

local UBPortStatus = {}

---@class UBPortStatus.CableDetection
---@field CableDetection integer
local TCableDetection = {}
TCableDetection.__index = TCableDetection
TCableDetection.group = {}

local function TCableDetection_from_obj(obj)
    return setmetatable(obj, TCableDetection)
end

function TCableDetection.new(CableDetection)
    return TCableDetection_from_obj({CableDetection = CableDetection})
end
---@param obj UBPortStatus.CableDetection
function TCableDetection:init_from_obj(obj)
    self.CableDetection = obj.CableDetection
end

function TCableDetection:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TCableDetection.group)
end

TCableDetection.from_obj = TCableDetection_from_obj

TCableDetection.proto_property = {'CableDetection'}

TCableDetection.default = {0}

TCableDetection.struct = {{name = 'CableDetection', is_array = false, struct = nil}}

function TCableDetection:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'CableDetection', self.CableDetection, 'uint8', false, errs, need_convert)

    TCableDetection:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TCableDetection.proto_property, errs, need_convert)
    return self
end

function TCableDetection:unpack(_)
    return self.CableDetection
end

UBPortStatus.CableDetection = TCableDetection

UBPortStatus.interface = mdb.register_interface('bmc.kepler.Chassis.UBPort.Status',
    {CableDetection = {'y', {'EMIT_CHANGE'}, false, nil}}, {}, {})

return UBPortStatus
