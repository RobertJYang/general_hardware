-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

-- Author: lijiabao
-- Create: 2025-02-12
-- Description: maintenance service
local class = require 'mc.class'
local maintenance_csr = require 'maintenance_service.maintenance_csr'

local maintenance_service = class()

function maintenance_service:ctor(bus)
    self.maintenance_csr = maintenance_csr.new(bus)
end

function maintenance_service:init()
end

return maintenance_service