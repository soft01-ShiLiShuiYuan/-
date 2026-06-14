const WebSocket = require('ws');
const { v4: uuidv4 } = require('uuid');
const { CardLoader } = require('./model/CardData');
const { BattleState } = require('./model/BattleState');

CardLoader.getInstance().loadCards();

const PORT = 8080;
const GAME_TICK_RATE = 60;
const TICK_INTERVAL = 1000 / GAME_TICK_RATE;

const wss = new WebSocket.Server({ port: PORT });
console.log(`国风皇室战争服务端已启动，端口: ${PORT}`);

const rooms = new Map();
const playerRoomIndex = new Map();

function generateRoomId() {
  let roomId = '';
  do {
    roomId = String(Math.floor(1000 + Math.random() * 9000));
  } while (rooms.has(roomId));
  return roomId;
}

function generatePlayerName() {
  return `玩家${Math.floor(1000 + Math.random() * 9000)}`;
}

function sendJson(ws, payload) {
  if (ws && ws.readyState === WebSocket.OPEN) {
    ws.send(JSON.stringify(payload));
  }
}

function sendStringData(ws, type, data) {
  sendJson(ws, {
    type,
    data: JSON.stringify(data)
  });
}

function getCardCount() {
  return CardLoader.getInstance().getAllCards().length;
}

function registerPlayer(roomId, playerId, role) {
  playerRoomIndex.set(playerId, { roomId, role });
}

function clearRoom(roomId) {
  const room = rooms.get(roomId);
  if (!room) return;

  if (room.player1Id) {
    playerRoomIndex.delete(room.player1Id);
  }
  if (room.player2Id) {
    playerRoomIndex.delete(room.player2Id);
  }

  rooms.delete(roomId);
}

function handleCreateRoom(ws, playerId) {
  const roomId = generateRoomId();
  const playerName = generatePlayerName();
  const room = {
    id: roomId,
    player1Id: playerId,
    player2Id: null,
    player1: { id: playerId, ws, playerName },
    player2: null,
    battle: null,
    createdAt: Date.now()
  };

  rooms.set(roomId, room);
  registerPlayer(roomId, playerId, 'player');

  sendStringData(ws, 'roomCreated', { roomId, playerTeam: 'player', playerName });
  console.log('房间已创建:', roomId, 'creator=', playerId, 'name=', playerName);
}

function handleJoinRoom(ws, playerId, data) {
  const roomId = data && typeof data.roomId === 'string' ? data.roomId.trim() : '';

  if (!roomId) {
    sendStringData(ws, 'roomError', { reason: '请输入有效的房间号' });
    return;
  }

  const room = rooms.get(roomId);
  if (!room) {
    sendStringData(ws, 'roomNotFound', { roomId, reason: '房间不存在' });
    return;
  }

  if (room.player2Id) {
    sendStringData(ws, 'roomFull', { roomId, reason: '房间已满' });
    return;
  }

  room.player2Id = playerId;
  room.player2 = { id: playerId, ws, playerName: generatePlayerName() };
  room.battle = new BattleState(roomId, room.player1Id, playerId);
  registerPlayer(roomId, playerId, 'enemy');

  sendStringData(ws, 'roomJoined', { roomId, playerTeam: 'enemy', playerName: room.player2.playerName });
  sendStringData(room.player1.ws, 'roomReady', { roomId, playerTeam: 'player', playerName: room.player1.playerName });
  sendStringData(room.player2.ws, 'roomReady', { roomId, playerTeam: 'enemy', playerName: room.player2.playerName });

  console.log('房间已加入:', roomId, 'player=', room.player1Id, 'name=', room.player1.playerName, 'enemy=', playerId, 'name=', room.player2.playerName);
}

function handlePlayCard(playerId, data) {
  const playerRoom = playerRoomIndex.get(playerId);
  if (!playerRoom) return;

  const room = rooms.get(playerRoom.roomId);
  if (!room || !room.battle || room.battle.gameOver) return;

  const success = room.battle.playCard(
    playerId,
    data.cardId,
    data.x,
    data.y,
    Date.now()
  );

  if (!success) {
    const playerWs = playerId === room.player1Id ? room.player1.ws : room.player2.ws;
    sendStringData(playerWs, 'playCardFailed', {
      cardId: data.cardId,
      reason: '出牌失败，请检查圣水、手牌和放置位置'
    });
  }
}

function handleDisconnect(playerId) {
  const playerRoom = playerRoomIndex.get(playerId);
  if (!playerRoom) return;

  const room = rooms.get(playerRoom.roomId);
  playerRoomIndex.delete(playerId);
  if (!room) return;

  if (!room.battle) {
    clearRoom(room.id);
    console.log('未开始的房间已删除:', room.id);
    return;
  }

  const leavingIsPlayer1 = room.player1Id === playerId;
  const winnerTeam = leavingIsPlayer1 ? 'enemy' : 'player';
  const loserTeam = leavingIsPlayer1 ? 'player' : 'enemy';

  room.battle.gameOver = true;
  room.battle.winner = leavingIsPlayer1 ? room.player2Id : room.player1Id;

  const winnerWs = leavingIsPlayer1 ? room.player2?.ws : room.player1?.ws;
  const loserWs = leavingIsPlayer1 ? room.player1?.ws : room.player2?.ws;

  sendStringData(winnerWs, 'gameState', {
    battleTime: room.battle.battleTime || 0,
    gameOver: true,
    winner: winnerTeam,
    reason: '对手断开连接'
  });

  sendStringData(loserWs, 'gameState', {
    battleTime: room.battle.battleTime || 0,
    gameOver: true,
    winner: loserTeam,
    reason: '你已断开连接'
  });

  setTimeout(() => {
    clearRoom(room.id);
    console.log('房间已删除:', room.id);
  }, 10000);
}

wss.on('connection', (ws) => {
  const playerId = uuidv4();
  console.log('新玩家连接:', playerId);

  sendStringData(ws, 'serverInfo', {
    serverName: '国风皇室战争服务端',
    version: '1.0.0',
    cardCount: getCardCount(),
    roomCount: rooms.size,
    playerCount: playerRoomIndex.size,
    gameConfig: {
      gameTickRate: GAME_TICK_RATE
    }
  });

  ws.on('message', (message) => {
    try {
      const text = Buffer.isBuffer(message) ? message.toString('utf8') : String(message);
      const data = JSON.parse(text);

      switch (data.type) {
        case 'createRoom':
          handleCreateRoom(ws, playerId);
          break;
        case 'joinRoom':
          handleJoinRoom(ws, playerId, data.data);
          break;
        case 'playCard':
          handlePlayCard(playerId, data.data);
          break;
        default:
          console.log('未知消息类型:', data.type);
      }
    } catch (e) {
      console.error('消息处理错误:', e);
    }
  });

  ws.on('close', () => {
    console.log('玩家断开连接:', playerId);
    handleDisconnect(playerId);
  });
});

setInterval(() => {
  const currentTime = Date.now();

  for (const room of rooms.values()) {
    if (!room.battle || room.battle.gameOver || !room.player2) {
      continue;
    }

    room.battle.update(TICK_INTERVAL, currentTime);

    const state1 = room.battle.getStateForPlayer(room.player1Id);
    const state2 = room.battle.getStateForPlayer(room.player2Id);

    sendStringData(room.player1.ws, 'gameState', state1);
    sendStringData(room.player2.ws, 'gameState', state2);
  }
}, TICK_INTERVAL);