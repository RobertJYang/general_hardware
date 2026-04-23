-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local log = require 'mc.logging'
local defs = require 'unit_manager.class.logic_fw.comm_defs'

local hot_upgrade_logging = {}

function hot_upgrade_logging:hot_upgrade_prepare(fw)
    log:notice('hot_upgrade_prepare %s do nothing', fw.device_name)
    return defs.RET.OK
end

function hot_upgrade_logging:cpld_data_persistence(fw)
    log:notice('cpld_data_persistence %s do nothing', fw.device_name)
    return defs.RET.OK
end

function hot_upgrade_logging:save_registers(fw)
    log:notice('save_registers %s do nothing', fw.device_name)
    return defs.RET.OK
end

function hot_upgrade_logging:restore_registers(fw)
    log:notice('restore_registers %s do nothing', fw.device_name)
    return defs.RET.OK
end

function hot_upgrade_logging:write_signal_reg(fw, value)
    log:notice('write_signal_reg %s do nothing', fw.device_name)
    return defs.RET.OK
end

function hot_upgrade_logging:wait_signal_reg(fw, expected_value)
    log:notice('wait_signal_reg %s do nothing', fw.device_name)
    return defs.RET.OK
end

function hot_upgrade_logging:set_upgrade_gpio(fw, value)
    log:notice('set_upgrade_gpio %s do nothing', fw.device_name)
    return defs.RET.OK
end

return hot_upgrade_logging