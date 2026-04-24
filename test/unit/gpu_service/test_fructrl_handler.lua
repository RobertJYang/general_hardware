-- Copyright (c) 2026 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local lu = require 'luaunit'
local fructl = require 'gpu_service.fructl_handler'

TestGpuFructrlHandler = {}

function TestGpuFructrlHandler:test_get_power_status()
    fructl.get_fructl_obj = function ()
        return { PowerState = 'On' }
    end
    local ret = fructl.get_power_status(bus, 1)
    lu.assertEquals(ret, 'On')

    fructl.get_fructl_obj = function ()
        return nil
    end
    ret = fructl.get_power_status(bus, 1)
    lu.assertEquals(ret, nil)
end
