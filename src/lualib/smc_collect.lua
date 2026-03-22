-- Copyright (c) 2025 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local class = require 'mc.class'
local log = require 'mc.logging'
local MCU_ENUMS = require 'mcu.enum.mcu_enums'
local file_sec = require 'utils.file'
local utils = require 'mc.utils'
local skynet = require 'skynet'
local utils_core = require 'utils.core'
local vos = require 'utils.vos'

local smc_collect = class()

function smc_collect:ctor(interface, name)
    self.interface = interface
    self.collect_name = name
    self.mcu_log_type_record = {}   -- 记录三次日志收集时间
    -- target_count 目标轮询次数
    -- current_count 当前轮询次数
    -- need_dfx 是否需要抑制
    self.mcu_log = {
        ['pll'] = { target_count = 1, current_count = 0, need_dfx = true, mcu_log_type_record = {} },
        ['mcu'] = { target_count = 1, current_count = 0, need_dfx = false, mcu_log_type_record = {} }
    }
end

function smc_collect:init()
    local ok, error_info = pcall(self.collect_mcu_dump_info_task, self)
    if not ok then
        log:error('try to start mcu dump log task failed, err_info:%s', error_info)
    end
end

-- 判断当前是否达到轮询次数
function smc_collect:is_satisfied_status(type)
    if not self.mcu_log[type].need_dfx then
        return true
    end
    if self.mcu_log[type].target_count <= self.mcu_log[type].current_count then
        self.mcu_log[type].current_count = 0
        return true
    end

    return false
end

-- 获取MCU支持的日志类型
function smc_collect:get_mcu_type_list()
    log:debug('query %s type list', self.collect_name)
    local ok, is_supported, type_data = pcall(function() return self.interface:get_type_list() end)

    -- 不支持收集日志
    if not ok or not is_supported or not type_data then
        log:debug('%s is not support to collect log', self.collect_name)
        return false, {}
    end

    -- smc定义bit 1~31代表日志类型，逐个bit位判断是否为1
    -- rsp:byte转出来的结果是单字节数据
    local type = ''
    local type_list = {}
    local index, offset, data
    for i = 1, 31 do
        index = i // 8 + 1
        offset = i % 8
        data = 1 << offset
        if type_data[index] & data ~= 0 and MCU_ENUMS.MCU_LOG_BIT_TO_TYPE[i] then
            type = MCU_ENUMS.MCU_LOG_BIT_TO_TYPE[i]
            table.insert(type_list, type)
        end
    end
    return true, type_list
end

--获取MCU日志
-- num_total_frames: 单个type类型的总帧数，U8
-- byte_pre_frame: 单帧长度，U8
-- format：日志格式(1:reg, 2:txt)
function smc_collect:get_mcu_log(type)
    -- 查询日志信息
    local mcu_uid = self.collect_name
    log:notice('get %s %s log info', mcu_uid, type)
    local type_info = self.interface:get_mcu_type_info(MCU_ENUMS.MCU_LOG_TYPE_TO_BIT[type])
    if not type_info then
        log:error('get mcu type info failed, err:%s', type_info)
        return nil, nil
    end
    --收集日志
    log:notice('collect %s %s log', mcu_uid, type)
    local log_data = self.interface:get_single_frame(type_info)
    --获取失败，返回空字符串
    if not log_data then
        log:error('get single frame failed, err:%s', log_data)
        return nil, nil
    end
    return log_data, type_info['format']
end

--文件最大200k
local MAX_LOG_SIZE<const> = 200 * 1024
--仅转储一份，不压缩
function smc_collect:save_log_file(path, file_name)
    local dest_file_path = path .. '/' .. file_name .. '.1'
    local src_file_path = path .. '/' .. file_name
    local ok, ret = pcall(file_sec.move_file_s, src_file_path, dest_file_path)
    if not (ok and ret == 0) then
        log:error('execute mv failed, ret:%s', ret)
        return
    end
    utils_core.chmod_s(dest_file_path, utils.S_IRUSR | utils.S_IRGRP)
end

-- 记录MCU日志文件
function smc_collect:get_mcu_dump_info(type, path)
    if not self:is_satisfied_status(type) then
        return
    end
    local print_data = string.format('=======================%s_LOG Time:%s=================\n',
        self.collect_name, os.date("%Y%m%d%H%M%S", os.time()))
    local type_data, format = self:get_mcu_log(type)
    if not type_data or not format then
        return
    end
    print_data = print_data .. type_data .. '\n'
    local file_name = string.format('%s_%s_dump', type, format)
    local file_path = string.format('%s/%s', path, file_name)
    -- 超过200k，触发转储
    if vos.get_file_accessible(file_path) and vos.get_file_length(file_path) > MAX_LOG_SIZE then
        self:save_log_file(path, file_name)
    end

    local file, err = file_sec.open_s(file_path, 'a+')
    if not file then
        log:error('open %s failed, uid:%s, err:%s', file_name, self.collect_name, err)
        return
    end
    local ok, rsp = pcall(file.write, file, print_data)
    if not ok then
        file:close()
        log:error('write %s failed, uid:%s, err:%s', file_name, self.collect_name, rsp)
        return
    end

    file:close()
    utils_core.chmod_s(file_path, utils.S_IRUSR | utils.S_IWUSR | utils.S_IRGRP)
    --清除这个类型的日志
    log:notice('clear %s %s log', self.collect_name, type)
    self.interface:clear_mcu_log()
    log:debug('%s %s info collect finish', self.collect_name, file_name)
end

-- 默认例测时间60s
local BASE_LOOP_TIME = 6000
-- 三次查询的间隔，ms单位，15分钟
local DIFF_TIME<const> = 900000
-- 查询type失败时固定例测时间为10min
local MAX_TIME<const> = 60000

smc_collect.loop_rule = {
    BASE_LOOP_COUNT = 1,
    SPEC_LOOP_COUNT = 60
}

-- 更新target_count例测时间
function smc_collect:update_target_count(type)
    -- 不支持抑制的日志类型、或已经抑制
    if not self.mcu_log[type].need_dfx or
        (self.mcu_log[type].target_count == smc_collect.loop_rule.SPEC_LOOP_COUNT) then
        return
    end
    -- 获取系统时间同步状态，记录第一次
    local new_timestamp = vos.vos_tick_get()
    -- 新数据放前面
    table.insert(self.mcu_log[type].mcu_log_type_record, 1, new_timestamp)
    -- 如果长度为3，则代表该mcu_type被访问了3次
    if #self.mcu_log[type].mcu_log_type_record == 3 then
        local time_diff = self.mcu_log[type].mcu_log_type_record[1] - self.mcu_log[type].mcu_log_type_record[3]
        if math.abs(time_diff) < DIFF_TIME then
            -- 三次置位在15min内，增加例测时间到60min，清空数据
            log:debug("collect log 3 times in 15min, modify loop time to 60min")
            self.mcu_log[type].mcu_log_type_record = {}
            self.mcu_log[type].target_count = smc_collect.loop_rule.SPEC_LOOP_COUNT
        else
            -- 三次置位在15min外，无异常，移除第一次记录的数据
            log:debug("collect log 3 times not in 15min, clear the first tick record")
            table.remove(self.mcu_log[type].mcu_log_type_record)
        end
    else
        -- 未满3次，可能第一次记录或者已经触发频繁置位，恢复例测
        self.mcu_log[type].target_count = smc_collect.loop_rule.BASE_LOOP_COUNT
    end
end

function smc_collect:update_current_count()
    for _, item in pairs(self.mcu_log) do
        if item.need_dfx then
            item.current_count = item.current_count + 1
        end
    end
end

-- MCU日志通用收集
function smc_collect:collect_mcu_dump_info_task()
    local loop_time = BASE_LOOP_TIME
    local is_supported = false
    local type_list = {}
    local ok
    -- 目录不存在时，创建目录来收集日志
    if not vos.get_file_accessible(MCU_ENUMS.MCU_LOG_PATH) then
        utils_core.mkdir_with_parents(MCU_ENUMS.MCU_LOG_PATH, utils.S_IRWXU | utils.S_IRGRP | utils.S_IXGRP)
    end
    -- 遍历所有MCU对象，执行对应的收集函数
    -- 不同MCU需要收集的日志类型不同，要分开保存
    skynet.fork_loop({count = 0}, function()
        skynet.sleep(15000)
        ok, is_supported, type_list = pcall(function() return self:get_mcu_type_list() end)
        -- 查询type失败，例测时间修改到10min
        if not ok or not is_supported then
            loop_time = MAX_TIME
            goto continue
        end
        self:update_current_count()
        -- 支持收集，但是没有type置位
        if #type_list == 0 then
            log:debug('%s support collect log, but type list is empty', self.collect_name)
            goto continue
        end
        -- 查询成功，恢复默认例测时间
        loop_time = BASE_LOOP_TIME
        for _, type in ipairs(type_list) do
            self:get_mcu_dump_info(type, MCU_ENUMS.MCU_LOG_PATH)
            self:update_target_count(type)
        end
        ::continue::
        skynet.sleep(loop_time)
    end)
end

return smc_collect
