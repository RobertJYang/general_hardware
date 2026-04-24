-- Copyright (c) 2026 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a file of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local lu = require 'luaunit'
local defs = require 'unit_manager.class.logic_fw.comm_defs'
local hot_upgrade_process = require 'unit_manager.class.logic_fw.upgrade.hot_upgrade_process'
local process_comm_func = require 'unit_manager.class.logic_fw.upgrade.process_comm_func'
local process = require 'unit_manager.class.logic_fw.upgrade.process'
local drivers = require 'unit_manager.class.logic_fw.upgrade.drivers_api'
local skynet = require 'skynet'
local gpio = require 'libsoc_adapter.gpio'
local client = require 'general_hardware.client'

TestHotUpgradeProcess = {}

local original_skynet_sleep
local original_gpio_new
local original_drivers_get_cpld_device_info
local original_drivers_set_upg_cpld_chip
local original_process_comm_func_load_cpld_single
local original_process_comm_func_set_smc_accessibility
local original_client_ForeachSmBiosObjects

function TestHotUpgradeProcess:setupClass()
    original_skynet_sleep = skynet.sleep
    original_gpio_new = gpio.new
    original_drivers_get_cpld_device_info = drivers.get_cpld_device_info
    original_drivers_set_upg_cpld_chip = drivers.set_upg_cpld_chip
    original_process_comm_func_load_cpld_single = process_comm_func.load_cpld_single
    original_process_comm_func_set_smc_accessibility = process_comm_func.set_smc_accessibility
    original_client_ForeachSmBiosObjects = client.ForeachSmBiosObjects

    skynet.sleep = function(time)
    end

    gpio.new = function()
        return {
            write = function(self, gpio_index, value)
                if gpio_index == 255 then
                    error('gpio invalid')
                end
            end
        }
    end

    drivers.get_cpld_device_info = function(chip_info, cpld_info)
        cpld_info['device1_id'] = 1
        return defs.RET.OK
    end

    drivers.set_upg_cpld_chip = function(chip_info, index)
    end

    process_comm_func.load_cpld_single = function(fw, file_path, file_type)
        if string.find(file_path, 'fail') then
            return defs.RET.ERR
        end
        return defs.RET.OK
    end

    process_comm_func.set_smc_accessibility = function(logic_fw, smc_obj, accessibility, timeout)
    end

    client.ForeachSmBiosObjects = function(self, callback)
        callback({ SmBiosStatus = 2 })
    end
end

function TestHotUpgradeProcess:teardownClass()
    if original_skynet_sleep then
        skynet.sleep = original_skynet_sleep
    end
    if original_gpio_new then
        gpio.new = original_gpio_new
    end
    if original_drivers_get_cpld_device_info then
        drivers.get_cpld_device_info = original_drivers_get_cpld_device_info
    end
    if original_drivers_set_upg_cpld_chip then
        drivers.set_upg_cpld_chip = original_drivers_set_upg_cpld_chip
    end
    if original_process_comm_func_load_cpld_single then
        process_comm_func.load_cpld_single = original_process_comm_func_load_cpld_single
    end
    if original_process_comm_func_set_smc_accessibility then
        process_comm_func.set_smc_accessibility = original_process_comm_func_set_smc_accessibility
    end
    if original_client_ForeachSmBiosObjects then
        client.ForeachSmBiosObjects = original_client_ForeachSmBiosObjects
    end
end

local function create_mock_fw()
    return {
        device_name = 'test_cpld',
        csr = {
            WriteSignalReg = 0,
            ValidBeforeAction = 1,
            ValidBeforeActionStatus = 1
        },
        restore_regs = {
            { RestoreType = 0, RestoreValueState = 0, RestoreValue = 100, RestoreReg = { value = 0 } },
            { RestoreType = 1, RestoreValueState = 0, RestoreValue = 200, RestoreReg = { value = 0 } }
        },
        read_signal_regs = {
            { Reg = 0 }
        },
        upgrade_gpio_index = 10,
        valid_access_forbidden = true,
        smc_chip = {
            ['bmc.kepler.Chip'] = {
                SetAccessibility = function() return true end
            }
        },
        chip_info = {},
        switch_to_firmware_route = function() end,
        switch_to_default_route = function() end,
        update_chip_lock = function() return true, 0 end,
        update_chip_unlock = function() return true, 0 end
    }
end

local function create_mock_cfg()
    return {
        supplier_mode = 2,
        chip_num = 1,
        file_type = 'svf'
    }
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_single_supplier_mode()
    local fw = create_mock_fw()
    local cfg = { supplier_mode = 1, chip_num = 1, file_type = 'svf' }
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.ERR)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_get_info_fail()
    local original_get_info = drivers.get_cpld_device_info
    drivers.get_cpld_device_info = function(chip_info, cpld_info)
        return defs.RET.ERR
    end

    local fw = create_mock_fw()
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})

    drivers.get_cpld_device_info = original_get_info
    lu.assertEquals(ret, defs.RET.ERR)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_load_cpld_fail()
    local original_load = process_comm_func.load_cpld_single
    process_comm_func.load_cpld_single = function(fw, file_path, file_type)
        return defs.RET.ERR
    end

    local fw = create_mock_fw()
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/fail/path/', {1})

    process_comm_func.load_cpld_single = original_load
    lu.assertEquals(ret, defs.RET.ERR)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_prepare_fail()
    local fw = create_mock_fw()
    fw.csr.ValidBeforeActionStatus = 0
    fw.hot_upgrade_failed_process = 1
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.NORMAL_UPGRADE)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_write_signal_reg_fail()
    local fw = create_mock_fw()
    -- 创建proxy csr对象，让WriteSignalReg后续赋值触发错误
    local real_csr = {
        ValidBeforeAction = 255,
        ValidBeforeActionStatus = 255,
        WriteSignalReg = 1  -- 先设置初始值
    }
    local csr_proxy = {}
    setmetatable(csr_proxy, {
        __index = real_csr,
        __newindex = function(t, k, v)
            if k == 'WriteSignalReg' then
                error('write signal reg failed')
            end
            rawset(real_csr, k, v)
        end
    })
    fw.csr = csr_proxy
    
    fw.hot_upgrade_failed_process = 1
    fw.read_signal_regs = nil
    fw.restore_regs = nil
    fw.upgrade_gpio_index = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.NORMAL_UPGRADE)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_gpio_fail()
    local fw = create_mock_fw()
    fw.upgrade_gpio_index = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.ERR)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_wait_signal_timeout()
    local fw = create_mock_fw()
    fw.read_signal_regs = { { Reg = 0xFF } }
    fw.hot_upgrade_failed_process = 1
    fw.csr.ValidBeforeAction = 255
    fw.upgrade_gpio_index = 255
    fw.restore_regs = nil
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.NORMAL_UPGRADE)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_load_valid_fail()
    local call_count = 0
    local original_load = process_comm_func.load_cpld_single
    process_comm_func.load_cpld_single = function(fw, file_path, file_type)
        call_count = call_count + 1
        if call_count > 1 then
            return defs.RET.ERR
        end
        return defs.RET.OK
    end

    local fw = create_mock_fw()
    fw.read_signal_regs = { { Reg = 0x55 } }
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})

    process_comm_func.load_cpld_single = original_load
    lu.assertEquals(ret, defs.RET.ERR)
end

function TestHotUpgradeProcess:test_hot_upgrade_process_normal_upgrade()
    local original_upgrade_logic_fw = process_comm_func.upgrade_logic_fw
    local original_process_upgrade = process.upgrade_component_cpld

    process_comm_func.upgrade_logic_fw = function(system_id, fw_list, cfg_list, file_path, handler, params)
        return defs.RET.NORMAL_UPGRADE, false
    end
    
    process.upgrade_component_cpld = function(db, system_id, fw_list, cfg_list, file_path, upgrade_list, hot_upgrade, parameters, firmware_type)
        return defs.RET.SAME_VERSION, false
    end

    local fw_list = { create_mock_fw() }
    local cfg_list = { create_mock_cfg() }
    local ret, _ = hot_upgrade_process:hot_upgrade_process(nil, 1, fw_list, cfg_list, '/test/path/Firmware', {1}, false, {}, 'CPLD')

    process_comm_func.upgrade_logic_fw = original_upgrade_logic_fw
    process.upgrade_component_cpld = original_process_upgrade

    lu.assertEquals(ret, defs.RET.SAME_VERSION)
end

function TestHotUpgradeProcess:test_hot_upgrade_process_fail()
    local original_upgrade_logic_fw = process_comm_func.upgrade_logic_fw

    process_comm_func.upgrade_logic_fw = function(system_id, fw_list, cfg_list, file_path, handler, params)
        return defs.RET.ERR, false
    end

    local fw_list = { create_mock_fw() }
    local cfg_list = { create_mock_cfg() }
    local ret, is_need_valid = hot_upgrade_process:hot_upgrade_process(nil, 1, fw_list, cfg_list, '/test/path/Firmware', {1}, false, {}, 'CPLD')

    process_comm_func.upgrade_logic_fw = original_upgrade_logic_fw

    lu.assertEquals(ret, defs.RET.ERR)
    lu.assertEquals(is_need_valid, false)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_with_prepare_hot_upgrade()
    local fw = create_mock_fw()
    fw.prepare_hot_upgrade = { 'WaitBiosStart' }
    fw.read_signal_regs = nil
    fw.restore_regs = nil
    fw.csr.WriteSignalReg = nil
    fw.csr.ValidBeforeAction = 255
    fw.upgrade_gpio_index = 255
    
    local original_client_foreach = client.ForeachSmBiosObjects
    client.ForeachSmBiosObjects = function(self, callback)
        callback({ SmBiosStatus = 2 })
    end
    
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    
    client.ForeachSmBiosObjects = original_client_foreach
    lu.assertEquals(ret, defs.RET.OK)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_data_persistence_fail()
    local fw = create_mock_fw()
    fw.csr.ValidBeforeAction = 1
    fw.csr.ValidBeforeActionStatus = 0
    fw.hot_upgrade_failed_process = 0
    fw.read_signal_regs = { { Reg = 0x55 } }
    fw.restore_regs = nil
    fw.upgrade_gpio_index = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.ERR)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_data_persistence_fail_with_fallback()
    local fw = create_mock_fw()
    fw.csr.ValidBeforeAction = 1
    fw.csr.ValidBeforeActionStatus = 0
    fw.hot_upgrade_failed_process = 1
    fw.read_signal_regs = { { Reg = 0x55 } }
    fw.restore_regs = nil
    fw.upgrade_gpio_index = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.NORMAL_UPGRADE)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_restore_type1_fail()
    local fw = create_mock_fw()
    fw.read_signal_regs = { { Reg = 0x55 } }
    fw.restore_regs = {
        { RestoreType = 1, RestoreValueState = 1, RestoreValue = 100 }
    }
    fw.hot_upgrade_failed_process = 0
    fw.csr.ValidBeforeAction = 255
    fw.upgrade_gpio_index = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.ERR)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_restore_type1_fail_with_fallback()
    local fw = create_mock_fw()
    fw.read_signal_regs = nil
    fw.restore_regs = {
        { RestoreType = 1, RestoreValueState = 1, RestoreValue = 100 }
    }
    fw.hot_upgrade_failed_process = 1
    fw.csr.WriteSignalReg = nil
    fw.csr.ValidBeforeAction = 255
    fw.upgrade_gpio_index = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.NORMAL_UPGRADE)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_restore_regs_type_other()
    local fw = create_mock_fw()
    fw.read_signal_regs = nil
    fw.restore_regs = {
        { RestoreType = 2, RestoreValueState = 0, RestoreValue = 100 }
    }
    fw.csr.WriteSignalReg = nil
    fw.csr.ValidBeforeAction = 255
    fw.upgrade_gpio_index = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.OK)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_write_signal_reg_first_fail()
    local fw = create_mock_fw()
    local write_count = 0
    fw.csr.WriteSignalReg = function()
        write_count = write_count + 1
        if write_count == 1 then
            error('write 0 failed')
        end
    end
    fw.csr.WriteSignalReg = 1
    fw.hot_upgrade_failed_process = 0
    fw.read_signal_regs = { { Reg = 0x55 } }
    fw.restore_regs = nil
    fw.upgrade_gpio_index = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.ERR)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_gpio_write_fail()
    local original_gpio_new = gpio.new
    gpio.new = function()
        return {
            write = function(self, gpio_index, value)
                if gpio_index == 100 then
                    error('gpio write failed')
                end
            end
        }
    end
    
    local fw = create_mock_fw()
    fw.upgrade_gpio_index = 100
    fw.read_signal_regs = { { Reg = 0x55 } }
    fw.restore_regs = nil
    fw.csr.ValidBeforeAction = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    
    gpio.new = original_gpio_new
    lu.assertEquals(ret, defs.RET.ERR)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_wait_signal_reg_timeout()
    local fw = create_mock_fw()
    fw.read_signal_regs = { { Reg = 0xAA } }
    fw.hot_upgrade_failed_process = 0
    fw.csr.ValidBeforeAction = 255
    fw.upgrade_gpio_index = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.ERR)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_wait_signal_reg_timeout_with_fallback()
    local fw = create_mock_fw()
    fw.read_signal_regs = { { Reg = 0xAA } }
    fw.hot_upgrade_failed_process = 1
    fw.csr.ValidBeforeAction = 255
    fw.upgrade_gpio_index = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.NORMAL_UPGRADE)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_handshake_after_fail()
    local fw = create_mock_fw()
    fw.read_signal_regs = { { Reg = 0x55 } }
    fw.restore_regs = {
        { RestoreType = 0, RestoreValueState = 0, RestoreValue = 100, RestoreReg = { value = 0 } }
    }
    fw.csr.ValidBeforeAction = 255
    fw.upgrade_gpio_index = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.ERR)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_bios_timeout()
    local fw = create_mock_fw()
    fw.prepare_hot_upgrade = { 'WaitBiosStart' }
    fw.hot_upgrade_failed_process = 0
    fw.read_signal_regs = nil
    fw.restore_regs = nil
    fw.csr.ValidBeforeAction = 255
    fw.csr.WriteSignalReg = nil
    fw.upgrade_gpio_index = 255
    
    local original_client_foreach = client.ForeachSmBiosObjects
    client.ForeachSmBiosObjects = function(self, callback)
        callback({ SmBiosStatus = 0 })
    end
    
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    
    client.ForeachSmBiosObjects = original_client_foreach
    lu.assertEquals(ret, defs.RET.ERR)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_bios_timeout_with_fallback()
    local fw = create_mock_fw()
    fw.prepare_hot_upgrade = { 'WaitBiosStart' }
    fw.hot_upgrade_failed_process = 1
    fw.read_signal_regs = nil
    fw.restore_regs = nil
    fw.csr.ValidBeforeAction = 255
    fw.csr.WriteSignalReg = nil
    fw.upgrade_gpio_index = 255
    
    local original_client_foreach = client.ForeachSmBiosObjects
    client.ForeachSmBiosObjects = function(self, callback)
        callback({ SmBiosStatus = 0 })
    end
    
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    
    client.ForeachSmBiosObjects = original_client_foreach
    lu.assertEquals(ret, defs.RET.NORMAL_UPGRADE)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_no_signal_regs_config()
    local fw = create_mock_fw()
    fw.read_signal_regs = nil
    fw.csr.WriteSignalReg = nil
    fw.restore_regs = nil
    fw.csr.ValidBeforeAction = 255
    fw.upgrade_gpio_index = 255
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    lu.assertEquals(ret, defs.RET.OK)
end

function TestHotUpgradeProcess:test_hot_upgrade_cpld_full_success_with_all_config()
    local fw = create_mock_fw()
    fw.prepare_hot_upgrade = {}
    fw.csr.ValidBeforeAction = 255
    fw.csr.ValidBeforeActionStatus = 255
    fw.csr.WriteSignalReg = nil
    fw.read_signal_regs = nil
    fw.restore_regs = nil
    fw.upgrade_gpio_index = 255
    
    local original_client_foreach = client.ForeachSmBiosObjects
    client.ForeachSmBiosObjects = function(self, callback)
        callback({ SmBiosStatus = 2 })
    end
    
    local cfg = create_mock_cfg()
    local ret = hot_upgrade_process:hot_upgrade_cpld(fw, cfg, '/test/path/', {1})
    
    client.ForeachSmBiosObjects = original_client_foreach
    lu.assertEquals(ret, defs.RET.OK)
end

function TestHotUpgradeProcess:test_hot_upgrade_process_not_supported()
    local original_upgrade_logic_fw = process_comm_func.upgrade_logic_fw
    local original_process_upgrade = process.upgrade_component_cpld
    
    process_comm_func.upgrade_logic_fw = function(system_id, fw_list, cfg_list, file_path, handler, params)
        local handler_ret = handler(fw_list[1], cfg_list[1], file_path, params)
        return handler_ret, false
    end
    
    process.upgrade_component_cpld = function(db, system_id, fw_list, cfg_list, file_path, upgrade_list, hot_upgrade, parameters, firmware_type)
        return defs.RET.SAME_VERSION, false
    end
    
    local fw = create_mock_fw()
    fw.csr.HotUpgradeSupport = 0
    local fw_list = { fw }
    local cfg_list = { create_mock_cfg() }
    local ret, _ = hot_upgrade_process:hot_upgrade_process(nil, 1, fw_list, cfg_list, '/test/path/Firmware', {1}, false, {}, 'CPLD')
    
    process_comm_func.upgrade_logic_fw = original_upgrade_logic_fw
    process.upgrade_component_cpld = original_process_upgrade
    lu.assertEquals(ret, defs.RET.SAME_VERSION)
end