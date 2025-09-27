# 鸿蒙海洋涂鸦游戏 - CodeBuddy 开发指南

## 构建和开发命令

### 构建命令
```bash
# 构建应用程序
hvigor assembleHap

# 调试模式构建
hvigor assembleHap --mode debug

# 发布模式构建
hvigor assembleHap --mode release

# 清理构建产物
hvigor clean
```

### 测试命令
```bash
# 运行单元测试
hvigor test

# 运行测试并生成覆盖率报告
hvigor test --coverage

# 运行特定测试模块
hvigor :entry:test
```

### 开发命令
```bash
# 安装依赖
ohpm install

# 启动开发模式（如果支持热重载）
hvigor assembleHap --watch

# 代码检查
hvigor lint

# 代码格式检查
hvigor checkFormat
```

## 项目架构

### 技术栈
- **平台**: 鸿蒙 HarmonyOS 5.1.1
- **开发语言**: ArkTS (鸿蒙专用 TypeScript)
- **UI框架**: ArkUI
- **构建系统**: Hvigor
- **包管理器**: OHPM (OpenHarmony Package Manager)

### 核心架构模式

#### 1. 应用入口和导航
- **EntryAbility** (`entry/src/main/ets/entryability/EntryAbility.ets`): 应用主入口
  - 配置横屏方向和全屏模式
  - 设置沉浸式状态栏以优化游戏体验
  - 管理窗口生命周期和属性

#### 2. 页面结构
- **首页** (`pages/Index.ets`): 带背景图的主屏幕
  - 简单的点击导航界面
  - 使用多重路由回退策略确保导航可靠性
- **游戏页面** (`pages/GamePage.ets`): 主要游戏界面
  - 使用多个 `@State` 变量进行复杂状态管理
  - 基于 `setInterval` 定时器的实时动画系统
  - 集成第三方摇杆控制鱼类移动

#### 3. 组件架构
- **画画面板** (`components/PaintPanel.ets`): 模块化绘画界面
  - 基于 Canvas 的绘画和触摸事件处理
  - 绘画工具和颜色的状态管理
  - 触摸事件与画布坐标的映射转换
  - 绘画数据验证和过滤

#### 4. 数据模型
- **鱼类模型** (`model/Fish.ets`): 核心游戏实体
  - 使用 `FishState` 枚举的状态机模式 (进入、游动、退出)
  - 基于速度和位置跟踪的物理模拟
  - 与 `DrawPoint` 接口集成的绘画数据
  - 不同鱼类类型的模板系统

### 关键架构决策

#### 状态管理策略
- 使用 ArkUI 的 `@State` 装饰器实现响应式 UI 更新
- 在 GamePage 中集中管理鱼类列表
- 在 PaintPanel 组件中隔离绘画状态
- 协调更新的动画触发系统

#### Canvas 和绘画系统
- **坐标系统**: 固定的 300x180 内部画布坐标
- **绘画点**: 以 `DrawPoint[]` 形式存储，包含 x、y、颜色属性
- **渲染方式**: 双层方法（背景图片 + 透明画布）
- **数据流**: PaintPanel → GamePage → Fish 实体 → 视觉渲染

#### 动画和物理引擎
- **更新循环**: 50ms 间隔实现流畅的 20fps 动画
- **鱼类移动**: 基于速度的物理引擎，支持边界碰撞
- **控制模式**: 摇杆控制鱼类 vs 自动游动鱼类
- **状态转换**: 平滑的进入/游动/退出生命周期管理

#### 第三方集成
- **摇杆库**: `@liuzhanghao/remote` 用于鱼类控制
- **多签名回调**: 处理各种摇杆事件格式
- **坐标标准化**: 将摇杆输入转换为游戏坐标

### 资源管理

#### 图像资源
- 位于 `entry/src/main/resources/base/media/`
- 在 `FISH_TEMPLATES` 常量中定义鱼类模板
- 基于鱼类选择的动态图像切换
- 支持动画海洋场景的背景视频

#### 音频系统
- 使用 `media.AVPlayer` API 播放背景音乐
- 异步初始化和状态变化监控
- 循环播放和错误处理
- 组件销毁时的资源清理

### 开发模式

#### 组件通信
- **父子组件**: 属性和回调函数
- **事件处理**: 自定义回调接口 (`onFinish`, `onClose`)
- **数据传递**: 结构化数据对象 (DrawPoint 数组)

#### 错误处理
- 媒体操作的全面 try-catch 块
- 路由的回退导航策略
- 处理前的绘画数据验证
- 用于调试和监控的控制台日志

#### 性能考虑
- **内存管理**: 生命周期方法中的定时器清理
- **绘画优化**: 基于点的渲染 vs 连续线条
- **状态更新**: 使用扩展语法的高效数组操作
- **动画节流**: 固定 50ms 更新间隔

## 文件结构说明

```
entry/src/main/ets/
├── entryability/           # 应用生命周期管理
├── pages/                  # 屏幕级组件
├── components/             # 可复用 UI 组件
└── model/                  # 数据结构和业务逻辑
```

### 配置文件
- `module.json5`: 应用元数据、权限、方向设置
- `build-profile.json5`: 构建配置和 SDK 版本
- `oh-package.json5`: 依赖和包元数据
- `hvigorfile.ts`: 构建系统配置

### 资源组织
- `resources/base/media/`: 静态图片和视频
- `resources/rawfile/`: 原始资源如音频文件
- `resources/base/element/`: 字符串、颜色和 UI 常量

## 开发工作流

### 添加新鱼类类型
1. 将图像资源添加到 `resources/base/media/`
2. 更新 `model/Fish.ets` 中的 `FISH_TEMPLATES`
3. 如需要，修改 PaintPanel 鱼类选择逻辑

### 修改绘画行为
1. 为新数据需求更新 `DrawPoint` 接口
2. 修改 PaintPanel 中的 Canvas 触摸事件处理
3. 更新 GamePage `FishComponent` 中的鱼类渲染逻辑

### 音频和媒体变更
1. 将音频文件放置在 `resources/rawfile/`
2. 更新 GamePage `initBackgroundMusic` 中的媒体初始化
3. 处理状态变化和错误条件

## 测试策略

### 单元测试
- 测试文件位于 `entry/src/test/` 和 `entry/src/ohosTest/`
- 使用 `@ohos/hypium` 测试框架
- 通过 `@ohos/hamock` 提供模拟框架

### 集成测试
- 组件交互测试
- Canvas 绘画验证
- 导航流程验证

## 游戏模式架构

### 双模式设计
- **休闲涂鸦模式** (`GameMode.CASUAL_DRAWING`): 创意绘画，观赏鱼类游动
- **喂鱼冒险模式** (`GameMode.FEEDING_FISH`): 3D贪吃鱼玩法，摇杆控制

### 3D渲染系统
- **Game3DEngine** (`components/Game3DEngine.ets`): 核心3D游戏引擎
  - 物理模拟：碰撞检测、边界约束、速度控制
  - AI行为：自动游动、觅食、成长逻辑
  - 状态管理：鱼类状态机、食物生成、玩家控制
- **Fish3DRenderer** (`components/Fish3DRenderer.ets`): 3D鱼类视觉渲染
  - CSS 3D Transform实现轻量级3D效果
  - 状态动画：吃食、成长、游动动画
  - 涂鸦覆盖：显示用户绘画内容

### 数据模型扩展
- **GameTypes** (`model/GameTypes.ets`): 新增3D游戏数据结构
  - `Fish3D`: 3D鱼类实体，支持物理属性和状态机
  - `FoodParticle`: 食物粒子系统
  - `Position3D/Rotation3D`: 3D坐标和旋转
  - `GameConfig`: 游戏平衡参数配置

### 音频系统
- **AudioManager** (`components/AudioManager.ets`): 单例音效管理器
  - 背景音乐循环播放
  - 音效触发：吃鱼、成长、游戏结束
  - 音频资源管理和清理

## 常见开发任务

### 调试3D渲染问题
- 检查 Fish3DRenderer 中的坐标转换
- 验证 Game3DEngine 的物理计算
- 监控 3D Transform 矩阵变换

### 添加新鱼类行为
1. 在 `Fish3DState` 枚举中添加新状态
2. 更新 `Game3DEngine.updateFishStates()` 处理逻辑
3. 在 `Fish3DRenderer.getStateAnimation()` 中添加动画

### 调整游戏平衡
- 修改 `GameConfig` 中的参数
- 调整鱼类大小等级和成长速度
- 优化AI鱼类生成频率和食物掉落

### 性能优化
- 监控 60FPS 游戏循环性能
- 优化 3D Transform 计算
- 管理鱼类和食物数量上限

### 添加新游戏模式
1. 在 `GameMode` 枚举中添加新模式
2. 在 `NewGamePage.initializeGame()` 中添加初始化逻辑
3. 更新首页 UI 添加对应按钮