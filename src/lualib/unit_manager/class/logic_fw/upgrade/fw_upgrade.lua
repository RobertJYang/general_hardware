-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

-- Description: 升级信号的回调处理
local log = require 'mc.logging'
local context = require 'mc.context'
local fw_mgmt_client = require 'general_hardware.client'
local cmn = require 'common'
local cfg = require 'unit_manager.class.logic_fw.upgrade.fw_cfgs'
local process_handle = require 'unit_manager.class.logic_fw.upgrade.process'
local valid_handle = require 'unit_manager.class.logic_fw.upgrade.valid'
local defs = require 'unit_manager.class.logic_fw.comm_defs'
local iic_upgrade = require 'unit_manager.class.logic_fw.upgrade.iic_process'
local hot_upgrade = require 'unit_manager.class.logic_fw.upgrade.hot_upgrade.hot_upgrade'
local comm_process = require 'unit_manager.class.logic_fw.upgrade.comm_process'
local fw_info_collector = require 'upgrade_subject.fw_info_collector'
local fw_upgrade = {}
local g_cpld_upgrade_list

local function generate_upgrade_list(cpld_nums)
    local result = {}
    for i = 1, cpld_nums do
        table.insert(result, i)
    end
    return result
end

local function check_hot_upgrade(cfg_list, index)
    if not cfg_list or #cfg_list == 0 then
        return defs.RET.ERR
    end
    -- 检测是否存在ColdValidList且不为空
    if #cfg_list[index].cold_valid_list ~= 0 then
        fw_upgrade.hot_upgrade = false
        g_cpld_upgrade_list = cfg_list[index].cold_valid_list
        log:notice("cpld cold upgrade, upgrade list = %s", cmn.join(g_cpld_upgrade_list, ", "))
        return defs.RET.OK
    end
    if #cfg_list[index].hot_valid_list ~= 0 then
        fw_upgrade.hot_upgrade = true
        g_cpld_upgrade_list = cfg_list[index].hot_valid_list
        log:notice("cpld hot upgrade, upgrade list = %s", cmn.join(g_cpld_upgrade_list, ", "))
        return defs.RET.OK
    end
    fw_upgrade.hot_upgrade = false
    g_cpld_upgrade_list = generate_upgrade_list(cfg_list[index].chip_num)
    log:notice("cpld cold upgrade, upgrade list = %s", cmn.join(g_cpld_upgrade_list, ", "))
    return defs.RET.OK
end

local function get_hot_ver(fw, upg_config)
    local idx = tonumber(string.match(fw.csr.Name,'BCU_CPLD(%d)'))
    if idx == upg_config.hot_valid_list[1] then
        local ok, resp = pcall(fw.get_fw_version, fw, defs.RYTRY_TIME)
        if not ok then
            log:error("get firmware version fail:%s", resp)
            return
        end
        return resp
    end
end

local function get_prepare_upgrade_version(signal, system_id, index)
    local version = ""
    for _, fw in ipairs(signal.fw_list) do
        if not string.find(fw.name, "CPLD") then
            goto continue
        end
        if fw.system_id ~= system_id then
            goto continue
        end
        -- 同一个固件包中的所有Firmware可以认为是归一版本，找到匹配的一个fw即可
        if fw_upgrade.hot_upgrade then
            local hot_ver = get_hot_ver(fw, signal.upg_cfg_list[index])
            if hot_ver and hot_ver ~= "0.00" then
                version = hot_ver
                break
            end
            goto continue
        end
        if signal.upg_cfg_list[index]:check_fw_uid_exist(fw) then
            local ok, resp = pcall(fw.get_fw_version, fw, defs.RYTRY_TIME)
            if not ok then
                log:error("get firmware version fail:%s", resp)
            else
                version = resp
                break
            end
        end
        ::continue::
    end
    log:notice("[cpld]get verion[%s]", version)
    return version
end

-- 根据多固件支持情况和参数确定固件索引
local function get_firmware_index(signal, parameters)
    if signal.support_multifirmware and parameters.FirmwareIndex then
        return tonumber(string.match(parameters.FirmwareIndex, 'Firmware(%d+)')) or 1
    end
    return 1
end

function fw_upgrade.prepare_upgrade(signal, system_id, firmware_type, cfg_path, parameters)
    local version = ""
    local ret = defs.RET.OK
    local index

    -- 检测是否FPAG正在升级
    if defs.UPGRADING_FPGA == 1 then
        ret = defs.RET.OTHERS_UPGRADING
        log:error('[cpld] fpga is already Upgrading')
        fw_mgmt_client:UpdateServiceUpdateServicePrepareReply(context.new(), system_id, firmware_type, version, ret,
            parameters)
        return
    end

    if defs.UPGRADING_CPLD == 1 then
        log:error('[cpld] another cpld is in upgrading')
        fw_mgmt_client:UpdateServiceUpdateServicePrepareReply(context.new(), system_id, firmware_type,
            version, defs.RET.IN_UPGRADING, parameters)
        return
    end
    --  设置正在升级CPLD
    defs.UPGRADING_CPLD = 1

    -- 天池CPLD升级的链路选择在Process里做，完成框架下发的update.cfg解析即可
    signal.upg_cfg_list = cfg:get_cfg_list(cfg_path)
    if not next(signal.upg_cfg_list) then
        ret = defs.RET.ERR
        goto exit
    end

    log:notice('[cpld]get cpld_valid :%s', fw_upgrade.cpld_valid)
    if fw_upgrade.cpld_valid then
        log:error('[cpld] another cpld is valid, please wait')
        ret = defs.RET.ERR
        goto exit
    end
    -- 单厂家跳过热升级检查
    fw_upgrade.hot_upgrade = false
    g_cpld_upgrade_list = nil
    signal.support_multifirmware = cmn.is_support_multifirmware(cfg_path)
    index = get_firmware_index(signal, parameters)
    if signal.upg_cfg_list[index].supplier_mode > defs.CPLD_SUPPLIER_MODE.SINGLE then
        ret = check_hot_upgrade(signal.upg_cfg_list, index)
    end

    -- 框架新增需求：在prepare阶段返回版本号
    version = get_prepare_upgrade_version(signal, system_id, index)
    ::exit::

    if ret == defs.RET.ERR then
        defs.UPGRADING_CPLD = 0
    end
    parameters.MultipleSupported = 'Support' -- 支持多firmware标志
    fw_mgmt_client:UpdateServiceUpdateServicePrepareReply(context.new(), system_id, firmware_type, version, ret,
        parameters)
end

local function process_upgrade_hot(signal, system_id, firmware_type, file_path, parameters)
    log:notice('cpld supports full hot upgrade')
    local upgrade_input = {
        fw_list = signal.fw_list,
        cfg_list = signal.upg_cfg_list,
        upgrade_list = g_cpld_upgrade_list,
        file_path = file_path,
        hot_upgrade = fw_upgrade.hot_upgrade
    }
    local ok, ret, is_need_valid = pcall(function()
        return hot_upgrade:hot_upgrade_process(signal.db, system_id, upgrade_input, parameters, firmware_type)
    end)

    if not ok then
        log:error('[CPLD] full hot upgrade failed, error:%s', ret)
        ret = defs.RET.ERR
    end

    return ret, is_need_valid
end

local function process_upgrade_i2c(signal, system_id, firmware_type, file_path, parameters)
    log:notice('[CPLD] start i2c cpld upgrade')
    local upgrade_input = {
        fw_list = signal.fw_list,
        cfg_list = signal.upg_cfg_list,
        file_path = file_path
    }
    local ok, ret, is_need_valid = pcall(function()
        return iic_upgrade:iic_upgrade_cpld(signal.db, upgrade_input, system_id, firmware_type, parameters)
    end)

    if not ok then
        log:error('[CPLD] i2c upgrade failed, error:%s', ret)
        ret = defs.RET.ERR
    end

    return ret, is_need_valid
end

local function process_upgrade_jtag(signal, system_id, firmware_type, file_path, parameters)
    log:notice('[CPLD] start jtag cpld upgrade')
    local upgrade_input = {
        fw_list = signal.fw_list,
        cfg_list = signal.upg_cfg_list,
        upgrade_list = g_cpld_upgrade_list,
        file_path = file_path,
        hot_upgrade = fw_upgrade.hot_upgrade
    }
    local ok, ret, is_need_valid = pcall(function()
        return process_handle:upgrade_component_cpld(signal.db, system_id, upgrade_input, parameters, firmware_type)
    end)

    if not ok then
        log:error('[CPLD] jtag upgrade failed, error:%s', ret)
        ret = defs.RET.ERR
    end

    return ret, is_need_valid
end

local function process_upgrade_finish(result, is_need_valid, system_id, firmware_type, parameters)
    -- 升级失败清CPLD升级标记
    if result ~= defs.RET.OK then
        fw_upgrade.hot_upgrade = false
        defs.UPGRADING_CPLD = 0
    end
    -- 如果至少有一个cpld升级成功，说明需要生效，process阶段不能返回失败，否则无法进入finish阶段的生效流程
    -- 如果至少有一个cpld升级失败，需要给用户返回升级失败，在finish阶段整合process阶段的结果
    if result ~= defs.RET.OK then
        fw_info_collector:clean(parameters.TaskId)
    end
    fw_mgmt_client:UpdateServiceUpdateServiceProcessReply(context.new(), system_id, firmware_type,
        is_need_valid and defs.RET.OK or result, parameters)
    return result
end

function fw_upgrade.process_upgrade(signal, system_id, firmware_type, file_path, parameters)
    local result, is_need_valid
    local index = get_firmware_index(signal, parameters)

    -- 全新无感升级
    if signal.upg_cfg_list[index].hot_valid_type and signal.upg_cfg_list[index].hot_valid_type ~= 0 then
        result, is_need_valid = process_upgrade_hot(signal, system_id, firmware_type, file_path, parameters)
        return process_upgrade_finish(result, is_need_valid, system_id, firmware_type, parameters)
    end

    -- i2c升级
    if signal.upg_cfg_list[index].update_link and signal.upg_cfg_list[index].update_link == '1' then
        result, is_need_valid = process_upgrade_i2c(signal, system_id, firmware_type, file_path, parameters)
        return process_upgrade_finish(result, is_need_valid, system_id, firmware_type, parameters)
    end

    -- jtag升级
    result, is_need_valid = process_upgrade_jtag(signal, system_id, firmware_type, file_path, parameters)
    return process_upgrade_finish(result, is_need_valid, system_id, firmware_type, parameters)
end

local function finish_hot_upgrade(signal, system_id)
    valid_handle.cpld_hot_valid(system_id, signal)
    comm_process.update_logic_version(system_id)
    return true
end

function fw_upgrade.finish_upgrade(signal, system_id, firmware_type)
    log:notice('[cpld] finish upgrade system_id[%s] firmware_type[%s]', system_id, firmware_type)
    -- 无感升级需要拉低管脚复位cpld
    if fw_upgrade.hot_upgrade then
        return finish_hot_upgrade(signal, system_id)
    end
    -- 生效期间禁止其它CPLD进行升级
    fw_upgrade.cpld_valid = true
    log:notice('[cpld] set valid true')
    local ret = valid_handle.cpld_valid_task(signal, system_id)
    fw_upgrade.cpld_valid = false
    log:notice('[cpld] set valid false')
    return ret
end

return fw_upgrade