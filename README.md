# CardRush

<p align="center">
  <strong>HarmonyOS 实时策略卡牌对战游戏</strong>
</p>

<p align="center">
  <img src="screenshot.png" width="280" alt="CardRush Gameplay">
</p>

<p align="center">
  灵感源自皇室战争 (Clash Royale) · 单机 + 联机双模式 · Canvas 2D 自绘渲染
</p>

---

## ✨ 游戏特性

| 特性 | 说明 |
|------|------|
| **单机对战** | 本地 AI 对战，完整卡牌/单位/防御塔/法术/陷阱体系 |
| **联机实时对战** | WebSocket 服务端权威架构，60TPS 状态同步，断线重连 |
| **20+ 卡牌库** | 弓箭手 / 野蛮人 / 法师 / 炸弹人 / 火枪手 / 迷你皮卡 等 |
| **攻击弹幕系统** | 远程单位发射飞行弹幕（箭矢·魔法弹·炸弹），命中特效 + AOE 爆炸 |
| **圣水机制** | 动态圣水回复，策略性费用管理 |
| **冷却系统** | 卡牌使用后冷却倒计时，UI 遮罩实时反馈 |

## 🛠 技术栈

```
客户端：ArkTS / HarmonyOS NEXT
 UI渲染：Canvas 2D 自绘战斗场景（单位/防御塔/弹幕/特效）
 通信层：WebSocket 实时双向通信
服务端：Node.js + ws 库
 架构：Server-Authoritative（服务端权威）+ 消息序号去重
```

## 📁 项目结构

```
CardRush/
├── entry/src/main/ets/
│   ├── model/              # 数据模型
│   │   ├── Unit.ets         #   单位类（移动/攻击/冲锋/死亡）
│   │   ├── AttackStyle.ets  #   攻击配置（近战/远程/弹道速度）
│   │   ├── Effect.ets       #   战斗特效
│   │   └── CardData.ets     #   卡牌数据接口
│   ├── pages/               # 页面路由
│   │   ├── SingleGame.ets   #   单机对战入口
│   │   ├── OnlineGame.ets   #   联机大厅
│   │   ├── OnlineBattle.ets #   联机对战（正式）
│   │   └── OnlineBattleTest.ets # 联机测试页（Mock 数据）
│   ├── view/                # UI 组件
│   │   ├── BattleCanvas.ets      # 单机战斗画布
│   │   ├── CardHand.ets          # 单机手牌组件
│   │   ├── OnlineBattleCanvas.ets # 联机战斗画布（含弹幕/特效渲染）
│   │   └── OnlineCardHand.ets    # 联机手牌组件（支持 Mock 模式）
│   └── utils/                # 工具模块
│       ├── WebSocketClient.ets # WebSocket 客户端（重连/序号去重/CardCooldownMap）
│       ├── CardLoader.ets     # 卡牌资源加载器
│       └── GameTimer.ets      # 高精度游戏定时器
├── Server_tmp/               # 联机服务端
│   ├── server.js             #   WebSocket 服务入口（消息序号/广播）
│   ├── cards.json            #   卡牌配置（20 张）
│   └── model/
│       ├── BattleState.js    #   核心战斗逻辑（出牌/更新/弹幕/序列化）
│       ├── Unit.js           #   服务端单位类
│       └── CardData.js       #   服务端卡牌数据
└── oh-package.json5          # HarmonyOS 包管理
```

## 🚀 快速开始

### 前置要求

- [DevEco Studio](https://developer.harmonyos.com/cn/develop/deveco-studio/)（HarmonyOS 开发工具）
- Node.js 16+（仅联机服务端需要）

### 启动客户端

```bash
# 1. 用 DevEco Studio 打开项目
# 2. 同步依赖: File → Settings → Ohpm → Execute 'ohpm install'
# 3. 连接 HarmonyOS 设备或启动模拟器
# 4. 点击运行 ▶ entry 模块
```

### 启动联机服务端

```bash
cd Server_tmp
npm install
node server.js
# → 卡牌配置加载成功，共加载 20 张卡牌
# → 联机对战服务端已启动，端口 8080
```

## 🔧 核心实现细节

### 联机模式手牌同步

ArkTS 严格类型系统不支持索引签名，采用以下方案解决：

- **`CardCooldownMap` 类** — 封装 `Map<string, number>`，提供 `get/set/has/forEach/fromPairs` 方法
- **键值对数组序列化** — 服务端发送 `[[cardId, remainingMs], ...]` 替代普通对象
- **Mock 模式** — `OnlineCardHand` 支持 `mockHand/mockElixir/mockCooldowns` 参数，测试页面无需 WebSocket 连接即可展示完整卡牌 UI

### 攻击弹幕系统

```
fireProjectile(attacker, target, damage, type)
  ├─ 创建弹幕对象 → 推入 projectiles[]
  ├─ 创建发射特效 → 推入 effects[]
  └─ updateProjectiles(deltaTime) 每帧执行：
      ├─ 弹幕按 speed 向目标移动
      ├─ 到达目标 → 找最近敌方单位/防御塔造成伤害
      ├─ 生成命中闪光特效
      └─ 炸弹类型 → AOE 范围伤害 + 爆炸特效
```

| 弹幕类型 | 发射者 | 效果 |
|---------|--------|------|
| `arrow` | 弓箭手 | 单体伤害 + 命中闪光 |
| `bolt` | 法师 / 防御塔 | 单体魔法伤害 + 命中闪光 |
| `bomb` | 炸弹人 | AOE 范围伤害 + 爆炸特效 + 自毁 |

### 断线重连机制

```
连接断开 → 指数退避重连（1s → 2s → 4s → ... → 30s 上限，最多10次）
         → 重连成功 → 自动恢复 gameState
         → 消息序号去重（seq <= lastProcessedSeq 则丢弃，防止旧消息重复处理）
```

## 📄 License

MIT
