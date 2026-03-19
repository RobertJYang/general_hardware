#! /bin/bash
# Copyright (c) 2024 Huawei Technologies Co., Ltd.
# openUBMC is licensed under Mulan PSL v2.
# You can use this software according to the terms and conditions of the Mulan PSL v2.
# You may obtain a copy of Mulan PSL v2 at:
        #  http://license.coscl.org.cn/MulanPSL2
# THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
# EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
# MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
# See the Mulan PSL v2 for more details.
 
# general_hardware module init

chown secbox:secbox /data/backup/fpga/tmp/fpga.hpm
chown secbox:secbox /data/backup/fpga/gold/fpga.hpm

chown -R secbox:secbox /dev/shm/upgrade
chown -R secbox:secbox /dev/shm/dump_info_tmp/dump_info/LogDump/socboard
mkdir -p /data/backup/vrd/up_cfg
mkdir -p /data/backup/vdm/up_cfg/
mkdir -p /data/backup/independent_vrd/up_cfg/
chown -R secbox:secbox /data/backup/vrd
chown -R secbox:secbox /data/backup/vdm
chown -R secbox:secbox /data/backup/independent_vrd
chmod 740 /data/opt/bmc/up_cfg
chmod 740 /data/opt/bmc/hot_up_cfg
chown -R secbox:secbox /data/opt/bmc/up_cfg
chown -R secbox:secbox /data/opt/bmc/hot_up_cfg
touch /var/log/mem_info_hardware.csv
chown secbox:secbox /var/log/mem_info_hardware.csv
chmod 640 /var/log/mem_info_hardware.csv

mkdir -p /data/var/log/general_hardware
mkdir -p /data/var/log/socboard
mkdir -p /data/var/log/vrd
chown -R secbox:secbox /data/var/log/general_hardware
chown -R secbox:secbox /data/var/log/socboard
chown -R secbox:secbox /data/var/log/vrd
chmod 750 /data/var/log/general_hardware
chmod 750 /data/var/log/socboard
chmod 750 /data/var/log/vrd