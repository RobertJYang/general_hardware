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

local MCpldReadSignalReg = {}

---@class MCpldReadSignalReg.RefLogicFirmware
---@field RefLogicFirmware integer[]
local TRefLogicFirmware = {}
TRefLogicFirmware.__index = TRefLogicFirmware
TRefLogicFirmware.group = {}

local function TRefLogicFirmware_from_obj(obj)
    return setmetatable(obj, TRefLogicFirmware)
end

function TRefLogicFirmware.new(RefLogicFirmware)
    return TRefLogicFirmware_from_obj({RefLogicFirmware = RefLogicFirmware})
end
---@param obj MCpldReadSignalReg.RefLogicFirmware
function TRefLogicFirmware:init_from_obj(obj)
    self.RefLogicFirmware = obj.RefLogicFirmware
end

function TRefLogicFirmware:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TRefLogicFirmware.group)
end

TRefLogicFirmware.from_obj = TRefLogicFirmware_from_obj

TRefLogicFirmware.proto_property = {'RefLogicFirmware'}

TRefLogicFirmware.default = {{}}

TRefLogicFirmware.struct = {{name = 'RefLogicFirmware', is_array = true, struct = nil}}

function TRefLogicFirmware:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.OptionalArray(prefix .. 'RefLogicFirmware', self.RefLogicFirmware, 'uint8', false, errs, need_convert)

    TRefLogicFirmware:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TRefLogicFirmware.proto_property, errs, need_convert)
    return self
end

function TRefLogicFirmware:unpack(_)
    return self.RefLogicFirmware
end

MCpldReadSignalReg.RefLogicFirmware = TRefLogicFirmware

---@class MCpldReadSignalReg.Reg
---@field Reg integer
local TReg = {}
TReg.__index = TReg
TReg.group = {}

local function TReg_from_obj(obj)
    return setmetatable(obj, TReg)
end

function TReg.new(Reg)
    return TReg_from_obj({Reg = Reg})
end
---@param obj MCpldReadSignalReg.Reg
function TReg:init_from_obj(obj)
    self.Reg = obj.Reg
end

function TReg:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TReg.group)
end

TReg.from_obj = TReg_from_obj

TReg.proto_property = {'Reg'}

TReg.default = {0}

TReg.struct = {{name = 'Reg', is_array = false, struct = nil}}

function TReg:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'Reg', self.Reg, 'uint8', false, errs, need_convert)

    TReg:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TReg.proto_property, errs, need_convert)
    return self
end

function TReg:unpack(_)
    return self.Reg
end

MCpldReadSignalReg.Reg = TReg

return MCpldReadSignalReg
