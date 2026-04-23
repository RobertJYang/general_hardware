-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local log = require 'mc.logging'
local skynet = require 'skynet'
local defs = require 'unit_manager.class.logic_fw.comm_defs'
local gpio = require 'libsoc_adapter.gpio'
local client = require 'general_hardware.client'

local FLASH_WRITE_COMPLETED<const> = 1
local HANDSHAKE_TIMEOUT_VALUE<const> = 0x11

local hot_upgrade_operation = {}
local saved_reg_values = {}

local function get_fail_ret(fw)
    if fw.hot_upgrade_failed_process and fw.hot_upgrade_failed_process == 1 then
        -- 根据CSR配置，在升级的部分流程中返回失败时，返回这个返回值，回退到冷升级场景
        return defs.RET.NORMAL_UPGRADE
    end
    -- 报错退出
    return defs.RET.ERR
end

local function check_bios_is_starting()
    local SMBIOS_STATUS_PROPERTY = 'SmBiosStatus'
    local SMBIOS_WRITE_PREPARE = 0
    local SMBIOS_WRITE_DATA = 1
    local post_flag = false
    client:ForeachSmBiosObjects(function (obj)
        if (obj[SMBIOS_STATUS_PROPERTY] == SMBIOS_WRITE_PREPARE) or (obj[SMBIOS_STATUS_PROPERTY] == SMBIOS_WRITE_DATA) then
            post_flag = true
        end
    end)
    if post_flag then
        return false
    end
    return true
end

local function wait_bios_status(fw)
    log:notice('wait_bios_status %s start', fw.device_name)
    -- 等待bios
    local wait_time_second = 0
    local TIMEOUT_SECONDS = 300
    log:notice('checking system whether is in post state')
    while wait_time_second < TIMEOUT_SECONDS do
        wait_time_second = wait_time_second + 1
        skynet.sleep(100)
        if check_bios_is_starting() then
            break
        end
    end
    if wait_time_second >= TIMEOUT_SECONDS then
        log:error('wait bios starting timeout')
        return get_fail_ret(fw)
    end
    return defs.RET.OK
end

local g_hot_upgrade_prepare_table = {
    ['WaitBiosStart'] = wait_bios_status
}

function hot_upgrade_operation:hot_upgrade_prepare(fw)
    if type(fw.prepare_hot_upgrade) ~= 'table' then
        log:error('PrepareHotUpgrade is not table')
        return get_fail_ret(fw)
    end

    local ret = defs.RET.OK
    for _, value in pairs(fw.prepare_hot_upgrade) do
        if g_hot_upgrade_prepare_table[value] then
            ret = g_hot_upgrade_prepare_table[value](fw)
            if ret ~= defs.RET.OK then
                return ret
            end
        end
    end
    return defs.RET.OK
end

function hot_upgrade_operation:cpld_data_persistence(fw)
    local RETRY_TIMES = 3
    -- 与cpld通信等待cpld完成接收文件的准备
    log:notice('start to enable cpld data persistence')
    for i = 1, RETRY_TIMES do
        local ok, err = pcall(function()
            fw.csr.ValidBeforeAction = FLASH_WRITE_COMPLETED
        end)
        if not ok then
            log:error('write valid_before_action failed, err: %s', err)
            break
        else
            skynet.sleep(2)
            if fw.csr.ValidBeforeActionStatus == FLASH_WRITE_COMPLETED then
                return defs.RET.OK
            end
        end
    end
    return get_fail_ret(fw)
end

function hot_upgrade_operation:save_registers(fw)
    saved_reg_values = {}
    log:notice('save_registers %s start', fw.device_name)
    
    for k, reg in pairs(fw.restore_regs) do
        local ok, err = pcall(function()
            if reg.RestoreType == 0 then
                -- RestoreType 0：检查RestoreValueState，若为0则保存RestoreValue后续回复，否则保存RestoreDefaultValue后续恢复
                if reg.RestoreValueState == 0 then
                    saved_reg_values[k] = reg.RestoreValue
                else
                    log:notice('RestoreValueState is %d, use RestoreDefaultValue: %d', reg.RestoreValueState, reg.RestoreDefaultValue)
                    saved_reg_values[k] = reg.RestoreDefaultValue
                end
            elseif reg.RestoreType == 1 then
                -- RestoreType 1：检查RestoreValueState，若为0则保存RestoreValue后续恢复，否则回退至冷升级场景
                if reg.RestoreValueState == 0 then
                    saved_reg_values[k] = reg.RestoreValue
                else
                    log:error('RestoreValueState is %d, return', reg.RestoreValueState)
                    -- 这里需要通过error退出pcall
                    error('restore type 1 state non-zero')
                end
            else
                -- RestoreType 其他值：不处理
                log:notice('RestoreType %d is not supported', reg.RestoreType)
            end
        end)
        if not ok then
            log:error('save_registers %s failed, err: %s', k, err)
            return get_fail_ret(fw)
        end
    end
    return defs.RET.OK
end

function hot_upgrade_operation:restore_registers(fw)
    log:notice('restore_registers %s start', fw.device_name)
    
    local ret = defs.RET.OK
    for k, reg in pairs(fw.restore_regs) do
        local ok, err = pcall(function()
            if reg.RestoreType == 0 or reg.RestoreType == 1 then
                -- RestoreType 0/1：使用之前保存的值恢复
                reg.RestoreReg = saved_reg_values[k]
            else
                -- RestoreType 其他值：不处理
                log:notice('RestoreType %d is not supported', reg.RestoreType)
            end
        end)
        if not ok then
            log:error('restore_registers %s failed, err: %s', k, err)
            ret = get_fail_ret(fw)
        end
    end
    saved_reg_values = {}
    return ret
end

function hot_upgrade_operation:write_signal_reg(fw, value)
    log:notice('write_signal_reg %s start', fw.device_name)

    -- 硬件约定，每次握手操作前，固定将WriteSignalReg先写成0，等待500ms后再写成想要的值
    local ok, err = pcall(function()
        fw.csr.WriteSignalReg = 0
    end)
    if not ok then
        log:error('write signal_reg_write_addr to 0 failed, err: %s', err)
        return get_fail_ret(fw)
    end
    skynet.sleep(50)
    
    ok, err = pcall(function()
        fw.csr.WriteSignalReg = value
    end)
    if not ok then
        log:error('write signal_reg_write_addr to %d failed, err: %s', value, err)
        return get_fail_ret(fw)
    end
    return defs.RET.OK
end

function hot_upgrade_operation:wait_signal_reg(fw, expected_value)
    log:notice('wait_signal_reg %s start', fw.device_name)
    
    local wait_time = 0
    local max_wait_time = 60
    while wait_time < max_wait_time do
        local all_ready = true
        for _, reg in pairs(fw.read_signal_regs) do
            local ok, value = pcall(function()
                return reg.Reg
            end)
            if not ok or value ~= expected_value then
                all_ready = false
                break
            end
        end
        if all_ready then
            break
        end
        skynet.sleep(100)
        wait_time = wait_time + 1
    end
    if wait_time >= max_wait_time then
        log:error('wait signal_reg_read_addrs timeout, expected %d', expected_value)
        -- 硬件要求等待握手超时的情况下，将寄存器写为0x11，通知消费模块
        self:write_signal_reg(fw, HANDSHAKE_TIMEOUT_VALUE)
        return get_fail_ret(fw)
    end
    return defs.RET.OK
end

function hot_upgrade_operation:set_upgrade_gpio(fw, value)
    log:notice('set_upgrade_gpio %s start, set level: %s', fw.device_name, value)

    local gpio_drv = gpio.new()
    local ok, err = pcall(function()
        gpio_drv:write(fw.upgrade_gpio_index, value)
    end)
    if not ok then
        log:error('set_upgrade_gpio failed, value: %d, err: %s', value, err)
        return get_fail_ret(fw)
    end
    return defs.RET.OK
end

return hot_upgrade_operation