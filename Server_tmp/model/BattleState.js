const { Unit, Trap, Tower } = require('./Unit');
const { CardLoader } = require('./CardData');

class BattleState {
  constructor(roomId, player1Id, player2Id) {
    this.roomId = roomId;
    this.player1Id = player1Id;
    this.player2Id = player2Id;
    this.config = CardLoader.getInstance().getGameConfig();
    
    this.playerElixir = { [player1Id]: 5, [player2Id]: 5 };
    this.battleTime = 0;
    this.isPaused = false;
    this.gameOver = false;
    this.winner = null;

    this.units = [];
    this.traps = [];
    this.towers = [];

    this.BRIDGE_LEFT_X = 1.5;
    this.BRIDGE_RIGHT_X = 5.5;
    this.RIVER_ROW = 9.5;
    
    this.playerHands = { [player1Id]: [], [player2Id]: [] };
    this.playerDecks = { [player1Id]: [], [player2Id]: [] };
    this.playerCardCooldownUntil = { [player1Id]: new Map(), [player2Id]: new Map() };

    this.initializeTowers();
    this.initializeDecks();
  }

  initializeTowers() {
    // 玩家1防御塔（下方）
    this.towers.push(new Tower(2, 14, this.config.towerHealth, 'princess', this.player1Id));
    this.towers.push(new Tower(6, 14, this.config.towerHealth, 'princess', this.player1Id));
    this.towers.push(new Tower(4, 16, this.config.kingTowerHealth, 'king', this.player1Id));
    
    // 玩家2防御塔（上方）
    this.towers.push(new Tower(2, 2, this.config.towerHealth, 'princess', this.player2Id));
    this.towers.push(new Tower(6, 2, this.config.towerHealth, 'princess', this.player2Id));
    this.towers.push(new Tower(4, 0, this.config.kingTowerHealth, 'king', this.player2Id));
  }

  initializeDecks() {
    const allCards = CardLoader.getInstance().getAllCards();
    // 使用全部卡牌作为循环牌库：手牌上限4张，出牌后回库并随机补牌
    const deck = [...allCards];
    
    this.playerDecks[this.player1Id] = [...deck];
    this.playerDecks[this.player2Id] = [...deck];
    
    // 洗牌
    this.shuffleDeck(this.playerDecks[this.player1Id]);
    this.shuffleDeck(this.playerDecks[this.player2Id]);
    
    // 初始手牌4张
    this.playerHands[this.player1Id] = this.playerDecks[this.player1Id].splice(0, 4);
    this.playerHands[this.player2Id] = this.playerDecks[this.player2Id].splice(0, 4);
  }

  shuffleDeck(deck) {
    for (let i = deck.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [deck[i], deck[j]] = [deck[j], deck[i]];
    }
  }

  drawCard(playerId, currentTime = Date.now()) {
    const hand = this.playerHands[playerId];
    const deck = this.playerDecks[playerId];
    const cooldowns = this.playerCardCooldownUntil[playerId];
    
    if (hand.length < 4 && deck.length > 0) {
      const drawIndex = Math.floor(Math.random() * deck.length);
      const nextCard = deck.splice(drawIndex, 1)[0];
      hand.push(nextCard);
      cooldowns.set(nextCard.id, currentTime + 1500);
    }
  }

  isCardUsable(playerId, cardId, currentTime = Date.now()) {
    const hand = this.playerHands[playerId];
    const cooldowns = this.playerCardCooldownUntil[playerId];
    return hand.some(c => c.id === cardId) && currentTime >= (cooldowns.get(cardId) || 0);
  }

  playCard(playerId, cardId, x, y, currentTime) {
    const card = CardLoader.getInstance().getCard(cardId);
    if (!card) return false;

    const elixir = this.playerElixir[playerId];
    if (elixir < card.cost) return false;

    if (!this.isCardUsable(playerId, cardId, currentTime)) return false;

    if (!this.isValidDeployment(card, x, y, playerId)) {
      return false;
    }

    // 扣除圣水
    this.playerElixir[playerId] -= card.cost;
    
    // 从手牌移除并抽新卡
    const hand = this.playerHands[playerId];
    const index = hand.findIndex(c => c.id === cardId);
    if (index !== -1) {
      const usedCard = hand.splice(index, 1)[0];
      this.playerCardCooldownUntil[playerId].delete(cardId);
      this.playerDecks[playerId].push(usedCard);
      this.drawCard(playerId, currentTime);
    }

    // 创建单位或陷阱
    if (card.type === 'trap') {
      this.traps.push(new Trap(card, x, y, playerId, currentTime));
    } else {
      this.units.push(new Unit(card, x, y, playerId));
    }

    return true;
  }

  isValidDeployment(card, x, y, playerId) {
    if (card.type === 'spell') {
      return x >= 0 && x <= 8 && y >= 0 && y <= 18;
    }

    const isPlayer1 = playerId === this.player1Id;
    if (card.type === 'trap') {
      return isPlayer1 ? (y >= 9.5 && y <= 18) : (y >= 0 && y <= 8.5);
    }

    return isPlayer1 ? (y >= 9.5 && y <= 18) : (y >= 0 && y <= 8.5);
  }

  update(deltaTime, currentTime) {
    if (this.isPaused || this.gameOver) return;

    const elixirGain = 0.5 * deltaTime / 1000;
    this.playerElixir[this.player1Id] = Math.min(this.playerElixir[this.player1Id] + elixirGain, this.config.maxElixir);
    this.playerElixir[this.player2Id] = Math.min(this.playerElixir[this.player2Id] + elixirGain, this.config.maxElixir);

    // 更新战斗时间
    this.battleTime += deltaTime / 1000;
    if (this.battleTime >= this.config.battleTime) {
      this.endGame();
      return;
    }

    // 更新陷阱
    this.updateTraps(currentTime);
    
    // 更新单位
    this.updateUnits(deltaTime, currentTime);
    
    // 更新防御塔攻击
    this.updateTowers(currentTime);
    
    // 清理死亡单位
    this.units = this.units.filter(u => !u.isDead);
    this.traps = this.traps.filter(t => !t.isExpired(currentTime) && !t.triggered);
    
    // 检查游戏结束
    this.checkGameOver();
  }

  updateTraps(currentTime) {
    for (const trap of this.traps) {
      if (trap.triggered) continue;
      
      for (const unit of this.units) {
        if (unit.team === trap.team || unit.isDead) continue;
        
        const distance = Math.sqrt(
          Math.pow(unit.x - trap.x, 2) + Math.pow(unit.y - trap.y, 2)
        );
        
        if (distance <= trap.radius) {
          trap.triggered = true;
          
          for (const target of this.units) {
            if (target.team === trap.team || target.isDead) continue;
            
            const targetDistance = Math.sqrt(
              Math.pow(target.x - trap.x, 2) + Math.pow(target.y - trap.y, 2)
            );
            
            if (targetDistance <= trap.radius) {
              target.takeDamage(trap.damage);
              
              if (trap.slowEffect && trap.slowDuration) {
                target.applySlow(trap.slowEffect, trap.slowDuration, currentTime);
              }
            }
          }
          break;
        }
      }
    }
  }

  updateUnits(deltaTime, currentTime) {
    for (const unit of this.units) {
      if (unit.isDead) continue;

      if (!unit.target || unit.target.isDead || (unit.isHero && !unit.hasAttackedTower && unit.target.type)) {
        unit.target = this.findTarget(unit);
      }

      if (unit.target) {
        const distance = Math.sqrt(
          Math.pow(unit.x - unit.target.x, 2) + Math.pow(unit.y - unit.target.y, 2)
        );

        if (distance <= unit.range) {
          if (currentTime - unit.lastAttackTime >= unit.attackSpeed * 1000) {
            if (unit.cardId === 'bomber' && unit.hasThrownBomb) {
              continue;
            }
            let damage = unit.damage;
            if (unit.chargeBonus > 0 && unit.chargeTicks >= 60) {
              damage = unit.getChargeDamage();
              unit.resetCharge();
            }
            if (unit.isHero && unit.target && unit.target.type) {
              unit.hasAttackedTower = true;
            }
            unit.target.takeDamage(damage);
            unit.lastAttackTime = currentTime;
            if (unit.cardId === 'bomber') {
              unit.hasThrownBomb = true;
              unit.isDead = true;
            }
          }
        } else {
          this.moveUnitTowardTarget(unit, deltaTime, currentTime);
        }
      }
    }
  }

  moveUnitTowardTarget(unit, deltaTime, currentTime) {
    const speed = unit.getCurrentSpeed(currentTime);
    let effectiveX = unit.target.x;
    let effectiveY = unit.target.y;

    if (!unit.isFlying) {
      const unitOnPlayerSide = unit.y > this.RIVER_ROW;
      const targetOnPlayerSide = unit.target.y > this.RIVER_ROW;

      if (unitOnPlayerSide !== targetOnPlayerSide) {
        const distToLeft = Math.abs(unit.x - this.BRIDGE_LEFT_X);
        const distToRight = Math.abs(unit.x - this.BRIDGE_RIGHT_X);
        const nearestBridgeX = distToLeft < distToRight ? this.BRIDGE_LEFT_X : this.BRIDGE_RIGHT_X;
        const atBridge = Math.abs(unit.x - nearestBridgeX) <= 1.0;

        if (!atBridge) {
          effectiveX = nearestBridgeX;
          effectiveY = unitOnPlayerSide ? 10.2 : 8.8;
        }
      }
    }

    const dx = effectiveX - unit.x;
    const dy = effectiveY - unit.y;
    const length = Math.sqrt(dx * dx + dy * dy);

    if (length > 0.01) {
      unit.x += (dx / length) * speed * deltaTime / 1000;
      unit.y += (dy / length) * speed * deltaTime / 1000;
    }

    if (unit.chargeBonus > 0) {
      unit.chargeTicks += deltaTime;
    }
  }

  findTarget(unit) {
    if (unit.isHero) {
      if (!unit.hasAttackedTower) {
        let closestEnemyHero = null;
        let closestHeroDistance = Infinity;

        for (const target of this.units) {
          if (target.team === unit.team || target.isDead || !target.isHero) continue;
          if (unit.targetType === 'ground' && target.isFlying) continue;

          const distance = Math.sqrt(
            Math.pow(unit.x - target.x, 2) + Math.pow(unit.y - target.y, 2)
          );

          if (distance < closestHeroDistance) {
            closestHeroDistance = distance;
            closestEnemyHero = target;
          }
        }

        if (closestEnemyHero) {
          return closestEnemyHero;
        }
      }

      let closestTower = null;
      let closestTowerDistance = Infinity;
      for (const tower of this.towers) {
        if (tower.team === unit.team || tower.isDead) continue;

        const distance = Math.sqrt(
          Math.pow(unit.x - tower.x, 2) + Math.pow(unit.y - tower.y, 2)
        );

        if (distance < closestTowerDistance) {
          closestTowerDistance = distance;
          closestTower = tower;
        }
      }

      if (closestTower) {
        return closestTower;
      }
    }

    let closestTarget = null;
    let closestDistance = Infinity;

    for (const target of this.units) {
      if (target.team === unit.team || target.isDead) continue;
      if (unit.targetType === 'ground' && target.isFlying) continue;

      const distance = Math.sqrt(
        Math.pow(unit.x - target.x, 2) + Math.pow(unit.y - target.y, 2)
      );

      let priority = distance;
      if (target.target && (target.target.type)) {
        priority *= 0.5;
      }

      if (priority < closestDistance) {
        closestDistance = priority;
        closestTarget = target;
      }
    }

    if (!closestTarget) {
      for (const tower of this.towers) {
        if (tower.team === unit.team || tower.isDead) continue;

        const distance = Math.sqrt(
          Math.pow(unit.x - tower.x, 2) + Math.pow(unit.y - tower.y, 2)
        );

        if (distance < closestDistance) {
          closestDistance = distance;
          closestTarget = tower;
        }
      }
    }

    return closestTarget;
  }

  updateTowers(currentTime) {
    for (const tower of this.towers) {
      if (tower.isDead) continue;

      let closestUnit = null;
      let closestDistance = Infinity;

      for (const unit of this.units) {
        if (unit.team === tower.team || unit.isDead) continue;

        const distance = Math.sqrt(
          Math.pow(tower.x - unit.x, 2) + Math.pow(tower.y - unit.y, 2)
        );

        if (distance <= tower.range && distance < closestDistance) {
          closestDistance = distance;
          closestUnit = unit;
        }
      }

      if (closestUnit && currentTime - tower.lastAttackTime >= tower.attackSpeed * 1000) {
        closestUnit.takeDamage(tower.damage);
        tower.lastAttackTime = currentTime;
      }
    }
  }

  checkGameOver() {
    const player1KingTower = this.towers.find(t => t.team === this.player1Id && t.type === 'king');
    const player2KingTower = this.towers.find(t => t.team === this.player2Id && t.type === 'king');

    if (player1KingTower?.isDead) {
      this.gameOver = true;
      this.winner = this.player2Id;
    } else if (player2KingTower?.isDead) {
      this.gameOver = true;
      this.winner = this.player1Id;
    }
  }

  endGame() {
    this.gameOver = true;
    const player1KingTower = this.towers.find(t => t.team === this.player1Id && t.type === 'king');
    const player2KingTower = this.towers.find(t => t.team === this.player2Id && t.type === 'king');

    const player1Crowns = this.getCrownCount(this.player1Id, this.player2Id);
    const player2Crowns = this.getCrownCount(this.player2Id, this.player1Id);
    if (player1Crowns !== player2Crowns) {
      this.winner = player1Crowns > player2Crowns ? this.player1Id : this.player2Id;
      return;
    }

    if (player1KingTower && player2KingTower && player1KingTower.health !== player2KingTower.health) {
      this.winner = player1KingTower.health > player2KingTower.health ? this.player1Id : this.player2Id;
      return;
    }

    const player1TowerHealth = this.getRemainingTowerHealth(this.player1Id);
    const player2TowerHealth = this.getRemainingTowerHealth(this.player2Id);
    if (player1TowerHealth !== player2TowerHealth) {
      this.winner = player1TowerHealth > player2TowerHealth ? this.player1Id : this.player2Id;
    } else {
      this.winner = null;
    }
  }

  getCrownCount(playerId, opponentId) {
    const opponentKingTower = this.towers.find(t => t.team === opponentId && t.type === 'king');
    if (opponentKingTower?.isDead) {
      return 3;
    }
    return this.towers.filter(t => t.team === opponentId && t.type === 'princess' && t.isDead).length;
  }

  getRemainingTowerHealth(playerId) {
    return this.towers
      .filter(t => t.team === playerId && !t.isDead)
      .reduce((sum, tower) => sum + Math.max(0, tower.health), 0);
  }

  getStateForPlayer(playerId) {
    const opponentId = playerId === this.player1Id ? this.player2Id : this.player1Id;
    const mapTeamForPlayer = (teamId) => teamId === playerId ? 'player' : 'enemy';
    
    return {
      battleTime: this.battleTime,
      gameOver: this.gameOver,
      winner: this.winner === playerId ? 'player' : (this.winner ? 'enemy' : null),
      playerElixir: this.playerElixir[playerId],
      enemyElixir: this.playerElixir[opponentId],
      playerHand: this.playerHands[playerId].map(c => c.id),
      units: this.units.map(u => ({ ...u.toJSON(), team: mapTeamForPlayer(u.team) })),
      traps: this.traps.map(t => ({ ...t.toJSON(), team: mapTeamForPlayer(t.team) })),
      towers: this.towers.map(t => ({ ...t.toJSON(), team: mapTeamForPlayer(t.team) }))
    };
  }
}

module.exports = { BattleState };