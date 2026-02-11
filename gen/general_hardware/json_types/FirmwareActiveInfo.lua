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

local FirmwareActiveInfo = {}

FirmwareActiveInfo.interface = mdb.register_interface('bmc.kepler.UpdateService.FirmwareActiveInfo', {
    FirmwareId = {'s', nil, true, nil},
    FirmwareType = {'s', nil, true, nil},
    ActiveCondition = {'s', nil, true, nil},
    ActiveMode = {'s', nil, true, nil},
    ActiveStatus = {'s', nil, false, nil},
    SystemId = {'s', nil, true, nil},
    ToBeActivatedFirmwareIds = {'as', nil, false, nil}
}, {}, {})

return FirmwareActiveInfo
