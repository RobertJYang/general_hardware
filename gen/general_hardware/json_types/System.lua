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
local create_enum_type = require 'mc.enum'

local System = {}

---@class System.BiosBootStatus: Enum
local EBiosBootStatus = create_enum_type('BiosBootStatus')
EBiosBootStatus.default = EBiosBootStatus.new(2147483647)
EBiosBootStatus.struct = nil
EBiosBootStatus.BiosBootNotStarted = EBiosBootStatus.new(0)
EBiosBootStatus.BiosBootStarting = EBiosBootStatus.new(1)
EBiosBootStatus.BiosBootCompleted = EBiosBootStatus.new(2)
EBiosBootStatus.BiosBootTimeout = EBiosBootStatus.new(3)

System.BiosBootStatus = EBiosBootStatus

---@class System.IndependentPowerControlEnabled
---@field IndependentPowerControlEnabled boolean
local TIndependentPowerControlEnabled = {}
TIndependentPowerControlEnabled.__index = TIndependentPowerControlEnabled
TIndependentPowerControlEnabled.group = {}

local function TIndependentPowerControlEnabled_from_obj(obj)
    return setmetatable(obj, TIndependentPowerControlEnabled)
end

function TIndependentPowerControlEnabled.new(IndependentPowerControlEnabled)
    return TIndependentPowerControlEnabled_from_obj({
        IndependentPowerControlEnabled = IndependentPowerControlEnabled or false
    })
end
---@param obj System.IndependentPowerControlEnabled
function TIndependentPowerControlEnabled:init_from_obj(obj)
    self.IndependentPowerControlEnabled = obj.IndependentPowerControlEnabled or false
end

function TIndependentPowerControlEnabled:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TIndependentPowerControlEnabled.group)
end

TIndependentPowerControlEnabled.from_obj = TIndependentPowerControlEnabled_from_obj

TIndependentPowerControlEnabled.proto_property = {'IndependentPowerControlEnabled'}

TIndependentPowerControlEnabled.default = {false}

TIndependentPowerControlEnabled.struct = {{name = 'IndependentPowerControlEnabled', is_array = false, struct = nil}}

function TIndependentPowerControlEnabled:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'IndependentPowerControlEnabled', self.IndependentPowerControlEnabled, 'bool', false,
        errs, need_convert)

    TIndependentPowerControlEnabled:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TIndependentPowerControlEnabled.proto_property, errs, need_convert)
    return self
end

function TIndependentPowerControlEnabled:unpack(_)
    return self.IndependentPowerControlEnabled
end

System.IndependentPowerControlEnabled = TIndependentPowerControlEnabled

---@class System.SecureBootOptionEnabled
---@field SecureBootOptionEnabled boolean
local TSecureBootOptionEnabled = {}
TSecureBootOptionEnabled.__index = TSecureBootOptionEnabled
TSecureBootOptionEnabled.group = {}

local function TSecureBootOptionEnabled_from_obj(obj)
    return setmetatable(obj, TSecureBootOptionEnabled)
end

function TSecureBootOptionEnabled.new(SecureBootOptionEnabled)
    return TSecureBootOptionEnabled_from_obj({SecureBootOptionEnabled = SecureBootOptionEnabled})
end
---@param obj System.SecureBootOptionEnabled
function TSecureBootOptionEnabled:init_from_obj(obj)
    self.SecureBootOptionEnabled = obj.SecureBootOptionEnabled
end

function TSecureBootOptionEnabled:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TSecureBootOptionEnabled.group)
end

TSecureBootOptionEnabled.from_obj = TSecureBootOptionEnabled_from_obj

TSecureBootOptionEnabled.proto_property = {'SecureBootOptionEnabled'}

TSecureBootOptionEnabled.default = {false}

TSecureBootOptionEnabled.struct = {{name = 'SecureBootOptionEnabled', is_array = false, struct = nil}}

function TSecureBootOptionEnabled:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'SecureBootOptionEnabled', self.SecureBootOptionEnabled, 'bool', false, errs,
        need_convert)

    TSecureBootOptionEnabled:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TSecureBootOptionEnabled.proto_property, errs, need_convert)
    return self
end

function TSecureBootOptionEnabled:unpack(_)
    return self.SecureBootOptionEnabled
end

System.SecureBootOptionEnabled = TSecureBootOptionEnabled

---@class System.DiskCapacityGiB
---@field DiskCapacityGiB integer
local TDiskCapacityGiB = {}
TDiskCapacityGiB.__index = TDiskCapacityGiB
TDiskCapacityGiB.group = {}

local function TDiskCapacityGiB_from_obj(obj)
    return setmetatable(obj, TDiskCapacityGiB)
end

function TDiskCapacityGiB.new(DiskCapacityGiB)
    return TDiskCapacityGiB_from_obj({DiskCapacityGiB = DiskCapacityGiB})
end
---@param obj System.DiskCapacityGiB
function TDiskCapacityGiB:init_from_obj(obj)
    self.DiskCapacityGiB = obj.DiskCapacityGiB
end

function TDiskCapacityGiB:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TDiskCapacityGiB.group)
end

TDiskCapacityGiB.from_obj = TDiskCapacityGiB_from_obj

TDiskCapacityGiB.proto_property = {'DiskCapacityGiB'}

TDiskCapacityGiB.default = {0}

TDiskCapacityGiB.struct = {{name = 'DiskCapacityGiB', is_array = false, struct = nil}}

function TDiskCapacityGiB:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'DiskCapacityGiB', self.DiskCapacityGiB, 'uint16', true, errs, need_convert)

    TDiskCapacityGiB:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TDiskCapacityGiB.proto_property, errs, need_convert)
    return self
end

function TDiskCapacityGiB:unpack(_)
    return self.DiskCapacityGiB
end

System.DiskCapacityGiB = TDiskCapacityGiB

---@class System.MemorySizeGiB
---@field MemorySizeGiB integer
local TMemorySizeGiB = {}
TMemorySizeGiB.__index = TMemorySizeGiB
TMemorySizeGiB.group = {}

local function TMemorySizeGiB_from_obj(obj)
    return setmetatable(obj, TMemorySizeGiB)
end

function TMemorySizeGiB.new(MemorySizeGiB)
    return TMemorySizeGiB_from_obj({MemorySizeGiB = MemorySizeGiB})
end
---@param obj System.MemorySizeGiB
function TMemorySizeGiB:init_from_obj(obj)
    self.MemorySizeGiB = obj.MemorySizeGiB
end

function TMemorySizeGiB:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TMemorySizeGiB.group)
end

TMemorySizeGiB.from_obj = TMemorySizeGiB_from_obj

TMemorySizeGiB.proto_property = {'MemorySizeGiB'}

TMemorySizeGiB.default = {0}

TMemorySizeGiB.struct = {{name = 'MemorySizeGiB', is_array = false, struct = nil}}

function TMemorySizeGiB:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'MemorySizeGiB', self.MemorySizeGiB, 'uint16', true, errs, need_convert)

    TMemorySizeGiB:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TMemorySizeGiB.proto_property, errs, need_convert)
    return self
end

function TMemorySizeGiB:unpack(_)
    return self.MemorySizeGiB
end

System.MemorySizeGiB = TMemorySizeGiB

---@class System.BIOSVersion
---@field BIOSVersion string
local TBIOSVersion = {}
TBIOSVersion.__index = TBIOSVersion
TBIOSVersion.group = {}

local function TBIOSVersion_from_obj(obj)
    return setmetatable(obj, TBIOSVersion)
end

function TBIOSVersion.new(BIOSVersion)
    return TBIOSVersion_from_obj({BIOSVersion = BIOSVersion})
end
---@param obj System.BIOSVersion
function TBIOSVersion:init_from_obj(obj)
    self.BIOSVersion = obj.BIOSVersion
end

function TBIOSVersion:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TBIOSVersion.group)
end

TBIOSVersion.from_obj = TBIOSVersion_from_obj

TBIOSVersion.proto_property = {'BIOSVersion'}

TBIOSVersion.default = {''}

TBIOSVersion.struct = {{name = 'BIOSVersion', is_array = false, struct = nil}}

function TBIOSVersion:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'BIOSVersion', self.BIOSVersion, 'string', true, errs, need_convert)

    TBIOSVersion:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TBIOSVersion.proto_property, errs, need_convert)
    return self
end

function TBIOSVersion:unpack(_)
    return self.BIOSVersion
end

System.BIOSVersion = TBIOSVersion

---@class System.BiosBootStage
---@field BiosBootStage System.BiosBootStatus
local TBiosBootStage = {}
TBiosBootStage.__index = TBiosBootStage
TBiosBootStage.group = {}

local function TBiosBootStage_from_obj(obj)
    obj.BiosBootStage = obj.BiosBootStage and System.BiosBootStatus.new(obj.BiosBootStage)
    return setmetatable(obj, TBiosBootStage)
end

function TBiosBootStage.new(BiosBootStage)
    return TBiosBootStage_from_obj({BiosBootStage = BiosBootStage})
end
---@param obj System.BiosBootStage
function TBiosBootStage:init_from_obj(obj)
    self.BiosBootStage = obj.BiosBootStage
end

function TBiosBootStage:remove_error_props(errs, obj)
    utils.remove_obj_error_property(obj, errs, TBiosBootStage.group)
end

TBiosBootStage.from_obj = TBiosBootStage_from_obj

TBiosBootStage.proto_property = {'BiosBootStage'}

TBiosBootStage.default = {System.BiosBootStatus.default}

TBiosBootStage.struct = {{name = 'BiosBootStage', is_array = false, struct = System.BiosBootStatus.struct}}

function TBiosBootStage:validate(prefix, errs, need_convert)
    prefix = prefix or ''

    validate.Optional(prefix .. 'BiosBootStage', self.BiosBootStage, 'System.BiosBootStatus', true, errs, need_convert)

    TBiosBootStage:remove_error_props(errs, self)
    validate.CheckUnknowProperty(self, TBiosBootStage.proto_property, errs, need_convert)
    return self
end

function TBiosBootStage:unpack(raw)
    local BiosBootStage = utils.unpack_enum(raw, self.BiosBootStage)
    return BiosBootStage
end

System.BiosBootStage = TBiosBootStage

System.interface = mdb.register_interface('bmc.kepler.Systems.DPUCard.System', {
    BIOSVersion = {'s', {}, true, nil},
    BiosBootStage = {'i', {'EMIT_CHANGE'}, true, nil},
    MemorySizeGiB = {'q', {}, true, nil},
    DiskCapacityGiB = {'q', {}, true, nil},
    SecureBootOptionEnabled = {'b', {}, false, nil},
    IndependentPowerControlEnabled = {'b', {'EMIT_CHANGE'}, false, false}
}, {}, {})

return System
