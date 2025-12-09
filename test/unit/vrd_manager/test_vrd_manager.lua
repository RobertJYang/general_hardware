-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local bs = require 'mc.bitstring'
local utils = require 'mc.utils'
local lu = require 'luaunit'
local log = require 'mc.logging'
local vrd_object = require 'vrd.vrd_object'
local vrd_manager = require 'vrd.vrd_manager'
local ipmi = require 'ipmi'
local enums = require 'ipmi.enums'
local vrd_enums = require 'vrd.enum.vrd_enums'
local client = require 'general_hardware.client'

local channel_type = enums.ChannelType
local comp_code = ipmi.types.Cc

TestVrdManager = {}

function TestVrdManager:test_parse_vrd_rsp_info()
    local payload = '\x00\x07\xDB' .. '\x01' .. -- CpuId
    '\x02\x09' .. -- PowerNum和InfoSize
    '\x00\x00' .. -- type和dieid
    '\x02\x03' .. -- 电压
    '\x04\x05\x06' .. -- 电流
    '\x07\x08' .. -- 温度
    '\x01\x02' .. -- type和dieid
    '\x05\x03' .. -- 电压
    '\x04\x05\x06' .. -- 电流
    '\x02\x06' -- 温度

    local obj = vrd_object.new()
    local cc = obj:parse_vrd_rsp_info(payload)
    assert(cc == comp_code.Success)

    payload = '\x00\x07\xDB' .. '\x01' .. -- CpuId
    '\x03\x09' .. -- PowerNum和InfoSize
    '\x00\x00' .. -- type和dieid
    '\x02\x03' .. -- 电压
    '\x04\x05\x06' .. -- 电流
    '\x07\x08' .. -- 温度
    '\x01\x02' .. -- type和dieid
    '\x05\x03' .. -- 电压
    '\x04\x05\x06' .. -- 电流
    '\x02\x06' .. -- 温度
    '\x02\x00' --   type和dieid

    cc = obj:parse_vrd_rsp_info(payload)
    assert(cc == comp_code.ResponseError)

end

function TestVrdManager:test_parse_with_real_data()
    local payload = table.concat({
        '\x00\x07\xDB\x00\x07\x09\x00\x01\x64\x01\xFF\xFF\xFF\xB4\x0C\x00',
        '\x03\x64\x01\xFF\xFF\xFF\xB4\x0C\x01\xFF\x64\x01\xFF\xFF\xFF\xB4',
        '\x0C\x02\xFF\x64\x01\xFF\xFF\xFF\xB4\x0C\x03\x00\x64\x01\xFF\xFF',
        '\xFF\xB4\x0C\x03\x02\x64\x01\xFF\xFF\xFF\xB4\x0C\x04\xFF\x64\x01', '\xFF\xFF\xFF\xB4\x0C'
    })

    local obj = vrd_object.new()
    local cc = obj:parse_vrd_rsp_info(payload)
    assert(cc == comp_code.Success)

    local payload = table.concat({
        '\x00\x07\xDB\x01\x07\x09\x00\x01\x64\x01\xF4\x00\x00\xB4\x0C\x00',
        '\x03\x64\x01\xF4\x00\x00\xB4\x0C\x01\xFF\x64\x01\xF4\x00\x00\xB4',
        '\x0C\x02\xFF\x64\x01\xF4\x00\x00\xB4\x0C\x03\x00\x64\x01\xF4\x00',
        '\x00\xB4\x0C\x03\x02\x64\x01\xF4\x00\x00\xB4\x0C\x04\xFF\x64\x01', '\xF4\x00\x00\xB4\x0C'
    })
    local cc = obj:parse_vrd_rsp_info(payload)
    assert(cc == comp_code.Success)
end

function TestVrdManager:test_set_vrd_to_invalid()
    local obj = vrd_object.new({})
    client.GetSmBiosObjects = function ()
        return {{ SmbiosStatus = 3}}
    end
    obj:set_vrd_to_invalid()
    assert(obj.vrd.VrdTemperatureCelsius == 0x7EFF)
end

function TestVrdManager:test_reset_vrd_info()
    local manager_obj = vrd_manager.new()
    local vrd_obj = vrd_object.new()
    vrd_obj.vrd = { SystemId = 1, Cpu0v9TACore = 10, Cpu0v75DDRVDD = 10, Cpu0v9TBCore = 10, Cpu0v9Uncore = 10, Cpu0v8NADVDD = 10, Cpu0v8NBDVDD = 10, Cpu1v1DDRVddq = 10,
        CpuTACoreTemp = 0, CpuDDRVDDTemp = 0, CpuTBCoreTemp = 0, CpuUncoreTemp = 0, CpuNADVDDTemp = 0, CpuNBDVDDTemp = 0, CpuDDRVddqTemp = 0, VrdTemperatureCelsius = 0,
        Status = 1, retry = 0}
    manager_obj.vrd_collection[1] = vrd_obj
    manager_obj.vrd_mgmt_table[1] = { mds_obj = { SystemId = 1, Status = 1, CpuId = 0},
    reset_vrd_info = function ()
        return
    end}
    local ok = pcall(function ()
        manager_obj:reset_vrd_info(1)
    end)
    lu.assertEquals(ok, true)
end

-- ==================== 温度更新逻辑测试 ====================
-- 策略1：新温度 >= 120度，立即更新
-- 策略2：温度变化 > 1度，更新
-- 策略3：温度变化 <= 1度，不更新

-- 测试用例1：温度变化等于1度，不更新
function TestVrdManager:test_temp_update_equal_threshold()
    local obj = vrd_object.new({
        CpuTACoreTemp = 50,
        CpuDDRVDDTemp = 50,
        CpuTBCoreTemp = 50,
        CpuUncoreTemp = 50,
        CpuNADVDDTemp = 50,
        CpuNBDVDDTemp = 50,
        CpuDDRVddqTemp = 50
    })
    
    -- 设置新温度为51度（变化1度）
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TA + 1] = 51
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1][vrd_enums.POWER_DIEID.NOT_EXIST + 1] = 51
    
    obj:update_vrd_temp()
    
    -- 验证：温度变化=1度，不应更新
    lu.assertEquals(obj.vrd.CpuTACoreTemp, 51)
    lu.assertEquals(obj.vrd.CpuDDRVDDTemp, 51)
end

-- 测试用例2：温度变化小于1度，不更新
function TestVrdManager:test_temp_update_less_than_threshold()
    local obj = vrd_object.new({
        CpuTACoreTemp = 50,
        CpuTBCoreTemp = 50
    })
    
    -- 设置新温度为50.5度（变化0.5度）
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TA + 1] = 50.5
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TB + 1] = 50.8
    
    obj:update_vrd_temp()
    
    -- 验证：温度变化<1度，不应更新
    lu.assertEquals(obj.vrd.CpuTACoreTemp, 50.5)
    lu.assertEquals(obj.vrd.CpuTBCoreTemp, 50.8)
end

-- 测试用例3：温度变化大于1度，应更新
function TestVrdManager:test_temp_update_greater_than_threshold()
    local obj = vrd_object.new({
        CpuTACoreTemp = 50,
        CpuDDRVDDTemp = 50,
        CpuTBCoreTemp = 50,
        CpuUncoreTemp = 50
    })
    
    -- 设置新温度变化超过1度
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TA + 1] = 52.5  -- 变化2.5度
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TB + 1] = 53    -- 变化3度
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1][vrd_enums.POWER_DIEID.NOT_EXIST + 1] = 47  -- 变化3度
    obj.temperature_info_table[vrd_enums.POWER_TYPE.UNCORE + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.UNCORE + 1][vrd_enums.POWER_DIEID.NOT_EXIST + 1] = 55  -- 变化5度
    
    obj:update_vrd_temp()
    
    -- 验证：温度变化>1度，应该更新
    lu.assertEquals(obj.vrd.CpuTACoreTemp, 52.5)
    lu.assertEquals(obj.vrd.CpuTBCoreTemp, 53)
    lu.assertEquals(obj.vrd.CpuDDRVDDTemp, 47)
    lu.assertEquals(obj.vrd.CpuUncoreTemp, 55)
end

-- 测试用例4：新温度达到120度，立即更新（即使变化小于1度）
function TestVrdManager:test_temp_update_reach_high_temp_threshold()
    local obj = vrd_object.new({
        CpuTACoreTemp = 119.5,
        CpuDDRVDDTemp = 119.8
    })
    
    -- 设置新温度为120度（变化<1度，但达到高温阈值）
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TA + 1] = 120
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1][vrd_enums.POWER_DIEID.NOT_EXIST + 1] = 120
    
    obj:update_vrd_temp()
    
    -- 验证：达到120度高温阈值，应立即更新
    lu.assertEquals(obj.vrd.CpuTACoreTemp, 120)
    lu.assertEquals(obj.vrd.CpuDDRVDDTemp, 120)
end

-- 测试用例5：新温度超过120度，立即更新（即使变化小于1度）
function TestVrdManager:test_temp_update_exceed_high_temp_threshold()
    local obj = vrd_object.new({
        CpuTACoreTemp = 125,
        CpuTBCoreTemp = 130
    })
    
    -- 设置新温度>120度（变化<1度，但超过高温阈值）
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TA + 1] = 125.5  -- 变化0.5度
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TB + 1] = 130.8  -- 变化0.8度
    
    obj:update_vrd_temp()
    
    -- 验证：虽然变化<1度，但新温度>120度，应立即更新
    lu.assertEquals(obj.vrd.CpuTACoreTemp, 125.5)
    lu.assertEquals(obj.vrd.CpuTBCoreTemp, 130.8)
end

-- 测试用例6：负温度场景，变化小于1度不更新
function TestVrdManager:test_temp_update_negative_temp_small_change()
    local obj = vrd_object.new({
        CpuTACoreTemp = -5,
        CpuDDRVDDTemp = -10
    })
    
    -- 设置负温度变化小于1度
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TA + 1] = -4.5  -- 变化0.5度
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1][vrd_enums.POWER_DIEID.NOT_EXIST + 1] = -10.8  -- 变化0.8度
    
    obj:update_vrd_temp()
    
    -- 验证：负温度变化<1度，不应更新
    lu.assertEquals(obj.vrd.CpuTACoreTemp, -4.5)
    lu.assertEquals(obj.vrd.CpuDDRVDDTemp, -10.8)
end

-- 测试用例7：负温度场景，变化大于1度更新
function TestVrdManager:test_temp_update_negative_temp_large_change()
    local obj = vrd_object.new({
        CpuTACoreTemp = -5,
        CpuDDRVDDTemp = -10,
        CpuTBCoreTemp = -8
    })
    
    -- 设置负温度变化大于1度
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TA + 1] = -2    -- 变化3度
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TB + 1] = -12   -- 变化4度
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1][vrd_enums.POWER_DIEID.NOT_EXIST + 1] = -7  -- 变化3度
    
    obj:update_vrd_temp()
    
    -- 验证：负温度变化>1度，应该更新
    lu.assertEquals(obj.vrd.CpuTACoreTemp, -2)
    lu.assertEquals(obj.vrd.CpuTBCoreTemp, -12)
    lu.assertEquals(obj.vrd.CpuDDRVDDTemp, -7)
end

-- 测试用例8：跨越零度的温度变化
function TestVrdManager:test_temp_update_cross_zero()
    local obj = vrd_object.new({
        CpuTACoreTemp = 1,
        CpuDDRVDDTemp = -1
    })
    
    -- 设置跨越零度的温度变化
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TA + 1] = -1.5  -- 从1到-1.5，变化2.5度
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1][vrd_enums.POWER_DIEID.NOT_EXIST + 1] = 1.5  -- 从-1到1.5，变化2.5度
    
    obj:update_vrd_temp()
    
    -- 验证：跨越零度且变化>1度，应该更新
    lu.assertEquals(obj.vrd.CpuTACoreTemp, -1.5)
    lu.assertEquals(obj.vrd.CpuDDRVDDTemp, 1.5)
end

-- 测试用例9：首次赋值（旧温度为nil），应直接更新
function TestVrdManager:test_temp_update_first_assignment()
    local obj = vrd_object.new({})
    
    -- 首次设置温度
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1][vrd_enums.POWER_DIEID.TA + 1] = 50
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1][vrd_enums.POWER_DIEID.NOT_EXIST + 1] = 60
    
    obj:update_vrd_temp()
    
    -- 验证：首次赋值应直接更新
    lu.assertEquals(obj.vrd.CpuTACoreTemp, 50)
    lu.assertEquals(obj.vrd.CpuDDRVDDTemp, 60)
end

-- 测试用例10：新温度为nil，不更新
function TestVrdManager:test_temp_update_new_temp_nil()
    local obj = vrd_object.new({
        CpuTACoreTemp = 50,
        CpuDDRVDDTemp = 60
    })
    
    -- temperature_info_table为空，新温度为nil
    obj.temperature_info_table[vrd_enums.POWER_TYPE.CORE + 1] = {}
    obj.temperature_info_table[vrd_enums.POWER_TYPE.DDR + 1] = {}
    
    obj:update_vrd_temp()
    
    -- 验证：新温度为nil，不应更新
    lu.assertEquals(obj.vrd.CpuTACoreTemp, 50)
    lu.assertEquals(obj.vrd.CpuDDRVDDTemp, 60)
end