local lu = require 'luaunit'
local retimer_agent = require 'retimer.agent.retimer_agent_jbog_retimer'
local skynet = require 'skynet'
local signal_monitor = require 'signal_monitor'
local event = require 'infrastructure.event'
local factory = require 'factory'
local smc = require 'protocol.smc'

TestRetimerAgentJbogRetimer = {}

function TestRetimerAgentJbogRetimer:test_start()
    local orig_get_instance = signal_monitor.get_instance
    local orig_get_retimer_firmware_load_status = retimer_agent.get_retimer_firmware_load_status
    
    signal_monitor.get_instance = function()
        return {
            on_os_state_changed = {
                on = function(_, cb)
                    cb(true)
                end
            }
        }
    end
    skynet.sleep = function()
    end
    retimer_agent.monitor_task = true
    retimer_agent.box_i2c_access_moitor_task = true
    retimer_agent.get_retimer_firmware_load_status = function()
        return 0x01
    end
    local ret = retimer_agent:start()
    lu.assertEquals(ret, nil)
    retimer_agent.get_retimer_firmware_load_status = function()
        return 0
    end
    ret = retimer_agent:start()
    lu.assertEquals(ret, nil)
    signal_monitor.get_instance = orig_get_instance
    retimer_agent.get_retimer_firmware_load_status = orig_get_retimer_firmware_load_status
end

function TestRetimerAgentJbogRetimer:test_stop()
    local orig_kill = skynet.killthread
    retimer_agent.monitor_task = true
    retimer_agent.box_i2c_access_moitor_task = true
    skynet.killthread = function()
    end
    retimer_agent:stop()
    lu.assertEquals(retimer_agent.monitor_task, nil)
    lu.assertEquals(retimer_agent.box_i2c_access_moitor_task, nil)
    skynet.killthread = orig_kill
end

function TestRetimerAgentJbogRetimer:test_update_box_i2c_access_failure_alarm()
    local orig_get_device_name = retimer_agent.get_device_name
    local orig_get_latest_alarm_list = event.get_latest_alarm_list

    retimer_agent.get_device_name = function()
        return false
    end
    local ret = retimer_agent:update_box_i2c_access_failure_alarm()
    lu.assertEquals(ret, false)

    retimer_agent.get_device_name = function()
        return true
    end
    event.get_latest_alarm_list = function()
        return false, nil
    end
    ret = retimer_agent:update_box_i2c_access_failure_alarm()
    lu.assertEquals(ret, false)

    event.get_latest_alarm_list = function()
        return true, {}
    end
    ret = retimer_agent:update_box_i2c_access_failure_alarm()
    lu.assertEquals(ret, true)

    retimer_agent.device_name = 'ComponentName'
    event.get_latest_alarm_list = function()
        return true, {
            [1] = {
                ComponentName = 'ComponentName',
                EventName = 'BMCAccessI2CDeviceFailure',
            }
        }
    end
    ret = retimer_agent:update_box_i2c_access_failure_alarm()
    lu.assertEquals(ret, true)

    retimer_agent.get_device_name = orig_get_device_name
    event.get_latest_alarm_list = orig_get_latest_alarm_list
end

function TestRetimerAgentJbogRetimer:test_get_device_name()
    local orig_get_obj = factory.get_obj

    skynet.sleep = function()
    end
    factory.get_obj = function()
        return {
            get_board_obj_by_position = function()
                return {
                    mds_obj = {
                        DeviceName = 'device_name'
                    }
                }
            end
        }
    end
    retimer_agent.retimer = {
        position = 'position'
    }
    local ret = retimer_agent:get_device_name()
    lu.assertEquals(ret, true)

    factory.get_obj = orig_get_obj
end

function TestRetimerAgentJbogRetimer:test_get_retimer_firmware_load_status()
    local orig_chip_blkread = smc.chip_blkread

    skynet.sleep = function()
    end
    smc.chip_blkread = function()
        return {
            byte = function()
                return 'byte'
            end
        }
    end
    retimer_agent.retimer = {
        name = 'name',
        retimer_obj = {
            RefChip = 'RefChip'
        }
    }
    local ret = retimer_agent:get_retimer_firmware_load_status()
    lu.assertEquals(ret, 'byte')

    smc.chip_blkread = function()
        error('chip_blkread error')
    end
    local ret = retimer_agent:get_retimer_firmware_load_status()
    lu.assertEquals(ret, nil)

    smc.chip_blkread = orig_chip_blkread
end

function TestRetimerAgentJbogRetimer:test_box_i2c_access_monitor_task()
    local orig_chip_blkread = smc.chip_blkread
    local orig_update_box_i2c_access_failure_alarm = retimer_agent.update_box_i2c_access_failure_alarm

    skynet.sleep = function()
    end
    retimer_agent.retimer = {
        name = 'name',
        retimer_obj = {
            RefChip = 'RefChip'
        }
    }
    smc.chip_blkread = function()
        error('chip_blkread error')
    end
    local ret = retimer_agent.box_i2c_access_monitor_task(retimer_agent, 1)
    lu.assertEquals(ret, 1)

    smc.chip_blkread = function()
        return "\003"
    end
    ret = retimer_agent.box_i2c_access_monitor_task(retimer_agent, 1)
    lu.assertEquals(ret, 1)

    smc.chip_blkread = function()
        return "\001"
    end
    retimer_agent.update_box_i2c_access_failure_alarm = function()
        return false
    end
    ret = retimer_agent.box_i2c_access_monitor_task(retimer_agent, 1)
    lu.assertEquals(ret, 1)

    retimer_agent.update_box_i2c_access_failure_alarm = function()
        return true
    end
    ret = retimer_agent.box_i2c_access_monitor_task(retimer_agent, 1)
    lu.assertEquals(ret, 2)

    smc.chip_blkread = orig_chip_blkread
    retimer_agent.update_box_i2c_access_failure_alarm = orig_update_box_i2c_access_failure_alarm
end