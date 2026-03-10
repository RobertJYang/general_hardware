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

local def_types = require 'class.types.types'

local MSmcCmdList = {}

---@class MSmcCmdList.Config
---@field Config def_types.SmcConfigDict
local TConfig = {}
TConfig.__index = TConfig
TConfig.group = {}

local function TConfig_from_obj(obj)
    return setmetatable(obj, TConfig)
end

function TConfig.new(Config)
    return TConfig_from_obj({Config = Config})
end
---@param obj MSmcCmdList.Config
function TConfig:init_from_obj(obj)
    self.Config = obj.Config
end

function TConfig:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TConfig.group)
end

TConfig.from_obj = TConfig_from_obj

TConfig.proto_property = {'Config'}

TConfig.default = {def_types.SmcConfigDict.default}

TConfig.struct = {{name = 'Config', is_array = false, struct = def_types.SmcConfigDict.struct}}

function TConfig:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    def_types.SmcConfigDict.new(self.Config):validate(prefix, errs, need_convert)

    TConfig:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TConfig.proto_property, errs, need_convert)
    return self
end

function TConfig:unpack(_)
    return self.Config
end

MSmcCmdList.Config = TConfig

---@class MSmcCmdList.Slot
---@field Slot integer
local TSlot = {}
TSlot.__index = TSlot
TSlot.group = {}

local function TSlot_from_obj(obj)
    return setmetatable(obj, TSlot)
end

function TSlot.new(Slot)
    return TSlot_from_obj({Slot = Slot})
end
---@param obj MSmcCmdList.Slot
function TSlot:init_from_obj(obj)
    self.Slot = obj.Slot
end

function TSlot:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TSlot.group)
end

TSlot.from_obj = TSlot_from_obj

TSlot.proto_property = {'Slot'}

TSlot.default = {0}

TSlot.struct = {{name = 'Slot', is_array = false, struct = nil}}

function TSlot:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'Slot', self.Slot, 'uint8', false, errs, need_convert)

    TSlot:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TSlot.proto_property, errs, need_convert)
    return self
end

function TSlot:unpack(_)
    return self.Slot
end

MSmcCmdList.Slot = TSlot

---@class MSmcCmdList.Type
---@field Type string
local TType = {}
TType.__index = TType
TType.group = {}

local function TType_from_obj(obj)
    return setmetatable(obj, TType)
end

function TType.new(Type)
    return TType_from_obj({Type = Type})
end
---@param obj MSmcCmdList.Type
function TType:init_from_obj(obj)
    self.Type = obj.Type
end

function TType:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TType.group)
end

TType.from_obj = TType_from_obj

TType.proto_property = {'Type'}

TType.default = {''}

TType.struct = {{name = 'Type', is_array = false, struct = nil}}

function TType:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'Type', self.Type, 'string', false, errs, need_convert)

    TType:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TType.proto_property, errs, need_convert)
    return self
end

function TType:unpack(_)
    return self.Type
end

MSmcCmdList.Type = TType

---@class MSmcCmdList.Chip
---@field Chip integer[]
local TChip = {}
TChip.__index = TChip
TChip.group = {}

local function TChip_from_obj(obj)
    return setmetatable(obj, TChip)
end

function TChip.new(Chip)
    return TChip_from_obj({Chip = Chip})
end
---@param obj MSmcCmdList.Chip
function TChip:init_from_obj(obj)
    self.Chip = obj.Chip
end

function TChip:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TChip.group)
end

TChip.from_obj = TChip_from_obj

TChip.proto_property = {'Chip'}

TChip.default = {{}}

TChip.struct = {{name = 'Chip', is_array = true, struct = nil}}

function TChip:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.OptionalArray(prefix .. 'Chip', self.Chip, 'uint8', false, errs, need_convert)

    TChip:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TChip.proto_property, errs, need_convert)
    return self
end

function TChip:unpack(_)
    return self.Chip
end

MSmcCmdList.Chip = TChip

return MSmcCmdList
