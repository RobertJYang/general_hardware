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

local MSmartNICDetection = {}

---@class MSmartNICDetection.UartPresence
---@field UartPresence integer
local TUartPresence = {}
TUartPresence.__index = TUartPresence
TUartPresence.group = {}

local function TUartPresence_from_obj(obj)
    return setmetatable(obj, TUartPresence)
end

function TUartPresence.new(UartPresence)
    return TUartPresence_from_obj({UartPresence = UartPresence or 0})
end
---@param obj MSmartNICDetection.UartPresence
function TUartPresence:init_from_obj(obj)
    self.UartPresence = obj.UartPresence or 0
end

function TUartPresence:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TUartPresence.group)
end

TUartPresence.from_obj = TUartPresence_from_obj

TUartPresence.proto_property = {'UartPresence'}

TUartPresence.default = {0}

TUartPresence.struct = {{name = 'UartPresence', is_array = false, struct = nil}}

function TUartPresence:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'UartPresence', self.UartPresence, 'uint8', false, errs, need_convert)

    TUartPresence:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TUartPresence.proto_property, errs, need_convert)
    return self
end

function TUartPresence:unpack(_)
    return self.UartPresence
end

MSmartNICDetection.UartPresence = TUartPresence

return MSmartNICDetection
