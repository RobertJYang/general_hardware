*openUBMC 支持CPLD无感升级特性详细设计说明书*

<table>
    <tr>
        <td>所属SIG组:</td>
        <td>hardware</td>
    </tr>
    <tr>
        <td>落入版本:</td>
        <td>26.06</td>
    </tr>
    <tr>
        <td>设计人员:</td>
        <td>lisongwei</td>
    </tr>
    <tr>
        <td>日期:</td>
        <td>2026/04/18</td>
    </tr>
</table>

**Copyright © 2025 openUBMC Community**

您对&quot;本文档&quot;的复制，使用，修改及分发受木兰宽松许可证, 第2版协议(以下简称&quot;MulanPSL2&quot;)的约束。
为了方便用户理解，您可以通过访问<https://license.coscl.org.cn/MulanPSL2>了解MulanPSL2的概要 (但不是替代)。
MulanPSL2的完整协议内容您可以访问如下网址获取：<https://license.coscl.org.cn/MulanPSL2>。

**改版记录**

<table>
    <tr>
        <th>日期</th>
        <th>修订版本</th>
        <th>修订描述</th>
        <th>作者</th>
        <th>审核</th>
    </tr>
    <tr>
        <td>2026/04/18</td>
        <td>1.0</td>
        <td>支持CPLD无感升级特性</td>
        <td>lisongwei</td>
        <td>/</td>
    </tr>
</table>

**List of abbreviations**  **缩略语清单** ：

<table>
    <tr>
        <th>Abbreviations 缩略语</th>
        <th>Full spelling 英文全名</th>
        <th>Chinese explanation 中文解释</th>
    </tr>
    <tr>
        <td>CPLD</td>
        <td>Complex Programmable Logic Device</td>
        <td>复杂可编程逻辑器件</td>
    </tr>
    <tr>
        <td>CSR</td>
        <td>Component Self-Description Record</td>
        <td>组件自描述信息</td>
    </tr>
    <tr>
        <td>BIOS</td>
        <td>Basic Input Output System</td>
        <td>基本输入输出系统</td>
    </tr>
    <tr>
        <td>GPIO</td>
        <td>General Purpose Input/Output</td>
        <td>通用输入输出</td>
    </tr>
</table>

[TOC]

# 1.功能分析
## 1.1 功能背景
<!-- 描述该需求的来源或背景，比如：支撑XXX功能、XXX优化等；以及该需求对用户（含组件）带来什么具体价值，如果没有该需求，对用户（含组件）带来什么损失； -->
产品新增CPLD无感升级场景，允许CPLD在正常运行过程中上传固件包，执行升级操作并立即生效。为确保此时CPLD业务功能不受影响，无感升级流程中BMC需要与CPLD进行通信配合，提前告知业务上使用CPLD的消费模块即将开始无感升级，需要做好升级准备；同时BMC需要负责CPLD升级完成后的关键寄存器内容恢复等。为实现以上无感升级功能，BMC需要完整开发无感升级分支，正确识别升级流程中上传的固件包是否为无感升级包，并在无感升级过程中做好必要的交互和恢复现场措施，确保无感升级不影响业务功能。

## 1.2 功能描述
<!-- 描述该需求交付的整体功能，主要实现XXX功能，解决XXX问题，明确方案如何实现 -->
本需求交付CPLD的无感升级功能，实现以下功能点：
1. 解析上传的固件包信息，判断是无感升级固件包还是冷升级固件包。
2. 获取固件包中的cpld.svf文件和valid.svf文件，使用底层链路接口将这些文件写入CPLD，完成升级与生效动作。
3. 根据CSR配置决定是否需要进行无感升级前置处理，决定是否需要通知CPLD逻辑数据持久化。
4. 根据CSR配置，访问CPLD一组给定地址的寄存器，将寄存器值保存下来，用于后续升级生效后恢复。
5. 根据CSR配置，向特定的CPLD寄存器中写入标记位，通知各消费模块即将开始无感升级。并读取一组给定的寄存器，等待各消费模块返回无感升级前的准备结果。同样在无感升级完成后使用这些寄存器通知消费模块升级已完成。
6. 根据CSR配置，操作无感升级流程专用GPIO，升级前拉低该GPIO，升级后拉高该GPIO。

## 1.3 功能场景
<!-- 描述该需求的业务使用场景，内容包括：
1) 场景出发条件及对象：什么角色/工具/接口等在什么具体情况下使用该特性，使用对象技能如何？
2) 使用时间及频度
3) 描述该特性主要有哪些场景、子场景及关键任务操作 -->

### 1.3.1 场景触发条件及对象
* 使用角色：网管、运维人员、开发人员。
* 使用工具：BMC前台网页、Redfish工具等。
* 使用技能：具备操作升级固件的技能。

### 1.3.2 使用时间及频度
手动上传无感升级CPLD固件包，操作固件升级时执行。

### 1.3.3 主要场景及子场景
* 正常无感升级流程场景：
   1. 解析上传的固件包信息，判断是无感升级固件包还是冷升级固件包。获取待升级CPLD对象的无感升级标记寄存器值，判断当前CPLD是否支持无感升级功能。如果支持则按照无感升级流程执行，否则按照已有的冷升级流程执行。
   2. 向CPLD写入cpld.svf文件。
   3. 根据CSR配置决定是否需要进行无感升级前置处理，决定是否需要通知CPLD逻辑数据持久化。
   4. 根据CSR配置，访问CPLD一组给定地址的寄存器，将寄存器值保存下来。
   5. 根据CSR配置，向特定的CPLD寄存器中写入标记位，通知各消费模块即将开始无感升级。并读取一组给定的寄存器，等待各消费模块返回无感升级前的准备结果。
   6. 调用接口屏蔽BMC对CPLD的访问操作。
   7. 拉低无感升级专用GPIO。
   8. 向CPLD写入valid.svf文件。
   9. 调用接口恢复BMC对CPLD的访问操作。
   10. 恢复步骤4中保存的寄存器值。
   11. 向特定的CPLD寄存器中写入标记位，通知各消费模块无感升级完成，等待各消费模块返回无感升级后恢复工作。
   12. 拉高无感升级专用GPIO。
* 无感升级前半异常场景，在正常升级流程的步骤3、4、5、6中，如果执行报错，则进入以下恢复操作：
  1. 调用接口恢复BMC对CPLD的访问操作。
  2. 恢复正常升级流程场景步骤4中保存的寄存器值。
  3. 清零用于通知消费模块无感升级状态的寄存器。
  4. 根据CSR配置决定失败场景如何处理：回退至冷升级流程重新执行，或者返回失败退出。
* 无感升级后半异常场景，在正常升级流程的其他步骤中，如果执行报错，则进入以下恢复操作：
  1. 调用接口恢复BMC对CPLD的访问操作。
  2. 恢复正常升级流程场景步骤4中保存的寄存器值。
  3. 清零用于通知消费模块无感升级状态的寄存器。
  4. 拉高无感升级专用GPIO。
  5. 报错退出，返回失败。

## 1.4 功能列表
<!-- 描述该需求交付的功能列表，内容包括：列出功能详细描述，标题、描述。 -->
| 功能编号 | 功能标题 | 功能描述 |
| ------- | ------- | -------- |
| 1 | 支持CPLD无感升级的类型配置 | 通过解析上传的固件包信息，判断是无感升级固件包还是冷升级固件包 |
| 2 | 支持CPLD无感升级前置处理配置和逻辑数据持久化 | 通过CSR文件配置CPLD无感升级前是否需要做前置处理，执行逻辑数据持久化，并从寄存器中获取执行结果 |
| 3 | 支持CPLD无感升级涉及寄存器的保存和恢复 | BMC通过CSR配置在升级前保存寄存器信息，在升级完成后恢复寄存器信息 |
| 4 | 支持CPLD无感升级BMC与消费模块的交互 | BMC通过CSR配置的寄存器通知消费模块无感升级的状态，并从寄存器中获取消费模块是否准备完成的结果 |
| 5 | 支持CPLD无感升级专用GPIO | BMC通过CSR配置的GPIO引脚编号操作对应的GPIO |
| 6 | 支持CPLD无感升级特性 | BMC支持完整的无感升级流程，并在无感升级步骤发生异常时进入正确的异常分支处理 |

# 2.功能设计
## 2.1 总体方案分析
<!-- 描述该方案的总体设计（注：相关输出方案可同步刷新到各组件仓） -->

### 2.1.1 方案详细设计
#### 2.1.1.1 方案概述
<!-- 描述该方案的整体实现，内容包括：涉及的关键点，实现策略等 -->
当前general_hardware组件在process阶段解析hpm包的update.cfg文件，决定升级方式。如果解析结果为无感升级，则代码分支进入专门为无感升级开发的新流程执行，否则按照已有冷升级流程执行。无感升级流程中，根据上述功能场景的描述，依次执行无感升级的各个步骤。当步骤执行失败时，按照对应的异常流程进行处理。

#### 2.1.1.2 开发视图
<!-- 开发视图面向系统开发及软件管理，描述系统代码结构，构建结构的视图，主要解决系统技术实现和开发的问题，它依托逻辑视图，描述代码、构建结构 -->
```mermaid
graph TB
    subgraph CSR
        LogicFirmware[LogicFirmware]
        CpldReadSignalReg[CpldReadSignalReg<br>新增对象]
        CpldRestoreReg[CpldRestoreReg<br>新增对象]
    end

    subgraph 固件管理组件
        hpm[下发固件包升级信号]
    end

    subgraph 升级流程模块
        fw_upgrade[升级入口判断]
        process[JTAG冷升级流程]
        iic_process[I2C冷升级流程]
        hot_upgrade_process[无感升级流程]
    end

    subgraph 无感升级子流程
        load_cpld[加载升级文件]
        save_registers[关键寄存器保存]
        restore_registers[关键寄存器恢复]
        write_signal_reg[写信号寄存器]
        wait_signal_reg[等待信号寄存器]
        set_smc_accessibility[设置SMC可访问性]
        set_upgrade_gpio[操作无感升级GPIO]
        hot_upgrade_prepare[无感升级前置处理与逻辑数据持久化]
    end

    hpm --> fw_upgrade
    fw_upgrade --> hot_upgrade_process
    fw_upgrade --> process
    fw_upgrade --> iic_process
    hot_upgrade_process --> 无感升级子流程
    LogicFirmware --> load_cpld
    LogicFirmware --> write_signal_reg
    LogicFirmware --> set_smc_accessibility
    LogicFirmware --> set_upgrade_gpio
    LogicFirmware --> hot_upgrade_prepare
    CpldReadSignalReg --> wait_signal_reg
    CpldRestoreReg --> save_registers
    CpldRestoreReg --> restore_registers
```

#### 2.1.1.3 运行视图
<!-- 运行视图面向系统运行，描述系统启动过程、运行期交互的视图，主要解决系统运行期交互，描述各可执行交付件在运行期的交互关系 -->
以下流程图中，粉色框表示根据CSR配置决定是否要执行的流程。如果CSR未配置该操作所需的信息，则直接跳过对应操作，并返回成功。
```mermaid
graph TD
    classDef highlight fill:#f9f,stroke:#333,stroke-width:2px

    A[解析固件包update.cfg] --> B{固件包是否有HotValidType字段？}
    B -->|是| C1{待升级CPLD标志寄存器是否显示支持无感升级？}
    C1 -->|是| C[进入无感升级流程]
    B -->|否| D[现有冷升级流程]
    C1 -->|否| D

    C --> G[加载cpld.svf文件]
    G --> H{加载成功?}
    H -->|否| I[返回失败]
    H -->|是| J[无感升级前置准备<br/>等待BIOS启动<br/>通知CPLD数据持久化]:::highlight

    J --> K{前置准备成功?}
    K -->|失败| L{根据CSR配置判断是否需要回退至冷升级流程？}
    K -->|成功| N[升级前与CPLD握手：<br/>保存关键寄存器内容<br/>通知消费模块即将无感升级<br/>屏蔽SMC访问]:::highlight

    N --> O{握手成功?}
    O -->|失败| L
    O -->|成功| R[拉低升级GPIO]:::highlight

    R --> S{GPIO操作成功?}
    S -->|否| T[恢复现场<br/>返回失败]
    S -->|是| U[加载valid.svf文件]

    U --> V{加载成功?}
    V -->|否| T
    V -->|是| X[升级后与CPLD握手：<br/>恢复SMC访问<br/>恢复关键寄存器内容<br/>通知消费模块无感升级完成]:::highlight

    X --> Y{握手成功?}
    Y -->|否| T
    Y -->|是| AA[拉高升级GPIO]:::highlight

    AA --> AB{GPIO操作成功?}
    AB -->|否| T
    AB -->|是| AD[更新版本信息<br/>返回成功]
    L -->|是| L1[恢复现场<br/>回退至冷升级流程]
    L -->|否| T
```

### 2.1.2 内部依赖分析
<!-- 是否涉及与其他组件接口依赖，如果涉及需要确认当前是否已完成，是否匹配当前需求开发诉求 -->
不涉及

### 2.1.3 外部依赖分析
<!-- 是否涉及与平台SDK的依赖关系 -->
不涉及

### 2.1.4 北向接口分析
<!-- 需要分析当前功能是否有以下接口影响，如果有影响，则需要具体的补充影响点。其中注意点如下：
（1）如果有新增IPMI接口，请排查代码中IPMI命令注册的过滤字段，是否完全和IPMI命令的定义一致？
（2）新增一个接口时，需要咨询SIG组是否还有其他的接口受影响 
（3）新增接口需要将对应接口属性名称和属性值列出，属性值若有单位、异常值处理、范围限制或格式规范也需要列出，对于标准接口需要列出标准接口文档中对应的属性名称和属性值相关规定-->
| 特性 | SNMP | CLI | WEB | KVM_VMM | IPMI(RMCP/RMCP+) | HMM | Redfish |
| ---- | ---- | ---- | --- | ------ | ---------------- | --- | ------- |
| 支持CPLD无感升级特性 | NA | NA | NA | NA | NA | NA | NA |

### 2.1.5 兼容性分析
<!-- 当前的功能对现有在网的功能是否有影响，具体的影响点进行分析之后输出影响分析表格 -->
不涉及

### 2.1.6 定制化接口分析
<!-- 如果支持定制化设置，则需要给出定制化时的默认值（空定制化项条件下的设置值），如果涉及到定制化接口变更或新增，注意定制化接口文档需配套修改。注意定制化默认值变更对白牌包的影响 -->
不涉及

### 2.1.7 导入导出分析
<!-- 如果支持导入导出的配置，则需要分析导入导出的schema。 -->
不涉及

### 2.1.8 传感器分析
<!-- 如果需要新增传感器，则需要提前登记和评审新增的传感器要素。新增传感器评审需要上SIG-Interface进行评审 -->
不涉及

### 2.1.9 精准告警事件分析
<!-- 如果需要新增事件，则需要提前登记和评审新增的时间要素 -->
不涉及

### 2.1.10 系统锁定分析
<!-- 对外的接口或者命令是否支持系统锁定 -->
不涉及

### 2.1.11 用例场景分析
<!-- 以表格的形式输出该需求涉及的用例场景 -->
| 用例编号 | 用例名称 | 前置条件 | 操作步骤 | 预期结果 |
| ---- | ---- | ---- | ---- | ---- |
| 1 | 在有感CPLD环境升级无感CPLD包 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑不支持无感升级 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 执行CPLD生效操作，预期有结果b<br> 3. 后台查看general_hardware组件日志，预期有结果c | a. CPLD升级成功，查看CPLD版本号未发生变化<br>b. 生效成功，环境复位启动后查看CPLD版本号发生变化<br> c. 日志显示进入冷升级流程分支 |
| 2 | 在无感CPLD环境升级无感CPLD包 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中正确配置HotUpgradeSupport属性 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级成功，查看CPLD版本号发生变化<br>b. 日志显示进入无感升级流程分支 |
| 3 | 升级有感CPLD包 | 1. BMC正常运行 | 1. 登录BMC前台，升级有感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级成功<br>b. 日志显示进入冷升级流程分支<br>注意：如果当前运行的CPLD逻辑支持无感升级，则升级有感CPLD包后，硬件不保证升级的CPLD能生效为有感版本 |
| 4 | 升级无感CPLD包，未配置升级前置处理相关属性 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中未配置PrepareHotUpgrade属性 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级成功，查看CPLD版本号发生变化<br>b. 日志显示未执行升级前置处理相关流程 |
| 5 | 升级无感CPLD包，前置处理等待bios启动完成 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中配置PrepareHotUpgrade属性为WaitBiosStart<br>4. Bios不处于启动中状态 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级成功，查看CPLD版本号发生变化<br>b. 日志显示执行等待bios启动相关流程 |
| 6 | 升级无感CPLD包，前置处理等待bios启动超时，升级报错退出 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中配置PrepareHotUpgrade属性为WaitBiosStart<br>4. 使用mdbctl命令打桩bios状态为启动中<br>5. CSR中未配置HotUpgradeFailedProcess属性 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级失败<br>b. 日志显示等待bios启动超时 |
| 7 | 升级无感CPLD包，前置处理等待bios启动超时，回退至冷升级 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中配置PrepareHotUpgrade属性为WaitBiosStart<br>4. 使用mdbctl命令打桩bios状态为启动中<br>5. CSR中配置HotUpgradeFailedProcess属性为1 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b<br>3. 执行生效操作，预期有结果c | a. CPLD升级成功，查看CPLD版本号未发生变化<br>b. 日志显示等待bios启动超时，回退至冷升级<br>c. CPLD版本号发生变化 |
| 8 | 升级无感CPLD包，未配置逻辑数据持久化相关属性 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中未配置ValidBeforeAction和ValidBeforeActionStatus属性 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级成功，查看CPLD版本号发生变化<br>b. 日志显示未执行逻辑数据持久化相关流程 |
| 9 | 升级无感CPLD包，等待逻辑数据持久化结果超时，升级报错退出 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中配置ValidBeforeAction和ValidBeforeActionStatus属性<br>4. ValidBeforeActionStatus属性值打桩配置为常数0<br>5. CSR中未配置HotUpgradeFailedProcess属性 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级失败<br>b. 日志显示等待逻辑数据持久化结果超时 |
| 10 | 升级无感CPLD包，等待逻辑数据持久化结果超时，回退至冷升级 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中配置ValidBeforeAction和ValidBeforeActionStatus属性<br>4. ValidBeforeActionStatus属性值打桩配置为常数0<br>5. CSR中配置HotUpgradeFailedProcess属性为1 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b<br>3. 执行生效操作，预期有结果c | a. CPLD升级成功，查看CPLD版本号未发生变化<br>b. 日志显示等待逻辑数据持久化结果超时，回退至冷升级<br>c. CPLD版本号发生变化 |
| 11 | 升级无感CPLD包，未配置寄存器保存与恢复相关属性 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中未配置CpldRestoreReg对象 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级成功，查看CPLD版本号发生变化<br>b. 日志显示未执行寄存器保存与恢复相关流程 |
| 12 | 升级无感CPLD包，正确配置寄存器保存与恢复相关属性 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中正确配置CpldRestoreReg对象，其中RestoreValueState固定为0 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b<br>3. 使用mdbctl读取CPLD指定寄存器值，预期有结果c | a. CPLD升级成功，查看CPLD版本号发生变化<br>b. 日志显示执行寄存器保存与恢复相关流程<br>c. 寄存器值恢复为CSR中配置值 |
| 13 | 升级无感CPLD包，寄存器状态配置为异常，恢复为默认值 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中正确配置CpldRestoreReg对象，其中RestoreValueState固定为1，RestoreType为0，RestoreDefaultValue配置为与RestoreValue不同 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b<br>3. 使用mdbctl读取CPLD指定寄存器值，预期有结果c | a. CPLD升级成功，查看CPLD版本号发生变化<br>b. 日志显示执行寄存器保存与恢复相关流程<br>c. 寄存器值恢复为CSR中RestoreDefaultValue的配置值 |
| 14 | 升级无感CPLD包，寄存器状态配置为异常，升级报错退出 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中正确配置CpldRestoreReg对象，其中RestoreValueState固定为1，RestoreType为0<br>4. CSR中未配置HotUpgradeFailedProcess属性 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级失败<br>b. 日志显示保存与恢复寄存器流程异常 |
| 15 | 升级无感CPLD包，寄存器状态配置为异常，回退至冷升级 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中正确配置CpldRestoreReg对象，其中RestoreValueState固定为1，RestoreType为0<br>4. CSR中配置HotUpgradeFailedProcess属性为1 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b<br>3. 执行生效操作，预期有结果c | a. CPLD升级成功，查看CPLD版本号未发生变化<br>b. 日志显示保存与恢复寄存器流程异常，回退至冷升级<br>c. CPLD版本号发生变化 |
| 16 | 升级无感CPLD包，未配置BMC握手寄存器 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中未配置WriteSignalReg属性 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级成功，查看CPLD版本号发生变化<br>b. 日志显示未执行写握手寄存器的流程 |
| 17 | 升级无感CPLD包，未配置消费模块握手寄存器 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中未配置CpldReadSignalReg对象 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级成功，查看CPLD版本号发生变化<br>b. 日志显示未执行等待握手寄存器的流程 |
| 18 | 升级无感CPLD包，配置BMC握手寄存器 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中正确配置WriteSignalReg属性 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级成功，查看CPLD版本号发生变化<br>b. 日志显示执行了写握手寄存器的流程 |
| 19 | 升级无感CPLD包，配置消费模块握手寄存器，等待未超时 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中正确配置CpldReadSignalReg对象，Reg属性打桩为一个可写的寄存器 | 1. 登录BMC前台，升级无感CPLD升级包，在升级过程中使用mdbctl命令修改Reg属性为消费模块返回值，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级成功，查看CPLD版本号发生变化<br>b. 日志显示执行了等待握手寄存器的流程 |
| 20 | 升级无感CPLD包，配置消费模块握手寄存器，等待超时，升级报错退出 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中正确配置CpldReadSignalReg对象，Reg属性打桩为常数<br>4. CSR中未配置HotUpgradeFailedProcess属性 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级失败<br>b. 日志显示执行了等待握手寄存器超时 |
| 21 | 升级无感CPLD包，配置消费模块握手寄存器，等待超时，回退至冷升级 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中正确配置CpldReadSignalReg对象，Reg属性打桩为常数<br>4. CSR中配置HotUpgradeFailedProcess属性为1 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b<br>3. 执行生效操作，预期有结果c | a. CPLD升级成功，查看CPLD版本号未发生变化<br>b. 日志显示执行了等待握手寄存器超时，回退至冷升级<br>c. CPLD版本号发生变化 |
| 22 | 升级无感CPLD包，未配置GPIO引脚编号 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中未配置UpgradeGpioIndex属性 | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级成功，查看CPLD版本号发生变化<br>b. 日志显示未执行操作GPIO的操作 |
| 23 | 升级无感CPLD包，配置GPIO引脚编号为无效值 | 1. BMC正常运行<br>2. 环境上当前运行的CPLD逻辑支持无感升级<br>3. CSR中配置UpgradeGpioIndex属性为无效值（255以外） | 1. 登录BMC前台，升级无感CPLD升级包，预期有结果a<br> 2. 后台查看general_hardware组件日志，预期有结果b | a. CPLD升级失败<br>b. 日志显示操作GPIO失败 |

### 2.1.12 装备能力差异分析
<!-- 当前功能是否在装备版本和Release版本中存在能力差异，若有差异需要进行说明 -->
不涉及

### 2.1.13 持久化分析
<!-- 当前的功能是否涉及持久化，尤其是持久化类型变更或某个属性新增了取值，是否兼容老版本 -->
不涉及

## 2.2 非功能质量属性设计
### 2.2.1 扩展性分析
<!-- 考虑后续新增类似功能可以很好地扩展 -->
本需求开发过程中，对于代码中已有的重复流程提取了公共流程的函数方法。后续开发类似功能时，无需再重复实现这些重复的功能，具有良好的可扩展性。

### 2.2.2 重用性分析
<!-- 是否为通用处理方式、接口，如果是得考虑重用性 -->
本需求开发的代码流程是无感升级专用的处理分支，不涉及重用性。

### 2.2.3 可测试性分析
<!-- 此需求如何验证，是否可直接验证，or通过XXX功能覆盖验证，or需要单独怎加测试接口验证 -->
本需求相关的特性可以通过硬件提供的无感升级CPLD包，在对应环境上进行验证。通过打桩配置环境上的CSR文件，可以具体独立验证到每个功能点的正常和异常分支。

### 2.2.4 资料分析
<!-- 是否涉及资料修改 -->
不涉及

### 2.2.5 资源使用分析
<!-- 新增线程、内存分配、模型属性名长度是否合理，CPU占用率是否会激增，Flash中新增文件是否合理（频繁读写Flash会大幅缩短emmc寿命）；是否涉及消息队列，如果涉及请检查是否存在某些场景下消息队列会满导致消息丢失，例如大量消息发送到队列且处理消息需要耗费较长时间的场景。 -->
不涉及

### 2.2.6 可靠性分析
| 编号 | 场景 | 问题描述 | 可靠性影响 | 问题级别 | 建议解决方案/需求 | 讨论结果 | 跟踪人 | 备注 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | CPLD无感升级失败的异常情况处理 | 不同产品对于CPLD无感升级失败的处理策略不同，无法归一 | 影响CPLD升级失败后处理的设计方案 | 一般 | CSR中新增私有属性，产品可以根据具体需求对无感升级失败的处理动作进行决定：按照冷升级重新尝试，或是直接失败 | | | |
| 2 | CPLD从有感升级版本升级至无感升级版本的处理 | 当前运行的CPLD逻辑为有感升级版本时，不支持通过无感升级流程升级新固件，必须在flash加载后AC生效 | 影响组件对于无感升级CPLD包的处理判断逻辑 | 一般 | CSR中新增私有属性，关联CPLD的寄存器，BMC通过读取该寄存器判断当前CPLD逻辑是否支持无感升级 | | | |
| 3 | CPLD升级过程中，由于链路故障导致部分CPLD写入升级文件失败 | 部分CPLD存在链路故障的问题，当执行无感升级操作时，由于链路故障，这些CPLD无法写入升级文件，导致升级失败 | 影响CPLD的升级结果 | 一般 | 沿用当前CPLD冷升级策略，当部分CPLD链路故障升级失败时，依然先尝试向所有CPLD写升级文件，然后返回失败，提示维护人员排查 | | | |
| 4 | CPLD并发升级场景，当部分CPLD处于无感升级流程中时又下发CPLD升级信号 | CPLD并发升级，当前有CPLD正在执行无感升级，此时前台再次上传CPLD升级包执行其他升级操作。多个升级操作并行可能导致冲突 | 并发冲突可能影响性CPLD的升级结果 | 一般 | 无感升级策略与冷升级保持一致，在升级流程前后进行加锁/解锁处理，防止出现冲突情况 | | | |
| 5 | CPLD生效前BMC复位 | CPLD升级文件写入完成，注册生效任务后（且此时没有生效文件），BMC发生重启，需要保证此时之前注册的生效任务不丢失 | 影响BMC启动时对生效任务的处理 | 一般 | 沿用固件管理模块的机制，BMC启动时自动重新注册之前的生效任务，即使此时没有对应生效文件也可以保证正常生效 | | | |
| 6 | CPLD生效前AC复位 | CPLD升级文件写入完成，注册生效任务后（且此时没有生效文件），发生AC复位 | 影响AC复位后BMC对生效任务的处理 | 一般 | AC复位后CPLD会自行生效，无需重复注册生效任务 | | | |
| 7 | CPLD升级过程中AC复位 | CPLD升级文件写入过程中发生AC复位，需要确保重新启动后CPLD能自行恢复 | 影响AC复位后CPLD自行恢复的机制 | 一般 | 沿用固件管理模块的机制，BMC启动后自动重新执行复位前未完成的升级任务 | | | |
| 8 | 握手阶段中寄存器残留值影响BMC的判断 | 进入无感升级前后的握手阶段时，由于各个握手寄存器可能存在上次升级成功（或上次升级失败）后残留的值，影响下一次无感升级中BMC对寄存器的判断处理 | 影响BMC对握手寄存器中值的正常判断逻辑 | 一般 | 两次握手操流程开始前，BMC都先向WriteSignalReg中写入0值。CPLD逻辑判断当WriteSignalReg跳变时，自动将所有ReadSignlReg清零。从而确保每次握手操作开始前这些寄存器的值都符合预期 | | | |
| 9 | 握手阶段超时影响消费模块的状态恢复 | 进入无感升级前后的握手阶段时，若消费模块意外响应超时，BMC返回失败升级结束，此时消费模块需要感知到升级操作已经失败结束，从而可以恢复自身状态而非继续等待 | 影响握手阶段超时后消费模块的恢复流程 | 一般 | 当握手流程发生超时后，BMC在返回升级失败前总是先将WriteSignalReg写为特定值（0x11）。消费模块通过检查该寄存器的值即可判断是否已经发生了超时，从而决定是否需要开始恢复 | | | |
| 10 | 环境运行无感CPLD，BMC由新版本回退至旧版本 | 环境运行无感CPLD，BMC由新版本回退至旧版本，此时旧版本BMC无法识别当前CPLD是否为无感CPLD，需要保证此时CPLD功能正常 | 影响CPLD正常功能 | 一般 | CPLD功能独立，不与BMC版本耦合。BMC无法识别CPLD是否为无感不影响其功能 | | | |
| 11 | 环境运行无感CPLD，使用旧版本BMC升级无感CPLD | 环境运行无感CPLD，使用旧版本BMC升级无感CPLD。此时旧版本BMC不支持无感升级功能，需要保证这种情况下升级成功 | 影响CPLD的升级结果 | 一般 | 由于旧版本BMC不支持无感CPLD，该场景会按照冷升级进行升级，注册生效任务。执行生效后CPLD能正常升级至目标版本 | | | |



### 2.2.7 安全性分析
| 安全合规项 | 是否涉及 | 现有的防护措施 |
| --- | --- | --- |
| 访问控制（通道、文件权限、用户权限、查询权限、配置权限、接口权限） | 不涉及 |  |
| 敏感数据 | 不涉及 |  |
| 日志（操作日志、维护日志、安全日志、运行日志） | 不涉及 |  |
| 文档 | 不涉及 |  |
| 加密及算法 | 不涉及 |  |
| 新增关键资源（密钥、证书、关键配置）备份、恢复 | 不涉及 |  |
| 新增对外接口入参校验 | 不涉及 |  |
| 新增开源及三方软件引入 | 不涉及 |  |
# 3.功能实现
<!-- 通过表格、流程图、简明文字描述提供，力求容易看懂、容易实现，详细描述细节。 -->
## 3.1 支持CPLD无感升级的类型配置
### 3.1.1 功能实现设计
本功能通过解析固件包中的update.cfg配置文件，识别固件包是否为无感升级类型。同时读取待升级CPLD的标记寄存器，判断CPLD是否支持无感升级功能，从而综合判断执行无感升级流程还是冷升级流程。实现策略如下：
1. 在固件升级prepare阶段，框架下发解包后的update.cfg文件路径。
2. fw_cfgs模块解析update.cfg文件，提取每个Firmware组的配置信息，其中新增的HotValidType字段表示当前固件是否为无感升级。fw_cfgs模块保存该字段信息。
3. 在process阶段，fw_upgrade模块根据保存的HotValidType字段值判断升级类型：
   - 若HotValidType存在且不为0，则进一步判断CPLD的标记寄存器值：
     - 若标记寄存器显示支持无感升级，则进入无感升级流程
     - 若标记寄存器显示不支持无感升级，则进入冷升级流程
   - 若HotValidType属性不存在或为0，则进入原有冷升级流程

### 3.1.2 功能详细设计
执行无感升级流程时，硬件需要提供无感升级专用的固件包。为将这种固件包和已有的冷升级固件包进行区分，硬件约定无感升级固件包的update.cfg文件中新增HotValidType属性。具体配置示例如下：

```
[Firmware1]
Uid=xxx,xxx
ComponentID=xxx
ComponentIDEx=xxx
HotValidType=1
...
```

同时，CPLD需要提供寄存器，用来标记当前CPLD是否支持无感升级功能，需要在LogicFirmware对象中新增私有属性HotUpgradeSupport，关联CPLD的标记寄存器，从而确保代码在升级流程中可以读取到该寄存器。具体新增的属性及说明如下：

| 属性名 | 类型 | 说明 |
| ------ | ---- | ---- |
| HotUpgradeSupport | U8 | CPLD无感升级功能标记寄存器。0：不支持无感升级，1：支持无感升级，其他值（异常场景）：不支持无感升级。默认值0 |

general_hradware组件在升级的prepare阶段会解析固件包的update.cfg文件内容。当读取到新增的HotValidType字段时，解析模块会将该字段保存在内存中。固件升级的process阶段中，组件会根据保存的字段属性做区分。如果HotValidType字段存在且不为0，则进一步判断
HotUpgradeSupport的值：如果HotUpgradeSupport为0，则认为固件包是无感升级流程，执行无感升级的流程分支；如果HotUpgradeSupport为1，则执行冷升级流程。如果保存的otValidType字段不存在或者为0，则同样进入已有的冷升级分支进行后续处理。

无感升级的类型配置与解析流程图如下：

```mermaid
graph TD
    A[固件升级 prepare阶段] --> B[框架下发升级信号，包含update.cfg文件] 
    B--> C[fw_cfgs解析配置文件]
    C --> D[提取HotValidType字段并保存]
    D --> E[prepare阶段结束]
    F[固件升级 process阶段] --> G{HotValidType != 0?}
    G -->|是| H1{待升级CPLD标志寄存器是否显示支持无感升级？}
    H1 -->|是| H[进入无感升级流程<br/>hot_upgrade_process]
    G -->|否| I[进入冷升级流程<br/>process/iic_process]
    H1 -->|否| I
    H --> J[后续处理...]
    I --> K[后续处理...]
    J --> L[process阶段结束]
    K --> L
```

### 3.1.3 开发者测试
<!--
增加模块接口：以活动图/流程图等形式明确模块内处理流程，针对模块处理流程中的分支进行覆盖
修改模块接口处理流程：覆盖修改影响流程分支
-->
#### 3.1.3.1 单元测试
<!-- UT，主要是功能单元测试，测试对象是功能单元接口。UT测试设计要从黑盒（功能）角度设计，从输入(I)、处理（B）、预期输出（O）的角度进行用例分析设计，测试覆盖率仅作为反馈，用于分析哪些功能场景没有覆盖到，从而指导测试设计优化并补充测试用例 -->
| 组件名 | 用例类型 | 测试用例描述 | 用例名称 | 预置条件 | 操作步骤 | 预期结果 |
| ---- | ---- | ---- | ---- | ---- | ---- | ---- |

#### 3.1.3.2 集成测试
<!-- IT，主要是组件/模块内的集成测试，测试对象是模块/组件接口。IT测试设计将模块/组件当作黑盒测试，IT测试用例中禁止对组件/模块内部代码打桩，如果确实有少量场景难以构造，可以考虑在测试框架中统一打桩并提供接口供测试用例调用构造场景。
说明：API测试属于IT，其测试对象是微服务接口。
PCST，是指PC上的服务集成测试，测试对象是功能需求。PCST测试设计，要覆盖正常功能、异常功能和交叉功能，采用灰盒 -->
不涉及

## 3.2 支持CPLD无感升级前置处理配置
### 3.2.1 功能实现设计
本功能通过CSR配置决定无感升级前是否需要进行前置处理。根据产品具体业务场景，部分CPLD升级时需要确保BIOS不处于正在启动中的状态，从而保证CPLD的升级不影响业务功能。为实现以上功能点，需要在LogicFirmware对象中新增私有属性。general_hardware组件代码进行处理时，只有当对应的属性正确配置时，才会执行前置处理配置步骤，从而实现该无感升级步骤的灵活可配。

该功能点具体实现策略如下：
1. 检查CSR中PrepareHotUpgrade属性是否配置且有效
2. 若配置有效，遍历数组中的每个前置处理项并执行对应的处理逻辑
3. 当前支持的前置处理项为WaitBiosStart，表示等待BIOS启动完成（最多等待300秒）
4. 若等待超时，根据HotUpgradeFailedProcess配置决定后续处理
5. 若PrepareHotUpgrade属性未配置，直接返回OK跳过前置处理

### 3.2.2 功能详细设计
为实现动态配置前置处理功能，需要在LogicFirmware对象中新增私有属性。具体新增的属性及说明如下：

| 属性名 | 类型 | 说明 |
| ------ | ---- | ---- |
| PrepareHotUpgrade | String[] | CPLD无感升级需要的前置处理项数组。当前支持的取值：WaitBiosStart（等待BIOS启动完成） |

为确保该功能点的灵活可配，PrepareHotUpgrade属性被设计为数组类型，数组中的每一个字符串即为一个需要处理的升级前置动作，从而确保该功能的灵活可配置。

无感升级流程的执行分支中，新增函数hot_upgrade_prepare实现前置处理逻辑。该函数采用表驱动方式，根据PrepareHotUpgrade数组配置的前置处理项，遍历并调用对应的处理函数。当前支持的前置处理项及其处理函数如下：

| 前置处理项 | 处理函数 | 说明 |
| ---------- | -------- | ---- |
| WaitBiosStart | wait_bios_status | 等待BIOS启动完成 |

若后续需要新增其他前置处理项，只需在表中注册新的处理项及其对应的处理函数即可，无需修改遍历逻辑。每个处理函数执行过程中，若发生超时或失败，则无感升级流程失败。具体是否需要按照冷升级流程继续执行还是返回升级失败，通过CSR的HotUpgradeFailedProcess属性进行指定。该属性的说明如下：

| 属性名 | 类型 | 说明 |
| ------ | ---- | ---- |
| HotUpgradeFailedProcess | U8 | CPLD无感升级前置处理与升级前握手失败时的处理方法。0：返回失败；1：按照冷升级流程继续执行；其他值：返回失败。默认值：0 |

前置处理配置的流程图如下：

```mermaid
graph TD
    A[进入前置处理流程] --> B{PrepareHotUpgrade是否配置?}
    B -->|未配置| C[返回OK，跳过前置处理]
    B -->|已配置| D[遍历PrepareHotUpgrade数组]
    D --> E{取下一个前置处理项}
    E -->|WaitBiosStart| F[调用wait_bios_status函数]
    E -->|其他项| G[调用对应的处理函数]
    E -->|遍历完成| H[返回OK]
    F --> I{执行成功?}
    G --> J{执行成功?}
    I -->|成功| E
    I -->|失败/超时| K{HotUpgradeFailedProcess是否为1？}
    J -->|成功| E
    J -->|失败/超时| K
    K -->|是| L[返回NORMAL_UPGRADE<br/>回退冷升级]
    K -->|否| M[返回ERR报错退出]
```

### 3.2.3 开发者测试
<!--
增加模块接口：以活动图/流程图等形式明确模块内处理流程，针对模块处理流程中的分支进行覆盖
修改模块接口处理流程：覆盖修改影响流程分支
-->
#### 3.2.3.1 单元测试
<!-- UT，主要是功能单元测试，测试对象是功能单元接口。UT测试设计要从黑盒（功能）角度设计，从输入(I)、处理（B）、预期输出（O）的角度进行用例分析设计，测试覆盖率仅作为反馈，用于分析哪些功能场景没有覆盖到，从而指导测试设计优化并补充测试用例 -->
| 组件名 | 用例类型 | 测试用例描述 | 用例名称 | 预置条件 | 操作步骤 | 预期结果 |
| ---- | ---- | ---- | ---- | ---- | ---- | ---- |
| general_hardware | UT | 前置处理配置为空数组，跳过前置处理执行无感升级成功 | test_hot_upgrade_cpld_full_success_with_all_config | PrepareHotUpgrade属性配置为空数组 | 执行hot_upgrade_cpld函数 | 返回OK，无感升级成功 |
| general_hardware | UT | 前置处理配置WaitBiosStart且BIOS已启动完成，前置处理成功 | test_hot_upgrade_cpld_with_prepare_hot_upgrade | PrepareHotUpgrade配置WaitBiosStart，BIOS状态为已启动完成 | 执行hot_upgrade_cpld函数 | 返回OK，前置处理成功后继续无感升级 |
| general_hardware | UT | 前置处理配置WaitBiosStart且BIOS正在启动超时，升级失败 | test_hot_upgrade_cpld_bios_timeout | PrepareHotUpgrade配置WaitBiosStart，BIOS状态为正在启动，HotUpgradeFailedProcess=0 | 执行hot_upgrade_cpld函数，等待300秒超时 | 返回ERR，无感升级失败 |
| general_hardware | UT | 前置处理配置WaitBiosStart且BIOS正在启动超时，回退冷升级 | test_hot_upgrade_cpld_bios_timeout_with_fallback | PrepareHotUpgrade配置WaitBiosStart，BIOS状态为正在启动，HotUpgradeFailedProcess=1 | 执行hot_upgrade_cpld函数，等待300秒超时 | 返回NORMAL_UPGRADE，回退冷升级流程 |

#### 3.2.3.2 集成测试
<!-- IT，主要是组件/模块内的集成测试，测试对象是模块/组件接口。IT测试设计将模块/组件当作黑盒测试，IT测试用例中禁止对组件/模块内部代码打桩，如果确实有少量场景难以构造，可以考虑在测试框架中统一打桩并提供接口供测试用例调用构造场景。
说明：API测试属于IT，其测试对象是微服务接口。
PCST，是指PC上的服务集成测试，测试对象是功能需求。PCST测试设计，要覆盖正常功能、异常功能和交叉功能，采用灰盒 -->
不涉及

## 3.3 支持CPLD无感升级逻辑数据持久化
### 3.3.1 功能实现设计
本功能通过CSR配置决定无感升级前是否需要通知CPLD执行逻辑数据持久化。BMC在无感升级前通知CPLD开始执行逻辑数据持久化，并等待CPLD完成逻辑数据持久化后，再执行后续的升级步骤。实现策略如下：
1. 检查CSR中ValidBeforeAction和ValidBeforeActionStatus属性是否配置且有效
2. 若配置有效，向ValidBeforeAction寄存器写入1，通知CPLD开始执行逻辑数据持久化
3. 轮询等待ValidBeforeActionStatus寄存器变为1，表示CPLD已完成数据持久化（最多重试3次）
4. 若CPLD返回成功，继续后续无感升级流程；若失败，返回报错结果
5. 若CSR属性未配置或无效值（255），直接返回OK跳过数据持久化

### 3.3.2 功能详细设计
为实现动态配置逻辑数据持久化功能，需要在LogicFirmware对象中新增私有属性。仅当以下属性均正确配置时，代码才会执行对应的步骤。具体新增的属性及说明如下：

| 属性名 | 类型 | 说明 |
| ------ | ---- | ---- |
| ValidBeforeAction | U8 | CPLD逻辑数据持久化时，BMC通知CPLD开始持久化的寄存器。默认值255（表示无效） |
| ValidBeforeActionStatus | U8 | CPLD逻辑数据持久化时，BMC等待CPLD返回持久化结果的寄存器。默认值255（表示无效） |

无感升级流程的执行分支中，新增函数cpld_data_persistence实现该功能点。该函数首先判断待升级的CPLD对象是否正确配置了ValidBeforeAction和ValidBeforeActionStatus属性，若是则说明当前CPLD需要执行逻辑数据持久化步骤，否则说明该CPLD不需要执行这些流程，直接返回成功，执行后续步骤即可。BMC访问ValidBeforeAction配置的寄存器，向该寄存器中写入1，通知CPLD开始执行逻辑数据持久化。CPLD逻辑感知到该寄存器值变为1后，即开始执行逻辑数据持久化的操作。在CPLD完成逻辑数据持久化后，会将ValidBeforeActionStatus对应的寄存器写为1，以通知BMC。BMC会周期性读取ValidBeforeActionStatus对应的寄存器，如果读到该寄存器值为1，则说明CPLD已完成逻辑数据持久化，可以继续执行后续操作。

逻辑数据持久化过程中，如果等待超时，则无感升级流程失败。具体是否需要按照冷升级流程继续执行还是返回升级失败，通过CSR的HotUpgradeFailedProcess属性进行指定。

逻辑数据持久化的流程图如下：

```mermaid
graph TD
    A[进入数据持久化流程] --> B{ValidBeforeAction和ValidBeforeActionStatus是否有效?}
    B -->|无效值255| C[返回OK，跳过数据持久化]
    B -->|有效| D[写入ValidBeforeAction=1<br/>通知CPLD执行数据持久化]
    D --> E{写入成功?}
    E -->|失败| F[根据HotUpgradeFailedProcess<br/>决定后续处理]
    E -->|成功| G[等待ValidBeforeActionStatus=1<br/>最多重试3次]
    G --> H{CPLD返回成功?}
    H -->|成功| I[返回OK，继续无感升级]
    H -->|失败| F
```

### 3.3.3 开发者测试
<!--
增加模块接口：以活动图/流程图等形式明确模块内处理流程，针对模块处理流程中的分支进行覆盖
修改模块接口处理流程：覆盖修改影响流程分支
-->
#### 3.3.3.1 单元测试
<!-- UT，主要是功能单元测试，测试对象是功能单元接口。UT测试设计要从黑盒（功能）角度设计，从输入(I)、处理（B）、预期输出（O）的角度进行用例分析设计，测试覆盖率仅作为反馈，用于分析哪些功能场景没有覆盖到，从而指导测试设计优化并补充测试用例 -->
| 组件名 | 用例类型 | 测试用例描述 | 用例名称 | 预置条件 | 操作步骤 | 预期结果 |
| ---- | ---- | ---- | ---- | ---- | ---- | ---- |
| general_hardware | UT | 数据持久化CSR属性未配置或为无效值255，跳过数据持久化 | test_hot_upgrade_cpld_success | ValidBeforeAction和ValidBeforeActionStatus配置为255或未配置 | 执行hot_upgrade_cpld函数 | 返回OK，跳过数据持久化步骤 |
| general_hardware | UT | 数据持久化CSR属性有效但CPLD返回失败，升级失败回退冷升级 | test_hot_upgrade_cpld_prepare_fail | ValidBeforeAction和ValidBeforeActionStatus配置有效，ValidBeforeActionStatus值不为1，HotUpgradeFailedProcess=1 | 执行hot_upgrade_cpld函数 | 返回NORMAL_UPGRADE，回退冷升级流程 |
| general_hardware | UT | 数据持久化CSR属性有效但CPLD返回失败，升级失败报错退出 | test_hot_upgrade_cpld_data_persistence_fail | ValidBeforeAction和ValidBeforeActionStatus配置有效，ValidBeforeActionStatus值不为1，HotUpgradeFailedProcess=0 | 执行hot_upgrade_cpld函数 | 返回ERR，无感升级失败 |
| general_hardware | UT | 数据持久化成功，继续执行无感升级流程 | test_hot_upgrade_cpld_data_persistence_fail_with_fallback | ValidBeforeAction和ValidBeforeActionStatus配置有效，ValidBeforeActionStatus值为1 | 执行hot_upgrade_cpld函数 | 返回OK，数据持久化成功继续升级 |

#### 3.3.3.2 集成测试
<!-- IT，主要是组件/模块内的集成测试，测试对象是模块/组件接口。IT测试设计将模块/组件当作黑盒测试，IT测试用例中禁止对组件/模块内部代码打桩，如果确实有少量场景难以构造，可以考虑在测试框架中统一打桩并提供接口供测试用例调用构造场景。
说明：API测试属于IT，其测试对象是微服务接口。
PCST，是指PC上的服务集成测试，测试对象是功能需求。PCST测试设计，要覆盖正常功能、异常功能和交叉功能，采用灰盒 -->
不涉及

## 3.4 支持CPLD无感升级涉及寄存器的保存和恢复
### 3.4.1 功能实现设计
本功能通过CSR配置在无感升级过程中保存和恢复关键寄存器的值。CPLD无感升级过程中，需要确保某些关键寄存器的值在升级前后保持一致，以保证业务功能的正常运行。为实现该功能，CSR中需要新增对象CpldRestoreReg，该对象包含属性RestoreReg、RestoreValue、RestoreValueState、RestoreDefaultValue、RestoreType、RefLogicFirmware，用以表示CPLD的一个需要恢复的寄存器的具体信息。该功能的实现策略如下：
1. 在无感升级第一次握手前，BMC根据CSR配置遍历每一个需要保存恢复的CpldRestoreReg对象，将该寄存器需要恢复的值读出并保存在数组中
2. 在无感升级第二次握手后，BMC遍历保存的数组，将保存的值写入对应的CPLD寄存器，恢复寄存器值
3. 若CpldRestoreReg未配置，则跳过保存和恢复步骤
4. 若寄存器的保存流程发生异常，则根据HotUpgradeFailedProcess配置决定是否按照冷升级继续执行。若寄存器的恢复流程发生异常，则报错退出

### 3.4.2 功能详细设计
无感升级的流程的执行分支中，新增函数save_register和restore_register实现该功能点。save_register用于在第一次握手时保存寄存器信息，restore_register用于在第二次握手后恢复寄存器信息。具体需要保存并恢复哪些寄存器，以及寄存器的恢复策略，由新增的CSR对象CpldRestoreReg承载，每个对象对应CPLD的一个寄存器。该对象的每个属性以及含义如下：

| 属性名 | 类型 | 说明 |
| ------ | ---- | ---- |
| RestoreReg | U8 | 需要保存与恢复的寄存器Accessor对象 |
| RestoreValue | U8 | 需要保存与恢复的寄存器值 |
| RestoreValueState | U8 | RestoreValue的读取状态，默认值0 |
| RestoreDefaultValue | U8 | RestoreValueState状态异常时的默认恢复值，默认值0 |
| RestoreType | U8 | 寄存器恢复类型，不同取值对应不同的寄存器恢复策略。具体恢复方式见后续说明 |
| RefLogicFirmware | U8[] | 关联该寄存器所在的LogicFirmware对象 |

其中，RestoreType属性的取值决定了寄存器保存与恢复的方式。当该属性配置为不同值时，具体的寄存器保存与恢复策略如下：

| RestoreType | RestoreValueState | 处理方式 |
| ----------- | ----------------- | -------- |
| 0 | 0 | 升级前保存RestoreValue的值，升级后使用保存值恢复到RestoreReg中 |
| 0 | 非0 | 升级前保存RestoreDefaultValue的值，升级后使用保存值恢复到RestoreReg中 |
| 1 | 0 | 升级前保存RestoreValue的值，升级后使用保存值恢复到RestoreReg中 |
| 1 | 非0 | 返回报错 |
| 其他值（异常配置） | 任意 | 不处理该寄存器 |

以下是新增对象的示例配置方法：
```
"LogicFirmware_Test1": {
    ...
},
"CpldRestoreReg_Test1": {
    "RestoreReg": "#/Accessor_Reg1.Value",
    "RestoreValue": 5,
    "RefLogicFirmware"： "#/LogicFirmware_Test1"
},
"CpldRestoreReg_Test2": {
    "RestoreReg": "#/Accessor_Reg2.Value",
    "RestoreValue": "<=/Scanner_Reg2.Value",
    "RestoreValueState": "<=/Scanner_Reg2.State",
    "RestoreDefaultValue": 10,
    "RefLogicFirmware"： "#/LogicFirmware_Test1"
},
"CpldRestoreReg_Test3": {
    "RestoreReg": "#/Accessor_Reg3.Value",
    "RestoreValue": "<=/Scanner_Reg3.Value",
    "RestoreValueState": "<=/Scanner_Reg3.State",
    "RestoreType": 1,
    "RefLogicFirmware"： "#/LogicFirmware_Test1"
}
```

基于以上的寄存器保存与恢复策略，save_register和restore_register的实现逻辑如下：
```mermaid
graph TD
    A[save_register函数] --> B{CpldRestoreReg对象是否存在?}
    B -->|否| C[返回OK，跳过保存]
    B -->|是| D[遍历所有CpldRestoreReg对象]
    D --> E{RestoreValueState值?}
    E -->|0| F[保存RestoreValue]
    E -->|非0| G{RestoreType值?}
    G -->|0| H[保存RestoreDefaultValue]
    G -->|非0| I[返回失败<br/>根据HotUpgradeFailedProcess决定后续处理]
    F --> K[存入saved_reg_values变量]
    H --> K
    K --> L[继续下一个寄存器]
    L --> D
    D -->|遍历完成| M[返回OK]
    
    N[restore_register函数] --> O{saved_reg_values变量是否有值?}
    O -->|否| P[返回OK，跳过恢复]
    O -->|是| Q[遍历所有CpldRestoreReg对象]
    Q --> R[将saved_reg_values写入RestoreReg]
    R --> S[清空saved_reg_values]
    S --> T[返回结果]
```

此外，由于每个CpldRestoreReg都是与LogicFirmware独立的对象，需要保证在升级过程中，代码通过LogicFirmware对象能够访问到所有相关的CpldRestoreReg对象，而仅靠CSR配置无法实现这一功能。因此需要在固件分发时新增对CpldRestoreReg对象的处理逻辑，在接收到CpldRestoreReg对象时，寻找与该对象相关的LogicFirmware对象，并在LogicFirmware对象中自行创建数组，用于保存每一个CpldRestoreReg对象。

### 3.4.3 开发者测试
<!--
增加模块接口：以活动图/流程图等形式明确模块内处理流程，针对模块处理流程中的分支进行覆盖
修改模块接口处理流程：覆盖修改影响流程分支
-->
#### 3.4.3.1 单元测试
<!-- UT，主要是功能单元测试，测试对象是功能单元接口。UT测试设计要从黑盒（功能）角度设计，从输入(I)、处理（B）、预期输出（O）的角度进行用例分析设计，测试覆盖率仅作为反馈，用于分析哪些功能场景没有覆盖到，从而指导测试设计优化并补充测试用例 -->
| 组件名 | 用例类型 | 测试用例描述 | 用例名称 | 预置条件 | 操作步骤 | 预期结果 |
| ---- | ---- | ---- | ---- | ---- | ---- | ---- |
| general_hardware | UT | 寄存器恢复配置未配置，跳过保存恢复步骤 | test_hot_upgrade_cpld_success | restore_regs属性未配置或为空 | 执行hot_upgrade_cpld函数 | 返回OK，跳过寄存器保存恢复 |
| general_hardware | UT | RestoreType=0且RestoreValueState=0，保存RestoreValue值并恢复成功 | test_hot_upgrade_cpld_handshake_after_fail | restore_regs配置RestoreType=0，RestoreValueState=0 | 执行hot_upgrade_cpld函数，第一次握手前保存，第二次握手后恢复 | 返回OK，寄存器保存恢复成功 |
| general_hardware | UT | RestoreType=0且RestoreValueState非0，保存RestoreDefaultValue值并恢复成功 | - | restore_regs配置RestoreType=0，RestoreValueState非0，RestoreDefaultValue有效值 | 执行hot_upgrade_cpld函数 | 返回OK，使用RestoreDefaultValue恢复 |
| general_hardware | UT | RestoreType=1且RestoreValueState非0，保存失败回退冷升级 | test_hot_upgrade_cpld_restore_type1_fail_with_fallback | restore_regs配置RestoreType=1，RestoreValueState非0，HotUpgradeFailedProcess=1 | 执行hot_upgrade_cpld函数 | 返回NORMAL_UPGRADE，回退冷升级流程 |
| general_hardware | UT | RestoreType=1且RestoreValueState非0，保存失败报错退出 | test_hot_upgrade_cpld_restore_type1_fail | restore_regs配置RestoreType=1，RestoreValueState非0，HotUpgradeFailedProcess=0 | 执行hot_upgrade_cpld函数 | 返回ERR，无感升级失败 |
| general_hardware | UT | RestoreType为其他值，跳过该寄存器处理 | test_hot_upgrade_cpld_restore_regs_type_other | restore_regs配置RestoreType=2或其他异常值 | 执行hot_upgrade_cpld函数 | 返回OK，跳过该寄存器处理 |
| general_hardware | UT | 寄存器恢复写入失败，报错退出 | test_hot_upgrade_cpld_restore_fail | restore_regs配置RestoreReg为不可写入对象 | 执行hot_upgrade_cpld函数 | 返回ERR，恢复失败报错退出 |

#### 3.4.3.2 集成测试
<!-- IT，主要是组件/模块内的集成测试，测试对象是模块/组件接口。IT测试设计将模块/组件当作黑盒测试，IT测试用例中禁止对组件/模块内部代码打桩，如果确实有少量场景难以构造，可以考虑在测试框架中统一打桩并提供接口供测试用例调用构造场景。
说明：API测试属于IT，其测试对象是微服务接口。
PCST，是指PC上的服务集成测试，测试对象是功能需求。PCST测试设计，要覆盖正常功能、异常功能和交叉功能，采用灰盒 -->
不涉及

## 3.5 支持CPLD无感升级BMC与消费模块的交互
### 3.5.1 功能实现设计
本功能通过CSR配置实现BMC与消费模块之间的握手机制。在CPLD业务正常运行时，会有各种消费模块持续与CPLD进行交互与处理。如果此时CPLD突然完成升级与生效动作，消费模块与CPLD的交互情况会发生异常，进而影响业务功能。因此无感升级过程中，BMC需要与消费模块建立通信机制，在升效动作开始前通知消费模块即将进行无感升级，并等待消费模块完成必要准备后才继续执行后续步骤。同样，在生效步骤完成后BMC也要通知消费模块升级已完成，从而让消费模块进行恢复操作。

为实现以上功能点，LogicFirmware对象下需要新增属性WriteSignalReg，关联CPLD的一个给定寄存器。BMC在无感升级的特定阶段向该寄存器中写入数值，同时所有的消费模块会持续查询该寄存器的数值，当寄存器数值发生变化时，即代表接收到BMC发送的信号，开始执行升级前准备工作（或者升级后恢复工作）。消费模块同样通过写CPLD寄存器的方式向BMC发送准备完成的信号。由于消费模块可能存在多个，所以需要新增多个对象代表每一个消费模块所使用的寄存器。为实现该功能，CSR中需要新增对象ReadSignalReg，该对象包含属性Reg、RefLogicFirmware，对应一个消费模块使用的寄存器。该功能的实现策略如下：

1. 在CPLD生效开始前，BMC通过LogicFirmware对象的WriteSignalReg属性访问寄存器，写入0x55，通知消费模块即将无感升级
1. BMC轮询所有的ReadSignalReg对象，等待所有消费模块将各自的寄存器值置为0x55，表示准备完成
2. 若等待超时（最多60秒），BMC向WriteSignalReg写入0x11通知消费模块握手失败，并根据HotUpgradeFailedProcess决定后续处理
3. 在CPLD生效完成后，BMC向WriteSignalReg写入0xAA通知消费模块无感升级完成
4. BMC轮询所有的ReadSignalReg对象，等待所有消费模块将各自的寄存器值置为0xAA，表示已完成恢复处理
5. 最后BMC向WriteSignalReg写入0清零信号寄存器，恢复初始状态
6. 若CSR中未配置WriteSignalReg或ReadSignalReg，则跳过以上流程中写/读的操作

### 3.5.2 功能详细设计
无感升级的流程的执行分支中，新增函数write_signal_reg和wait_signal_reg实现该功能点。write_signal_reg用于BMC向CPLD寄存器中写入指定的值，wait_signal_reg用于等待消费模块向寄存器中写入指定的值。这两个函数是否执行，取决于CSR中是否配置了对应的属性。write_signal_reg依赖CSR中LogicFirmware对象配置有属性WriteSignalReg，该属性的说明如下：

| 属性名 | 类型 | 说明 |
| ------ | ---- | ---- |
| WriteSignalReg | U8 | BMC写入信号通知消费模块的寄存器地址，默认值255（表示无效） |

wait_signal_reg依赖CSR中配置有CpldReadSignalReg，该对象的说明如下：

| 属性名 | 类型 | 说明 |
| ------ | ---- | ---- |
| Reg | U8 | BMC读取消费模块状态的寄存器地址 |
| RefLogicFirmware | U8[] | 引用LogicFirmware对象 |

与3.3.2章节相似，每个CpldReadSignalReg代表一个消费模块使用的寄存器。同样的，BMC也需要在对象分发时对该对象进行处理，在LogicFirmware对象中自行创建数组，用于保存每一个CpldReadSignalReg对象。新增属性和对象的配置示例如下：
```
"LogicFirmware_Test1": {
    ...
    "WriteSignalReg": "#/Accessor_Reg4.Value",
    ...
},
"CpldReadSignalReg_Test1": {
    "Reg": "#/Accessor_Reg5.Value",
    "RefLogicFirmware"： "#/LogicFirmware_Test1"
},
"CpldReadSignalReg_Test2": {
    "Reg": "#/Accessor_Reg6.Value",
    "RefLogicFirmware"： "#/LogicFirmware_Test1"
},
"CpldReadSignalReg_Test2": {
    "Reg": "#/Accessor_Reg7.Value",
    "RefLogicFirmware"： "#/LogicFirmware_Test1"
}
```

在无感升级的前后与消费模块交互的过程中，BMC和消费模块各自会向寄存器中写入各种数值。每个数值的约定含义如下：

| 信号值 | 含义 | 使用时机 |
| ------ | ---- | -------- |
| 0x55 | 无感升级准备就绪 | 无感升级前，通知消费模块即将无感升级 |
| 0xAA | 无感升级完成 | 无感升级后，通知消费模块无感升级完成 |
| 0x11 | 握手超时失败 | BMC等待消费模块响应超时，会将寄存器固定写为该值 |
| 0 | 清零信号 | 恢复初始状态 |

无感升级的流程图如下：

```mermaid
graph TD
    A[无感升级前握手流程] --> B{WriteSignalReg是否有效?}
    B -->|是| C[向WriteSignalReg寄存器中写入0<br>等待500ms]
    C --> E[向WriteSignalReg寄存器中写入0x55]
    E --> D{CpldReadSignalReg是否有效?}
    B -->|否| D
    D -->|是| F[等待所有CpldReadSignalReg的寄存器变为0x55]
    F --> G{等待超时?}
    G -->|是| H[向WriteSignalReg寄存器中写入0x11]
    H --> I[根据HotUpgradeFailedProcess决定后续处理]
    G -->|否| J[返回成功]
    D -->|否| J

    K[无感升级后握手流程] --> L{WriteSignalReg是否有效?}
    L -->|是| M[向WriteSignalReg寄存器中写入0<br>等待500ms]
    M --> N[向WriteSignalReg寄存器中写入0xAA]
    N --> O{CpldReadSignalReg是否有效?}
    L -->|否| O
    O -->|是| P[等待所有CpldReadSignalReg的寄存器变为0xAA]
    P --> Q{等待超时?}
    Q -->|是| R[向WriteSignalReg寄存器中写入0x11]
    R --> S[返回失败]
    Q -->|否| T[返回成功]
    O -->|否| T
```

无感升级过程中，各模块的交互时序图如下：
```mermaid
sequenceDiagram
    participant BMC as BMC
    participant CPLD as CPLD
    participant model1 as 消费模块1
    participant model2 as 消费模块2
    participant modeln as 消费模块n

    Note over BMC: 无感升级前序步骤
    Note over BMC: 生效动作前握手流程开始
    BMC ->> CPLD: 将WriteSignalReg寄存器写为0
    Note over CPLD: 逻辑保证，每当WriteSignalReg寄存器跳变时，自动将所有的CpldReadSignalReg写为0
    BMC ->> CPLD: 将WriteSignalReg寄存器写为0x55
    BMC -->> CPLD: 循环读取所有CpldReadSignalReg，等待寄存器全变为0x55
    model1 -->> CPLD: 读取WriteSignalReg变为0x55
    model2 -->> CPLD: 读取WriteSignalReg变为0x55
    modeln -->> CPLD: 读取WriteSignalReg变为0x55
    Note over model1: 升级前准备工作
    Note over model2: 升级前准备工作
    Note over modeln: 升级前准备工作
    model1 ->> CPLD: 写CpldReadSignalReg为0x55
    model2 ->> CPLD: 写CpldReadSignalReg为0x55
    modeln ->> CPLD: 写CpldReadSignalReg为0x55
    BMC -->> CPLD: 所有CpldReadSignalReg已变为0x55
    Note over BMC: 生效动作前握手流程结束
    Note over BMC: 无感升级生效步骤
    Note over BMC: 生效动作后握手流程开始
    BMC ->> CPLD: 将WriteSignalReg寄存器写为0
    BMC ->> CPLD: 将WriteSignalReg寄存器写为0xAA
    BMC -->> CPLD: 循环读取所有CpldReadSignalReg，等待寄存器全变为0xAA
    model1 -->> CPLD: 读取WriteSignalReg变为0xAA
    model2 -->> CPLD: 读取WriteSignalReg变为0xAA
    modeln -->> CPLD: 读取WriteSignalReg变为0xAA
    Note over model1: 升级后恢复工作
    Note over model2: 升级后恢复工作
    Note over modeln: 升级后恢复工作
    model1 ->> CPLD: 写CpldReadSignalReg为0xAA
    model2 ->> CPLD: 写CpldReadSignalReg为0xAA
    modeln ->> CPLD: 写CpldReadSignalReg为0xAA
    BMC ->> CPLD: 将WriteSignalReg寄存器写为0
    Note over BMC: 生效动作后握手流程结束
    Note over BMC: 无感升级剩余步骤
```

### 3.5.3 开发者测试
<!--
增加模块接口：以活动图/流程图等形式明确模块内处理流程，针对模块处理流程中的分支进行覆盖
修改模块接口处理流程：覆盖修改影响流程分支
-->
#### 3.5.3.1 单元测试
<!-- UT，主要是功能单元测试，测试对象是功能单元接口。UT测试设计要从黑盒（功能）角度设计，从输入(I)、处理（B）、预期输出（O）的角度进行用例分析设计，测试覆盖率仅作为反馈，用于分析哪些功能场景没有覆盖到，从而指导测试设计优化并补充测试用例 -->
| 组件名 | 用例类型 | 测试用例描述 | 用例名称 | 预置条件 | 操作步骤 | 预期结果 |
| ---- | ---- | ---- | ---- | ---- | ---- | ---- |
| general_hardware | UT | WriteSignalReg未配置或为无效值255，跳过信号寄存器写入 | test_hot_upgrade_cpld_success | WriteSignalReg配置为255或未配置 | 执行hot_upgrade_cpld函数 | 返回OK，跳过信号寄存器握手 |
| general_hardware | UT | ReadSignalReg未配置，跳过信号寄存器等待 | test_hot_upgrade_cpld_success | read_signal_regs未配置或为空 | 执行hot_upgrade_cpld函数 | 返回OK，跳过信号寄存器等待 |
| general_hardware | UT | 第一次握手前写入WriteSignalReg失败，回退冷升级 | test_hot_upgrade_cpld_write_signal_reg_fail | WriteSignalReg配置有效，写入触发异常，HotUpgradeFailedProcess=1 | 执行hot_upgrade_cpld函数 | 返回NORMAL_UPGRADE，回退冷升级流程 |
| general_hardware | UT | 第一次握手前写入WriteSignalReg失败，报错退出 | test_hot_upgrade_cpld_write_signal_reg_first_fail | WriteSignalReg配置有效，写入触发异常，HotUpgradeFailedProcess=0 | 执行hot_upgrade_cpld函数 | 返回ERR，无感升级失败 |
| general_hardware | UT | 第一次握手等待ReadSignalReg超时，回退冷升级 | test_hot_upgrade_cpld_wait_signal_timeout | ReadSignalReg配置有效，寄存器值不匹配预期值0x55，HotUpgradeFailedProcess=1 | 执行hot_upgrade_cpld函数，等待60秒超时 | 返回NORMAL_UPGRADE，回退冷升级流程 |
| general_hardware | UT | 第一次握手等待ReadSignalReg超时，报错退出 | test_hot_upgrade_cpld_wait_signal_reg_timeout | ReadSignalReg配置有效，寄存器值不匹配预期值0x55，HotUpgradeFailedProcess=0 | 执行hot_upgrade_cpld函数，等待60秒超时 | 返回ERR，无感升级失败 |
| general_hardware | UT | 第二次握手等待ReadSignalReg超时，报错退出 | test_hot_upgrade_cpld_wait_signal_reg_timeout_with_fallback | ReadSignalReg配置有效，第二次握手寄存器值不匹配预期值0xAA | 执行hot_upgrade_cpld函数 | 返回ERR或NORMAL_UPGRADE，根据配置决定 |

#### 3.5.3.2 集成测试
<!-- IT，主要是组件/模块内的集成测试，测试对象是模块/组件接口。IT测试设计将模块/组件当作黑盒测试，IT测试用例中禁止对组件/模块内部代码打桩，如果确实有少量场景难以构造，可以考虑在测试框架中统一打桩并提供接口供测试用例调用构造场景。
说明：API测试属于IT，其测试对象是微服务接口。
PCST，是指PC上的服务集成测试，测试对象是功能需求。PCST测试设计，要覆盖正常功能、异常功能和交叉功能，采用灰盒 -->
不涉及

## 3.6 支持CPLD无感升级专用GPIO
### 3.6.1 功能实现设计
本功能通过CSR配置无感升级专用GPIO引脚编号，在无感升级流程中控制GPIO的高低电平，触发CPLD执行固件生效操作。LogicFirmware对象中新增属性UpgradeGpioIndex，用于指定无感升级专用的GPIO引脚编号。该功能点实现策略如下：
1. 在第一次握手成功后，BMC将GPIO拉低（输出0）
2. 在加载valid.svf文件并第二次握手成功后，BMC将GPIO拉高（输出1）
3. 若GPIO操作失败，BMC返回ERR报错退出，不回退冷升级
4. 若UpgradeGpioIndex未配置或值为255，则跳过GPIO操作

### 3.6.2 功能详细设计
LogicFirmware对象新增私有属性UpgradeGpioIndex，用于配置GPIO：
| 属性名 | 类型 | 说明 |
| ------ | ---- | ---- |
| UpgradeGpioIndex | U8 | 无感升级专用GPIO引脚编号，默认值255（表示无效/未配置） |

代码流程中，新增set_upgrade_gpio函数，该函数访问指定的GPIO引脚，并根据传入的参数决定将对应的引脚拉高或是拉低。通过在无感升级前后调用该函数，并传入不同的高/低电平参数，即可操作对应的GPIO。无感升级流程中需要操作GPIO的可能时机如下：

| 操作时机 | 入参 | 说明 |
| -------- | ------ | ---- |
| 写入生效文件前 | 0（拉低） | 即将开始写入生效文件，执行生效操作 |
| 写入生效文件后 | 1（拉高） | 完成CPLD固件生效 |
| 失败恢复现场时 | 1（拉高） | 恢复GPIO状态至默认状态 |

set_upgrade_gpio函数的执行流程图如下：

```mermaid
graph TD
    A[set_upgrade_gpio函数] --> B{UpgradeGpioIndex有效?}
    B -->|无效值255| C[返回OK，跳过GPIO操作]
    B -->|有效| D[创建GPIO驱动对象]
    D --> E[调用gpio_drv:write设置GPIO高/低电平]
    E --> F{写入成功?}
    F -->|成功| G[返回OK]
    F -->|失败| H[记录错误日志]
    H --> I[返回ERR]
```

### 3.6.3 开发者测试
<!--
增加模块接口：以活动图/流程图等形式明确模块内处理流程，针对模块处理流程中的分支进行覆盖
修改模块接口处理流程：覆盖修改影响流程分支
-->
#### 3.6.3.1 单元测试
<!-- UT，主要是功能单元测试，测试对象是功能单元接口。UT测试设计要从黑盒（功能）角度设计，从输入(I)、处理（B）、预期输出（O）的角度进行用例分析设计，测试覆盖率仅作为反馈，用于分析哪些功能场景没有覆盖到，从而指导测试设计优化并补充测试用例 -->
| 组件名 | 用例类型 | 测试用例描述 | 用例名称 | 预置条件 | 操作步骤 | 预期结果 |
| ---- | ---- | ---- | ---- | ---- | ---- | ---- |
| general_hardware | UT | UpgradeGpioIndex未配置或为无效值255，跳过GPIO操作 | test_hot_upgrade_cpld_success | UpgradeGpioIndex配置为255或未配置 | 执行hot_upgrade_cpld函数 | 返回OK，跳过GPIO操作 |
| general_hardware | UT | GPIO配置有效，第一次握手后拉低GPIO成功 | test_hot_upgrade_cpld_success | UpgradeGpioIndex配置有效GPIO引脚编号 | 执行hot_upgrade_cpld函数，第一次握手成功后 | GPIO拉低（输出0）成功 |
| general_hardware | UT | GPIO配置有效，第二次握手后拉高GPIO成功 | - | UpgradeGpioIndex配置有效GPIO引脚编号 | 执行hot_upgrade_cpld函数，第二次握手成功后 | GPIO拉高（输出1）成功 |
| general_hardware | UT | GPIO操作失败，报错退出不回退冷升级 | test_hot_upgrade_cpld_gpio_write_fail | UpgradeGpioIndex配置有效，GPIO写入触发异常 | 执行hot_upgrade_cpld函数 | 返回ERR，报错退出不回退冷升级 |
| general_hardware | UT | GPIO配置无效，无感升级流程正常执行 | test_hot_upgrade_cpld_gpio_fail | UpgradeGpioIndex配置为255（无效值） | 执行hot_upgrade_cpld函数 | 返回OK或继续执行后续流程 |

#### 3.6.3.2 集成测试
<!-- IT，主要是组件/模块内的集成测试，测试对象是模块/组件接口。IT测试设计将模块/组件当作黑盒测试，IT测试用例中禁止对组件/模块内部代码打桩，如果确实有少量场景难以构造，可以考虑在测试框架中统一打桩并提供接口供测试用例调用构造场景。
说明：API测试属于IT，其测试对象是微服务接口。
PCST，是指PC上的服务集成测试，测试对象是功能需求。PCST测试设计，要覆盖正常功能、异常功能和交叉功能，采用灰盒 -->
不涉及

## 3.7 支持CPLD无感升级特性
### 3.7.1 功能实现设计
参考1.3.3章节，该章节中描述的场景即为CPLD无感升级完整流程设计。
### 3.7.2 功能详细设计
参考2.1.1.3章节，该流程图描述的即为无感升级的全流程。其中粉色框的执行步骤即为3.1至3.6章节中具体实现的功能点。通过正确依次执行以上功能点并进行对应的异常处理，即可实现CPLD无感升级完整特性。

此外，流程图中加载cpld.svf、valid.svf文件的流程是当前代码流程中已有的操作，可以直接提取复用已有流程。
### 3.7.3 开发者测试
<!--
增加模块接口：以活动图/流程图等形式明确模块内处理流程，针对模块处理流程中的分支进行覆盖
修改模块接口处理流程：覆盖修改影响流程分支
-->
#### 3.7.3.1 单元测试
<!-- UT，主要是功能单元测试，测试对象是功能单元接口。UT测试设计要从黑盒（功能）角度设计，从输入(I)、处理（B）、预期输出（O）的角度进行用例分析设计，测试覆盖率仅作为反馈，用于分析哪些功能场景没有覆盖到，从而指导测试设计优化并补充测试用例 -->
| 组件名 | 用例类型 | 测试用例描述 | 用例名称 | 预置条件 | 操作步骤 | 预期结果 |
| ---- | ---- | ---- | ---- | ---- | ---- | ---- |
| general_hardware | UT | 无感升级完整流程成功执行 | test_hot_upgrade_cpld_success | 所有CSR属性正确配置，CPLD逻辑支持无感升级 | 执行hot_upgrade_cpld函数 | 返回OK，无感升级成功 |
| general_hardware | UT | 无感升级整体流程入口函数执行成功 | test_hot_upgrade_process_success | CPLD支持无感升级，升级处理函数返回OK | 执行hot_upgrade_process函数 | 返回OK，整体流程成功 |
| general_hardware | UT | CPLD不支持无感升级，回退冷升级流程 | test_hot_upgrade_process_not_supported | HotUpgradeSupport配置为0或不支持无感升级 | 执行hot_upgrade_process函数 | 返回SAME_VERSION或冷升级流程返回值 |
| general_hardware | UT | 无感升级失败回退冷升级流程 | test_hot_upgrade_process_normal_upgrade | 无感升级返回NORMAL_UPGRADE信号 | 执行hot_upgrade_process函数 | 调用冷升级流程process:upgrade_component_cpld |
| general_hardware | UT | 无感升级整体流程失败报错退出 | test_hot_upgrade_process_fail | 升级处理函数返回ERR | 执行hot_upgrade_process函数 | 返回ERR，升级失败 |
| general_hardware | UT | 单厂商模式不支持无感升级 | test_hot_upgrade_cpld_single_supplier_mode | supplier_mode配置为单厂商模式(SINGLE) | 执行hot_upgrade_cpld函数 | 返回ERR，不支持无感升级 |
| general_hardware | UT | 获取CPLD设备信息失败 | test_hot_upgrade_cpld_get_info_fail | drivers.get_cpld_device_info返回ERR | 执行hot_upgrade_cpld函数 | 返回ERR，获取设备信息失败 |
| general_hardware | UT | 加载cpld.svf文件失败 | test_hot_upgrade_cpld_load_cpld_fail | 加载cpld.svf文件返回ERR | 执行hot_upgrade_cpld函数 | 返回ERR，加载文件失败 |
| general_hardware | UT | 加载valid.svf文件失败 | test_hot_upgrade_cpld_load_valid_fail | 加载cpld.svf成功，加载valid.svf文件返回ERR | 执行hot_upgrade_cpld函数 | 返回ERR，加载生效文件失败 |
| general_hardware | UT | 完整配置下无感升级全部功能点成功执行 | test_hot_upgrade_cpld_full_success_with_all_config | 前置处理、数据持久化、寄存器保存恢复、信号握手、GPIO等配置完整 | 执行hot_upgrade_cpld函数 | 返回OK，无感升级完整流程成功 |

#### 3.7.3.2 集成测试
<!-- IT，主要是组件/模块内的集成测试，测试对象是模块/组件接口。IT测试设计将模块/组件当作黑盒测试，IT测试用例中禁止对组件/模块内部代码打桩，如果确实有少量场景难以构造，可以考虑在测试框架中统一打桩并提供接口供测试用例调用构造场景。
说明：API测试属于IT，其测试对象是微服务接口。
PCST，是指PC上的服务集成测试，测试对象是功能需求。PCST测试设计，要覆盖正常功能、异常功能和交叉功能，采用灰盒 -->
不涉及