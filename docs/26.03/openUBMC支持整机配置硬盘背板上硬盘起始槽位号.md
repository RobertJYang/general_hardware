*openUBMC 支持整机配置硬盘背板上硬盘起始槽位号功能详细设计说明书*

<table>
    <tr>
        <td>所属SIG组:</td>
        <td>general_hardware</td>
    </tr>
    <tr>
        <td>落入版本:</td>
        <td>26.03</td>
    </tr>
    <tr>
        <td>设计人员:</td>
        <td>yelmh</td>
    </tr>
    <tr>
        <td>日期:</td>
        <td>2026/02/05</td>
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
        <td>2026/02/05</td>
        <td>1.0</td>
        <td>支持整机配置硬盘背板上硬盘起始槽位号功能</td>
        <td>yelmh</td>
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
        <td>PSR</td>
        <td>Product Specific Record</td>
        <td>产品特定记录，整机配置</td>
    </tr>
    <tr>
        <td>DriveStartSlotConfig</td>
        <td>Drive Start Slot Configuration</td>
        <td>硬盘起始槽位配置，整机PSR定义的硬盘组合模型</td>
    </tr>
    <tr>
        <td>HddBackplane</td>
        <td>HDD Backplane</td>
        <td>硬盘背板</td>
    </tr>
</table>

[TOC]

# 1.功能分析
## 1.1 功能背景

支持整机灵活定义硬盘槽位，实现全局硬盘编号统一编码，满足业务需求。

整机PSR中新增私有对象DriveStartSlotConfig及私有属性Configurations，用于灵活定义硬盘背板槽位。系统根据整机PSR下发的DriveStartSlotConfig进行动态更新，以便在**实际插装的硬盘背板与配置匹配**时，按公式（Id = HddBackplaneStartSlot + RelativeSlot）计算并对外展示一致的盘位信息。

**举例**：当整机存在四个硬盘背板槽位时，若实际插装的硬盘背板类型/槽位与DriveStartSlotConfig配置一致，则可确定每个槽位上硬盘背板对应的硬盘起始槽位号，从而**保证全局硬盘槽位编号一致且连续、无冲突**。若已配置但实际插装不符合配置（如背板类型/槽位与配置不匹配），则硬盘槽位编码的**一致性与连续性无法保证**。

**整体方案**：
1. 硬盘背板模型中硬盘起始槽位号由整机配置PSR的定义来更新；
2. 整机PSR模型仅定义1个硬盘组合的起始槽位配置，具体模型定义参考示例；
3. 通用硬件管理APP处理整机PSR定义的硬盘组合模型：
   - 如果匹配成功且对应硬盘背板的硬盘起始槽位号为0xFF时，才更新对应的硬盘起始槽位号为PSR配置的值；
   - 如果匹配失败且对应硬盘背板的硬盘起始槽位号为0xFF时，才更新对应的硬盘起始槽位号为0。

**应用场景**：用于灵活定义硬盘背板槽位。**持久化类型**：不持久化。**操作权限**：ReadOnly。


## 1.2 功能描述

本需求实现硬盘背板模型中硬盘起始槽位号（StartSlot）由整机PSR配置动态更新的能力。

### 1.2.1 核心能力

1. **三时机处理机制**：在DriveStartSlotConfig对象添加、硬盘背板对象添加、PSR add_object_complete信号触发三个时机执行匹配与更新逻辑。
2. **匹配更新策略**：对StartSlot为0xFF的硬盘背板进行匹配，匹配成功按PSR配置的ChildStartSlot更新，匹配失败或未收到配置则更新为0
3. **兜底保障**：add_object_complete作为最终兜底时机，设置psr_add_object_complete_fired标志位；背板添加时若无配置且标志位已置位则更新为0，确保add_object_complete之后才添加的背板不会永远保持StartSlot=0xFF。

### 1.2.2 处理原则

- 仅当StartSlot=0xFF时参与更新，已为有效值的背板不修改
- 无论配置到达顺序如何，三时机覆盖所有场景

## 1.3 功能场景

### 1.3.1 场景触发条件及对象

- **使用角色**：系统自动处理，无需用户干预
- **处理主体**：通用硬件管理APP（general_hardware）的unit_manager
- **触发时机**：对象添加回调（on_add_object）、add_object_complete信号
- **使用对象**：DriveStartSlotConfig配置对象、HddBackplane/M2TransferCard硬盘背板对象

### 1.3.2 使用时间及频度

- **使用时间**：BMC启动后PSR加载阶段、整机配置变更后PSR重新加载时
- **使用频度**：与PSR加载/变更一致，低频触发

### 1.3.3 主要场景及子场景

#### 场景1：DriveStartSlotConfig先于背板到达

- 先收到DriveStartSlotConfig配置
- 后收到HddBackplane对象（StartSlot=0xFF）
- 背板添加时遍历已添加的DriveStartSlotConfig进行匹配更新

#### 场景2：背板先于DriveStartSlotConfig到达

- 先收到HddBackplane对象（StartSlot=0xFF）
- 后收到DriveStartSlotConfig配置
- 配置添加时遍历已添加的硬盘背板进行匹配更新

#### 场景3：PSR add_object_complete统一处理

- PSR所在position的对象添加完成
- 遍历所有StartSlot=0xFF的背板进行统一更新
- 有配置则匹配更新，无配置则全部更新为0

#### 场景4：未收到配置或匹配超时

- PSR下发完成但未收到DriveStartSlotConfig
- 或匹配硬盘组合配置模型失败
- add_object_complete时将无效背板StartSlot更新为0

#### 场景5：add_object_complete之后背板才添加且无配置

- add_object_complete已触发（PSR加载完成），此时无DriveStartSlotConfig
- 之后硬盘背板对象才添加（如来自其他position、热插拔等），StartSlot=0xFF
- 背板添加时检测到无配置，但psr_add_object_complete标志位已置位，将StartSlot更新为0，避免永远保持0xFF

## 1.4 功能列表
| 功能编号 | 功能标题 | 功能描述 |
| ------- | ------- | -------- |
| F1 | DriveStartSlotConfig添加时匹配更新 | DriveStartSlotConfig对象添加时，遍历已添加的硬盘背板，对StartSlot=0xFF的进行匹配，匹配成功且连续性校验通过按ChildStartSlot更新，否则更新为0 |
| F2 | 硬盘背板添加时匹配更新 | 硬盘背板对象添加时，若StartSlot为0xFF，有配置则匹配更新；无配置时若psr_add_object_complete已触发则更新为0，否则不处理（等待时机3） |
| F3 | PSR add_object_complete统一处理 | 监听到PSR add_object_complete时，遍历所有StartSlot为0xFF的背板，有DriveStartSlotConfig则匹配更新，无则全部更新为0 |

# 2.功能设计
## 2.1 总体方案分析
本方案在通用硬件管理APP（general_hardware）的unit_manager中扩展硬盘背板StartSlot更新逻辑，新增对整机PSR定义的DriveStartSlotConfig（硬盘组合起始槽位配置）的处理，在DriveStartSlotConfig添加、硬盘背板添加、PSR add_object_complete三个时机统一执行匹配与更新，确保StartSlot为0xFF的背板最终获得有效值。

### 2.1.1 方案详细设计
#### 2.1.1.1 系统架构

##### 2.1.1.1.1 StartSlot更新管理架构
```mermaid
classDiagram
    class unit_manager {
        -hdd_backplanes: table[]
        -drive_start_slot_configs: table[]
        -psr_position: string
        -psr_add_object_complete_fired: boolean
        +on_add_object()
        +on_add_object_complete()
        +add_hddbackplane_obj_cb()
        +add_drive_start_slot_config_cb()
        +update_start_slot_from_config()
    }

    class hdd_backplane {
        +position: string
        +StartSlot: U8
        +update_start_slot_from_drive_config()
        +match_drive_config()
    }

    class DriveStartSlotConfig {
        +Configurations: Array
    }
    class Configuration {
        +UID: String
        +ChildSlotType: String
        +ChildSlotIndex: Array
        +ChildStartSlot: Array
    }
    DriveStartSlotConfig "1" o-- "*" Configuration : contains

    unit_manager "1" o-- "*" hdd_backplane : manages
    unit_manager "1" o-- "*" DriveStartSlotConfig : manages
    hdd_backplane --> DriveStartSlotConfig : matches
```

##### 2.1.1.1.2 处理流程时序图
```mermaid
sequenceDiagram
    participant PSR as PSR加载
    participant UM as unit_manager
    participant Config as DriveStartSlotConfig
    participant BP as HddBackplane

    Note over PSR,BP: 时机1: DriveStartSlotConfig先添加
    PSR->>UM: 添加DriveStartSlotConfig
    UM->>UM: 遍历hdd_backplanes
    loop StartSlot=0xFF的背板
        UM->>BP: 匹配(UID,ChildSlotType,ChildSlotIndex)
        alt 匹配成功
            UM->>BP: set_prop(StartSlot, ChildStartSlot[i])
        else 匹配失败
            UM->>BP: set_prop(StartSlot, 0)
        end
    end

    Note over PSR,BP: 时机2: 背板添加
    PSR->>UM: 添加HddBackplane(StartSlot=0xFF)
    UM->>UM: 遍历drive_start_slot_configs
    alt 有配置
        UM->>BP: 匹配并更新StartSlot
    else 无配置
        alt psr_add_object_complete已触发
            UM->>BP: 更新StartSlot=0
        else 未触发
            UM->>UM: 不处理(等待时机3)
        end
    end

    Note over PSR,BP: 时机3: add_object_complete
    PSR->>UM: add_object_complete(psr_position)
    UM->>UM: 设置psr_add_object_complete_fired=true
    UM->>UM: 遍历所有StartSlot=0xFF的背板
    alt 有DriveStartSlotConfig
        UM->>BP: 匹配更新
    else 无DriveStartSlotConfig
        UM->>BP: 全部更新为0
    end
```

#### 2.1.1.2 方案概述
**关键点**：
- 整机PSR模型仅定义1个硬盘组合的起始槽位配置，DriveStartSlotConfig含Configurations数组，每项通过UID、ChildSlotType、ChildSlotIndex与背板匹配，ChildStartSlot对应起始槽位值；
- 硬盘背板StartSlot为0xFF表示无效值，需根据PSR配置更新；
- 匹配逻辑：根据背板所在容器UID、背板Type、背板Slot与Configuration的UID、ChildSlotType、ChildSlotIndex进行匹配；
- 更新策略：仅当StartSlot为0xFF时更新，匹配成功用ChildStartSlot，匹配失败或未收到配置用0。

**实现策略**：
1. DriveStartSlotConfig添加时：遍历已添加的硬盘背板，对StartSlot=0xFF的进行匹配并更新；
2. 硬盘背板添加时：若StartSlot=0xFF，有配置则匹配更新；无配置时若psr_add_object_complete已触发则更新为0，否则不处理；
3. PSR add_object_complete时：设置标志位，遍历所有StartSlot=0xFF的背板，有配置则匹配更新，无配置则全部更新为0。

#### 2.1.1.3 开发视图

```mermaid
graph TB
    subgraph "general_hardware组件"
        subgraph "unit_manager"
            A[unit_manager.lua]
            B[on_add_object]
            C[on_add_object_complete]
            D[add_drive_start_slot_config_cb]
            E[add_hddbackplane_obj_cb]
        end

        subgraph "hdd_backplane"
            F[hdd_backplane.lua]
            G[update_start_slot_from_drive_config]
        end

        subgraph "数据模型"
            H[DriveStartSlotConfig]
            I[HddBackplane]
        end

        A --> B
        A --> C
        B --> D
        B --> E
        E --> F
        F --> G
        G --> H
        G --> I
    end

    subgraph "storage组件"
        S[drive_object.lua]
        T[Drive.before_add_object<br/>等待HddBackplaneStartSlot!=0xFF并更新Id/Name/NodeId]
    end

    S --> T
    T --> I
```

- **涉及模块**：general_hardware/src/lualib/unit_manager/、storage/src/lualib/drive/
- **主要文件**：unit_manager.lua（对象回调、add_object_complete）、class/unit/seu/hdd_backplane.lua（StartSlot更新逻辑）、drive_object.lua（Drive.before_add_object中等待HddBackplaneStartSlot并更新Id/Name/NodeId）
- **数据模型**：DriveStartSlotConfig（PSR模型，含Configurations：UID、ChildSlotType、ChildSlotIndex、ChildStartSlot）、HddBackplane（含StartSlot）、Drive（含HddBackplaneStartSlot、RelativeSlot、Id、Name、NodeId）、psr_add_object_complete_fired（布尔标志，初始化false，add_object_complete触发时置true）
- **构建**：随general_hardware组件与storage组件构建，无新增构建依赖

#### 2.1.1.4 运行视图
- **启动阶段**：PSR加载→对象按序添加（DriveStartSlotConfig、HddBackplane等）→各添加回调触发匹配更新
- **PSR完成阶段**：add_object_complete信号触发→遍历StartSlot=0xFF的背板统一更新
- **运行期**：storage组件在Drive.before_add_object流程中监听/轮询Drive.HddBackplaneStartSlot（同步语法关联的HddBackplane.StartSlot），当其不再为0xFF（含兜底为0的场景）时，按公式`Id = HddBackplaneStartSlot + RelativeSlot`动态更新Drive的Id/Name/NodeId。**当实际插装与DriveStartSlotConfig配置匹配时**，可保证对外槽位展示与配置一致；若已配置但实际插装不符合配置，则槽位展示一致性不作保证。

### 2.1.2 内部依赖分析

| 依赖组件 | 依赖接口/功能 | 依赖说明 |
| ------- | ----------- | ------- |
| storage | HddBackplane.StartSlot | Drive.HddBackplaneStartSlot关联HddBackplane.StartSlot，用于硬盘Id计算，已有无需变更 |
| object_manage/mdb | on_add_object、on_add_object_complete | 对象添加回调和add_object_complete信号，需注册DriveStartSlotConfig回调 |

### 2.1.3 外部依赖分析
无新增平台SDK依赖，沿用现有PSR加载、对象管理框架。

### 2.1.4 北向接口分析
本功能通过更新HddBackplane.StartSlot间接影响Redfish等接口中硬盘相关资源的展示（如Drive的Id、NodeId等），无新增接口，属性定义沿用现有规范。
| 特性 | SNMP | CLI | WEB | KVM_VMM | IPMI(RMCP/RMCP+) | HMM | Redfish |
| ---- | ---- | ---- | --- | ------ | ---------------- | --- | ------- |
| 支持整机配置硬盘背板起始槽位号 | NA | NA | NA | NA | NA | NA | 间接影响（Drive资源Id等） |

说明：本功能不涉及新增北向接口，仅通过更新HddBackplane.StartSlot间接影响Redfish等接口中Drive资源的Id、NodeId等属性展示。无Redfish新增属性。

### 2.1.5 兼容性分析

| 影响项 | 影响说明 | 兼容性措施 |
| ----- | ------- | --------- |
| 现有硬盘背板 | StartSlot已为有效值（非0xFF）的背板 | 仅更新逻辑不修改其值，跳过处理 |
| 老版本PSR/不配置场景 | 无DriveStartSlotConfig配置 | 行为与历史保持一致：add_object_complete时将所有StartSlot=0xFF的背板更新为0，后续按既有逻辑计算Drive.Id等属性 |
| 已配置但实际插装不符合配置 | 背板类型/槽位与DriveStartSlotConfig不匹配，或连续性校验不通过 | 仅保证StartSlot最终不为0xFF（会兜底为0）；**硬盘槽位编码一致性/连续性不作保证** |

### 2.1.6 定制化接口分析
本功能依赖整机PSR配置，不涉及BMC侧定制化接口变更。空定制化条件下，若PSR无DriveStartSlotConfig，则StartSlot=0xFF的背板将被更新为0，符合默认行为。

### 2.1.7 导入导出分析
不涉及导入导出配置，DriveStartSlotConfig由PSR下发，非用户可导入导出项。

### 2.1.8 传感器分析
不涉及新增传感器。

### 2.1.9 精准告警事件分析
不涉及新增事件。

### 2.1.10 系统锁定分析
本功能为内部对象属性更新，不涉及对外接口或命令，无系统锁定相关变更。

### 2.1.11 用例场景分析

| 用例编号 | 用例名称 | 用例描述 | 前置条件 | 执行步骤 | 预期结果 |
| -------- | -------- | -------- | -------- | -------- | -------- |
| UC1 | DriveStartSlotConfig先于背板到达 | 配置先添加后背板添加，验证匹配更新 | PSR加载中 | 1.收到DriveStartSlotConfig<br/>2.收到HddBackplane(StartSlot=0xFF) | 背板添加时匹配配置，StartSlot更新为ChildStartSlot或0 |
| UC2 | 背板先于DriveStartSlotConfig到达 | 背板先添加后配置添加，验证匹配更新 | PSR加载中 | 1.收到HddBackplane(StartSlot=0xFF)<br/>2.收到DriveStartSlotConfig | 配置添加时遍历背板匹配，StartSlot更新 |
| UC3 | PSR add_object_complete有配置 | 统一处理有配置场景 | 已有DriveStartSlotConfig和背板 | add_object_complete触发 | 所有StartSlot=0xFF的背板完成匹配更新 |
| UC4 | PSR add_object_complete无配置 | 统一处理无配置场景 | 无DriveStartSlotConfig，有背板StartSlot=0xFF | add_object_complete触发 | 所有StartSlot=0xFF的背板更新为0 |
| UC5 | 匹配超时/未收到配置 | 兜底场景处理 | PSR下发完成，无DriveStartSlotConfig | add_object_complete触发 | 所有StartSlot=0xFF的背板更新为0 |
| UC6 | add_object_complete后背板才添加且无配置 | 避免StartSlot永远0xFF | add_object_complete已触发且无配置，之后背板才添加 | 1.add_object_complete触发<br/>2.背板添加(StartSlot=0xFF) | 背板添加时检测标志位，StartSlot更新为0 |

### 2.1.12 装备能力差异分析
无装备版本与Release版本能力差异，逻辑通用。

### 2.1.13 持久化分析
HddBackplane.StartSlot可能被storage等组件间接持久化（如通过关联计算）。本功能仅更新内存中的StartSlot值，不直接变更持久化schema；更新后的值符合现有取值范围（0~254），与老版本兼容。

## 2.2 非功能质量属性设计
### 2.2.1 扩展性分析
匹配与更新逻辑集中在unit_manager和hdd_backplane模块，后续若PSR模型扩展（如多硬盘组合配置），可在同一回调框架下扩展匹配规则，无需改动整体架构。

### 2.2.2 重用性分析
匹配逻辑（背板UID/Type/Slot与Configuration的UID/ChildSlotType/ChildSlotIndex匹配）可抽象为通用函数，供DriveStartSlotConfig添加、背板添加、add_object_complete三个场景复用。

### 2.2.3 可测试性分析

#### 2.2.3.1 测试覆盖
1. **功能覆盖**
   - DriveStartSlotConfig添加时匹配更新
   - 硬盘背板添加时匹配更新
   - PSR add_object_complete统一处理
   - 配置先到/背板先到两种顺序
   - 有配置/无配置两种场景
   - StartSlot有效值不更新

2. **错误场景覆盖**
   - 匹配失败更新为0
   - 连续性校验不通过更新为0
   - 未收到配置全部更新为0

3. **接口覆盖**
   - 北向接口（Drive资源Id等）间接验证

#### 2.2.3.2 测试环境要求
1. **软件要求**
   - PSR/CSR已配置DriveStartSlotConfig和HddBackplane对象
   - 支持对象添加回调和add_object_complete信号

2. **构造要求**
   - 可构造测试用DriveStartSlotConfig与HddBackplane对象
   - 可模拟对象添加顺序和add_object_complete时机

### 2.2.4 资料分析
若CSR/PSR配置字典或开发指南涉及DriveStartSlotConfig、StartSlot更新规则，需同步更新文档。

### 2.2.5 资源使用分析
无新增线程、消息队列；仅在对象添加和add_object_complete时执行遍历与匹配，背板数量有限（通常个位数），CPU和内存占用可忽略；不涉及Flash读写。

### 2.2.6 可靠性分析
| 编号 | 场景 | 问题描述 | 可靠性影响 | 问题级别 | 建议解决方案/需求 | 讨论结果 | 跟踪人 | 备注 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | DC场景 | PSR加载顺序不确定 | 低 | 低 | 三时机覆盖所有顺序 | 已覆盖 | - | - |
| 2 | AC场景 | 同上 | 低 | 低 | 同上 | 已覆盖 | - | - |
| 3 | BMC场景 | add_object_complete未触发 | 低 | 低 | 依赖框架保证PSR add_object_complete必触发 | 需确认 | - | - |
| 4 | 服务重启 | 重启后PSR重新加载 | 无 | - | 逻辑在每次加载时执行 | - | - | - |
| 5 | 数据获取异常状态 | DriveStartSlotConfig格式异常 | 低 | 低 | 匹配失败时更新为0 | 已考虑 | - | - |
| 6 | add_object_complete后背板添加 | 无配置时背板StartSlot永远0xFF | 高 | 高 | psr_add_object_complete_fired标志位，背板添加时无配置且标志位已置位则更新为0 | 已实现 | - | - |
### 2.2.7 安全性分析
| 安全合规项 | 是否涉及 | 现有的防护措施 |
| --- | --- | --- |
| 访问控制（通道、文件权限、用户权限、查询权限、配置权限、接口权限） | 否 | 无新增对外接口 |
| 敏感数据 | 否 | 无敏感数据 |
| 日志（操作日志、维护日志、安全日志、运行日志） | 可选 | 可记录StartSlot更新日志便于排查 |
| 文档 | 否 | - |
| 加密及算法 | 否 | - |
| 新增关键资源（密钥、证书、关键配置）备份、恢复 | 否 | - |
| 新增对外接口入参校验 | 否 | - |
| 新增开源及三方软件引入 | 否 | - |
# 3.功能实现
## 3.1【F1-F3】支持整机配置硬盘背板上硬盘起始槽位号实现
### 3.1.1 功能实现设计

**处理时机与流程概览**：

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ 时机1: DriveStartSlotConfig对象添加                                          │
│   遍历已添加的硬盘背板 → 对StartSlot=0xFF的进行匹配                          │
│   → 匹配成功: StartSlot = ChildStartSlot; 匹配失败: StartSlot = 0            │
└─────────────────────────────────────────────────────────────────────────────┘
┌─────────────────────────────────────────────────────────────────────────────┐
│ 时机2: 硬盘背板对象添加                                                       │
│   若自身StartSlot≠0xFF → 不处理                                               │
│   若StartSlot=0xFF → 遍历已添加的DriveStartSlotConfig                         │
│   → 有配置: 匹配成功用ChildStartSlot，匹配失败用0                              │
│   → 无配置且psr_add_object_complete已触发: 更新为0（兜底，避免永远0xFF）       │
│   → 无配置且psr_add_object_complete未触发: 不处理（等待时机3处理）             │
└─────────────────────────────────────────────────────────────────────────────┘
┌─────────────────────────────────────────────────────────────────────────────┐
│ 时机3: PSR add_object_complete                                               │
│   设置psr_add_object_complete标志位                                           │
│   遍历所有已添加的硬盘背板，对StartSlot=0xFF的进行统一处理                     │
│   → 有DriveStartSlotConfig: 匹配成功用ChildStartSlot，失败用0                  │
│   → 无DriveStartSlotConfig: 全部更新为0                                        │
└─────────────────────────────────────────────────────────────────────────────┘
```

**核心原则**：仅当StartSlot=0xFF时参与更新；已为有效值的背板不修改。**兜底机制**：通过psr_add_object_complete标志位，确保在add_object_complete之后才添加的背板（且无配置时）也能被正确更新为0，避免StartSlot永远保持0xFF。

### 3.1.2 功能详细设计

#### 3.1.2.1 整机PSR模型定义（参考）

**对象作用**：DriveStartSlotConfig用于确定硬盘背板的起始槽位。整机PSR模型仅定义1个硬盘组合的起始槽位配置，对象包含Configurations数组，每个配置项通过UID、ChildSlotType、ChildSlotIndex与背板匹配，ChildStartSlot数组对应各槽位的起始槽位号。

**属性定义**：

| 属性名称 | 变化类型 | 签名 | 读写&权限 | 持久化 | 变化通知 | 属性说明 | 属性约束 |
| -------- | -------- | ---- | --------- | ------ | -------- | -------- | -------- |
| DriveStartSlotConfig | 新增对象 | - | - | - | - | 用于确定硬盘背板的起始槽位 | 无 |
| Configurations | 新增属性 | a | 只读 R：ReadOnly | 不持久化 | false | 硬盘背板起始槽位配置 | 无 |
| UID | 新增属性 | s | 只读 R：ReadOnly | 不持久化 | false | 天池单板的UID | 无 |
| ChildSlotType | 新增属性 | s | 只读 R：ReadOnly | 不持久化 | false | 该组件下一级硬盘背板的类型 | 无 |
| ChildSlotIndex | 新增属性 | ay | 只读 R：ReadOnly | 不持久化 | false | 该组件下一级硬盘背板所在的槽位 | 无 |
| ChildStartSlot | 新增属性 | ay | 只读 R：ReadOnly | 不持久化 | false | 该组件下一级硬盘背板的起始槽位 | 无 |

说明：UID、ChildSlotType、ChildSlotIndex、ChildStartSlot为Configurations数组中每项配置的元素属性。

**对象示例**：

```json
"DriveStartSlotConfig_1": {
    "Configurations": [
      {
        "UID": "000XXX",
        "ChildSlotType": "SEU",
        "ChildSlotIndex": [1, 2],
        "ChildStartSlot": [3, 11]
      },
      {
        "UID": "000XXX",
        "ChildSlotType": "M2",
        "ChildSlotIndex": [6],
        "ChildStartSlot": [0]
      }
    ]
}
```

示例说明：第一个配置表示UID为"000XXX"的天池单板（EXU）下，类型为SEU的背板槽位1、2的起始槽位分别为3、11（即槽位1背板起始3，槽位2背板起始11，若槽位1背板有8个硬盘则3+8=11，满足连续性）；第二个配置表示同单板下类型为M2的背板槽位6的起始槽位为0，为最后元素无需连续性校验。ChildSlotIndex与ChildStartSlot一一对应。

**匹配规则**：背板所在容器的UID、背板类型（Type）、背板槽位（Slot）分别与Configuration的UID、ChildSlotType、ChildSlotIndex对应；匹配成功后，取ChildSlotIndex中匹配下标i对应的ChildStartSlot[i]作为StartSlot。**连续性校验**：若非最后元素，需满足 ChildStartSlot[i]+背板槽位个数==ChildStartSlot[i+1]，校验不通过视为匹配失败。

#### 3.1.2.2 DriveStartSlotConfig对象添加时处理

**输入**：新添加的DriveStartSlotConfig对象（含Configurations数组，每项含UID、ChildSlotType、ChildSlotIndex、ChildStartSlot）

**处理逻辑**：
1. 遍历`unit_manager.hdd_backplanes`中已添加的硬盘背板对象；
2. 对每个背板，若`StartSlot == 0xFF`：
   - 遍历Configurations，使用背板所在容器UID、背板Type、背板Slot与Configuration的UID、ChildSlotType、ChildSlotIndex匹配；
   - 匹配成功且通过连续性校验（非最后元素时需满足 ChildStartSlot[i]+背板槽位个数==ChildStartSlot[i+1]）：`set_prop('StartSlot', ChildStartSlot[i])`；
   - 匹配失败或连续性校验不通过：`set_prop('StartSlot', 0)`；
3. 若`StartSlot != 0xFF`，跳过，不更新。

#### 3.1.2.3 硬盘背板对象添加时处理

**输入**：新添加的HddBackplane对象

**处理逻辑**：
1. 若`self:get_prop('StartSlot') ~= 0xFF`，直接返回，不处理；
2. 若`StartSlot == 0xFF`：
   - **有DriveStartSlotConfig对象**：遍历Configurations进行匹配，匹配成功且通过连续性校验则`set_prop('StartSlot', ChildStartSlot[i])`，匹配失败或校验不通过则`set_prop('StartSlot', 0)`；
   - **无DriveStartSlotConfig对象**：若`psr_add_object_complete_fired == true`，则`set_prop('StartSlot', 0)`（兜底，避免add_object_complete之后才添加的背板永远保持0xFF）；若为false，则不处理（等待时机3统一处理）。

#### 3.1.2.4 PSR add_object_complete时处理

**触发条件**：`on_add_object_complete(position)`，且`position == psr_position`（即PSR所在position的对象添加完成）

**处理逻辑**：
1. 设置`psr_add_object_complete_fired = true`（供时机2中“add_object_complete之后才添加的背板”兜底使用）；
2. 遍历所有已添加的硬盘背板对象；
3. 对每个背板，若`StartSlot == 0xFF`：
   - **有DriveStartSlotConfig对象**：对每个配置进行匹配，匹配成功且通过连续性校验则`StartSlot = ChildStartSlot[i]`，匹配失败或校验不通过则`StartSlot = 0`；
   - **无DriveStartSlotConfig对象**：直接将`StartSlot`更新为`0`；
4. 若`StartSlot != 0xFF`，跳过。

**说明**：无论是否有DriveStartSlotConfig，最终都要将StartSlot为0xFF的背板更新为有效值；匹配则按ChildStartSlot更新，否则更新为0。标志位`psr_add_object_complete_fired`确保在add_object_complete之后才添加的背板（无配置时）也能被更新为0。

#### 3.1.2.5 匹配规则说明

- **匹配依据**：背板所在容器的UID、背板类型（Type，如SEU、M2）、背板槽位（Slot）分别与Configuration的UID、ChildSlotType、ChildSlotIndex对应；
- **取值规则**：ChildSlotIndex[i]与背板Slot匹配时，取ChildStartSlot[i]作为该背板的StartSlot；
- **连续性校验**（配置合法性校验）：匹配到ChildSlotIndex[i]对应ChildStartSlot[i]时，需校验 `ChildStartSlot[i] + 硬盘背板槽位个数 == ChildStartSlot[i+1]`，确保全局槽位连续。若当前为ChildStartSlot数组最后一个元素（即无下一元素），则无需该校验。槽位个数从硬盘背板对象获取（如关联的Drive对象数量或配置的槽位数）；

#### 3.1.2.6 超时与未收到配置场景

- **整机PSR下发完还未收到DriveStartSlotConfig**：在add_object_complete时，无DriveStartSlotConfig对象，将所有StartSlot=0xFF的背板更新为0；
- **匹配硬盘组合配置模型超时**：同上，add_object_complete作为最终兜底时机，将未匹配的StartSlot=0xFF更新为0；
- **add_object_complete之后背板才添加且无配置**：背板可能来自其他position或热插拔，在add_object_complete之后才添加。此时无DriveStartSlotConfig，背板添加时检测到psr_add_object_complete_fired已置位，将StartSlot更新为0，避免永远保持0xFF。

#### 3.1.2.7 场景覆盖性分析（StartSlot=0xFF遗漏检查）

| 序号 | 场景描述 | 时机1 | 时机2 | 时机3 | 是否覆盖 | 说明 |
| ---- | -------- | ----- | ----- | ----- | -------- | ---- |
| 1 | 配置先到、背板后到 | 无背板可处理 | 背板添加时有配置，匹配更新 | - | ✓ | 时机2处理 |
| 2 | 背板先到、配置后到 | 配置添加时遍历背板匹配 | - | - | ✓ | 时机1处理 |
| 3 | 背板与配置同批、add_object_complete有配置 | 可能已处理 | 可能已处理 | 统一处理 | ✓ | 三时机至少一处处理 |
| 4 | add_object_complete无配置、背板已存在 | - | - | 全部更新为0 | ✓ | 时机3处理 |
| 5 | add_object_complete无配置、背板后添加 | - | 无配置且标志位已置位→更新为0 | - | ✓ | 时机2兜底 |
| 6 | add_object_complete有配置、背板后添加（热插拔等） | - | 有配置则匹配更新 | - | ✓ | 时机2处理 |
| 7 | 匹配失败（UID/Type/Slot不匹配） | 更新为0 | 更新为0 | 更新为0 | ✓ | 三时机均处理 |
| 8 | 连续性校验不通过 | 更新为0 | 更新为0 | 更新为0 | ✓ | 视为匹配失败 |
| 9 | psr_add_object_complete未触发且无配置 | - | 不处理，等待时机3 | 触发后处理 | ✓ | 依赖框架保证psr_position的add_object_complete必触发 |

**前置假设**：框架保证psr_position的add_object_complete在PSR对象分发完成后必触发；若该信号因异常未触发，场景9中背板将保持0xFF，属框架级问题。

#### 3.1.2.8 StartSlot更新决策流程图

```mermaid
flowchart TD
    A[收到DriveStartSlotConfig/背板/add_object_complete] --> B{处理对象类型}
    B -->|DriveStartSlotConfig添加| C[遍历hdd_backplanes]
    B -->|背板添加| D{StartSlot==0xFF?}
    B -->|add_object_complete| E[遍历所有StartSlot=0xFF的背板]

    D -->|否| F[不处理]
    D -->|是| G{有DriveStartSlotConfig?}
    G -->|否| G2{psr_add_object_complete已触发?}
    G2 -->|是| P
    G2 -->|否| F
    G -->|是| H[遍历配置进行匹配]

    C --> I{背板StartSlot==0xFF?}
    I -->|否| J[跳过]
    I -->|是| K[匹配UID/ChildSlotType/ChildSlotIndex]
    H --> K
    E --> L{有DriveStartSlotConfig?}
    L -->|否| M[全部更新为0]
    L -->|是| K

    K --> N{匹配成功且连续性校验通过?}
    N -->|是| O[StartSlot=ChildStartSlot]
    N -->|否| P[StartSlot=0]
```

#### 3.1.2.9 Drive对象Id及相关属性更新设计

**Id计算规则**：硬盘Drive对象的`Id`由所在硬盘背板的起始槽位号和相对槽位共同决定：

- 公式：`Id = HddBackplaneStartSlot + RelativeSlot`
  - `HddBackplaneStartSlot`：来自Drive对象的属性，映射自对应HddBackplane.StartSlot
  - `RelativeSlot`：硬盘在所属背板上的相对槽位偏移，一般为0、1、2...
- 对外展示：Drive.Id对外即“硬盘槽位号”，相关接口和日志均以此为准

**before_add_object中的处理流程**：

在Drive ORM对象的`before_add_object`（或等价初始化流程）中，需要在`HddBackplaneStartSlot`稳定后统一更新与槽位相关的属性：

1. **等待HddBackplaneStartSlot生效**
   - 起始值可能为`0xFF`（无效或待更新状态），需要在合理的超时时间内轮询等待其变为最终值（PSR更新完毕后可能为0或真实起始槽位号）
   - 伪代码示例：
     - 若`HddBackplaneStartSlot == 0xFF`且未超时：`sleep`一小段时间后重新检查
     - 直到获得非`0xFF`值或超时为止

2. **统一更新与槽位相关的属性**
   - 在获得有效的`HddBackplaneStartSlot`后，统一基于公式计算并更新：
     - `Id = HddBackplaneStartSlot + RelativeSlot`
     - `Name`：按Drive类配置字典约定，例如`Disk${Id}`或`NVMeDisk${Id}`
     - `NodeId`：通常为`PhysicalLocation + Name`，用于Redfish URL和内部索引
  - 这样在以下条件成立时可以保证：
    - **实际插装的硬盘背板与DriveStartSlotConfig配置匹配**（UID/Type/Slot匹配且连续性校验通过）
    - 对外展示的盘位号与整机PSR定义的起始槽位保持一致
    - Drive相关接口和日志中的槽位信息与背板起始槽位号动态联动

3. **可选：后续变化时的重计算**
   - 若设计上HddBackplaneStartSlot在运行期可能变化（例如重新装配配置），应在对应属性变化时触发Drive.Id/Name/NodeId的重计算，保持一致性
   - 若仅在硬件发现阶段确定一次，则只需在`before_add_object`阶段处理一次即可

#### 3.1.2.10 相关CSR对象动态引用约束

硬盘背板起始槽位号动态更新后，所有“指向某个盘位”的CSR配置必须通过Drive对象的属性进行**动态引用**，禁止硬编码具体槽位号或Id。

1. **Event/ThresholdSensor/Component等对象**
   - 不允许在CSR中写死特定盘位，例如：
     - `"NodeId": "HDDPlaneDisk8"`
     - 固定的`Id: 8`这类常量
   - 推荐的做法是通过表达式引用Drive对象属性，例如：
     - `"< =/Drive_1.Id"` / `"< =/Drive_1.NodeId"` / `"< =/Drive_1.SlotNumber"` 等
   - 这样在`Id = HddBackplaneStartSlot + RelativeSlot`发生变化时，相关事件、阈值传感器、Component对象会自动跟随更新

2. **下行BusinessConnector（业务连接器）对象**
   - Connector或ProcessingFlow中的目标盘位信息，不应直接写死具体“第几号盘”
   - 应通过Drive对象属性动态拼接或匹配，例如：
     - 使用Drive.Id或SlotNumber作为计算参数，在公式/映射中构造目标路径或索引
     - 通过Drive.NodeId拼接Redfish或内部路径

3. **约束总结**
   - **禁止**在CSR中硬编码具体硬盘Id/槽位号
   - **必须**通过Drive.Id/Name/NodeId/SlotNumber等属性进行动态关联
   - 目的：当HddBackplane.StartSlot根据整机PSR调整时，所有与盘位相关的对象（事件、传感器、Component、业务连接器等）能够自动适配新的全局盘位编号，避免出现“盘位展示与真实位置不一致”的问题

### 3.1.3 开发者测试
<!--
增加模块接口：以活动图/流程图等形式明确模块内处理流程，针对模块处理流程中的分支进行覆盖
修改模块接口处理流程：覆盖修改影响流程分支
-->
#### 3.1.3.1 单元测试
DT设计参考：
| 组件名 | 用例类型 | 测试用例描述 | 用例名称 | 预置条件 | 操作步骤 | 预期结果 |
| --- | --- | --- | --- | --- | --- | --- |
| general_hardware | UT | DriveStartSlotConfig先添加后背板添加，匹配成功 | test_drive_start_slot_config_first_match_ok | 无 | 1.添加DriveStartSlotConfig(Configurations含UID/SEU/ChildSlotIndex[1]/ChildStartSlot[8])<br/>2.添加HddBackplane(Slot=1,Type=SEU,StartSlot=0xFF) | HddBackplane.StartSlot=8 |
| general_hardware | UT | 背板先添加后DriveStartSlotConfig添加，匹配成功 | test_backplane_first_then_config_match_ok | 无 | 1.添加HddBackplane(Slot=1,Type=SEU,StartSlot=0xFF)<br/>2.添加DriveStartSlotConfig(Configurations含匹配项) | HddBackplane.StartSlot=8 |
| general_hardware | UT | add_object_complete有配置，匹配失败更新为0 | test_add_object_complete_with_config_match_fail | 有背板StartSlot=0xFF，有DriveStartSlotConfig但不匹配 | 触发PSR add_object_complete | 背板.StartSlot=0 |
| general_hardware | UT | add_object_complete无配置，全部更新为0 | test_add_object_complete_no_config | 有背板StartSlot=0xFF，无DriveStartSlotConfig | 触发PSR add_object_complete | 所有背板.StartSlot=0 |
| general_hardware | UT | StartSlot已有效值不更新 | test_start_slot_valid_not_update | 背板StartSlot=4（有效值） | 添加DriveStartSlotConfig或触发add_object_complete | 背板.StartSlot仍为4 |
| general_hardware | UT | add_object_complete后背板添加且无配置 | test_backplane_add_after_complete_no_config | add_object_complete已触发且无配置 | 1.触发add_object_complete<br/>2.添加背板(StartSlot=0xFF) | 背板添加时检测标志位，StartSlot更新为0 |
| general_hardware | UT | 连续性校验不通过 | test_continuity_check_fail | 配置ChildStartSlot[1,2]=[3,9]，背板槽位1有8个硬盘(3+8≠9) | 匹配并校验 | 校验不通过，StartSlot更新为0 |

#### 3.1.3.2 集成测试
不涉及

# 4.总结

本设计文档详细描述了openUBMC支持整机配置硬盘背板上硬盘起始槽位号的功能实现方案，主要特性包括：

1. **三时机处理机制**：在DriveStartSlotConfig添加、硬盘背板添加、PSR add_object_complete三个时机执行匹配与更新，覆盖配置与背板任意到达顺序

2. **匹配更新策略**：仅对StartSlot=0xFF的背板进行更新，匹配成功按ChildStartSlot更新，匹配失败或未收到配置则更新为0，确保所有无效值最终得到有效值

3. **兜底保障**：add_object_complete作为最终兜底时机，设置psr_add_object_complete_fired标志位；背板添加时若无配置且标志位已置位则更新为0，避免add_object_complete之后才添加的背板StartSlot永远保持0xFF

4. **兼容性**：已为有效值的背板不修改，老版本PSR无DriveStartSlotConfig时行为明确

该方案提升了硬盘背板起始槽位号配置的灵活性：当**配置存在且实际插装符合配置**时，系统可根据整机PSR配置动态更新槽位号，保证硬盘槽位编码一致且连续、硬盘ID计算正确、存储管理和Redfish等北向接口展示准确；当**已配置但实际插装不符合配置**时，硬盘槽位编码无法得到保证；当**不配置**时，行为与历史功能保持一致（add_object_complete兜底将StartSlot=0xFF更新为0）。