-- Copyright (c) 2026 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local log = require 'mc.logging'

-- 固件升级的process阶段，使用该模块保存本次升级流程中执行了升级动作的固件信息，以及升级后的新版本信息
-- 固件升级的finish阶段，从该模块中取出保存的信息注册给firmware组件
-- 固件升级的prepare,process,finish阶段，会传入task_id作为入参，用于区分每次升级流程的保存信息
local fw_info_collector = {}

function fw_info_collector:clean(task_id)
    if not self[task_id] then
        return
    end

    self[task_id].fw_info_list = nil
    self[task_id].hpm_version = nil
    self[task_id] = nil
    log:notice('clean fw info[%s] successfully', task_id)
end

function fw_info_collector:insert_fw_info(task_id, component_id, component_id_ex, uid, related_item)
    if not task_id or not component_id or not component_id_ex then
        log:error('insert fw info[%s] falied, component_id: %s, component_id_ex: %s',
            task_id, component_id, component_id_ex)
        return
    end
    if not self[task_id] then
        self[task_id] = {}
        self[task_id].fw_info_list = {}
        self[task_id].hpm_version = ''
    end

    table.insert(self[task_id].fw_info_list, {component_id = tostring(component_id), component_id_ex =
        tostring(component_id_ex), uid = uid, related_item = related_item})

    log:notice('insert fw info[%s] successfully, component_id: %s, component_id_ex: %s, uid: %s, related_item: %s',
        task_id, component_id, component_id_ex, uid, related_item)
end

function fw_info_collector:insert_hpm_version(task_id, hpm_version)
    if not self[task_id] then
        self[task_id] = {}
        self[task_id].fw_info_list = {}
        self[task_id].hpm_version = ''
    end
    self[task_id].hpm_version = hpm_version

    log:notice('insert fw info[%s] successfully, hpm_version: %s', task_id, hpm_version)
end

function fw_info_collector:get_register_info_from_fw_info_list(task_id)
    if not self[task_id] or not next(self[task_id].fw_info_list) then
        log:error('get_register_info_from_fw_info_list [%s] not init', task_id)
        return '', '', '', ''
    end

    local component_id, component_id_ex = '', ''
    local uid_table = {}
    local related_item_table = {}
    local uid_seen_table = {}
    local related_item_seen_table = {}

    for _, fw_info in ipairs(self[task_id].fw_info_list) do
        if component_id == '' then
            component_id = fw_info.component_id
        else
            if component_id ~= fw_info.component_id then
                log:error('component_id(%s) is inconsistent with the expected value %s',
                    component_id, fw_info.component_id)
            end
        end

        if component_id_ex == '' then
            component_id_ex = fw_info.component_id_ex
        else
            if component_id_ex ~= fw_info.component_id_ex then
                log:error('component_id_ex(%s) is inconsistent with the expected value %s',
                component_id_ex, fw_info.component_id_ex)
            end
        end
        if fw_info.uid and not uid_seen_table[fw_info.uid] then
            table.insert(uid_table, fw_info.uid)
            uid_seen_table[fw_info.uid] = true
        end
        if fw_info.related_item and not related_item_seen_table[fw_info.related_item] then
            table.insert(related_item_table, fw_info.related_item)
            related_item_seen_table[fw_info.related_item] = true
        end
    end

    return component_id, component_id_ex, table.concat(uid_table, ","), table.concat(related_item_table, ",")
end

function fw_info_collector:get_hpm_version(task_id)
    if self[task_id] and self[task_id].hpm_version then
        return self[task_id].hpm_version
    else
        log:error('get_hpm_version [%s] failed, hpm_version is empty', task_id)
        return ''
    end
end

return fw_info_collector