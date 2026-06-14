import webSocket from '@ohos.net.webSocket';

// 卡牌冷却时间映射（ArkTS 不支持索引签名，使用 Map 替代）
export class CardCooldownMap {
  private data: Map<string, number> = new Map<string, number>();

  get(key: string): number | undefined {
    return this.data.get(key);
  }

  set(key: string, value: number): void {
    this.data.set(key, value);
  }

  has(key: string): boolean {
    return this.data.has(key);
  }

  clear(): void {
    this.data.clear();
  }

  forEach(callback: (value: number, key: string) => void): void {
    this.data.forEach(callback);
  }

  get size(): number {
    return this.data.size;
  }

  /** 从 JSON 解析后的键值对数组构建 CardCooldownMap */
  static fromPairs(pairs: string[][]): CardCooldownMap {
    const map = new CardCooldownMap();
    for (const pair of pairs) {
      if (pair.length >= 2 && typeof pair[0] === 'string') {
        const val = Number(pair[1]);
        if (!isNaN(val)) {
          map.set(pair[0], val);
        }
      }
    }
    return map;
  }
}

// 显式数据接口
export interface UnitState {
  id: string;
  cardId: string;
  x: number;
  y: number;
  health: number;
  maxHealth: number;
  team: string;
  isDead: boolean;
  isFlying: boolean;
  isHero?: boolean;
  chargeBonus?: number;
  chargeTicks?: number;
  slowedUntil: number;
}
export interface TrapState {
  id: string;
  cardId: string;
  x: number;
  y: number;
  radius: number;
  team: string;
  triggered: boolean;
}
export interface TowerState {
  id: string;
  x: number;
  y: number;
  health: number;
  maxHealth: number;
  team: string;
  type: string;
  isDead: boolean;
}
export interface EffectState {
  id: string;
  type: string;
  x: number;
  y: number;
  radius: number;
  startTime: number;
  duration: number;
  cardId: string;
}
export interface ProjectileState {
  id: string;
  x: number;
  y: number;
  targetX: number;
  targetY: number;
  type: string;
  color: string;
  team: string;
}
export interface GameState {
  battleTime: number;
  gameOver: boolean;
  winner: 'player' | 'enemy' | null;
  playerElixir: number;
  enemyElixir: number;
  playerHand: string[];
  cardCooldowns: CardCooldownMap | string[][];
  units: UnitState[];
  traps: TrapState[];
  towers: TowerState[];
  effects?: EffectState[];
  projectiles?: ProjectileState[];
  reason?: string;
}

// 消息接口
interface CardPayload { cardId: string; x: number; y: number; }
interface MatchRequest { type: string; }
interface PlayCardRequest { type: string; data: CardPayload; }
export interface MatchFoundData { roomId: string; playerTeam: 'player' | 'enemy'; playerName?: string; }
export interface PlayCardFailedData { cardId: string; reason?: string; }
export interface RoomErrorData { reason: string; roomId?: string; }
export interface RoomCreatedData { roomId: string; playerTeam: 'player' | 'enemy'; playerName?: string; }
export interface RoomStatusData {
  roomId: string;
  playerTeam: 'player' | 'enemy';
  status: 'roomCreated' | 'roomJoined' | 'roomReady';
  playerName?: string;
}
export interface ServerInfoData {
  serverName?: string;
  version?: string;
  cardCount?: number;
  roomCount?: number;
  playerCount?: number;
  gameConfig?: object;
}
interface MatchFoundRawData {
  roomId?: string;
  playerTeam?: string;
  playerName?: string;
}
interface PlayCardFailedRawData {
  cardId?: string;
  reason?: string;
}
interface RawServerMessage {
  type?: string;
  data?: string;
  seq?: number; // 服务端消息序号，用于去重和乱序检测
}
interface RoomStatusRawData {
  roomId?: string;
  playerTeam?: string;
  playerName?: string;
}
interface JoinRoomData {
  roomId: string;
}
interface JoinRoomRequest {
  type: string;
  data: JoinRoomData;
}
interface RoomErrorRawData {
  reason?: string;
  roomId?: string;
}
interface ServerInfoRawData {
  serverName?: string;
  version?: string;
  cardCount?: number;
  roomCount?: number;
  playerCount?: number;
  gameConfig?: object;
}
type RoomStatusListener = (data: RoomStatusData | null) => void;
type RoomErrorListener = (data: RoomErrorData | null) => void;
type ServerInfoListener = (data: ServerInfoData | null) => void;

type GameStateListener = (data: GameState | null) => void;
type WaitingListener = () => void;
type MatchFoundListener = (data: MatchFoundData | null) => void;
type PlayCardFailedListener = (data: PlayCardFailedData | null) => void;
type CloseListener = () => void;

type WebSocketOpenCallback = () => void;
type WebSocketMessageData = string | ArrayBuffer;
type WebSocketMessageCallback = (err: Error | undefined, data: WebSocketMessageData) => void;
type WebSocketErrorCallback = (err: Error | undefined) => void;
type WebSocketCloseCallback = () => void;

export class WebSocketClient {
  private static instance: WebSocketClient;
  private ws = webSocket.createWebSocket();
  private isConnected: boolean = false;
  private gameState: GameState | null = null;
  private matchInfo: MatchFoundData | null = null;
  private roomStatus: RoomStatusData | null = null;
  private gameStateListeners: Array<GameStateListener> = [];
  private waitingListeners: Array<WaitingListener> = [];
  private matchFoundListeners: Array<MatchFoundListener> = [];
  private playCardFailedListeners: Array<PlayCardFailedListener> = [];
  private roomStatusListeners: Array<RoomStatusListener> = [];
  private roomErrorListeners: Array<RoomErrorListener> = [];
  private serverInfoListeners: Array<ServerInfoListener> = [];
  private closeListeners: Array<CloseListener> = [];
  private connectResolver: (() => void) | null = null;
  private connectRejecter: ((reason?: Error) => void) | null = null;
  private lastProcessedSeq: number = -1; // 消息序号：丢弃 <= 此值的消息，防止乱序/重复
  private intentionalClose: boolean = false; // 是否为主动断开（不触发自动重连）
  private reconnectTimer: number | null = null; // 重连定时器
  private reconnectAttempts: number = 0; // 当前重连次数
  private readonly maxReconnectAttempts: number = 10; // 最大重连次数
  private readonly baseReconnectDelayMs: number = 1000; // 基础重连延迟(ms)
  private readonly maxReconnectDelayMs: number = 30000; // 最大重连延迟(ms)
  private reconnectUrl: string = ''; // 记住上次连接地址用于重连
  private onReconnectingListener: ((attempt: number, maxAttempts: number) => void) | null = null;
  private onReconnectSuccessListener: (() => void) | null = null;
  private onReconnectFailedListener: (() => void) | null = null;
  private readonly socketOpenHandler: WebSocketOpenCallback = (): void => {
    this.isConnected = true;
    this.lastProcessedSeq = -1; // 新连接重置序号
    if (this.connectResolver) {
      this.connectResolver();
      this.connectResolver = null;
      this.connectRejecter = null;
    }
  };
  private readonly socketMessageHandler: WebSocketMessageCallback = (err: Error | undefined, data: WebSocketMessageData): void => {
    if (err) {
      console.error('WebSocket 消息错误:', JSON.stringify(err));
      return;
    }
    this.handleRawMessage(data);
  };
  private readonly socketErrorHandler: WebSocketErrorCallback = (err: Error | undefined): void => {
    this.isConnected = false;
    if (this.connectRejecter) {
      this.connectRejecter(new Error('连接失败'));
      this.connectResolver = null;
      this.connectRejecter = null;
    }
    if (err) {
      console.error('WebSocket 错误:', JSON.stringify(err));
    }
  };
  private readonly socketCloseHandler: WebSocketCloseCallback = (): void => {
    this.isConnected = false;
    this.gameState = null;
    this.roomStatus = null;

    // 主动断开不触发自动重连
    if (this.intentionalClose) {
      this.intentionalClose = false;
      this.emitClose();
      return;
    }

    // 异常断开：启动自动重连（指数退避）
    console.info('WebSocket 异常断开，尝试自动重连...');
    this.emitClose();
    this.scheduleReconnect();
  };

  private constructor() {}

  static getInstance(): WebSocketClient {
    if (!WebSocketClient.instance) {
      WebSocketClient.instance = new WebSocketClient();
    }
    return WebSocketClient.instance;
  }

  connect(url: string): Promise<void> {
    return new Promise((resolve, reject) => {
      if (this.isConnected) {
        resolve();
        return;
      }

      this.reconnectUrl = url; // 保存地址用于断线重连
      this.intentionalClose = false;
      this.reconnectAttempts = 0;

      this.ws = webSocket.createWebSocket();
      this.connectResolver = (): void => {
        resolve();
      };
      this.connectRejecter = (reason?: Error): void => {
        reject(reason);
      };

      try {
        this.bindSocketEvents();
        this.ws.connect(url);
      } catch (e) {
        reject(new Error('连接失败'));
      }
    });
  }

  disconnect(): void {
    this.intentionalClose = true; // 标记主动断开，不触发自动重连
    this.stopReconnectTimer();
    try { this.ws.close(); } catch {}
    this.isConnected = false;
    this.gameState = null;
    this.matchInfo = null;
    this.roomStatus = null;
    this.connectResolver = null;
    this.connectRejecter = null;
    this.gameStateListeners = [];
    this.waitingListeners = [];
    this.matchFoundListeners = [];
    this.playCardFailedListeners = [];
    this.roomStatusListeners = [];
    this.roomErrorListeners = [];
    this.serverInfoListeners = [];
    this.closeListeners = [];
  }

  private bindSocketEvents(): void {
    if (!this.ws) {
      return;
    }

    try {
      this.ws.on('open', (): void => {
        this.socketOpenHandler();
      });
    } catch (error) {
      console.error('WebSocket open 监听失败:', JSON.stringify(error));
    }

    try {
      this.ws.on('message', (err: Error | undefined, data: WebSocketMessageData): void => {
        this.socketMessageHandler(err, data);
      });
    } catch (error) {
      console.error('WebSocket message 监听失败:', JSON.stringify(error));
    }

    try {
      this.ws.on('error', (err: Error | undefined): void => {
        this.socketErrorHandler(err);
      });
    } catch (error) {
      console.error('WebSocket error 监听失败:', JSON.stringify(error));
    }

    try {
      this.ws.on('close', (): void => {
        this.socketCloseHandler();
      });
    } catch (error) {
      console.error('WebSocket close 监听失败:', JSON.stringify(error));
    }
  }

  private handleRawMessage(data: WebSocketMessageData): void {
    let messageText = '';
    if (typeof data === 'string') {
      messageText = data;
    } else {
      try {
        const bytes = new Uint8Array(data);
        for (let index = 0; index < bytes.length; index++) {
          messageText += String.fromCharCode(bytes[index]);
        }
      } catch (error) {
        messageText = '';
      }
    }

    if (!messageText) {
      return;
    }

    try {
      const parsed: RawServerMessage = JSON.parse(messageText) as RawServerMessage;
      this.handleMessage(parsed);
    } catch (error) {
      console.error('解析服务端消息失败:', JSON.stringify(error));
    }
  }

  private handleMessage(msg: RawServerMessage | null): void {
    if (!msg || typeof msg !== 'object') {
      return;
    }

    // 序号去重：丢弃已处理过或更旧的消息，防止乱序/重复导致的同步问题
    if (typeof msg.seq === 'number' && msg.seq <= this.lastProcessedSeq) {
      return;
    }
    if (typeof msg.seq === 'number') {
      this.lastProcessedSeq = msg.seq;
    }

    const messageType = msg.type;

    if (typeof messageType !== 'string') {
      return;
    }

    switch (messageType) {
      case 'waitingForOpponent':
        this.emitWaitingForOpponent();
        break;
      case 'roomCreated':
      case 'roomJoined':
      case 'roomReady':
        this.roomStatus = this.toRoomStatusData(messageType, msg.data === undefined ? null : msg.data);
        this.emitRoomStatus(this.roomStatus);
        break;
      case 'roomError':
      case 'roomNotFound':
      case 'roomFull':
        this.emitRoomError(this.toRoomErrorData(msg.data === undefined ? null : msg.data));
        break;
      case 'matchFound':
        this.matchInfo = this.toMatchFoundData(msg.data === undefined ? null : msg.data);
        this.emitMatchFound(this.matchInfo);
        break;
      case 'serverInfo':
        this.emitServerInfo(this.toServerInfoData(msg.data === undefined ? null : msg.data));
        break;
      case 'gameState':
        this.gameState = this.toGameState(msg.data === undefined ? null : msg.data);
        this.emitGameState(this.gameState);
        break;
      case 'playCardFailed':
        this.emitPlayCardFailed(this.toPlayCardFailedData(msg.data === undefined ? null : msg.data));
        break;
      default:
        break;
    }
  }

  startMatchmaking(): void {
    if (!this.isConnected || !this.ws) return;
    const request: MatchRequest = { type: 'matchmaking' };
    try { this.ws.send(JSON.stringify(request)); } catch {}
  }

  createRoom(): void {
    if (!this.isConnected || !this.ws) return;
    const request: MatchRequest = { type: 'createRoom' };
    try { this.ws.send(JSON.stringify(request)); } catch {}
  }

  joinRoom(roomId: string): void {
    if (!this.isConnected || !this.ws) return;
    const request: JoinRoomRequest = {
      type: 'joinRoom',
      data: { roomId }
    };
    try {
      this.ws.send(JSON.stringify(request));
    } catch {}
  }

  playCard(cardId: string, x: number, y: number): void {
    if (!this.isConnected || !this.ws) return;
    const payload: CardPayload = { cardId, x, y };
    const request: PlayCardRequest = { type: 'playCard', data: payload };
    try { this.ws.send(JSON.stringify(request)); } catch {}
  }

  getGameState(): GameState | null { return this.gameState; }

  getMatchInfo(): MatchFoundData | null { return this.matchInfo; }

  getRoomStatus(): RoomStatusData | null { return this.roomStatus; }

  onGameState(callback: GameStateListener): void {
    this.gameStateListeners.push(callback);
  }

  offGameState(callback: GameStateListener): void {
    const index = this.gameStateListeners.indexOf(callback);
    if (index !== -1) this.gameStateListeners.splice(index, 1);
  }

  onWaitingForOpponent(callback: WaitingListener): void {
    this.waitingListeners.push(callback);
  }

  offWaitingForOpponent(callback: WaitingListener): void {
    const index = this.waitingListeners.indexOf(callback);
    if (index !== -1) this.waitingListeners.splice(index, 1);
  }

  onMatchFound(callback: MatchFoundListener): void {
    this.matchFoundListeners.push(callback);
  }

  offMatchFound(callback: MatchFoundListener): void {
    const index = this.matchFoundListeners.indexOf(callback);
    if (index !== -1) this.matchFoundListeners.splice(index, 1);
  }

  onPlayCardFailed(callback: PlayCardFailedListener): void {
    this.playCardFailedListeners.push(callback);
  }

  offPlayCardFailed(callback: PlayCardFailedListener): void {
    const index = this.playCardFailedListeners.indexOf(callback);
    if (index !== -1) this.playCardFailedListeners.splice(index, 1);
  }

  onRoomStatus(callback: RoomStatusListener): void {
    this.roomStatusListeners.push(callback);
  }

  offRoomStatus(callback: RoomStatusListener): void {
    const index = this.roomStatusListeners.indexOf(callback);
    if (index !== -1) this.roomStatusListeners.splice(index, 1);
  }

  onRoomError(callback: RoomErrorListener): void {
    this.roomErrorListeners.push(callback);
  }

  offRoomError(callback: RoomErrorListener): void {
    const index = this.roomErrorListeners.indexOf(callback);
    if (index !== -1) this.roomErrorListeners.splice(index, 1);
  }

  onServerInfo(callback: ServerInfoListener): void {
    this.serverInfoListeners.push(callback);
  }

  offServerInfo(callback: ServerInfoListener): void {
    const index = this.serverInfoListeners.indexOf(callback);
    if (index !== -1) this.serverInfoListeners.splice(index, 1);
  }

  onClose(callback: CloseListener): void {
    this.closeListeners.push(callback);
  }

  offClose(callback: CloseListener): void {
    const index = this.closeListeners.indexOf(callback);
    if (index !== -1) this.closeListeners.splice(index, 1);
  }

  private emitGameState(data: GameState | null): void {
    for (let index = 0; index < this.gameStateListeners.length; index++) {
      this.gameStateListeners[index](data);
    }
  }

  private emitWaitingForOpponent(): void {
    for (let index = 0; index < this.waitingListeners.length; index++) {
      this.waitingListeners[index]();
    }
  }

  private emitMatchFound(data: MatchFoundData | null): void {
    for (let index = 0; index < this.matchFoundListeners.length; index++) {
      this.matchFoundListeners[index](data);
    }
  }

  private emitPlayCardFailed(data: PlayCardFailedData | null): void {
    for (let index = 0; index < this.playCardFailedListeners.length; index++) {
      this.playCardFailedListeners[index](data);
    }
  }

  private emitRoomStatus(data: RoomStatusData | null): void {
    for (let index = 0; index < this.roomStatusListeners.length; index++) {
      this.roomStatusListeners[index](data);
    }
  }

  private emitRoomError(data: RoomErrorData | null): void {
    for (let index = 0; index < this.roomErrorListeners.length; index++) {
      this.roomErrorListeners[index](data);
    }
  }

  private emitServerInfo(data: ServerInfoData | null): void {
    for (let index = 0; index < this.serverInfoListeners.length; index++) {
      this.serverInfoListeners[index](data);
    }
  }

  private emitClose(): void {
    for (let index = 0; index < this.closeListeners.length; index++) {
      this.closeListeners[index]();
    }
  }

  // ====== 自动重连机制 ======

  private scheduleReconnect(): void {
    if (this.reconnectAttempts >= this.maxReconnectAttempts) {
      console.warn(`自动重连失败：已达最大重试次数 (${this.maxReconnectAttempts})`);
      this.onReconnectFailedListener?.();
      return;
    }

    this.reconnectAttempts++;
    // 指数退避延迟：1s → 2s → 4s → ... → 最大30s
    const delay = Math.min(
      this.baseReconnectDelayMs * Math.pow(2, this.reconnectAttempts - 1),
      this.maxReconnectDelayMs
    );

    console.info(`自动重连第 ${this.reconnectAttempts}/${this.maxReconnectAttempts} 次，${delay / 1000}s 后执行...`);
    this.onReconnectingListener?.(this.reconnectAttempts, this.maxReconnectAttempts);

    this.reconnectTimer = setTimeout(() => {
      this.doReconnect();
    }, delay);
  }

  private doReconnect(): void {
    if (this.intentionalClose || !this.reconnectUrl) {
      return;
    }
    console.info(`正在执行自动重连 -> ${this.reconnectUrl}`);
    this.connect(this.reconnectUrl)
      .then(() => {
        console.info('自动重连成功！');
        this.reconnectAttempts = 0;
        this.onReconnectSuccessListener?.();
      })
      .catch((error: Error) => {
        console.error('自动重连失败，准备下次重试:', JSON.stringify(error));
        this.scheduleReconnect();
      });
  }

  private stopReconnectTimer(): void {
    if (this.reconnectTimer !== null) {
      clearTimeout(this.reconnectTimer);
      this.reconnectTimer = null;
    }
    this.reconnectAttempts = 0;
  }

  /** 注册重连中事件监听 */
  onReconnecting(callback: (attempt: number, maxAttempts: number) => void): void {
    this.onReconnectingListener = callback;
  }

  /** 注销重连中事件监听 */
  offReconnecting(callback: (attempt: number, maxAttempts: number) => void): void {
    if (this.onReconnectingListener === callback) {
      this.onReconnectingListener = null;
    }
  }

  /** 注册重连成功事件监听 */
  onReconnectSuccess(callback: () => void): void {
    this.onReconnectSuccessListener = callback;
  }

  /** 注销重连成功事件监听 */
  offReconnectSuccess(callback: () => void): void {
    if (this.onReconnectSuccessListener === callback) {
      this.onReconnectSuccessListener = null;
    }
  }

  /** 注册重连最终失败事件监听（达到最大重试次数） */
  onReconnectFailed(callback: () => void): void {
    this.onReconnectFailedListener = callback;
  }

  private toMatchFoundData(data: string | null): MatchFoundData | null {
    if (typeof data !== 'string') {
      return null;
    }
    let rawData: MatchFoundRawData;
    try {
      rawData = JSON.parse(data) as MatchFoundRawData;
    } catch (error) {
      return null;
    }
    if (typeof rawData.roomId !== 'string' || (rawData.playerTeam !== 'player' && rawData.playerTeam !== 'enemy')) {
      return null;
    }
    const result: MatchFoundData = {
      roomId: rawData.roomId,
      playerTeam: rawData.playerTeam as 'player' | 'enemy'
    };
    if (typeof rawData.playerName === 'string') {
      result.playerName = rawData.playerName;
    }
    return result;
  }

  private toPlayCardFailedData(data: string | null): PlayCardFailedData | null {
    if (typeof data !== 'string') {
      return null;
    }
    let rawData: PlayCardFailedRawData;
    try {
      rawData = JSON.parse(data) as PlayCardFailedRawData;
    } catch (error) {
      return null;
    }
    if (typeof rawData.cardId !== 'string') {
      return null;
    }
    const result: PlayCardFailedData = { cardId: rawData.cardId };
    if (typeof rawData.reason === 'string') {
      result.reason = rawData.reason;
    }
    return result;
  }

  private toRoomStatusData(status: string, data: string | null): RoomStatusData | null {
    if (typeof data !== 'string') {
      return null;
    }
    let rawData: RoomStatusRawData;
    try {
      rawData = JSON.parse(data) as RoomStatusRawData;
    } catch (error) {
      return null;
    }
    if (typeof rawData.roomId !== 'string' || (rawData.playerTeam !== 'player' && rawData.playerTeam !== 'enemy')) {
      return null;
    }
    const result: RoomStatusData = {
      roomId: rawData.roomId,
      playerTeam: rawData.playerTeam as 'player' | 'enemy',
      status: status as 'roomCreated' | 'roomJoined' | 'roomReady'
    };
    if (typeof rawData.playerName === 'string') {
      result.playerName = rawData.playerName;
    }
    return result;
  }

  private toRoomErrorData(data: string | null): RoomErrorData | null {
    if (typeof data !== 'string') {
      return null;
    }
    let payload: RoomErrorRawData;
    try {
      payload = JSON.parse(data) as RoomErrorRawData;
    } catch (error) {
      return null;
    }
    if (typeof payload.reason !== 'string') {
      return null;
    }
    const result: RoomErrorData = { reason: payload.reason };
    if (typeof payload.roomId === 'string') {
      result.roomId = payload.roomId;
    }
    return result;
  }

  private toGameState(data: string | null): GameState | null {
    if (typeof data !== 'string') {
      return null;
    }
    let payload: GameState;
    try {
      payload = JSON.parse(data) as GameState;
    } catch (error) {
      return null;
    }
    if (typeof payload.battleTime !== 'number') {
      return null;
    }

    // 将服务端的键值对数组 cardCooldowns 转换为 CardCooldownMap
    const cooldownMap = new CardCooldownMap();
    const rawCooldowns = payload.cardCooldowns;
    if (rawCooldowns instanceof CardCooldownMap) {
      // 已经是 CardCooldownMap（如 mock 数据）
      return payload;
    }
    // 服务端发来的是键值对数组 [[cardId, remainingMs], ...]
    if (Array.isArray(rawCooldowns)) {
      const pairs = rawCooldowns as string[][];
      const map = CardCooldownMap.fromPairs(pairs);
      payload.cardCooldowns = map;
    } else {
      payload.cardCooldowns = cooldownMap;
    }

    return payload;
  }

  private toServerInfoData(data: string | null): ServerInfoData | null {
    if (typeof data !== 'string') {
      return null;
    }
    let payload: ServerInfoRawData;
    try {
      payload = JSON.parse(data) as ServerInfoRawData;
    } catch (error) {
      return null;
    }
    const result: ServerInfoData = {};
    if (typeof payload.serverName === 'string') {
      result.serverName = payload.serverName;
    }
    if (typeof payload.version === 'string') {
      result.version = payload.version;
    }
    if (typeof payload.cardCount === 'number') {
      result.cardCount = payload.cardCount;
    }
    if (typeof payload.roomCount === 'number') {
      result.roomCount = payload.roomCount;
    }
    if (typeof payload.playerCount === 'number') {
      result.playerCount = payload.playerCount;
    }
    if (payload.gameConfig && typeof payload.gameConfig === 'object') {
      result.gameConfig = payload.gameConfig;
    }
    return result;
  }
}