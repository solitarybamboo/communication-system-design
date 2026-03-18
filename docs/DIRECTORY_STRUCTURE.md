# 项目目录结构说明

## 目录树

```
work/
├── src/                           # 源代码目录（所有核心功能）
│   ├── modulation/               # 调制解调模块
│   │   ├── bpsk_mod.m            # BPSK调制
│   │   ├── bpsk_demod.m          # BPSK解调
│   │   └── README.md             # 模块使用说明
│   ├── ofdm/                     # OFDM模块
│   │   ├── ofdm_tx.m             # OFDM发送端
│   │   ├── ofdm_rx.m             # OFDM接收端
│   │   └── README.md             # 模块使用说明
│   ├── alamouti/                 # Alamouti空时编码模块
│   │   ├── alamouti_encode.m     # Alamouti编码(向量化)
│   │   ├── alamouti_decode_awgn.m              # AWGN单接收解码
│   │   ├── alamouti_decode_2rx_awgn.m          # AWGN双接收解码
│   │   ├── alamouti_decode_2rx_rayleigh.m      # 瑞利双接收解码
│   │   └── README.md             # 模块使用说明
│   ├── channel/                  # 信道模块
│   │   ├── rayleigh_channel.m    # 瑞利衰落MIMO信道
│   │   ├── channel_estimation.m  # LS/MMSE信道估计
│   │   └── README.md             # 模块使用说明
│   └── coding/                   # 信道编码模块
│       ├── soft_metric_quantize.m              # 固定范围软判决量化
│       ├── soft_metric_quantize_adaptive.m     # 自适应软判决量化
│       └── README.md             # 模块使用说明
├── simulation/                   # 仿真脚本目录
│   ├── sim_siso_ofdm.m           # SISO (1×1) 系统仿真
│   ├── sim_simo_ofdm.m           # SIMO (1×2) 系统仿真
│   ├── sim_miso_alamouti_ofdm.m  # MISO (2×1) Alamouti系统仿真
│   ├── sim_mimo_alamouti_ofdm.m  # MIMO (2×2) Alamouti系统仿真
│   ├── sim_mimo_alamouti_ofdm_coded_hard.m    # MIMO+硬判决编码
│   ├── sim_mimo_alamouti_ofdm_coded.m         # MIMO+软判决编码
│   └── README.md                 # 仿真使用说明
├── docs/                         # 文档目录
│   ├── API_REFERENCE.md          # 完整API参考文档
│   ├── IMPROVEMENT_REPORT.md     # v2.0改进说明书
│   ├── 项目分析与改进计划.md       # 原始改进计划
│   ├── 2.0更新日志.md            # 详细更新日志
│   └── 2.0更新计划.md            # 更新计划文档
├── results/                      # 仿真结果保存目录
│   ├── 初始化版本.jpg             # 早期版本BER曲线
│   ├── 第二次版本coded.jpg        # 编码版本BER曲线
│   └── 第三次版本_软判决译码.jpg   # 软判决版本BER曲线
├── .git/                         # Git版本控制目录
├── main.m                        # 主程序：运行完整BER曲线对比
├── init.m                        # 初始化脚本：添加所有路径
├── startup.m                     # MATLAB启动脚本（可选）
└── README.md                     # 项目主文档
```

## 目录说明

### src/ - 源代码目录
包含所有核心功能模块，按功能分类组织。每个子目录都有README说明文件。

**优点**:
- 清晰的模块划分
- 易于查找和维护
- 支持独立测试

**使用**:
```matlab
init  % 自动添加所有src子目录到路径
```

### simulation/ - 仿真脚本目录
包含各种系统配置的BER性能仿真脚本。

**命名规范**:
- `sim_`: 仿真脚本前缀
- 中间: 系统配置（siso/simo/miso/mimo）
- 后缀: 特殊技术（alamouti/coded/coded_hard）

**使用**:
```matlab
ber = sim_mimo_alamouti_ofdm(10000, 64, 16, 10);
```

### docs/ - 文档目录
包含所有项目文档。

**文件说明**:
- `API_REFERENCE.md`: 17个核心函数的完整API文档
- `IMPROVEMENT_REPORT.md`: v2.0版本改进总结
- `项目分析与改进计划.md`: 改进前的分析和计划

### results/ - 结果目录
保存BER曲线图片等仿真结果。

**建议**:
- 仿真结果按日期或配置命名
- 使用子目录组织不同实验的结果

## 文件统计

### 代码文件
- 源代码: 12个 .m 文件（src/）
- 仿真脚本: 6个 .m 文件（simulation/）
- 工具脚本: 3个 .m 文件（init.m, startup.m, main.m）
- **总计**: 21个 MATLAB文件

### 文档文件
- Markdown文档: 12个
  - 主文档: 1个（README.md）
  - 模块说明: 6个（各模块README.md）
  - 仿真说明: 1个（simulation/README.md）
  - 技术文档: 5个（docs/）

### 代码行数（估算）
- 核心功能代码: ~800行
- 仿真脚本: ~600行
- 文档和注释: ~1500行
- **总计**: ~2900行

## 目录组织原则

### 1. 按功能模块化
- 每个功能模块独立目录
- 便于开发和维护
- 支持团队协作

### 2. 清晰的层次结构
```
项目根目录
  ├── 源代码层 (src/)
  │     ├── 功能模块层 (modulation/, ofdm/, etc.)
  │     │     └── 具体函数 (*.m)
  ├── 应用层 (simulation/)
  └── 文档层 (docs/)
```

### 3. 每个目录都有README
- 快速了解模块功能
- 包含使用示例
- 说明扩展方向

## 路径管理

### 自动初始化（推荐）
```matlab
% 方法1: 使用 init 脚本
init

% 方法2: 使用 startup.m（自动）
% 将 work/ 设为MATLAB启动目录，会自动执行startup.m
```

### 手动添加路径
```matlab
addpath('src/modulation');
addpath('src/ofdm');
addpath('src/alamouti');
addpath('src/channel');
addpath('src/coding');
addpath('simulation');
```

### 清除路径
```matlab
init clear
```

## 导航技巧

### 快速查找函数
```matlab
% 查看函数帮助
help bpsk_mod

% 打开函数文件
edit bpsk_mod

% 查找函数位置
which bpsk_mod
```

### 查看模块说明
```matlab
% 在MATLAB中
open src/modulation/README.md

% 或在系统中直接打开
```

### 查看API文档
```matlab
open docs/API_REFERENCE.md
```

## 工作流程

### 1. 学习流程
```
README.md (项目概览)
  ↓
docs/API_REFERENCE.md (API学习)
  ↓
src/*/README.md (模块详解)
  ↓
simulation/README.md (仿真指南)
```

### 2. 开发流程
```
1. init初始化路径
2. 在src/对应模块开发功能
3. 在simulation/编写仿真脚本
4. 运行main.m验证
5. 保存结果到results/
```

### 3. 调试流程
```
1. 定位问题函数
2. help 函数名（查看文档）
3. edit 函数名（查看源码）
4. 修改并测试
5. 更新文档（如有必要）
```

## 版本控制

### Git忽略文件建议
创建 `.gitignore`:
```
# MATLAB临时文件
*.asv
*.m~

# 仿真数据
*.mat

# 大图片文件（可选）
results/*.jpg
results/*.png

# 系统文件
.DS_Store
Thumbs.db
```

### 提交建议
```bash
# 功能开发
git commit -m "feat: 添加QPSK调制功能"

# Bug修复
git commit -m "fix: 修复OFDM接收端CP长度检查"

# 文档更新
git commit -m "docs: 更新API文档"

# 性能优化
git commit -m "perf: 向量化Alamouti解码"
```

## 总结

### 目录设计优点
✅ **模块化**: 功能清晰划分
✅ **可扩展**: 易于添加新模块
✅ **可维护**: 每个模块独立管理
✅ **易导航**: 清晰的目录结构
✅ **文档齐全**: 多层次文档支持

### 使用建议
1. 始终使用 `init` 初始化路径
2. 参考各模块README了解功能
3. 查看API_REFERENCE学习详细用法
4. 仿真结果保存到results/目录
5. 开发新功能遵循现有目录结构

---

**文档版本**: 1.0
**更新日期**: 2026-03-18
**适用项目版本**: v2.0
