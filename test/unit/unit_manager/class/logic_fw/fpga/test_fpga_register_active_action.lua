-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- A copy of Mulan PSL v2 is at: http://license.coscl.org.cn/MulanPSL2

local lu = require 'luaunit'
local skynet = require 'skynet'

local fpga_signal = require 'unit_manager.class.logic_fw.fpga.fpga_signal'
local fpga_upgrade = require 'unit_manager.class.logic_fw.fpga.fpga_upgrade'
local fw_mgmt_client = require 'general_hardware.client'
local factory = require 'factory'
local context = require 'mc.context'
local fw_info_collector = require 'upgrade_subject.fw_info_collector'

local function reg_list_to_map(reg_list)
    local map = {}
    for _, item in ipairs(reg_list or {}) do
        map[item.Key] = item.Value
    end
    return map
end

TestFpgaRegisterActiveAction = {}

function TestFpgaRegisterActiveAction:setupClass()
    self.old_skynet_fork = skynet.fork
    self.old_skynet_fork_once = skynet.fork_once
    self.old_factory_get_obj = factory.get_obj

    self.old_get_hpm_version = fw_info_collector.get_hpm_version
    self.old_get_register_info = fw_info_collector.get_register_info_from_fw_info_list
    self.old_clean = fw_info_collector.clean

    self.old_register_active_action = fw_mgmt_client.FirmwareActiveFirmwareActiveRegisterActiveAction
    self.old_finish_upgrade = fpga_upgrade.finish_upgrade

    -- 避免并发/业务逻辑干扰：只验证 register_active_action 的参数组装
    skynet.fork = function()
    end
    skynet.fork_once = function(cb)
        if cb then
            cb()
        end
    end

    factory.get_obj = function()
        return { logic_fw = {}, exp_boards = {} }
    end

    fpga_upgrade.finish_upgrade = function()
        return true
    end

    -- 统一打桩：测试用例只需要修改 self.mock_* 数据
    self.mock_hpm_version = ''
    self.mock_component_id = 0
    self.mock_component_id_ex = 0
    self.mock_uid_list = {}
    self.mock_related_item_list = {}

    fw_info_collector.get_hpm_version = function(_, _task_id)
        return self.mock_hpm_version
    end
    fw_info_collector.get_register_info_from_fw_info_list = function(_, _task_id)
        return self.mock_component_id, self.mock_component_id_ex, self.mock_uid_list, self.mock_related_item_list
    end
    fw_info_collector.clean = function(_, _task_id)
        self.cleaned_task_id = _task_id
    end
    fw_mgmt_client.FirmwareActiveFirmwareActiveRegisterActiveAction = function(_, _, reg_list)
        self.called = true
        self.params = reg_list
    end
end

function TestFpgaRegisterActiveAction:teardownClass()
    skynet.fork = self.old_skynet_fork
    skynet.fork_once = self.old_skynet_fork_once
    factory.get_obj = self.old_factory_get_obj

    fw_info_collector.get_hpm_version = self.old_get_hpm_version
    fw_info_collector.get_register_info_from_fw_info_list = self.old_get_register_info
    fw_info_collector.clean = self.old_clean
    fw_mgmt_client.FirmwareActiveFirmwareActiveRegisterActiveAction = self.old_register_active_action
    fpga_upgrade.finish_upgrade = self.old_finish_upgrade
end

function TestFpgaRegisterActiveAction:setUp()
    self.called = false
    self.params = nil
    self.cleaned_task_id = nil

    self.mock_hpm_version = ''
    self.mock_component_id = 0
    self.mock_component_id_ex = 0
    self.mock_uid_list = {}
    self.mock_related_item_list = {}

    fpga_signal.is_need_register_active = false
end

function TestFpgaRegisterActiveAction:test_upgrade_finish_callback_register_active_action()
    local task_id = 1201
    local hpm_version = '1.2.3'
    local component_id, component_id_ex = 11, 22
    local uid_list = { 'u1', 'u2' }
    local related_item_list = { 't1' }

    self.mock_hpm_version = hpm_version
    self.mock_component_id = component_id
    self.mock_component_id_ex = component_id_ex
    self.mock_uid_list = uid_list
    self.mock_related_item_list = related_item_list

    fpga_signal.is_need_register_active = true
    local ok = pcall(fpga_signal.upgrade_finish_callback, context.new(), 1, 'FPGA',
        { TaskId = task_id })
    lu.assertEquals(ok, true)
    lu.assertEquals(fpga_signal.is_need_register_active, false)
    lu.assertEquals(self.called, true)
    lu.assertEquals(self.cleaned_task_id, task_id)

    local map = reg_list_to_map(self.params)
    lu.assertEquals(map.FirmwareId, 'FPGA')
    lu.assertEquals(map.FirmwareType, 'FPGA')
    lu.assertEquals(map.ActiveCondition, 'ChassisPowerOff')
    lu.assertEquals(map.ActiveMode, 'None')
    lu.assertEquals(map.ActiveStatus, 'Idle')

    lu.assertEquals(map.TargetVersion, hpm_version)
    lu.assertEquals(map.ComponentID, component_id)
    lu.assertEquals(map.SubComponentID, component_id_ex)
    lu.assertEquals(map.TargetUIDs, uid_list)
    lu.assertEquals(map.Targets, related_item_list)
end

return

