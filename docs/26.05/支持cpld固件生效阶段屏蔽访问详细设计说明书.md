*openUBMC 支持cpld固件生效阶段屏蔽访问详细设计说明书*

<table>
    <tr>
        <td>所属SIG组:</td>
        <td>hardware</td>
    </tr>
    <tr>
        <td>落入版本:</td>
        <td>26.0</td>
    </tr>
    <tr>
        <td>设计人员:</td>
        <td>jiazeyuan</td>
    </tr>
    <tr>
        <td>日期:</td>
        <td>2026/04/23</td>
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
        <td>2026/04/23</td>
        <td>1.0</td>
        <td>支持cpld固件生效阶段屏蔽访问详细设计说明书</td>
        <td>jiazeyuan</td>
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
        <td>VRD</td>
        <td>Voltage Regulator Device</td>
        <td>电压调节器器件</td>
    </tr>
    <tr>
        <td>MCU</td>
        <td>Microcontroller Unit</td>
        <td>微控制器</td>
    </tr>
</table>

[TOC]

# 1.功能分析
## 1.1 功能背景
CPLD 冷升级的生效方式多样（下电、复位 BMC、AC 等），从「生效触发」到「平台执行具体生效动作」之间存在时间窗；此窗口内 CPLD 对业务侧并不可靠访问，若仍按常态访问，易产生误告警或业务异常。本需求在生效阶段对 CPLD 访问进行统一管控，避免该窗口内的无效访问，同时不破坏既有升级与注册生效流程，并与基础服务下发的四阶段固件升级协议对齐。

## 1.2 功能描述
1、CPLD 固件冷升级的生效触发存在不同条件，生效触达至生效动作完成之间存在间隙；此间隙内 CPLD 不宜被当作稳定可访问资源使用。

2、在 CPLD 进入「生效过程」（active 阶段）时，对具备能力的逻辑器件统一设置芯片不可访问；在生效动作执行完成并回告基础服务前，再恢复为可访问，以消除误告警并降低业务侧干扰。

3、该屏蔽与恢复与具体「生效条件」字面值解耦，凡走 CPLD 生效回调路径的，均采用同一套屏蔽/恢复策略，避免依赖额外查询生效条件带来的时序与失败分支。

## 1.3 功能场景
<!-- 描述该需求的业务使用场景，内容包括：
1) 场景出发条件及对象：什么角色/工具/接口等在什么具体情况下使用该特性，使用对象技能如何？
2) 使用时间及频度
3) 描述该特性主要有哪些场景、子场景及关键任务操作 -->

### 1.3.1 场景触发条件及对象
使用角色：系统管理员。使用工具：BMC 前台或运维工具通过基础服务发起固件升级与生效。使用技能：具备基本的 BMC 与固件升级操作经验。

### 1.3.2 使用时间及频度
在 CPLD 固件升级流程中，当基础服务在升级完成后发起「生效过程」时触发；与单次升级/生效任务对应，非周期性常驻逻辑。

### 1.3.3 主要场景及子场景
- CPLD 固件升级，且完成升级后需进入「待生效/生效中」状态并由基础服务驱动 active 阶段。
- 多主机或全系统 ID 等既有分支仍按原路由进入 active，屏蔽范围随系统作用域在实现上收敛到本组件管理的 CPLD 对象集合。

## 1.4 功能列表
<!-- 描述该需求交付的功能列表，内容包括：列出功能详细描述，标题、描述。 -->
| 功能编号 | 功能标题 | 功能描述 |
| ------- | ------- | -------- |
| 1 | CPLD 生效阶段访问屏蔽与恢复 | 在固件升级 active 阶段进入时，对支持设置可访问性的 CPLD 逻辑器件统一屏蔽访问；在生效动作完成并短暂稳定后恢复访问。 |

# 2.功能设计
## 2.1 总体方案分析
### 2.1.1 方案详细设计
#### 2.1.1.1 方案概述
本方案在 **general_hardware** 的 CPLD 固件升级信号处理路径上，仅在 **active（生效过程）** 阶段增加「访问不可」与「访问恢复」两步；**prepare、process、finish** 三阶段行为与本需求前保持一致（含版本/匹配信息收集等其它特性，不本文展开）。

实现要点如下：

- **作用域**：按当前升级上下文中的 `system_id`（含全系统通配）过滤本组件已加载的 CPLD 逻辑固件列表，仅对具备 SMC 面板上 **Chip** 且可实现「可访问性」设置的对象操作；不具备该能力的对象跳过并打日志，不视为失败主路径。
- **时机**：在收到基础服务触发的 `on_active_process` 后，在异步执行具体生效前即调用**屏蔽访问**；在 `finish_upgrade` 等生效动作在异步协程中结束、经固定短延时后调用**恢复访问**，再向基础服务回告 active 过程结果，避免回告过早导致对端仍认为可访问。
- **解耦策略**：不再在屏蔽前向基础服务查询「当前生效条件」字符串，避免查询失败、时序与条件枚举不一致导致漏屏蔽；凡进入该 active 入口即执行屏蔽，与生效条件是「复位 BMC」「下电」或 AC 等无强绑定关系。

#### 2.1.1.2 开发视图
开发视图描述本特性所涉模块关系；CPLD 升级仍由「升级主题 / 信号订阅」接入基础服务，逻辑集中在 CPLD 信号模块中的四阶段入口。

```mermaid
graph TB
    subgraph A[BMC前台/运维面]
        A1[固件升级与生效操作]
    end

    subgraph B[基础服务]
        B1[固件升级与生效编排]
    end

    subgraph C[general_hardware / CPLD 信号与升级]
        C1[升级四阶段入口 on_upgrade_prepare / on_upgrade_process / on_upgrade_finish / on_active_process]
        C2[prepare / process / finish 处理链]
        C3[active 内：可访问性设置与 finish_upgrade 执行链]
    end

    A1 --> B1
    B1 --> C1
    C1 --> C2
    C1 --> C3
    C2 --> C1
    C3 --> C1
    C1 --> B1
```

在 **开发视图** 下补充的**时序**说明（四阶段与屏蔽/恢复位置）。下列四条纵向消息与代码中的分发表一致：`on_upgrade_prepare` → 准备回调；`on_upgrade_process` → 过程回调；`on_upgrade_finish` → 结束回调；`on_active_process` → 生效过程回调。屏蔽与恢复在 **on_active_process** 触发的分支内完成。

```mermaid
sequenceDiagram
    autonumber
    participant Mgmt as 基础服务（固件编排）
    participant GH as general_hardware（CPLD 信号）

    Note over Mgmt,GH: 阶段一：prepare
    Mgmt->>GH: on_upgrade_prepare
    Note over GH: 升级准备等，本阶段不做访问屏蔽/恢复
    GH-->>Mgmt: 按既有协议异步推进与回告

    Note over Mgmt,GH: 阶段二：process
    Mgmt->>GH: on_upgrade_process
    Note over GH: 过程阶段（清缓存、写闪存等）
    GH-->>Mgmt: 与既有协议一致

    Note over Mgmt,GH: 阶段三：finish
    Mgmt->>GH: on_upgrade_finish
    Note over GH: 完成阶段（注册待生效、分支等）
    GH-->>Mgmt: 与既有协议一致

    Note over Mgmt,GH: 阶段四：active（本特性主要作用面）
    Mgmt->>GH: on_active_process
    Note over GH: 更新 active 状态为 Apply
    Note right of GH: 【屏蔽访问】对范围内具备 Chip 的 CPLD 设不可访问
    GH->>GH: 异步执行生效（如 finish_upgrade）
    Note over GH: 短延时，避免回告与硬件竞态
    Note right of GH: 【恢复访问】同范围恢复为可访问
    GH-->>Mgmt: 生效过程结果回告
```

说明：上图中「对范围内 CPLD」由本组件中按 `system_id` 过滤的 `fw_list` 与单器件是否暴露 **Chip** 可访问性接口共同决定；未暴露接口的器件不执行设置。

#### 2.1.1.3 运行视图
运行期由基础服务按顺序驱动四阶段。前三个阶段运行期内交互与未引入本特性时一致。第四个阶段在进程内以「先关访问 → 做生效 → 再开访问」的顺序执行，与基础服务之间仍以既有 RPC/回告为准。

```mermaid
sequenceDiagram
    participant Mgmt as 基础服务
    participant GH as general_hardware

    Mgmt->>GH: 固件升级 prepare
    Note over GH: 不执行本特性中的访问屏蔽/恢复
    GH-->>Mgmt: 返回
    Mgmt->>GH: 固件升级 process
    Note over GH: 不执行本特性中的访问屏蔽/恢复
    GH-->>Mgmt: 返回
    Mgmt->>GH: 固件升级 finish
    Note over GH: 不执行本特性中的访问屏蔽/恢复
    GH-->>Mgmt: 返回
    Mgmt->>GH: 固件升级 active（生效过程）
    Note over GH: 先屏蔽，再执行业务侧生效，再恢复，再回告
    GH-->>Mgmt: 返回
```

### 2.1.2 内部依赖分析
本特性依赖本组件对 **CPLD 逻辑固件** 的 SMC 面板上 **Chip** 的「设置可访问性」能力；若某机型未暴露或路径缺失，该器件在实现上会跳过设置并记录通知级日志。与基础服务：仍使用既有的 `FirmwareActive*ActiveProcessReply` 等回告，无新增北向用户接口。

### 2.1.3 外部依赖分析
依赖平台/驱动侧 **Chip.SetAccessibility**（或等价 D-Bus/接口封装）能正确将「可访问/不可访问」与持续时间下发到固件层；不依赖 hpm 包中额外字段专为本需求。

### 2.1.4 北向接口分析
| 特性 | SNMP | CLI | WEB | KVM_VMM | IPMI(RMCP/RMCP+) | HMM | Redfish |
| ---- | ---- | ---- | --- | ------ | ---------------- | --- | ------- |
| 通用硬件 CPLD 生效阶段访问屏蔽与恢复 | NA | NA | NA | NA | NA | NA | NA |

### 2.1.5 兼容性分析
对前序「仅对复位 BMC 等条件做条件屏蔽」类实现，本实现改为不区分生效条件字面值、凡进入 active 即屏蔽，行为**更强一致**于「生效窗口内勿访问」；对不具备 Chip 的器件**保持兼容**（与升级前一样不打断流程）。

### 2.1.6 定制化接口分析
不涉及

### 2.1.7 导入导出分析
不涉及

### 2.1.8 传感器分析
不涉及

### 2.1.9 精准告警事件分析
本特性旨在**减少**因生效窗口内访问导致的误告警；不新增标准事件项。

### 2.1.10 系统锁定分析
不涉及

### 2.1.11 用例场景分析
| 用例编号 | 用例名称 | 前置条件 | 操作步骤 | 预期结果 |
| ---- | ---- | ---- | ---- | ---- |
| 1 | CPLD 固件以「复位 BMC」为生效条件并完成生效 | 1. BMC 正常运行<br>2. 单板 CPLD 支持通过本组件路径设置芯片可访问性 | 1. 发起 CPLD 冷升级，使生效条件为「复位 BMC」<br>2. 在升级与注册流程结束后执行 BMC 复位，触发基础服务 **active** 阶段<br>3. 观察生效全过程中访问控制与升级结果、日志 | a. 升级与生效按产品定义完成<br>b. 在 **active** 过程中出现对可支持器件的**屏蔽**与**恢复**行为（可结合日志/内部观测）<br>c. 无因本阶段访问导致的业务侧异常告警可归类为可接受 |
| 2 | 其它类型固件升级（非 CPLD 或不经 CPLD 生效面） | 1. BMC 正常运行<br>2. 可发起非 CPLD 固件升级，或有其它固件与 CPLD 并存 | 1. 发起 **非 CPLD** 的固件升级（如 VRD、MCU、FPGA 等）并完成其升级/生效流程；或只操作不会触发本组件 **CPLD 生效过程** 的场景<br>2. 观察与 CPLD 可访问性、告警相关的表现 | a. 各固件升级/生效结果符合自身定义<br>b. 本特性**不应对**无关节点产生 CPLD 误屏蔽、误拒绝访问；CPLD 无新增异常切换（**说明**：本特性仅挂在 CPLD 的「生效过程」中，非 CPLD 升级默认不进入该路径） |

### 2.1.12 装备能力差异分析
若某装备未暴露 `bmc.kepler.Chip` 可访问性：该单板上本特性**静默跳过**，行为与未部署该子能力时一致，需在联调中知晓。

### 2.1.13 持久化分析
本特性不新增持久化键；可访问性为运行期与硬件侧即时属性。

## 2.2 非功能质量属性设计
### 2.2.1 扩展性分析
可访问性轮询可继续挂在「按 `system_id` 过滤 + 列表遍历」上，新 CPLD 类型只要进入同一 `fw_list` 并带 SMC/Chip 即自动参与。

### 2.2.2 重用性分析
`set_all_smc_accessibility` 集中承载「多器件批量设置可访问性」，便于后续其它器件若统一抽象为同类 Chip 时复用思路（是否接入由具体信号模块决定）。

### 2.2.3 可测试性分析
单元测试侧已覆盖：有/无 `fw_list`、有/无 `smc_chip`、Chip 上 **SetAccessibility** 正常与异常、全系统 ID 多主机分支、以及**复位 BMC** 条件下是否调用可访问性接口等。集成测试可在环境具备 D-Bus/硬件时复验。

### 2.2.4 资料分析
不涉及

### 2.2.5 资源使用分析
屏蔽使用平台约定的持续时间；恢复使用较短持续时间参数。不新增常驻线程，仍在既有 `skynet.fork` 异步协程中执行。

### 2.2.6 可靠性分析
| 编号 | 场景 | 问题描述 | 可靠性影响 | 问题级别 | 建议解决方案/需求 | 讨论结果 | 跟踪人 | 备注 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Chip 或 SetAccessibility 不存在 | 无法下发可访问性 | 该器件跳过，流程继续 | 一般 | 记录通知/告警日志，不阻断 active 主路径 |  |  | 与旧机型兼容 |
| 2 | 生效动作失败 | finish_upgrade 失败等 | 仍尝试恢复访问并回告错误 | 一般 | 保持「尽力恢复可访问性」 |  |  | 与现有回告语义一致 |

### 2.2.7 安全性分析
| 安全合规项 | 是否涉及 | 现有的防护措施 |
| --- | --- | --- |
| 访问控制 | 涉及（芯片访问在生效窗内收紧） | 与固件管理流程绑定，不单独对外暴露新命令 |
| 敏感数据 | 不涉及 |  |
| 日志 | 涉及 | 操作过程留痕（notice/error） |
| 新增对外接口入参校验 | 不涉及 |  |

# 3.功能实现
## 3.1 功能实现设计
### 3.1.1 总体说明
- **进入点**：CPLD 固件在升级完成后的「生效过程」由基础服务通过观察者与分发表进入 `on_active_process`，内部转入生效回调逻辑。
- **屏蔽**：在更新生效状态为「执行中/Apply」之后、调用具体 `active_single_host` / `active_all_host` 之前，对当前作用域内每个具备 **Chip** 的逻辑固件调用 **SetAccessibility**，参数语义为**不可访问**，并带平台侧约定的屏蔽持续时间（与实现中数值一致即可，此处不表具体常量）。
- **执行生效**：在异步协程中执行与既有实现一致的 `finish_upgrade` 等逻辑；多主机时按系统 ID 列表遍历。
- **恢复与回告**：生效链结束后等待固定短延时，再以**可访问**及约定短参数恢复；最后调用 `FirmwareActiveFirmwareActiveActiveProcessReply`。
- **互斥**：使用全局性「生效进行中」标志，若已有 CPLD 生效过程未结束则直接返回，避免重入。

### 3.1.2 与四阶段关系
| 阶段 | 入口（对外分发表名） | 本特性相关行为 |
| ---- | ---- | ---- |
| prepare | `on_upgrade_prepare` | 无访问屏蔽/恢复 |
| process | `on_upgrade_process` | 无访问屏蔽/恢复 |
| finish | `on_upgrade_finish` | 无访问屏蔽/恢复 |
| active | `on_active_process` | 执行屏蔽、生效、恢复 |

**屏蔽访问的调用**在实现上为模块内**批量对 SMC 上 Chip 调 SetAccessibility 的辅助过程**（实现中函数名为 `set_all_smc_accessibility`），**恢复**为同一过程以「可访问」与较短持续时间再次调用。单器件无 Chip 时不再视为错误，仅打日志后跳过。

## 3.2 开发者测试
### 3.2.1 单元测试
| 组件名 | 用例类型 | 测试用例描述 | 用例名称 | 预置条件 | 操作步骤 | 预期结果 |
| ---- | ---- | ---- | ---- | ---- | ---- | ---- |
| general_hardware | UT | CPLD 生效过程：无列表、无芯片、及复位 BMC 条件下可访问性接口行为 | `test_active_callback_reset_bmc` | 对 `skynet.fork`、回告、finish 等打桩 | 多次调用 `active_callback`，改变 `fw_list` / `smc_chip` / `SetAccessibility` 是否触发 | 成功路径回告；具备 Chip 时 `SetAccessibility` 可被调；互斥与失败分支符合预期 |
| general_hardware | UT | 全系统 ID 的 active 分支 | `test_active_callback_all_system_id` | 同测试类桩环境 | 以 `ALL_SYSTEM_ID` 调用并覆盖多机列表桩 | 回告与状态与预期一致 |

### 3.2.2 集成测试
不涉及
