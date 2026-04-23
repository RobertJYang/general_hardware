-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

-- Description: CPLD升级公共函数模块
local log = require 'mc.logging'
local vos = require 'utils.vos'
local defs = require 'unit_manager.class.logic_fw.comm_defs'
local bs = require 'mc.bitstring'
local context = require 'mc.context'
local utils = require 'mc.utils'
local factory = require 'factory'

local comm_process = {}

function comm_process.load_cpld_single(obj_fw, upg_file, file_type)
    local CPLD_UPGRADE_LOAD_MODE = 0
    local file_name_len = #upg_file
    local MAX_CPLD_LEN = 0x300000
    local file_len = vos.get_file_length(upg_file)
    if file_len == 0 then
        log:notice('file len is 0')
        return defs.RET.OK
    end
    if (file_len > MAX_CPLD_LEN or file_len < 0) and file_type ~= 'svf' then
        log:error('file len:0x%x(Max:0x%x) invalid!', file_len, MAX_CPLD_LEN)
        return defs.RET.ERR
    end
    log:notice('load file[0x%x]', file_len)
    local upg_info = {
        mode = CPLD_UPGRADE_LOAD_MODE,
        product_id = 0,
        board_id = 0,
        pcb = 0x43,
        component_id = 0,
        file_type = file_type,
        filename_len = file_name_len,
        filename = upg_file
    }
    local CPLD_UPG_FILE_DESC = string.format(
        '<<mode:4/unit:8, product_id:4/little-unit:8, ' ..
        'board_id:4/little-unit:8, ' ..
        'pcb:4/little-unit:8, component_id:4/little-unit:8, ' ..
        'file_type:3/string, filename_len:4/little-unit:8, filename:%d/binary>>',
        file_name_len)
    local info = bs.new(CPLD_UPG_FILE_DESC):pack(upg_info)
    local ok, error = pcall(obj_fw.update_chip.Write, obj_fw.update_chip,
        context.new(), 0, info)
    if not ok then
        log:error('[cpld]block_write fail:%s', error)
        return defs.RET.ERR
    end
    log:notice('[cpld]%s update success!', upg_file)
    return defs.RET.OK
end

function comm_process.set_smc_accessibility(logic_fw, smc_obj, accessibility, timeout)
    if not smc_obj or not smc_obj['bmc.kepler.Chip'] then
        return
    end

    log:notice('set %s smc chip accessibility %s start', logic_fw.device_name, accessibility)

    local ok, error_msg = pcall(smc_obj['bmc.kepler.Chip'].SetAccessibility, smc_obj['bmc.kepler.Chip'], context.new(), accessibility, timeout)
    if ok then
        log:notice('set %s smc chip accessibility %s successfully', logic_fw.device_name, accessibility)
    else
        log:warn('set %s smc chip accessibility %s failed, error: %s',
            logic_fw.device_name, accessibility, error_msg)
    end
end

function comm_process.update_logic_version(system_id)
    local manager = factory.get_obj("unit_manager")
    for _, v in pairs(manager.cpu_boards) do
        if v:get_system_id() == system_id then
            v:task_update_logic_version()
        end
    end
    for _, v in pairs(manager.exp_boards) do
        if v:get_system_id() == system_id then
            v:task_update_logic_version()
        end
    end
    if manager.logic_fw and type(manager.logic_fw) == "table" then
        for _, v in pairs(manager.logic_fw) do
            if v.system_id == system_id then
                v:check_update_ver()
            end
        end
    end
end

function comm_process.get_applicable_component_fw(system_id, cfg, component_fw_list)
    local update_obj_list = {}
    if not cfg.uid then
        log:error('unsupport firmware: uid not exist')
        return update_obj_list
    end
    for _, fw in ipairs(component_fw_list) do
        if (system_id == defs.ALL_SYSTEM_ID or system_id == fw.system_id) and
            cfg:check_fw_uid_exist(fw) then
            log:notice('cpld fw matched, system_id = %s, fw.uid = %s, fw.csr.Name = %s',
                system_id, fw.uid, fw.csr.Name)
            table.insert(update_obj_list, fw)
        end
    end
    return update_obj_list
end

function comm_process.upgrade_logic_fw(system_id, upgrade_input, upgrade_handler, parameters)
    if not upgrade_input then
        log:error('upgrade_input is nil')
        return defs.RET.ERR, false
    end
    
    local fw_list = upgrade_input.fw_list
    local cfg_list = upgrade_input.cfg_list
    local file_path = upgrade_input.file_path
    if not fw_list or not cfg_list then
        log:error('firmware or cfg not exist')
        return defs.RET.ERR, false
    end
    if (not file_path) or (not vos.get_file_accessible(file_path)) then
        log:error('error file_path')
        return defs.RET.ERR, false
    end

    local s, e = string.find(file_path, '/.+/')
    local release_path = string.sub(file_path, s, e)
    local fw_name = string.sub(file_path, e + 1, string.len(file_path))

    local upgrade_flag = false
    local one_fw_ret
    local final_ret = defs.RET.OK
    local is_need_valid = false

    for _, cfg in ipairs(cfg_list) do
        if cfg.name ~= fw_name then
            goto continue
        end
        local component_fw_list = comm_process.get_applicable_component_fw(system_id, cfg, fw_list)
        if #component_fw_list == 0 then
            log:error('no match component: firmware uid = %s', cfg.uid)
            return defs.RET.MATCH_FAIL, is_need_valid
        end
        utils.secure_tar_unzip(file_path, release_path, 0x6400000, 1024)
        log:notice('[cpld]get cpld packages successful')

        for _, fw in ipairs(component_fw_list) do
            if parameters.ForceUpdate and parameters.ForceUpdate == 'false' and parameters.Version == fw.version then
                log:warn('fw %s version is already %s', fw.name, fw.version)
                goto upgrade_continue
            end
            upgrade_flag = true
            one_fw_ret, is_need_valid = upgrade_handler(fw, cfg, release_path, parameters)
            if one_fw_ret ~= defs.RET.OK then
                final_ret = one_fw_ret
            end
            ::upgrade_continue::
        end
        break
        ::continue::
    end

    if not upgrade_flag then
        final_ret = defs.RET.SAME_VERSION
    end
    return final_ret, is_need_valid
end

return comm_process