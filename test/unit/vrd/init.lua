-- Copyright (c) 2025 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

-- 独立VRD测试
require 'vrd.independent_vrd.chip.test_mp2882'
require 'vrd.independent_vrd.chip.test_sd500x'
require 'vrd.independent_vrd.chip.test_mp2882_pmbus'
require 'vrd.independent_vrd.chip.test_vrd_upgrade'
require 'vrd.independent_vrd.test_ind_vrd_service'
require 'vrd.independent_vrd.test_ind_vrd_manager'
require 'vrd.independent_vrd.tool.test_parse_hex'
require 'vrd.independent_vrd.upgrade.test_pmbus_vrd_upgrade'
require 'vrd.vrd.chip.test_vrd_chip_service'