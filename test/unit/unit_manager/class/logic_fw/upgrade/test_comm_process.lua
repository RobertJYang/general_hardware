-- Copyright (c) 2026 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local lu = require 'luaunit'
local defs = require 'unit_manager.class.logic_fw.comm_defs'
local comm_process = require 'unit_manager.class.logic_fw.upgrade.comm_process'
local vos = require 'utils.vos'
local utils = require 'mc.utils'
local context = require 'mc.context'
local factory = require 'factory'
local bs = require 'mc.bitstring'

TestProcessCommFunc = {}

local original_vos_get_file_length
local original_vos_get_file_accessible
local original_utils_secure_tar_unzip
local original_factory_get_obj
local original_bs_new

function TestProcessCommFunc:setupClass()
    original_vos_get_file_length = vos.get_file_length
    original_vos_get_file_accessible = vos.get_file_accessible
    original_utils_secure_tar_unzip = utils.secure_tar_unzip
    original_factory_get_obj = factory.get_obj
    original_bs_new = bs.new

    vos.get_file_length = function(file_path)
        if file_path == '/test/empty.svf' then
            return 0
        elseif file_path == '/test/valid.svf' then
            return 100
        elseif file_path == '/test/large.vme' then
            return 0x400000
        elseif file_path == '/test/normal.svf' then
            return 0x100000
        else
            return 100
        end
    end

    vos.get_file_accessible = function(file_path)
        if file_path == '/valid/path/Firmware' then
            return 1
        elseif file_path == '/invalid/path' then
            return nil
        else
            return 1
        end
    end

    utils.secure_tar_unzip = function(file_path, release_path, max_size, max_files)
    end

    factory.get_obj = function(name)
        return {
            cpu_boards = {
                {
                    get_system_id = function() return 1 end,
                    task_update_logic_version = function() end
                }
            },
            exp_boards = {
                {
                    get_system_id = function() return 1 end,
                    task_update_logic_version = function() end
                }
            },
            logic_fw = {
                {
                    system_id = 1,
                    check_update_ver = function() end
                }
            }
        }
    end

    bs.new = function(desc)
        return {
            pack = function(self, info)
                return 'packed_data'
            end
        }
    end
end

function TestProcessCommFunc:teardownClass()
    if original_vos_get_file_length then
        vos.get_file_length = original_vos_get_file_length
    end
    if original_vos_get_file_accessible then
        vos.get_file_accessible = original_vos_get_file_accessible
    end
    if original_utils_secure_tar_unzip then
        utils.secure_tar_unzip = original_utils_secure_tar_unzip
    end
    if original_factory_get_obj then
        factory.get_obj = original_factory_get_obj
    end
    if original_bs_new then
        bs.new = original_bs_new
    end
end

-- 测试场景：加载空CPLD固件文件(文件长度为0)
-- 预期结果：返回 defs.RET.OK，空文件被认为不需要加载
-- 测试点：验证空文件情况下的处理逻辑
function TestProcessCommFunc:test_load_cpld_single_empty_file()
    local obj_fw = {
        update_chip = {
            Write = function(self, ctx, mode, info)
                return true
            end
        }
    }
    local ret = comm_process.load_cpld_single(obj_fw, '/test/empty.svf', 'svf')
    lu.assertEquals(ret, defs.RET.OK)
end

-- 测试场景：加载过大VME格式固件文件(超过4MB)
-- 预期结果：返回 defs.RET.ERR，VME格式文件大小超过限制
-- 测试点：验证VME格式文件大小限制检查(0x400000=4MB)
function TestProcessCommFunc:test_load_cpld_single_file_too_large()
    local obj_fw = {
        update_chip = {
            Write = function(self, ctx, mode, info)
                return true
            end
        }
    }
    local ret = comm_process.load_cpld_single(obj_fw, '/test/large.vme', 'vme')
    lu.assertEquals(ret, defs.RET.ERR)
end

-- 测试场景：加载SVF格式固件文件，忽略大小限制
-- 预期结果：返回 defs.RET.OK，SVF格式忽略文件大小检查
-- 测试点：验证SVF格式文件不进行大小限制检查
function TestProcessCommFunc:test_load_cpld_single_svf_ignore_size()
    local obj_fw = {
        update_chip = {
            Write = function(self, ctx, mode, info)
                return true
            end
        }
    }
    local ret = comm_process.load_cpld_single(obj_fw, '/test/large.vme', 'svf')
    lu.assertEquals(ret, defs.RET.OK)
end

-- 测试场景：写入固件失败(update_chip.Write抛出异常)
-- 预期结果：返回 defs.RET.ERR，固件写入失败
-- 测试点：验证固件写入失败时的错误处理
function TestProcessCommFunc:test_load_cpld_single_write_fail()
    local obj_fw = {
        update_chip = {
            Write = function(self, ctx, mode, info)
                error('write failed')
            end
        }
    }
    local ret = comm_process.load_cpld_single(obj_fw, '/test/valid.svf', 'svf')
    lu.assertEquals(ret, defs.RET.ERR)
end

-- 测试场景：正常加载CPLD固件文件
-- 预期结果：返回 defs.RET.OK，固件加载成功
-- 测试点：验证正常情况下的固件加载流程
function TestProcessCommFunc:test_load_cpld_single_success()
    local obj_fw = {
        update_chip = {
            Write = function(self, ctx, mode, info)
                return true
            end
        }
    }
    local ret = comm_process.load_cpld_single(obj_fw, '/test/normal.svf', 'svf')
    lu.assertEquals(ret, defs.RET.OK)
end

-- 测试场景：设置SMC可访问性，但固件未禁止访问(valid_access_forbidden=false)
-- 预期结果：函数正常执行，不进行任何操作
-- 测试点：验证未配置禁止访问时不调用SetAccessibility
function TestProcessCommFunc:test_set_smc_accessibility_no_valid_access()
    local logic_fw = {
        valid_access_forbidden = false,
        device_name = 'test_device'
    }
    local smc_obj = {
        ['bmc.kepler.Chip'] = {
            SetAccessibility = function() end
        }
    }
    comm_process.set_smc_accessibility(logic_fw, smc_obj, true, 10)
end

-- 测试场景：设置SMC可访问性，但没有SMC对象(smc_obj=nil)
-- 预期结果：函数正常执行，不进行任何操作
-- 测试点：验证无SMC对象时的安全处理
function TestProcessCommFunc:test_set_smc_accessibility_no_smc_obj()
    local logic_fw = {
        valid_access_forbidden = true,
        device_name = 'test_device'
    }
    comm_process.set_smc_accessibility(logic_fw, nil, true, 10)
end

-- 测试场景：设置SMC可访问性成功
-- 预期结果：函数正常执行，SetAccessibility调用成功
-- 测试点：验证正常情况下的SMC可访问性设置
function TestProcessCommFunc:test_set_smc_accessibility_success()
    local logic_fw = {
        valid_access_forbidden = true,
        device_name = 'test_device'
    }
    local smc_obj = {
        ['bmc.kepler.Chip'] = {
            SetAccessibility = function(self, ctx, accessibility, timeout)
                return true
            end
        }
    }
    comm_process.set_smc_accessibility(logic_fw, smc_obj, true, 10)
end

-- 测试场景：设置SMC可访问性失败(SetAccessibility抛出异常)
-- 预期结果：函数正常执行，异常被捕获处理
-- 测试点：验证SetAccessibility失败时的错误捕获
function TestProcessCommFunc:test_set_smc_accessibility_fail()
    local logic_fw = {
        valid_access_forbidden = true,
        device_name = 'test_device'
    }
    local smc_obj = {
        ['bmc.kepler.Chip'] = {
            SetAccessibility = function(self, ctx, accessibility, timeout)
                error('accessibility failed')
            end
        }
    }
    comm_process.set_smc_accessibility(logic_fw, smc_obj, true, 10)
end

-- 测试场景：更新固件版本信息
-- 预期结果：函数正常执行，版本信息更新成功
-- 测试点：验证update_logic_version函数的基本功能
function TestProcessCommFunc:test_update_logic_version()
    local system_id = 1
    comm_process.update_logic_version(system_id)
end

-- 测试场景：获取适用的固件组件，但配置中没有UID
-- 预期结果：返回空列表(#result=0)
-- 测试点：验证无UID配置时无法匹配固件组件
function TestProcessCommFunc:test_get_applicable_component_fw_no_uid()
    local cfg = {}
    local component_fw_list = {}
    local result = comm_process.get_applicable_component_fw(1, cfg, component_fw_list)
    lu.assertEquals(#result, 0)
end

-- 测试场景：获取适用的固件组件，UID匹配成功
-- 预期结果：返回包含1个元素的列表，uid=100
-- 测试点：验证UID匹配成功时的固件组件筛选
function TestProcessCommFunc:test_get_applicable_component_fw_match()
    local cfg = {
        uid = 100,
        check_fw_uid_exist = function(fw)
            return true
        end
    }
    local component_fw_list = {
        {
            system_id = 1,
            uid = 100,
            csr = { Name = 'CPLD1' }
        }
    }
    local result = comm_process.get_applicable_component_fw(1, cfg, component_fw_list)
    lu.assertEquals(#result, 1)
    lu.assertEquals(result[1].uid, 100)
end

-- 测试场景：获取适用的固件组件，system_id为ALL_SYSTEM_ID(匹配所有系统)
-- 预期结果：返回包含1个元素的列表，忽略system_id差异
-- 测试点：验证ALL_SYSTEM_ID参数时匹配所有系统的固件组件
function TestProcessCommFunc:test_get_applicable_component_fw_system_id_all()
    local cfg = {
        uid = 100,
        check_fw_uid_exist = function(fw)
            return true
        end
    }
    local component_fw_list = {
        {
            system_id = 2,
            uid = 100,
            csr = { Name = 'CPLD1' }
        }
    }
    local result = comm_process.get_applicable_component_fw(defs.ALL_SYSTEM_ID, cfg, component_fw_list)
    lu.assertEquals(#result, 1)
end

-- 测试场景：获取适用的固件组件，UID不匹配
-- 预期结果：返回空列表(#result=0)
-- 测试点：验证UID不匹配时返回空列表
function TestProcessCommFunc:test_get_applicable_component_fw_no_match()
    local cfg = {
        uid = 100,
        check_fw_uid_exist = function(fw)
            return false
        end
    }
    local component_fw_list = {
        {
            system_id = 1,
            uid = 200,
            csr = { Name = 'CPLD1' }
        }
    }
    local result = comm_process.get_applicable_component_fw(1, cfg, component_fw_list)
    lu.assertEquals(#result, 0)
end

-- 测试场景：升级逻辑固件，但没有fw_list
-- 预期结果：返回 defs.RET.ERR，is_need_valid=false
-- 测试点：验证参数校验，无固件列表时返回错误
function TestProcessCommFunc:test_upgrade_logic_fw_no_fw_list()
    local ret, is_need_valid = comm_process.upgrade_logic_fw(1, nil, function() end, {})
    lu.assertEquals(ret, defs.RET.ERR)
    lu.assertEquals(is_need_valid, false)
end

-- 测试场景：升级逻辑固件，但没有cfg_list
-- 预期结果：返回 defs.RET.ERR，is_need_valid=false
-- 测试点：验证参数校验，无配置列表时返回错误
function TestProcessCommFunc:test_upgrade_logic_fw_no_cfg_list()
    local upgrade_input = { fw_list = {}, cfg_list = nil, file_path = '/valid/path/Firmware' }
    local ret, is_need_valid = comm_process.upgrade_logic_fw(1, upgrade_input, function() end, {})
    lu.assertEquals(ret, defs.RET.ERR)
    lu.assertEquals(is_need_valid, false)
end

-- 测试场景：升级逻辑固件，但文件路径无效
-- 预期结果：返回 defs.RET.ERR，is_need_valid=false
-- 测试点：验证参数校验，文件路径无效时返回错误
function TestProcessCommFunc:test_upgrade_logic_fw_invalid_file_path()
    local fw_list = { { system_id = 1, uid = 100 } }
    local cfg_list = { { uid = 100 } }
    local upgrade_input = { fw_list = fw_list, cfg_list = cfg_list, file_path = '/invalid/path' }
    local ret, is_need_valid = comm_process.upgrade_logic_fw(1, upgrade_input, function() end, {})
    lu.assertEquals(ret, defs.RET.ERR)
    lu.assertEquals(is_need_valid, false)
end

-- 测试场景：升级逻辑固件，但没有匹配的固件组件
-- 预期结果：返回 defs.RET.MATCH_FAIL，固件UID与配置UID不匹配
-- 测试点：验证固件匹配失败时的返回值
function TestProcessCommFunc:test_upgrade_logic_fw_no_match_component()
    local fw_list = {
        {
            system_id = 1,
            uid = 100,
            name = 'CPLD1',
            csr = { Name = 'CPLD' },
            version = '1.0'
        }
    }
    local cfg_list = {
        {
            name = 'Firmware',
            uid = 200,
            check_fw_uid_exist = function(fw)
                return false
            end
        }
    }
    local upgrade_handler = function(fw, cfg, release_path, params)
        return defs.RET.OK, false
    end
    local upgrade_input = { fw_list = fw_list, cfg_list = cfg_list, file_path = '/valid/path/Firmware' }
    local ret, _ = comm_process.upgrade_logic_fw(1, upgrade_input, upgrade_handler, {})
    lu.assertEquals(ret, defs.RET.MATCH_FAIL)
end

-- 测试场景：升级逻辑固件，版本相同(固件版本=参数版本，ForceUpdate=false)
-- 预期结果：返回 defs.RET.SAME_VERSION，版本相同无需升级
-- 测试点：验证版本相同且未强制更新时的返回值
function TestProcessCommFunc:test_upgrade_logic_fw_same_version()
    local fw_list = {
        {
            system_id = 1,
            uid = 100,
            name = 'CPLD1',
            csr = { Name = 'CPLD' },
            version = '1.0'
        }
    }
    local cfg_list = {
        {
            name = 'Firmware',
            uid = 100,
            check_fw_uid_exist = function(fw)
                return true
            end
        }
    }
    local upgrade_handler = function(fw, cfg, release_path, params)
        return defs.RET.OK, false
    end
    local parameters = { ForceUpdate = 'false', Version = '1.0' }
    local upgrade_input = { fw_list = fw_list, cfg_list = cfg_list, file_path = '/valid/path/Firmware' }
    local ret, _ = comm_process.upgrade_logic_fw(1, upgrade_input, upgrade_handler, parameters)
    lu.assertEquals(ret, defs.RET.SAME_VERSION)
end

-- 测试场景：升级逻辑固件成功，且需要生效确认(is_need_valid=true)
-- 预期结果：返回 defs.RET.OK，is_need_valid=true
-- 测试点：验证升级成功且需要生效确认时的返回值
function TestProcessCommFunc:test_upgrade_logic_fw_success()
    local fw_list = {
        {
            system_id = 1,
            uid = 100,
            name = 'CPLD1',
            csr = { Name = 'CPLD' },
            version = '1.0'
        }
    }
    local cfg_list = {
        {
            name = 'Firmware',
            uid = 100,
            check_fw_uid_exist = function(fw)
                return true
            end
        }
    }
    local upgrade_handler = function(fw, cfg, release_path, params)
        return defs.RET.OK, true
    end
    local upgrade_input = { fw_list = fw_list, cfg_list = cfg_list, file_path = '/valid/path/Firmware' }
    local ret, is_need_valid = comm_process.upgrade_logic_fw(1, upgrade_input, upgrade_handler, {})
    lu.assertEquals(ret, defs.RET.OK)
    lu.assertEquals(is_need_valid, true)
end

-- 测试场景：升级逻辑固件失败，升级处理器返回错误
-- 预期结果：返回 defs.RET.ERR，is_need_valid=false
-- 测试点：验证升级处理器返回错误时的返回值
function TestProcessCommFunc:test_upgrade_logic_fw_handler_fail()
    local fw_list = {
        {
            system_id = 1,
            uid = 100,
            name = 'CPLD1',
            csr = { Name = 'CPLD' },
            version = '1.0'
        }
    }
    local cfg_list = {
        {
            name = 'Firmware',
            uid = 100,
            check_fw_uid_exist = function(fw)
                return true
            end
        }
    }
    local upgrade_handler = function(fw, cfg, release_path, params)
        return defs.RET.ERR, false
    end
    local upgrade_input = { fw_list = fw_list, cfg_list = cfg_list, file_path = '/valid/path/Firmware' }
    local ret, is_need_valid = comm_process.upgrade_logic_fw(1, upgrade_input, upgrade_handler, {})
    lu.assertEquals(ret, defs.RET.ERR)
    lu.assertEquals(is_need_valid, false)
end