-- Copyright (c) 2025 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local client = require 'general_hardware.client'
local log = require 'mc.logging'
local skynet = require 'skynet'
local context = require 'mc.context'

local cpld_space_test_check_result = {}

function cpld_space_test_check_result:get_cpld_check_result_by_gpio(device_name, gpio_index)
    local ok = false
    local result = 1
    local gpio_objs = client:GetGPIOObjects()
    if gpio_objs then
        for _, obj in pairs(gpio_objs) do
            ok, result = pcall(obj.Read, obj, context.new(), gpio_index, 0)
            if not ok then
                if type(result) == 'table' and string.match(result.name, 'OperationNotSupport') then
                    -- 当前环境不支持gpio驱动，直接返回成功
                    log:notice('gpio is not supported: OperationNotSupport, device_name: %s', device_name)
                    result = 0
                    ok = true
                else
                    log:error('Read gpio failed: %s, device_name: %s', result, device_name)
                end
            end
            break
        end
    else
        log:error('gpio_obj does not exist: %s', gpio_objs)
    end

    return ok, result
end

function cpld_space_test_check_result:get_cpld_check_result_by_register(result_register)
    local retry = 0
    local ok, result = pcall(function()
        return result_register
    end)
    while not ok do
        skynet.sleep(300)
        ok, result = pcall(function()
            return result_register
        end)
        retry = retry + 1
        if retry == 3 then
            break
        end
    end

    return ok, result
end

return cpld_space_test_check_result