# CardRush

<p align="center">
  <img src="https://raw.githubusercontent.com/larylyy/-/main/screenshot.png" width="300" alt="CardRush Gameplay Screenshot">
</p>

<p align="center">
  <strong>HarmonyOS (ArkTS) 实时策略卡牌对战游戏</strong><br>
  灵感源自皇室战争 (Clash Royale) · 单机 + 联机双模式 · Canvas 2D 自绘渲染
</p>

---

## 目录

- [项目概述](#项目概述)
- [游戏特性](#游戏特性)
- [技术架构](#技术架构)
- [快速开始](#快速开始)
- [项目结构](#项目结构)
- [API 接口文档](#api-接口文档)
  - [WebSocket 消息协议](#websocket-消息协议)
  - [GameState 数据结构](#gamestate-数据结构)
- [卡牌图鉴](#卡牌图鉴)
- [核心实现细节](#核心实现细节)
- [贡献指南](#贡献指南)
- [问题反馈](#问题反馈)
- [License](#license)

---

## 项目概述

**CardRush** 是一款基于 HarmonyOS NEXT 平台（ArkTS 语言）开发的实时策略卡牌对战游戏。玩家通过消耗圣水在棋盘上部署单位、法术和陷阱，摧毁对方防御塔获得胜利。项目包含完整的单机 AI 对战模式和基于 WebSocket 的联机实时对战模式。

### 游戏规则

| 规则 | 说明 |
|------|------|
| **胜利条件** | 摧毁敌方国王塔，或战斗结束时摧毁更多防御塔 |
| **战斗时长** | 180 秒（3 分钟） |
| **圣水系统** | 初始 5 点，上限 10 点，每秒回复 2.8 点 |
| **出牌方式** | 点击手牌选中卡牌 → 点击己方半场放置 |
| **冷却机制** | 卡牌使用后进入冷却倒计时，期间无法再次使用 |

---

## 游戏特性

### 单机模式
- 本地 AI 对战，完整游戏循环
- 20 张可使用卡牌
- 攻击弹幕系统（近战/远程/炸弹/魔法）
- 战斗特效渲染

### 联机模式
- WebSocket 服务端权威架构（Server-Authoritative）
- **60 TPS** 状态同步频率
- 消息序号去重，防止重复处理
- 断线自动重连（指数退避 1s → 30s，最多 10 次）
- 出牌失败 UI 反馈
- 卡牌冷却状态实时同步

### 卡牌体系

| 类型 | 数量 | 代表卡牌 |
|------|------|---------|
| 近战单位 | 8 | 野蛮人、王子、迷你皮卡、女武神、骷髅、巨型骷髅、大皮卡、皇家巨人 |
| 远程单位 | 7 | 弓箭手、法师、精灵射手、女枪手、公主、巫婆、冰法师 |
| 特殊单位 | 3 | 巨人（建筑专注）、野猪骑士（冲锋）、飞行龙宝宝（飞行）、小恶魔（飞行）、骷髅炸弹（自爆） |
| 飞行单位 | 2 | 龙宝宝、小恶魔 |

---

## 技术架构

```
┌─────────────────────────────────────────────┐
│              客户端 (HarmonyOS)               │
│                                             │
│  ┌──────────┐  ┌──────────┐  ┌───────────┐ │
│  │ Pages    │  │ Views    │  │ Utils     │ │
│  │ 页面路由  │  │ UI组件   │  │ 工具模块   │ │
│  ├──────────┤  ├──────────┤  ├───────────┤ │
│  │OnlineBattle│OnlineCardHand│WebSocket   │ │
│  │OnlineTest │OnlineCanvas │Client      │ │
│  │SingleGame │CardHand     │CardLoader   │ │
│  └──────────┘  └──────────┘  └───────────┘ │
│         ↓              ↓            ↓       │
│  ┌──────────────────────────────────────┐   │
│  │        Canvas 2D 渲染引擎             │   │
│  │  单位 / 防御塔 / 弹幕 / 特效 / 手牌   │   │
│  └──────────────────────────────────────┘   │
│                    ↕ WebSocket              │
├─────────────────────────────────────────────┤
│              服务端 (Node.js)                │
│                                             │
│  ┌──────────┐  ┌──────────┐  ┌───────────┐ │
│  │server.js │  │BattleState│  │cards.json │ │
│  │WS 服务入口│  │战斗逻辑   │  │卡牌配置   │ │
│  └──────────┘  └──────────┘  └───────────┘ │
│         60TPS 游戏循环 → 广播 GameState      │
└─────────────────────────────────────────────┘
```

### 技术栈总览

| 层级 | 技术 | 版本/说明 |
|------|------|----------|
| 操作系统 | HarmonyOS NEXT | ArkTS 严格类型系统 |
| UI 渲染 | Canvas 2D API | 自绘战斗场景（无声明式 UI） |
| 实时通信 | `@ohos.net.webSocket` | 客户端原生 WebSocket |
| 服务端运行时 | Node.js | 16+ |
| 服务端通信 | `ws` 库 | WebSocket Server |
| 包管理 (客户端) | ohpm | HarmonyOS 包管理器 |
| 包管理 (服务端) | npm | Node.js 包管理器 |

---

## 快速开始

### 环境要求

| 环境 | 要求 |
|------|------|
| **操作系统** | Windows 10+ / macOS |
| **IDE** | [DevEco Studio 5.0+](https://developer.harmonyos.com/cn/develop/deveco-studio/) |
| **Node.js** | 16.0+（仅联机服务端需要） |
| **设备/模拟器** | HarmonyOS 设备或 DevEco Studio 内置模拟器 |

### 安装步骤

#### 1. 克隆项目

```bash
git clone https://github.com/larylyy/-.git CardRush
cd CardRush
```

#### 2. 启动联机服务端（可选，仅联机模式需要）

```bash
cd Server_tmp
npm install
node server.js
```

成功启动后会看到：
```
国风皇室战争服务端已启动，端口: 8080
卡牌配置加载成功，共加载 20 张卡牌
```

#### 3. 启动客户端

1. 使用 **DevEco Studio** 打开项目根目录
2. 等待 IDE 自动同步依赖（或手动执行 `ohpm install`）
3. 连接 HarmonyOS 设备 或 启动模拟器
4. 点击工具栏的 **▶ 运行** 按钮，选择 `entry` 模块

#### 4. 开始游戏

- **单机模式**：首页点击「单机对战」即可开始
- **联机模式**：
  1. 玩家 A 创建房间 → 获得房间号（4 位数字）
  2. 玩家 B 输入房间号加入
  3. 双方准备就绪后自动开始对战

---

## 项目结构

```
CardRush/
├── entry/src/main/ets/
│   ├── model/                          # 数据模型层
│   │   ├── Unit.ets                     #   单位基类（移动/攻击/冲锋/死亡/减速）
│   │   ├── AttackStyle.ets              #   攻击配置（近战/远程/弹道速度/命中效果）
│   │   ├── Effect.ets                   #   战斗特效类
│   │   └── CardData.ets                 #   卡牌数据接口定义
│   │
│   ├── pages/                           # 页面路由层
│   │   ├── Index.ets                    #   应用首页（单机/联机入口）
│   │   ├── SingleGame.ets               #   单机对战页面
│   │   ├── OnlineGame.ets               #   联机大厅（创建/加入房间）
│   │   ├── OnlineBattle.ets             #   联机对战正式页面
│   │   └── OnlineBattleTest.ets         #   联机测试页面（Mock 数据，无需连接）
│   │
│   ├── view/                            # 可复用 UI 组件
│   │   ├── BattleCanvas.ets             #   单机战斗画布（完整渲染逻辑）
│   │   ├── CardHand.ets                 #   单机手牌组件（卡牌选择/费用/冷却）
│   │   ├── OnlineBattleCanvas.ets       #   联机战斗画布（弹幕/特效/远程渲染）
│   │   └── OnlineCardHand.ets           #   联机手牌组件（支持 Mock/在线双模式）
│   │
│   └── utils/                           # 工具与基础设施
│       ├── WebSocketClient.ets          #   WebSocket 客户端（单例）
│       │                                #   - 自动重连（指数退避）
│       │                                #   - 消息序号去重
│       │                                #   - CardCooldownMap 类型封装
│       │                                #   - GameState 解析与分发
│       ├── CardLoader.ets               #   卡牌资源加载器（从 cards.json 加载）
│       └── GameTimer.ets                #   高精度游戏定时器（requestAnimationFrame）
│
├── Server_tmp/                          # 联机服务端（独立 Node.js 项目）
│   ├── server.js                        #   WebSocket 服务入口
│   │                                    #   - 房间管理（创建/加入/销毁）
│   │                                    #   - 消息路由（createRoom/joinRoom/playCard）
│   │                                    #   - 60TPS 游戏循环 & 广播
│   │                                    #   - 全局消息序号（seq）
│   │                                    #   - 断线处理 & 判定胜负
│   ├── cards.json                       #   20 张卡牌配置数据
│   ├── package.json                     #   Node.js 依赖声明
│   └── model/
│       ├── BattleState.js               #   核心战斗引擎
│       │                                #   - 单位生成/移动/攻击/死亡
│       │                                #   - 弹幕发射/移动/命中/AOE
│       │                                #   - 防御塔攻击
│       │                                #   - 法术施放 & 特效记录
│       │                                #   - 冷却序列化（键值对数组格式）
│       │                                #   - per-player 状态序列化
│       ├── Unit.js                      #   服务端单位类
│       └── CardData.js                  #   服务端卡牌数据加载器
│
├── entry/src/main/resources/
│   └── rawfile/cards.json               #   客户端卡牌资源配置（与服务器共享）
│
├── README.md                            # 项目文档
├── oh-package.json5                     # HarmonyOS 项目配置
└── build-profile.json5                  # 构建配置
```

---

## API 接口文档

### WebSocket 消息协议

所有消息格式为 JSON，统一结构：

```typescript
{
  type: string,        // 消息类型标识
  data: string,        // JSON 字符串化的 payload
  seq?: number         // 服务端全局递增消息序号
}
```

#### 客户端 → 服务端（请求）

| 消息类型 (`type`) | `data` 结构 | 说明 |
|-------------------|------------|------|
| `createRoom` | 无 | 创建新房间 |
| `joinRoom` | `{ roomId: string }` | 加入已有房间 |
| `playCard` | `{ cardId: string, x: number, y: number }` | 在指定坐标出牌 |

**示例 — 创建房间：**
```json
{ "type": "createRoom" }
```

**示例 — 出牌：**
```json
{
  "type": "playCard",
  "data": "{\"cardId\":\"archer\",\"x\":4.0,\"y\":14.0}"
}
```

#### 服务端 → 客户端（响应）

| 消息类型 (`type`) | `data` 结构 | 说明 |
|-------------------|------------|------|
| `serverInfo` | `{ serverName, version, cardCount, roomCount, gameConfig }` | 连接成功后的服务端信息 |
| `roomCreated` | `{ roomId, playerTeam, playerName }` | 房间创建成功 |
| `roomJoined` | `{ roomId, playerTeam, playerName }` | 成功加入房间 |
| `roomReady` | `{ roomId, playerTeam, playerName }` | 双方就绪，对局即将开始 |
| `roomError` | `{ reason }` | 房间操作错误 |
| `roomNotFound` | `{ roomId, reason }` | 房间不存在 |
| `roomFull` | `{ roomId, reason }` | 房间已满 |
| `playCardFailed` | `{ cardId, reason }` | 出牌失败反馈 |
| `gameState` | [GameState 对象](#gamestate-数据结构) | 游戏状态同步（60 TPS） |

### GameState 数据结构

服务端每帧（~16.67ms）向双方玩家广播各自的视角状态：

```typescript
interface GameState {
  battleTime: number;          // 已战斗时间（秒）
  gameOver: boolean;           // 是否结束
  winner: string | null;       // 胜利方 ('player' | 'enemy' | null)
  playerElixir: number;        // 己方当前圣水
  enemyElixir: number;         // 敌方当前圣水（估算值）
  playerHand: string[];        // 己方手牌 cardId 列表
  cardCooldowns: string[][];   // 冷却时间键值对 [[cardId, remainingMs], ...]
  units: UnitState[];          // 场上所有单位
  traps: TrapState[];          // 场上所有陷阱
  towers: TowerState[];        // 所有防御塔（含国王塔）
  effects: EffectState[];      // 当前活跃的视觉特效
  projectiles: ProjectileState[]; // 飞行中的弹幕
}

interface UnitState {
  id: string;
  cardId: string;     // 对应 cards.json 中的 id
  x: number; y: number;  // 棋盘坐标（格）
  health: number;
  maxHealth: number;
  team: 'player' | 'enemy';
  isDead: boolean;
  isFlying: boolean;
  slowedUntil: number;  // 减速效果截止时间戳
}

interface EffectState {
  id: string;
  type: 'projectile' | 'attack_flash' | 'spell_explosion' | ...;
  x: number; y: number;
  radius: number;
  startTime: number;   // 特效起始时间戳
  duration: number;    // 持续时间（ms）
  cardId: string;      // 关联卡牌 ID（用于获取颜色）
}

interface ProjectileState {
  id: string;
  x: number; y: number;
  targetX: number; targetY: number;
  type: 'arrow' | 'bolt' | 'bomb';
  color: string;
  team: string;
}
```

> **注意：** `cardCooldowns` 使用键值对数组而非普通对象，这是为了兼容 ArkTS 不支持索引签名的限制。客户端通过 `CardCooldownMap.fromPairs()` 解析。

---

## 卡牌图鉴

共 **20 张**卡牌，按费用排序：

| 图标 | 名称 | 费用 | 类型 | 血量 | 伤害 | 攻击方式 | 特殊能力 |
|:----:|------|:----:|------|:----:|:----:|---------|---------|
| 骷 | 骷髅 | 1 | 近战 | 80 | 50 | 近战劈砍 | 低费人海 |
| 弓 | 弓箭手 | 3 | 远程 | 300 | 90 | 箭矢弹幕 | 对空对地 |
| 精 | 精灵射手 | 3 | 远程 | 260 | 105 | 箭矢弹幕 | 快攻速 |
| 冰 | 冰法师 | 3 | 远程 | 520 | 95 | 寒冰弹 | 减速敌人 |
| 炸 | 骷髅炸弹 | 3 | 远程 | 250 | 180 | 炸弹弹幕 | AOE + 自毁 |
| 主 | 公主 | 3 | 远程 | 240 | 140 | 箭矢弹幕 | 超远射程 |
| 恶 | 小恶魔 | 3 | 远程(飞) | 200 | 80 | 魔法弹 | 飞行单位 |
| 武 | 女武神 | 4 | 近战(AOE) | 1200 | 180 | 旋风斩 | 范围伤害 |
| 小 | 迷你皮卡 | 4 | 近战 | 700 | 350 | 劈砍 | 高单体伤害 |
| 猪 | 野猪骑士 | 4 | 冲锋近战 | 900 | 160 | 冲锋撞 | 建筑专注+击退 |
| 枪 | 女枪手 | 4 | 远程 | 500 | 130 | 箭矢弹幕 | 超远射程 |
| 龙 | 龙宝宝 | 4 | 远程(飞) | 600 | 100 | 火球 | AOE + 飞行 |
| 蛮 | 野蛮人 | 5 | 近战 | 620 | 125 | 劈砍 | 人海战术 |
| 法 | 法师 | 5 | 远程(AOE) | 450 | 200 | 火球 | AOE + 灼烧 |
| 巫 | 巫婆 | 5 | 远程(AOE) | 560 | 115 | 暗影弹 | AOE + 眩晕 |
| 王 | 王子 | 5 | 冲锋近战 | 1000 | 300 | 冲锋刺 | 双倍冲锋伤害+眩晕 |
| 巨 | 巨人 | 5 | 建筑专注 | 2200 | 150 | 拳击 | 只打建筑 |
| 骨 | 巨型骷髅 | 6 | 近战(AOE) | 1800 | 170 | 重劈 | 死亡爆炸 |
| 皇 | 皇家巨人 | 6 | 建筑专注 | 2400 | 190 | 重拳 | 只打建筑 |
| 大 | 大皮卡 | 7 | 近战 | 2600 | 520 | 重劈 | 最高单体伤害 |

### 攻击类型说明

| 攻击类型 | 行为描述 | 弹幕 |
|---------|---------|------|
| `melee_slash` | 标准近战攻击，接触目标直接造成伤害 | 无 |
| `melee_aoe` | 近战范围攻击（圆形区域） | 无 |
| `melee_charge` | 冲锋攻击，首次攻击双倍伤害+控制效果 | 无 |
| `building_focus` | 建筑专注型，只攻击防御塔 | 无 |
| `ranged_arrow` | 发射箭矢弹幕，飞行至目标后造成伤害 | 有 |
| `ranged_magic` | 发射魔法弹弹幕，可能附带元素效果 | 有 |
| `ranged_bomb` | 发射炸弹弹幕，到达后 AOE 爆炸+自身毁灭 | 有 |

---

## 核心实现细节

### 1. ArkTS 兼容性方案

ArkTS 是 HarmonyOS 的严格超集 TypeScript 方言，以下特性**不被支持**：

| 受限特性 | 问题 | 解决方案 |
|---------|------|---------|
| 索引签名 `{[k:string]:T}` | `arkts-no-indexed-signatures` | `CardCooldownMap` 类封装 `Map<string,number>` |
| 索引访问 `obj[key]` | `arkts-no-props-by-index` | `.get()` / `.has()` / `.set()` 方法调用 |
| 对象字面量作为类型 | `arkts-no-obj-literals-as-types` | 提前声明 `interface` / `class` |
| 未类型化对象字面量 | `arkts-no-untyped-obj-literals` | 所有对象对应显式声明的类/接口 |

**`CardCooldownMap` 实现：**
```typescript
export class CardCooldownMap {
  private data: Map<string, number> = new Map();
  get(key: string): number | undefined { return this.data.get(key); }
  set(key: string, value: number): void { this.data.set(key, value); }
  has(key: string): boolean { return this.data.has(key); }
  clear(): void { this.data.clear(); }
  forEach(cb: (value: number, key: string) => void): void { this.data.forEach(cb); }
  get size(): number { return this.data.size; }

  static fromPairs(pairs: string[][]): CardCooldownMap {
    const map = new CardCooldownMap();
    for (const pair of pairs) {
      if (pair.length >= 2 && typeof pair[0] === 'string') {
        const val = Number(pair[1]);
        if (!isNaN(val)) map.set(pair[0], val);
      }
    }
    return map;
  }
}
```

**序列化格式对比：**

```
// ❌ ArkTS 不支持（索引签名对象）
{ "archer": 3500, "wizard": 1200 }

// ✅ ArkTS 兼容（键值对数组）
[["archer", 3500], ["wizard", 1200]]
```

### 2. 攻击弹幕系统

```
fireProjectile(attacker, target, damage, projType)
 │
 ├─ 1. 创建 Projectile 对象
 │     { id, x, y, targetX, targetY, speed, damage, team, color, type, arrived }
 │     → push 到 this.projectiles[]
 │
 ├─ 2. 创建发射特效
 │     { type:'projectile', x, y, startTime, duration:150ms, cardId }
 │     → push 到 this.effects[]
 │
 └─ 3. updateProjectiles(deltaTime) 每帧执行：
      │
      ├─ 弹幕未到达：
      │   dx = targetX - x, dy = targetY - y
      │   dist = sqrt(dx² + dy²)
      │   move = speed * deltaTime / 1000
      │   x += (dx/dist) * move
      │   y += (dy/dist) * move
      │
      └─ 弹幕到达（dist < 0.2 格）：
          ├─ 标记 arrived, 从 projectiles 移除
          ├─ 找最近敌方单位/防御塔 → takeDamage(damage)
          ├─ 创建命中闪光特效 (duration: 200ms)
          └─ 如果是 bomb 类型：
              ├─ 对范围内所有敌方单位造成 50% AOE 伤害
              └─ 创建爆炸特效 (radius: 1.0, duration: 400ms)
```

### 3. 断线重连机制

```
WebSocket 连接断开
        │
        ▼
  ┌─ 重连尝试 #1 (延迟 1s)
  │   └─ 失败 →
  ├─ 重连尝试 #2 (延迟 2s)
  │   └─ 失败 →
  ├─ 重连尝试 #3 (延迟 4s)
  │   └─ 失败 →
  ├─ ...
  ├─ 重连尝试 #9 (延迟 16s)
  │   └─ 失败 →
  └─ 重连尝试 #10 (延迟 30s) ← 最大延迟上限
      └─ 失败 → 放弃重连，通知用户
      └─ 成功 → 恢复 gameState，继续游戏
```

**消息去重：**
```
收到消息 → 检查 msg.seq
  ├─ seq <= lastProcessedSeq → 丢弃（旧消息/重复消息）
  └─ seq >  lastProcessedSeq → 处理并更新 lastProcessedSeq = seq
```

### 4. 服务端权威架构

```
客户端操作（点击出牌）
    │
    ▼
发送 playCard 消息到服务端
    │
    ▼
服务端 BattleState.playCard() 验证
    ├─ 圣水足够？
    ├─ 手牌中存在？
    ├─ 位置合法（己方半场）？
    ├─ 冷却完毕？
    └─ 全部通过 → 生成单位 → 扣除圣水 → 设置冷却
    │
    ▼
下一帧 60TPS 广播 gameState 给双方
    │
    ▼
客户端接收 → 更新 UI（只读渲染，不做任何逻辑判断）
```

---

## 贡献指南

欢迎提交 Issue 和 Pull Request！

### 开发规范

1. **代码风格**：遵循 ArkTS 官方编码规范
2. **命名约定**：
   - 文件名：`PascalCase`（如 `WebSocketClient.ets`）
   - 类名：`PascalCase`（如 `CardCooldownMap`）
   - 方法/变量：`camelCase`（如 `lastProcessedSeq`）
   - 常量：`UPPER_SNAKE_CASE`（如 `GAME_TICK_RATE`）
3. **提交信息**：使用中文简短描述（如 `feat: 添加xxx功能`, `fix: 修复xxx问题`）
4. **不修改单机代码**：联机模式基于单机改造，单机版代码保持稳定

### Pull Request 流程

1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/amazing-feature`)
3. 提交更改 (`git commit -m 'feat: amazing feature'`)
4. 推送到分支 (`git push origin feature/amazing-feature`)
5. 提交 Pull Request

---

## 问题反馈

如果你在使用过程中遇到 Bug 或有功能建议，请通过以下方式反馈：

- **GitHub Issues**：[提交 Issue](https://github.com/larylyy/-/issues)
- 请尽量提供以下信息以便快速定位问题：
  - 操作系统及版本
  - DevEco Studio 版本
  - 复现步骤
  - 错误日志/截图

---

## License

本项目采用 [MIT License](LICENSE) 开源。
