-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

-- Description: CPLD无感升级相关流程
local log = require 'mc.logging'
local defs = require 'unit_manager.class.logic_fw.comm_defs'
local chip = require 'unit_manager.class.logic_fw.cpld_chip'
local drivers = require 'unit_manager.class.logic_fw.upgrade.drivers_api'
local skynet = require 'skynet'
local comm_process = require 'unit_manager.class.logic_fw.upgrade.comm_process'
local process = require 'unit_manager.class.logic_fw.upgrade.process'
local hot_upgrade_logging = require 'unit_manager.class.logic_fw.upgrade.hot_upgrade.hot_upgrade_logging'
local hot_upgrade_operation = require 'unit_manager.class.logic_fw.upgrade.hot_upgrade.hot_upgrade_operation'

local hot_upgrade = {}

local INVALID_VALUE<const> = 255
local HANDSHAKE_BEFORE_VALID_VALUE<const> = 0x55
local HANDSHAKE_AFTER_VALID_VALUE<const> = 0xAA

local function get_hot_upgrade_func(condition)
    if not condition then
        return hot_upgrade_logging
    elseif condition ~= INVALID_VALUE then
        return hot_upgrade_operation
    else
        return hot_upgrade_logging
    end
end

local function exec_hot_upgrade_func(func_name, condition, ...)
    local func_obj = get_hot_upgrade_func(condition)
    if func_obj[func_name] then
        return func_obj[func_name](func_obj, ...)
    else
        log:error('func_name %s does not exist!', func_name)
        return defs.RET.ERR
    end
end

local function get_multi_supplier_file_id(cpld_info, cfg, index)
    local chip_id = cpld_info[string.format('device%d_id', index)]
    local file_id = chip:get_cpld_upgrade_file_id(chip_id, cfg.chip_num, index)

    return file_id
end

local function load_files_for_cpld(fw, cfg, file_path, upgrade_list, cpld_info, file_prefix)
    local success_times = 0
    for _, i in pairs(upgrade_list) do
        -- 获取每片cpld对应的file_id，选择升级的chip
        local file_id = get_multi_supplier_file_id(cpld_info, cfg, i)
        drivers:set_upg_cpld_chip(fw.chip_info, i - 1)
        -- 加载升级文件
        local file_path_full = string.format('%s%s%02d.%s', file_path, file_prefix, file_id, cfg.file_type)
        local ret = comm_process.load_cpld_single(fw, file_path_full, cfg.file_type)

        if ret ~= defs.RET.OK then
            log:error('load %s failed. index: %s, ret: %s, file_id: %s, file_type: %s.', file_prefix, i, ret, file_id, cfg.file_type)
        else
            success_times = success_times + 1
        end

        skynet.sleep(50)
    end
    return success_times
end

local function handshake_before_valid(fw)
    local ret = exec_hot_upgrade_func('save_registers', fw.restore_regs, fw)
    if ret ~= defs.RET.OK then
        return ret
    end
    
    ret = exec_hot_upgrade_func('write_signal_reg', fw.csr.WriteSignalReg, fw, HANDSHAKE_BEFORE_VALID_VALUE)
    if ret ~= defs.RET.OK then
        return ret
    end
    
    ret = exec_hot_upgrade_func('wait_signal_reg', fw.read_signal_regs, fw, HANDSHAKE_BEFORE_VALID_VALUE)
    if ret ~= defs.RET.OK then
        return ret
    end
    
    comm_process.set_smc_accessibility(fw, fw.smc_chip, false, 1800)
    
    return defs.RET.OK
end

local function recover_handshake_reg(fw)
    comm_process.set_smc_accessibility(fw, fw.smc_chip, true, 1)
    exec_hot_upgrade_func('restore_registers', fw.restore_regs, fw)
    exec_hot_upgrade_func('write_signal_reg', fw.csr.WriteSignalReg, fw, 0)
end

local function handshake_after_valid(fw)
    comm_process.set_smc_accessibility(fw, fw.smc_chip, true, 1)

    local ret = exec_hot_upgrade_func('restore_registers', fw.restore_regs, fw)
    if ret ~= defs.RET.OK then
        recover_handshake_reg(fw)
        return ret
    end
    
    ret = exec_hot_upgrade_func('write_signal_reg', fw.csr.WriteSignalReg, fw, HANDSHAKE_AFTER_VALID_VALUE)
    if ret ~= defs.RET.OK then
        recover_handshake_reg(fw)
        return ret
    end
    
    ret = exec_hot_upgrade_func('wait_signal_reg', fw.read_signal_regs, fw, HANDSHAKE_AFTER_VALID_VALUE)
    if ret ~= defs.RET.OK then
        recover_handshake_reg(fw)
        return ret
    end
    
    ret = exec_hot_upgrade_func('write_signal_reg', fw.csr.WriteSignalReg, fw, 0)
    if ret ~= defs.RET.OK then
        recover_handshake_reg(fw)
        return ret
    end
    
    return defs.RET.OK
end

function hot_upgrade:hot_upgrade_cpld(fw, cfg, file_path, upgrade_list)
    -- 生成cpld_info，用于后续每片cpld升级时获取file_id
    local cpld_info = {}

    local ok = drivers:get_cpld_device_info(fw.chip_info, cpld_info)
    if ok == defs.RET.ERR then
        log:notice('[cpld]get cpld device info failed')
        return defs.RET.ERR
    end

    -- 加载cpld.svf
    local success_times = load_files_for_cpld(fw, cfg, file_path, upgrade_list, cpld_info, 'cpld')
    if success_times ~= #upgrade_list then
        return defs.RET.ERR
    end

    -- 无感升级前准备
    local ret = exec_hot_upgrade_func('hot_upgrade_prepare', fw.prepare_hot_upgrade, fw)
    if ret ~= defs.RET.OK then
        log:error('hot_upgrade_prepare failed. ret: %s.', ret)
        return ret
    end

    -- cpld逻辑数据持久化
    ret = exec_hot_upgrade_func('cpld_data_persistence', fw.csr.ValidBeforeAction, fw)
    if ret ~= defs.RET.OK then
        log:error('cpld_data_persistence failed. ret: %s.', ret)
        return ret
    end

    -- 加载valid文件前第一次握手
    ret = handshake_before_valid(fw)
    if ret ~= defs.RET.OK then
        log:error('hand_before_valid failed. ret: %s.', ret)
        recover_handshake_reg(fw)
        return ret
    end

    -- 拉低GPIO
    ret = exec_hot_upgrade_func('set_upgrade_gpio', fw.upgrade_gpio_index, fw, 0)
    if ret ~= defs.RET.OK then
        log:error('set_upgrade_gpio to 0 failed')
        recover_handshake_reg(fw)
        exec_hot_upgrade_func('set_upgrade_gpio', fw.upgrade_gpio_index, fw, 1)
        return ret
    end

    -- 加载valid.svf
    success_times = load_files_for_cpld(fw, cfg, file_path, upgrade_list, cpld_info, 'valid')
    if success_times ~= #upgrade_list then
        recover_handshake_reg(fw)
        exec_hot_upgrade_func('set_upgrade_gpio', fw.upgrade_gpio_index, fw, 1)
        return defs.RET.ERR
    end

    -- 加载valid文件后第二次握手
    ret = handshake_after_valid(fw)
    if ret ~= defs.RET.OK then
        log:error('hand_after_valid failed. ret: %s.', ret)
        recover_handshake_reg(fw)
        exec_hot_upgrade_func('set_upgrade_gpio', fw.upgrade_gpio_index, fw, 1)
        return ret
    end

    -- 拉高GPIO
    ret = exec_hot_upgrade_func('set_upgrade_gpio', fw.upgrade_gpio_index, fw, 1)
    if ret ~= defs.RET.OK then
        log:error('set_upgrade_gpio to 1 failed')
        recover_handshake_reg(fw)
        exec_hot_upgrade_func('set_upgrade_gpio', fw.upgrade_gpio_index, fw, 1)
        return ret
    end
    return defs.RET.OK
end

function hot_upgrade:hot_upgrade_process(db, system_id, upgrade_input, parameters, firmware_type)
    local upgrade_handler = function(fw, cfg, release_path, _)
        -- 读取CPLD寄存器，判断CPLD逻辑是否支持无感升级。如果逻辑不支持，则直接退出，按冷升级流程升级
        if not fw.csr.HotUpgradeSupport or fw.csr.HotUpgradeSupport ~= 1 then
            log:notice('first hot upgrade cpld, back to cold upgrade process')
            return defs.RET.NORMAL_UPGRADE
        end
        fw:switch_to_firmware_route()
        local lock_time_out = 600
        local ret_code
        local one_fw_ret = defs.RET.ERR
        while lock_time_out > 0 do
            ok, ret_code = fw:update_chip_lock(require 'mc.context'.new(), 600)
            if ok and ret_code == 0 then
                one_fw_ret = hot_upgrade:hot_upgrade_cpld(fw, cfg, release_path, upgrade_input.upgrade_list)
                ok, ret_code = fw:update_chip_unlock(require 'mc.context'.new())
                if not ok or ret_code ~= 0 then
                    log:error("[jtag cpld upgrade] set lock status to 0 failed, ret code:%s", ret_code)
                end
                break
            end
            lock_time_out = lock_time_out - 1
            skynet.sleep(100)
        end
        fw:switch_to_default_route()
        return one_fw_ret, false
    end
    local hot_upgrade_ret, is_need_valid = comm_process.upgrade_logic_fw(system_id, upgrade_input, upgrade_handler, parameters)
    if hot_upgrade_ret == defs.RET.OK then
        comm_process.update_logic_version(system_id)
        return defs.RET.OK, false
    elseif hot_upgrade_ret == defs.RET.NORMAL_UPGRADE then
        return process:upgrade_component_cpld(db, system_id, upgrade_input, parameters, firmware_type)
    else
        return hot_upgrade_ret, is_need_valid
    end
end

return hot_upgrade