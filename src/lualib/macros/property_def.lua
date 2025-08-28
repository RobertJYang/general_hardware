-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at:
--         http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local property_def = {}

property_def.SPIKODRV = '/lib/modules/hibmc/sfc0_drv.ko'
property_def.DEVNAME_MTD = '/dev/mtd0'
property_def.PERIOD3_MHZ = 25
property_def.FLASH_START_ADDRESS = 0
property_def.SET_MUX_RETRY = 3
property_def.O_SYNC_RDWR = 4098

return property_def