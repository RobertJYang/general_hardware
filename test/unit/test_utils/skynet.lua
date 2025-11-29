-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local skynet = {}
 
skynet.sleep = function (time)
    return
end
 
skynet.fork = function (cb)
    return cb
end
 
skynet.fork_once = function (cb)
    return cb
end
 
skynet.fork_loop = function (param, cb)
    return cb
end

skynet.timeout = function ()
    return
end

function skynet.getenv()
end

-- Mock pack/unpack功能
function skynet.packstring(...)
    local args = {...}
    return args
end

function skynet.unpack(data)
    if type(data) == 'table' then
        return table.unpack(data)
    end
    return data
end
 
return skynet