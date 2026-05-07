-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local npu_board = require 'unit_manager.class.unit.acu.npu_board'
local event = require 'infrastructure.event'
local lu = require 'luaunit'
local i3c = require 'protocol.i3c'
local mdb = require 'mc.mdb'
local utils = require 'mc.utils'
local utils_core = require 'utils.core'
local file_sec = require 'utils.file'
local vos = require 'utils.vos'

TestNpuBoard = {}

function TestNpuBoard:test_init_npu_board_health()
    event.get_latest_alarm_list = function()
        return true, {
            {
                ['EventName'] = 'SoCBoardMinorAlarm',
                ['ComponentName'] = 'NpuBoard1',
                ['MessageArgs'] = '["NpuBoard1", "", "", "Error Code: ", "0x80000001"]'
            }
        }
    end
    npu_board.mds_obj = {
        ['DeviceName'] = 'NpuBoard1'
    }
    npu_board:init_npu_board_health()
    lu.assertEquals(npu_board.health, 1)
    lu.assertEquals(npu_board.assert, 1)
    lu.assertEquals(npu_board.fault_code, '0x80000001')

    event.get_latest_alarm_list = function()
        return true, {
            {
                ['EventName'] = 'SoCBoardMinorAlarm',
                ['ComponentName'] = 'NpuBoard1',
                ['MessageArgs'] = '["NpuBoard1", "", "", "Error Code: ", ""]'
            }
        }
    end
    npu_board:init_npu_board_health()
    lu.assertEquals(npu_board.health, 0)
    lu.assertEquals(npu_board.assert, 0)
    lu.assertEquals(npu_board.fault_code, '')
end

function TestNpuBoard:test_generate_npuboard_event()
    local params = {
        ['assert'] = 1,
        ['fault_code'] = '0x80000001, 0x80000002, 0x80000003',
        ['health'] = 1
    }
    npu_board.mds_obj = {
        ['DeviceName'] = 'NpuBoard1',
        ['Name'] = 'IT23MBT23'
    }
    event.generate_event = function()
        return true
    end
    npu_board:generate_npuboard_event(params)
    lu.assertEquals(npu_board.health, 1)
    lu.assertEquals(npu_board.assert, 1)
    lu.assertEquals(npu_board.fault_code, '0x80000001, 0x80000002, 0x80000003')
end

function TestNpuBoard:test_monitor_npu_board_health()
    i3c.get_npu_board_health = function()
        return {
            ['health'] = 1,
            ['count'] = 1
        }
    end
    i3c.get_npuboard_error_code = function()
        return '0x80000001'
    end
    npu_board.get_prop = function(prop)
        return {
            ['path'] = '/bmc/kepler/Chip/Complex/Chip_0101'
        }
    end
    mdb.get_object = function()
        return {
            ['LockStatus'] = 0
        }
    end
    event.generate_event = function()
        return true
    end
    npu_board.health = 0
    npu_board.assert = 0
    npu_board.fault_code = ''
    npu_board:monitor_npu_board_health(i3c)
    lu.assertEquals(npu_board.health, 1)
    lu.assertEquals(npu_board.assert, 1)
    lu.assertEquals(npu_board.fault_code, '0x80000001')

    -- 告警码变化
    i3c.get_npuboard_error_code = function()
        return '0x80000001, 0x80000002, 0x80000003'
    end
    npu_board:monitor_npu_board_health(i3c)
    lu.assertEquals(npu_board.health, 1)
    lu.assertEquals(npu_board.assert, 1)
    lu.assertEquals(npu_board.fault_code, '0x80000001, 0x80000002, 0x80000003')

    -- 健康状态变化
    i3c.get_npu_board_health = function()
        return {
            ['health'] = 2,
            ['count'] = 1
        }
    end
    npu_board:monitor_npu_board_health(i3c)
    lu.assertEquals(npu_board.health, 2)
    lu.assertEquals(npu_board.assert, 1)
    lu.assertEquals(npu_board.fault_code, '0x80000001, 0x80000002, 0x80000003')

    i3c.get_npu_board_health = function()
        return {
            ['health'] = 0,
            ['count'] = 0
        }
    end
    npu_board:monitor_npu_board_health(i3c)
    lu.assertEquals(npu_board.health, 0)
    lu.assertEquals(npu_board.assert, 0)
    lu.assertEquals(npu_board.fault_code, '')

    -- 告警码为空
    i3c.get_npuboard_error_code = function()
        return ''
    end
    i3c.get_npu_board_health = function()
        return {
            ['health'] = 1,
            ['count'] = 0
        }
    end
    npu_board:monitor_npu_board_health(i3c)
    lu.assertEquals(npu_board.fault_code, 'Failed to get error code')
end

function TestNpuBoard:test_update_dump_log_permission()
    local mkdir_permission = nil
    local test_bus_type = 0

    local old_mkdir_with_parents = utils.mkdir_with_parents
    local old_get_prop = npu_board.get_prop
    local old_update_dump_info = npu_board.update_dump_info

    utils.mkdir_with_parents = function(path, permission)
        mkdir_permission = permission
        return true
    end

    npu_board.get_prop = function(prop)
        if prop == 'BusType' then
            return test_bus_type
        end
        return nil
    end

    npu_board.update_dump_info = function(self, log_type, file_path, bus_type)
    end

    npu_board.mds_obj = {
        ['DeviceName'] = 'test_device',
        ['Name'] = 'test_board'
    }

    npu_board:update_dump_log()

    lu.assertNotNil(mkdir_permission)
    lu.assertEquals(mkdir_permission, utils.S_IRWXU | utils.S_IRGRP | utils.S_IXGRP)

    utils.mkdir_with_parents = old_mkdir_with_parents
    npu_board.get_prop = old_get_prop
    npu_board.update_dump_info = old_update_dump_info
end
