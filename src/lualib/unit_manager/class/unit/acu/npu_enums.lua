-- Copyright (c) 2025 Huawei Technologies Co., Ltd.
-- openUBMC is licensed under Mulan PSL v2.
-- You can use this software according to the terms and conditions of the Mulan PSL v2.
-- You may obtain a copy of Mulan PSL v2 at: http://license.coscl.org.cn/MulanPSL2
-- THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
-- EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
-- MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
-- See the Mulan PSL v2 for more details.

local npu_enums = {}

npu_enums.I3C_SET_TIME_CMD = 0x8104E00F
npu_enums.I3C_HEALTH_START_OFFSET = 0x0f1900
npu_enums.I3C_ERROR_CODE_START_OFFSET = 0x0f1904

npu_enums.event_table = {
    [1] = 'NpuBoard.SoCBoardMinorAlarm',
    [2] = 'NpuBoard.SoCBoardMajorAlarm',
    [3] = 'NpuBoard.SoCBoardCriticalAlarm'
}

npu_enums.event_map_health_table = {
    ['SoCBoardMinorAlarm'] = 1,
    ['SoCBoardMajorAlarm'] = 2,
    ['SoCBoardCriticalAlarm'] = 3
}

return npu_enums