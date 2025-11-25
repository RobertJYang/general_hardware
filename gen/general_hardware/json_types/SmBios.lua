-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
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

local SmBios = {}

SmBios.interface = mdb.register_interface('bmc.kepler.Systems.SmBios', {
    SerialNumber = {'s', nil, true, nil},
    Version = {'s', nil, true, nil},
    SKUNumber = {'s', nil, true, nil},
    Family = {'s', nil, true, nil},
    SmBiosStatus = {'y', nil, true, nil},
    SmBiosUpdatedFlag = {'y', nil, true, nil},
    FileChange = {'y', nil, true, nil},
    FileName = {'s', nil, true, nil},
    DiffFileName = {'s', nil, true, nil},
    SystemId = {'y', nil, true, nil}
}, {}, {})

return SmBios
