-- Copyright (c) 2024 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at:
--         http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.


local RETIMER_CONSTANTS = {}

RETIMER_CONSTANTS.CHIP_TYPE = {
    TYPE_5902L = 0,
    TYPE_5902H = 1,
    TYPE_5901 = 2,
    TYPE_M88RT51632 = 3
}

RETIMER_CONSTANTS.NOTIFY_STATUS = {
    IDLE = 0,
    UPGRADING = 1
}

RETIMER_CONSTANTS.CHANNEL_STATUS = {
    OPEN = 0,
    CLOSE = 1
}

RETIMER_CONSTANTS.UPGRADE_STATUS = {
    IDLE = 0,
    ON_GOING = 1,
    DONE = 2,
    VALID = 3
}

return RETIMER_CONSTANTS
