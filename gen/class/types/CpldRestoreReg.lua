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

local MCpldRestoreReg = {}

---@class MCpldRestoreReg.RefLogicFirmware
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
---@param obj MCpldRestoreReg.RefLogicFirmware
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

MCpldRestoreReg.RefLogicFirmware = TRefLogicFirmware

---@class MCpldRestoreReg.RestoreType
---@field RestoreType integer
local TRestoreType = {}
TRestoreType.__index = TRestoreType
TRestoreType.group = {}

local function TRestoreType_from_obj(obj)
    return setmetatable(obj, TRestoreType)
end

function TRestoreType.new(RestoreType)
    return TRestoreType_from_obj({RestoreType = RestoreType or 0})
end
---@param obj MCpldRestoreReg.RestoreType
function TRestoreType:init_from_obj(obj)
    self.RestoreType = obj.RestoreType or 0
end

function TRestoreType:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TRestoreType.group)
end

TRestoreType.from_obj = TRestoreType_from_obj

TRestoreType.proto_property = {'RestoreType'}

TRestoreType.default = {0}

TRestoreType.struct = {{name = 'RestoreType', is_array = false, struct = nil}}

function TRestoreType:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'RestoreType', self.RestoreType, 'uint8', false, errs, need_convert)

    TRestoreType:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TRestoreType.proto_property, errs, need_convert)
    return self
end

function TRestoreType:unpack(_)
    return self.RestoreType
end

MCpldRestoreReg.RestoreType = TRestoreType

---@class MCpldRestoreReg.RestoreDefaultValue
---@field RestoreDefaultValue integer
local TRestoreDefaultValue = {}
TRestoreDefaultValue.__index = TRestoreDefaultValue
TRestoreDefaultValue.group = {}

local function TRestoreDefaultValue_from_obj(obj)
    return setmetatable(obj, TRestoreDefaultValue)
end

function TRestoreDefaultValue.new(RestoreDefaultValue)
    return TRestoreDefaultValue_from_obj({RestoreDefaultValue = RestoreDefaultValue})
end
---@param obj MCpldRestoreReg.RestoreDefaultValue
function TRestoreDefaultValue:init_from_obj(obj)
    self.RestoreDefaultValue = obj.RestoreDefaultValue
end

function TRestoreDefaultValue:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TRestoreDefaultValue.group)
end

TRestoreDefaultValue.from_obj = TRestoreDefaultValue_from_obj

TRestoreDefaultValue.proto_property = {'RestoreDefaultValue'}

TRestoreDefaultValue.default = {0}

TRestoreDefaultValue.struct = {{name = 'RestoreDefaultValue', is_array = false, struct = nil}}

function TRestoreDefaultValue:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'RestoreDefaultValue', self.RestoreDefaultValue, 'uint8', false, errs, need_convert)

    TRestoreDefaultValue:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TRestoreDefaultValue.proto_property, errs, need_convert)
    return self
end

function TRestoreDefaultValue:unpack(_)
    return self.RestoreDefaultValue
end

MCpldRestoreReg.RestoreDefaultValue = TRestoreDefaultValue

---@class MCpldRestoreReg.RestoreValueState
---@field RestoreValueState integer
local TRestoreValueState = {}
TRestoreValueState.__index = TRestoreValueState
TRestoreValueState.group = {}

local function TRestoreValueState_from_obj(obj)
    return setmetatable(obj, TRestoreValueState)
end

function TRestoreValueState.new(RestoreValueState)
    return TRestoreValueState_from_obj({RestoreValueState = RestoreValueState or 0})
end
---@param obj MCpldRestoreReg.RestoreValueState
function TRestoreValueState:init_from_obj(obj)
    self.RestoreValueState = obj.RestoreValueState or 0
end

function TRestoreValueState:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TRestoreValueState.group)
end

TRestoreValueState.from_obj = TRestoreValueState_from_obj

TRestoreValueState.proto_property = {'RestoreValueState'}

TRestoreValueState.default = {0}

TRestoreValueState.struct = {{name = 'RestoreValueState', is_array = false, struct = nil}}

function TRestoreValueState:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'RestoreValueState', self.RestoreValueState, 'uint8', false, errs, need_convert)

    TRestoreValueState:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TRestoreValueState.proto_property, errs, need_convert)
    return self
end

function TRestoreValueState:unpack(_)
    return self.RestoreValueState
end

MCpldRestoreReg.RestoreValueState = TRestoreValueState

---@class MCpldRestoreReg.RestoreValue
---@field RestoreValue integer
local TRestoreValue = {}
TRestoreValue.__index = TRestoreValue
TRestoreValue.group = {}

local function TRestoreValue_from_obj(obj)
    return setmetatable(obj, TRestoreValue)
end

function TRestoreValue.new(RestoreValue)
    return TRestoreValue_from_obj({RestoreValue = RestoreValue})
end
---@param obj MCpldRestoreReg.RestoreValue
function TRestoreValue:init_from_obj(obj)
    self.RestoreValue = obj.RestoreValue
end

function TRestoreValue:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TRestoreValue.group)
end

TRestoreValue.from_obj = TRestoreValue_from_obj

TRestoreValue.proto_property = {'RestoreValue'}

TRestoreValue.default = {0}

TRestoreValue.struct = {{name = 'RestoreValue', is_array = false, struct = nil}}

function TRestoreValue:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'RestoreValue', self.RestoreValue, 'uint8', false, errs, need_convert)

    TRestoreValue:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TRestoreValue.proto_property, errs, need_convert)
    return self
end

function TRestoreValue:unpack(_)
    return self.RestoreValue
end

MCpldRestoreReg.RestoreValue = TRestoreValue

---@class MCpldRestoreReg.RestoreReg
---@field RestoreReg integer
local TRestoreReg = {}
TRestoreReg.__index = TRestoreReg
TRestoreReg.group = {}

local function TRestoreReg_from_obj(obj)
    return setmetatable(obj, TRestoreReg)
end

function TRestoreReg.new(RestoreReg)
    return TRestoreReg_from_obj({RestoreReg = RestoreReg})
end
---@param obj MCpldRestoreReg.RestoreReg
function TRestoreReg:init_from_obj(obj)
    self.RestoreReg = obj.RestoreReg
end

function TRestoreReg:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TRestoreReg.group)
end

TRestoreReg.from_obj = TRestoreReg_from_obj

TRestoreReg.proto_property = {'RestoreReg'}

TRestoreReg.default = {0}

TRestoreReg.struct = {{name = 'RestoreReg', is_array = false, struct = nil}}

function TRestoreReg:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'RestoreReg', self.RestoreReg, 'uint8', false, errs, need_convert)

    TRestoreReg:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TRestoreReg.proto_property, errs, need_convert)
    return self
end

function TRestoreReg:unpack(_)
    return self.RestoreReg
end

MCpldRestoreReg.RestoreReg = TRestoreReg

return MCpldRestoreReg
