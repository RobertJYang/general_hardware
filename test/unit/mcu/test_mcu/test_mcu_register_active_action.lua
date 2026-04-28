-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- A copy of Mulan PSL v2 is at: http://license.coscl.org.cn/MulanPSL2

local lu = require 'luaunit'
local skynet = require 'skynet'

local upgrade_service_mcu = require 'mcu.upgrade.upgrade_service.upgrade_service_mcu'
local upgrade_service_comm = require 'mcu.upgrade.upgrade_service.upgrade_service_comm'
local fw_mgmt = require 'general_hardware.client'
local fructl = require 'mcu.upgrade.fructl_handler'
local fw_info_collector = require 'upgrade_subject.fw_info_collector'
local MCU_ENUMS = require 'mcu.enum.mcu_enums'

local function reg_list_to_map(reg_list)
    local map = {}
    for _, item in ipairs(reg_list or {}) do
        map[item.Key] = item.Value
    end
    return map
end

TestMcuRegisterActiveAction = {}

function TestMcuRegisterActiveAction:setupClass()
    self.old_skynet_fork = skynet.fork
    self.old_upgrade_finish = upgrade_service_comm.upgrade_finish
    self.old_update_finish_reply = fw_mgmt.UpdateServiceUpdateServiceFinishReply
    self.old_register_action = fw_mgmt.FirmwareActiveFirmwareActiveRegisterActiveAction

    self.old_is_multihost_type = fructl.is_multihost_type
    self.old_get_hpm_version = fw_info_collector.get_hpm_version
    self.old_get_register_info = fw_info_collector.get_register_info_from_fw_info_list
    self.old_clean = fw_info_collector.clean

    -- 让 on_upgrade_finish 同步执行，便于断言
    skynet.fork = function(cb)
        if cb then
            cb()
        end
    end

    upgrade_service_comm.upgrade_finish = function()
        return true
    end

    fw_mgmt.UpdateServiceUpdateServiceFinishReply = function()
    end

    -- 统一打桩：测试用例只需要修改 self.mock_* 数据
    self.mock_hpm_version = ''
    self.mock_component_id = 0
    self.mock_component_id_ex = 0
    self.mock_uid_list = {}
    self.mock_related_item_list = {}

    fructl.is_multihost_type = function(bus)
        return bus and bus.is_multihost or false
    end

    fw_info_collector.get_hpm_version = function(_, _task_id)
        return self.mock_hpm_version
    end
    fw_info_collector.get_register_info_from_fw_info_list = function(_, _task_id)
        return self.mock_component_id, self.mock_component_id_ex, self.mock_uid_list, self.mock_related_item_list
    end
    fw_info_collector.clean = function(_, _task_id)
        self.cleaned_task_id = _task_id
    end

    fw_mgmt.FirmwareActiveFirmwareActiveRegisterActiveAction = function(_, _, reg_list)
        self.called = true
        self.params = reg_list
    end
end

function TestMcuRegisterActiveAction:teardownClass()
    skynet.fork = self.old_skynet_fork
    upgrade_service_comm.upgrade_finish = self.old_upgrade_finish
    fw_mgmt.UpdateServiceUpdateServiceFinishReply = self.old_update_finish_reply
    fw_mgmt.FirmwareActiveFirmwareActiveRegisterActiveAction = self.old_register_action

    fructl.is_multihost_type = self.old_is_multihost_type
    fw_info_collector.get_hpm_version = self.old_get_hpm_version
    fw_info_collector.get_register_info_from_fw_info_list = self.old_get_register_info
    fw_info_collector.clean = self.old_clean
end

function TestMcuRegisterActiveAction:setUp()
    local inst = upgrade_service_mcu.get_instance()
    inst.cfgs = { Firmware1 = {} }
    inst.upgrade_list = {}
    inst.upgrade_final_ret = 0
    inst.bus = { is_multihost = false }

    self.called = false
    self.params = nil
    self.cleaned_task_id = nil

    self.mock_hpm_version = ''
    self.mock_component_id = 0
    self.mock_component_id_ex = 0
    self.mock_uid_list = {}
    self.mock_related_item_list = {}
end

function TestMcuRegisterActiveAction:test_register_resetac_multihost()
    local inst = upgrade_service_mcu.get_instance()

    inst.bus = { is_multihost = true }
    inst.upgrade_list = {
        {
            query_active_mode = function()
                return MCU_ENUMS.RESETAC
            end
        }
    }

    self.mock_hpm_version = '9.9.9'
    self.mock_component_id = 35
    self.mock_component_id_ex = 1
    self.mock_uid_list = { '111' }
    self.mock_related_item_list = { 't1' }

    local ok = pcall(function()
        inst:on_upgrade_finish(1, 'Mcu', { TaskId = 7 })
    end)
    lu.assertEquals(ok, true)
    lu.assertEquals(self.called, true)
    lu.assertEquals(self.cleaned_task_id, 7)

    local map = reg_list_to_map(self.params)
    lu.assertEquals(map.FirmwareId, 'MCU')
    lu.assertEquals(map.FirmwareType, 'MCU')
    lu.assertEquals(map.ActiveCondition, 'ChassisPowerOff')
    lu.assertEquals(map.ActiveMode, 'ResetAC')
    lu.assertEquals(map.ActiveStatus, 'Ready')

    lu.assertEquals(map.TargetVersion, '9.9.9')
    lu.assertEquals(map.ComponentID, 35)
    lu.assertEquals(map.SubComponentID, 1)
    lu.assertEquals(map.TargetUIDs, { '111' })
    lu.assertEquals(map.Targets, { 't1' })
end

function TestMcuRegisterActiveAction:test_no_register_when_not_resetac()
    local inst = upgrade_service_mcu.get_instance()

    inst.bus = { is_multihost = false }
    inst.upgrade_list = {
        {
            query_active_mode = function()
                return 999
            end
        }
    }

    self.mock_hpm_version = '9.9.9'
    self.mock_component_id = 35
    self.mock_component_id_ex = 1
    self.mock_uid_list = { '111' }
    self.mock_related_item_list = { 't1' }

    local ok = pcall(function()
        inst:on_upgrade_finish(1, 'Mcu', { TaskId = 8 })
    end)
    lu.assertEquals(ok, true)
    lu.assertEquals(self.called, false)
    lu.assertEquals(self.cleaned_task_id, 8)
end

return

