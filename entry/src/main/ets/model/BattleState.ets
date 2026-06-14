import { Unit, Trap, Tower } from './Unit';
import { CardData, GameConfig } from './CardData';
import { CardLoader } from '../utils/CardLoader';
import { BattleEffect } from './Effect';
import { Projectile, StatusEffect } from './AttackStyle';

interface GeneratedTypeLiteralInterface_1 {
  x: number;
  y: number;
}

export class BattleState {
  private static instance: BattleState;
  private config: GameConfig;

  playerElixir: number = 5;
  enemyElixir: number = 5;
  battleTime: number = 0;
  isPaused: boolean = false;
  gameOver: boolean = false;
  winner: 'player' | 'enemy' | null = null;

  units: Unit[] = [];
  traps: Trap[] = [];
  towers: Tower[] = [];

  playerHand: CardData[] = [];
  enemyHand: CardData[] = [];
  playerDeck: CardData[] = [];
  enemyDeck: CardData[] = [];
  playerCardCooldownUntil: Map<string, number> = new Map();
  enemyCardCooldownUntil: Map<string, number> = new Map();

  effects: BattleEffect[] = [];
  projectiles: Projectile[] = [];

  // 桥梁坐标（皇室战争规则：河道两侧各一座桥，单位只能从桥上通过）
  private readonly BRIDGE_LEFT_X: number = 1.5;
  private readonly BRIDGE_RIGHT_X: number = 5.5;
  private readonly RIVER_ROW: number = 9.5;

  // AI配置
  private aiMinPlayInterval: number = 1500;
  private aiMaxPlayInterval: number = 3500;
  private aiNextPlayTime: number = 0;
  private aiDifficulty: 'easy' | 'normal' | 'hard' = 'normal';

  private constructor() {
    this.config = CardLoader.getInstance().getGameConfig();
    this.initializeTowers();
    this.initializeDecks();
  }

  static getInstance(): BattleState {
    if (!BattleState.instance) {
      BattleState.instance = new BattleState();
    }
    return BattleState.instance;
  }

  static reset(): void {
    BattleState.instance = new BattleState();
  }

  private initializeTowers(): void {
    // 玩家防御塔（底部区域）
    this.towers.push(new Tower(2, 15, this.config.towerHealth, 'princess', 'player'));
    this.towers.push(new Tower(6, 15, this.config.towerHealth, 'princess', 'player'));
    this.towers.push(new Tower(4, 17, this.config.kingTowerHealth, 'king', 'player'));

    // 敌人防御塔（顶部区域）
    this.towers.push(new Tower(2, 2, this.config.towerHealth, 'princess', 'enemy'));
    this.towers.push(new Tower(6, 2, this.config.towerHealth, 'princess', 'enemy'));
    this.towers.push(new Tower(4, 0, this.config.kingTowerHealth, 'king', 'enemy'));
  }

  private initializeDecks(): void {
    const allCards = CardLoader.getInstance().getAllCards();

    // 使用全部卡牌作为循环牌库：手牌上限4张，出牌后回库并随机补牌
    const shuffled = [...allCards];
    this.shuffleArray(shuffled);

    this.playerDeck = [...shuffled];
    this.enemyDeck = [...shuffled];

    this.shuffleDeck(this.playerDeck);
    this.shuffleDeck(this.enemyDeck);

    this.playerHand = this.playerDeck.splice(0, 4);
    this.enemyHand = this.enemyDeck.splice(0, 4);
  }

  private shuffleArray(arr: CardData[]): void {
    for (let i = arr.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      const temp = arr[i];
      arr[i] = arr[j];
      arr[j] = temp;
    }
  }

  private shuffleDeck(deck: CardData[]): void {
    for (let i = deck.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      const temp = deck[i];
      deck[i] = deck[j];
      deck[j] = temp;
    }
  }

  drawCard(team: 'player' | 'enemy', currentTime: number = Date.now()): void {
    const hand = team === 'player' ? this.playerHand : this.enemyHand;
    const deck = team === 'player' ? this.playerDeck : this.enemyDeck;
    const cooldowns = team === 'player' ? this.playerCardCooldownUntil : this.enemyCardCooldownUntil;

    if (hand.length < 4 && deck.length > 0) {
      const drawIndex = Math.floor(Math.random() * deck.length);
      const nextCard = deck.splice(drawIndex, 1)[0];
      hand.push(nextCard);
      cooldowns.set(nextCard.id, currentTime + 1500);
    }
  }

  isCardUsable(cardId: string, team: 'player' | 'enemy', currentTime: number = Date.now()): boolean {
    const hand = team === 'player' ? this.playerHand : this.enemyHand;
    const cooldowns = team === 'player' ? this.playerCardCooldownUntil : this.enemyCardCooldownUntil;
    return hand.some(c => c.id === cardId) && currentTime >= (cooldowns.get(cardId) ?? 0);
  }

  getCardCooldownRemaining(cardId: string, team: 'player' | 'enemy', currentTime: number = Date.now()): number {
    const cooldowns = team === 'player' ? this.playerCardCooldownUntil : this.enemyCardCooldownUntil;
    return Math.max(0, (cooldowns.get(cardId) ?? 0) - currentTime);
  }

  playCard(cardId: string, x: number, y: number, team: 'player' | 'enemy', currentTime: number): boolean {
    const card = CardLoader.getInstance().getCard(cardId);
    if (!card) return false;

    const elixir = team === 'player' ? this.playerElixir : this.enemyElixir;
    if (elixir < card.cost) return false;

    if (!this.isCardUsable(cardId, team, currentTime)) return false;

    if (!this.isValidDeployment(card, x, y, team)) {
      return false;
    }

    if (team === 'player') {
      this.playerElixir -= card.cost;
      const index = this.playerHand.findIndex(c => c.id === cardId);
      if (index !== -1) {
        const usedCard = this.playerHand.splice(index, 1)[0];
        this.playerCardCooldownUntil.delete(cardId);
        this.playerDeck.push(usedCard);
        this.drawCard('player', currentTime);
      }
    } else {
      this.enemyElixir -= card.cost;
      const index = this.enemyHand.findIndex(c => c.id === cardId);
      if (index !== -1) {
        const usedCard = this.enemyHand.splice(index, 1)[0];
        this.enemyCardCooldownUntil.delete(cardId);
        this.enemyDeck.push(usedCard);
        this.drawCard('enemy', currentTime);
      }
    }

    // 法术：即时范围伤害
    if (card.type === 'spell') {
      this.castSpell(card, x, y, team);
      return true;
    }

    // 陷阱：放置后延迟触发
    if (card.type === 'trap') {
      this.traps.push(new Trap(card, x, y, team, currentTime));
      return true;
    }

    // 单位：生成士兵
    const newUnit = new Unit(card, x, y, team);
    this.units.push(newUnit);
    // 生成特效
    this.effects.push(new BattleEffect(
      'spawn',
      x,
      y,
      400,
      card.color,
      0.8,
      team
    ));
    return true;
  }

  private isValidDeployment(card: CardData, x: number, y: number, team: 'player' | 'enemy'): boolean {
    if (card.type === 'spell') {
      return x >= 0 && x <= 8 && y >= 0 && y <= 18;
    }

    if (card.type === 'trap') {
      if (team === 'player') {
        return y >= 9.5 && y <= 18 && x >= 0 && x <= 8;
      }
      return y >= 0 && y <= 8.5 && x >= 0 && x <= 8;
    }

    if (team === 'player') {
      return y >= 9.5 && y <= 18 && x >= 0 && x <= 8;
    }

    return y >= 0 && y <= 8.5 && x >= 0 && x <= 8;
  }

  private castSpell(card: CardData, x: number, y: number, team: 'player' | 'enemy'): void {
    const radius = card.radius ?? 2;
    const damage = card.damage ?? 0;
    const oppositeTeam: 'player' | 'enemy' = team === 'player' ? 'enemy' : 'player';
    const currentTime = Date.now();

    // 法术爆炸特效
    this.effects.push(new BattleEffect(
      'spell_explosion',
      x,
      y,
      600,
      card.color,
      radius,
      team
    ));

    // 伤害范围内敌方单位
    for (const unit of this.units) {
      if (unit.team !== oppositeTeam || unit.isDead) continue;
      const dist = Math.sqrt(Math.pow(unit.x - x, 2) + Math.pow(unit.y - y, 2));
      if (dist <= radius) {
        unit.takeDamage(damage);
        if (card.slowEffect && card.slowDuration) {
          unit.applySlow(card.slowEffect, card.slowDuration, currentTime);
        }
      }
    }

    // 伤害范围内敌方防御塔
    for (const tower of this.towers) {
      if (tower.team !== oppositeTeam || tower.isDead) continue;
      const dist = Math.sqrt(Math.pow(tower.x - x, 2) + Math.pow(tower.y - y, 2));
      if (dist <= radius) {
        tower.takeDamage(damage);
      }
    }
  }

  update(deltaTime: number, currentTime: number): void {
    if (this.isPaused || this.gameOver) return;

    const elixirGain = 0.5 * deltaTime / 1000;
    this.playerElixir = Math.min(this.playerElixir + elixirGain, this.config.maxElixir);
    this.enemyElixir = Math.min(this.enemyElixir + elixirGain, this.config.maxElixir);

    this.battleTime += deltaTime / 1000;
    if (this.battleTime >= this.config.battleTime) {
      this.endGame();
      return;
    }

    this.updateTraps(currentTime);
    this.updateUnits(deltaTime, currentTime);
    this.updateProjectiles(deltaTime, currentTime);
    this.updateTowers(currentTime);

    this.units = this.units.filter(u => !u.isDead);
    this.traps = this.traps.filter(t => !t.isExpired(currentTime) && !t.triggered);
    this.effects = this.effects.filter(e => !e.isExpired(currentTime));

    this.updateAI(currentTime);
    this.checkGameOver();
  }

  private updateTraps(currentTime: number): void {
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

  private updateUnits(deltaTime: number, currentTime: number): void {
    for (const unit of this.units) {
      if (unit.isDead) {
        if (unit.health <= 0 && unit.health > -99999) {
          this.effects.push(new BattleEffect('death', unit.x, unit.y, 500, unit.color, 0.6, unit.team));
          unit.health = -99999;
        }
        continue;
      }

      // 更新状态效果
      unit.updateStatusEffects(currentTime);

      // 处理持续伤害效果（灼烧）
      for (const effect of unit.statusEffects) {
        if (!effect.isActive(currentTime)) continue;
        if (effect.type === 'burn') {
          // 灼烧：每秒造成 value 点伤害
          const burnTickInterval = 1000;
          const ticksElapsed = Math.floor((currentTime - effect.appliedAt) / burnTickInterval);
          const lastTick = Math.floor((currentTime - effect.appliedAt - deltaTime) / burnTickInterval);
          if (ticksElapsed > lastTick && ticksElapsed > 0) {
            unit.takeDamage(effect.value);
          }
        }
      }

      // 眩晕时无法行动
      if (unit.isStunned(currentTime)) {
        continue;
      }

      if (!unit.target || unit.target.isDead || (unit.isHero && !unit.hasAttackedTower && this.isTower(unit.target))) {
        unit.target = this.findTarget(unit);
      }

      if (unit.target) {
        const distance = Math.sqrt(Math.pow(unit.x - unit.target.x, 2) + Math.pow(unit.y - unit.target.y, 2));

        if (distance <= unit.range) {
          // 在攻击范围内
          if (currentTime - unit.lastAttackTime >= unit.attackSpeed * 1000) {
            this.executeAttack(unit, currentTime);
          }
          unit.resetCharge();
        } else {
          // 向目标移动
          this.moveUnitTowardTarget(unit, deltaTime, currentTime);
        }
      }

      // 英雄技能释放
      if (unit.isHero && unit.canUseSkill(currentTime)) {
        this.executeSkill(unit, currentTime);
      }
    }
  }

  /** 根据攻击方式执行攻击 */
  private executeAttack(unit: Unit, currentTime: number): void {
    const target = unit.target;
    if (!target) return;

    const attackType = unit.attackConfig.type;
    let damage = unit.damage;

    // 冲锋加成
    if (unit.chargeBonus > 0 && unit.chargeTicks >= 60) {
      damage = unit.getChargeDamage();
      unit.resetCharge();
    }

    unit.lastAttackTime = currentTime;
    unit.attackAnimStartTime = currentTime;

    if (unit.isHero && this.isTower(target)) {
      unit.hasAttackedTower = true;
    }

    switch (attackType) {
      case 'melee_slash':
      case 'building_focus':
        this.dealMeleeDamage(unit, target, damage, false);
        break;
      case 'melee_aoe':
        this.dealMeleeDamage(unit, target, damage, true);
        break;
      case 'melee_charge':
        this.dealChargeDamage(unit, target, damage);
        break;
      case 'ranged_arrow':
        this.fireProjectile(unit, target, damage, 'arrow', false);
        break;
      case 'ranged_magic':
        this.fireProjectile(unit, target, damage, 'bolt', false);
        break;
      case 'ranged_bomb':
        if (unit.cardId === 'bomber' && unit.hasThrownBomb) {
          break;
        }
        this.fireProjectile(unit, target, damage, 'bomb', true);
        if (unit.cardId === 'bomber') {
          unit.hasThrownBomb = true;
          unit.isDead = true;
          this.effects.push(new BattleEffect('death', unit.x, unit.y, 450, unit.color, 0.45, unit.team));
        }
        break;
      case 'spawn_units':
        // 召唤型单位不直接攻击
        break;
    }
  }

  /** 近战伤害处理 */
  private dealMeleeDamage(unit: Unit, target: Unit | Tower, damage: number, isAoe: boolean): void {
    target.takeDamage(damage);
    this.effects.push(new BattleEffect('attack_flash', target.x, target.y, 200, '#ffffff', 0.4, unit.team));

    if (isAoe && unit.aoeRadius > 0) {
      for (const nearby of this.units) {
        if (nearby.id === unit.id || nearby.team === unit.team || nearby.isDead) continue;
        const dist = Math.sqrt(Math.pow(nearby.x - target.x, 2) + Math.pow(nearby.y - target.y, 2));
        if (dist <= unit.aoeRadius) {
          nearby.takeDamage(damage * 0.5);
        }
      }
    }

    // 攻击附带效果
    if (unit.attackConfig.hitEffect && unit.attackConfig.hitEffect !== 'none' && target instanceof Unit) {
      this.applyHitEffect(target, unit.attackConfig.hitEffect, unit.attackConfig.effectDuration ?? 1, unit.attackConfig.effectValue ?? 0);
    }
  }

  /** 冲锋伤害（带击退效果） */
  private dealChargeDamage(unit: Unit, target: Unit | Tower, damage: number): void {
    target.takeDamage(damage);
    this.effects.push(new BattleEffect('attack_flash', target.x, target.y, 300, '#FFD700', 0.6, unit.team));

    if (target instanceof Unit) {
      // 击退效果
      const knockDirX = target.x - unit.x;
      const knockDirY = target.y - unit.y;
      const len = Math.sqrt(knockDirX * knockDirX + knockDirY * knockDirY);
      if (len > 0.01) {
        target.x += (knockDirX / len) * 0.8;
        target.y += (knockDirY / len) * 0.8;
      }
      // 眩晕
      target.applyStatus(new StatusEffect('stun', 800, 0));
      this.effects.push(new BattleEffect('stun', target.x, target.y, 800, '#FFD700', 0.3, target.team));
    }
  }

  /** 发射弹道 */
  private fireProjectile(unit: Unit, target: Unit | Tower, damage: number, projType: 'arrow' | 'fireball' | 'bolt' | 'bomb', hasAoe: boolean): void {
    const speed = unit.attackConfig.projectileSpeed ?? 10;
    const proj = new Projectile(
      unit.x, unit.y, target.x, target.y,
      speed, damage, unit.team, unit.color, projType,
      hasAoe ? (unit.aoeRadius > 0 ? unit.aoeRadius : 1.0) : 0,
      unit.attackConfig.hitEffect ?? 'none',
      unit.attackConfig.effectDuration ?? 0,
      unit.attackConfig.effectValue ?? 0
    );
    this.projectiles.push(proj);

    // 发射特效
    this.effects.push(new BattleEffect('projectile', unit.x, unit.y, 150, unit.color, 0.15, unit.team, target.x, target.y));
  }

  /** 应用攻击附带效果 */
  private applyHitEffect(target: Unit, effectType: 'stun' | 'knockback' | 'burn' | 'freeze', duration: number, value: number): void {
    const durationMs = duration * 1000;
    switch (effectType) {
      case 'stun':
        target.applyStatus(new StatusEffect('stun', durationMs, value));
        this.effects.push(new BattleEffect('stun', target.x, target.y, durationMs, '#FFD700', 0.3, target.team));
        break;
      case 'burn':
        target.applyStatus(new StatusEffect('burn', durationMs, value));
        this.effects.push(new BattleEffect('burn', target.x, target.y, durationMs, '#FF4500', 0.4, target.team));
        break;
      case 'freeze':
        target.applyStatus(new StatusEffect('freeze', durationMs, value));
        target.applySlow(value, duration, Date.now());
        this.effects.push(new BattleEffect('freeze', target.x, target.y, durationMs, '#74B9FF', 0.4, target.team));
        break;
    }
  }

  /** 英雄技能释放 */
  private executeSkill(unit: Unit, currentTime: number): void {
    if (!unit.target) return;
    const dist = Math.sqrt(Math.pow(unit.x - unit.target.x, 2) + Math.pow(unit.y - unit.target.y, 2));
    if (dist > unit.range * 1.5) return; // 技能需要目标在近范围内

    unit.useSkill(currentTime);

    // 技能特效
    this.effects.push(new BattleEffect('skill_cast', unit.x, unit.y, 600, unit.color, unit.skillRadius, unit.team));

    // 技能伤害范围内敌人
    const oppositeTeam = unit.team === 'player' ? 'enemy' : 'player';
    for (const u of this.units) {
      if (u.team !== oppositeTeam || u.isDead) continue;
      const d = Math.sqrt(Math.pow(u.x - unit.x, 2) + Math.pow(u.y - unit.y, 2));
      if (d <= unit.skillRadius) {
        u.takeDamage(unit.skillDamage);
      }
    }
    for (const tower of this.towers) {
      if (tower.team !== oppositeTeam || tower.isDead) continue;
      const d = Math.sqrt(Math.pow(tower.x - unit.x, 2) + Math.pow(tower.y - unit.y, 2));
      if (d <= unit.skillRadius) {
        tower.takeDamage(unit.skillDamage);
      }
    }
  }

  /** 单位移动逻辑 */
  private moveUnitTowardTarget(unit: Unit, deltaTime: number, currentTime: number): void {
    const speed = unit.getCurrentSpeed(currentTime);
    let effectiveX = unit.target!.x;
    let effectiveY = unit.target!.y;

    if (!unit.isFlying) {
      const unitOnPlayerSide = unit.y > this.RIVER_ROW;
      const targetOnPlayerSide = unit.target!.y > this.RIVER_ROW;

      if (unitOnPlayerSide !== targetOnPlayerSide) {
        const distToLeft = Math.abs(unit.x - this.BRIDGE_LEFT_X);
        const distToRight = Math.abs(unit.x - this.BRIDGE_RIGHT_X);
        const nearestBridgeX = distToLeft < distToRight ? this.BRIDGE_LEFT_X : this.BRIDGE_RIGHT_X;
        const atBridge = Math.abs(unit.x - nearestBridgeX) <= 1.0;

        if (!atBridge) {
          effectiveX = nearestBridgeX;
          effectiveY = unitOnPlayerSide ? 10.2 : 8.8;
        } else {
          effectiveX = unit.target!.x;
          effectiveY = unit.target!.y;
        }
      }
    }

    const dx = effectiveX - unit.x;
    const dy = effectiveY - unit.y;
    const length = Math.sqrt(dx * dx + dy * dy);

    if (length > 0.01) {
      unit.x += (dx / length) * speed * deltaTime / 1000;
      unit.y += (dy / length) * speed * deltaTime / 1000;
      unit.facingAngle = Math.atan2(dy, dx);
    }

    if (unit.chargeBonus > 0) {
      unit.chargeTicks += deltaTime;
    }
  }

  /** 更新飞行中的弹道 */
  private updateProjectiles(deltaTime: number, currentTime: number): void {
    const toRemove: string[] = [];

    for (const proj of this.projectiles) {
      const hit = proj.update(deltaTime);

      if (hit) {
        toRemove.push(proj.id);

        // 命中伤害
        const oppositeTeam = proj.team === 'player' ? 'enemy' : 'player';

        // 单体伤害（找最近的目标）
        let closestTarget: Unit | Tower | null = null;
        let closestDist = Infinity;

        for (const unit of this.units) {
          if (unit.team !== oppositeTeam || unit.isDead) continue;
          const d = Math.sqrt(Math.pow(unit.x - proj.targetX, 2) + Math.pow(unit.y - proj.targetY, 2));
          if (d < closestDist) {
            closestDist = d;
            closestTarget = unit;
          }
        }
        for (const tower of this.towers) {
          if (tower.team !== oppositeTeam || tower.isDead) continue;
          const d = Math.sqrt(Math.pow(tower.x - proj.targetX, 2) + Math.pow(tower.y - proj.targetY, 2));
          if (d < closestDist) {
            closestDist = d;
            closestTarget = tower;
          }
        }

        if (closestTarget) {
          closestTarget.takeDamage(proj.damage);

          // AOE爆炸
          if (proj.aoeRadius > 0) {
            for (const unit of this.units) {
              if (unit.team !== oppositeTeam || unit.isDead) continue;
              const d = Math.sqrt(Math.pow(unit.x - proj.targetX, 2) + Math.pow(unit.y - proj.targetY, 2));
              if (d <= proj.aoeRadius && unit !== closestTarget) {
                unit.takeDamage(proj.damage * proj.aoeDamageRatio);
              }
            }
            // AOE爆炸特效
            this.effects.push(new BattleEffect('spell_explosion', proj.targetX, proj.targetY, 400, proj.color, proj.aoeRadius, proj.team));
          } else {
            // 单体命中特效
            this.effects.push(new BattleEffect('attack_flash', closestTarget.x, closestTarget.y, 200, proj.color, 0.3, proj.team));
          }

          // 命中附加效果
          if (proj.hitEffect !== 'none' && closestTarget instanceof Unit) {
            this.applyHitEffect(closestTarget, proj.hitEffect, proj.effectDuration, proj.effectValue);
          }
        }
      }
    }

    this.projectiles = this.projectiles.filter(p => toRemove.indexOf(p.id) === -1);
  }

  private findTarget(unit: Unit): Unit | Tower | null {
    // 英雄特殊攻击逻辑
    if (unit.isHero) {
      // 英雄在首次攻击防御塔前，优先锁定敌方英雄
      // 一旦攻击过防御塔，就只会继续寻找防御塔，不再切回英雄
      if (!unit.hasAttackedTower) {
        let closestEnemyHero: Unit | null = null;
        let closestHeroDist = Infinity;
        for (const target of this.units) {
          if (target.team === unit.team || target.isDead || !target.isHero) continue;
          if (unit.targetType === 'ground' && target.isFlying) continue;
          const dist = Math.sqrt(Math.pow(unit.x - target.x, 2) + Math.pow(unit.y - target.y, 2));
          if (dist < closestHeroDist) {
            closestHeroDist = dist;
            closestEnemyHero = target;
          }
        }

        if (closestEnemyHero) {
          return closestEnemyHero;
        }
      }

      // 找到最近的敌方塔
      let closestTower: Tower | null = null;
      let closestTowerDist = Infinity;
      for (const tower of this.towers) {
        if (tower.team === unit.team || tower.isDead) continue;
        const dist = Math.sqrt(Math.pow(unit.x - tower.x, 2) + Math.pow(unit.y - tower.y, 2));
        if (dist < closestTowerDist) {
          closestTowerDist = dist;
          closestTower = tower;
        }
      }

      if (closestTower) {
        return closestTower;
      }
    }

    // 非英雄单位的原有逻辑
    let closestTarget: Unit | Tower | null = null;
    let closestPriority = Infinity;

    // 搜索敌方单位
    for (const target of this.units) {
      if (target.team === unit.team || target.isDead) continue;
      // 地面单位无法攻击飞行单位
      if (unit.targetType === 'ground' && target.isFlying) continue;

      const distance = Math.sqrt(
        Math.pow(unit.x - target.x, 2) + Math.pow(unit.y - target.y, 2)
      );

      // 计算优先级：建筑型优先攻击塔附近的单位
      let priority = distance;
      if (unit.targetType === 'building') {
        priority *= 2.0; // 降低单位优先级，优先攻击建筑
      }
      // 优先攻击正在攻击我方塔的单位
      if (target.target && this.isTower(target.target) && target.target.team === unit.team) {
        priority *= 0.6;
      }

      if (priority < closestPriority) {
        closestPriority = priority;
        closestTarget = target;
      }
    }

    // 搜索敌方防御塔（对所有单位都搜索，建筑型优先级更高）
    for (const tower of this.towers) {
      if (tower.team === unit.team || tower.isDead) continue;

      const distance = Math.sqrt(
        Math.pow(unit.x - tower.x, 2) + Math.pow(unit.y - tower.y, 2)
      );

      // 建筑型单位攻击塔的优先级更高
      let priority = unit.targetType === 'building' ? distance * 0.3 : distance * 1.5;

      if (priority < closestPriority) {
        closestPriority = priority;
        closestTarget = tower;
      }
    }

    return closestTarget;
  }

  private isTower(target: Unit | Tower): boolean {
    return (target as Tower).type !== undefined;
  }

  private updateTowers(currentTime: number): void {
    for (const tower of this.towers) {
      if (tower.isDead) continue;

      let closestUnit: Unit | null = null;
      let closestDistance = Infinity;

      for (const unit of this.units) {
        if (unit.team === tower.team || unit.isDead) continue;
        const distance = Math.sqrt(Math.pow(tower.x - unit.x, 2) + Math.pow(tower.y - unit.y, 2));
        if (distance <= tower.range && distance < closestDistance) {
          closestDistance = distance;
          closestUnit = unit;
        }
      }

      if (closestUnit && currentTime - tower.lastAttackTime >= tower.attackSpeed * 1000) {
        tower.lastAttackTime = currentTime;
        // 塔发射弹道
        const projType = tower.attackConfig.projectileType ?? 'bolt';
        const projSpeed = tower.attackConfig.projectileSpeed ?? 12;
        const proj = new Projectile(
          tower.x, tower.y, closestUnit.x, closestUnit.y,
          projSpeed, tower.damage, tower.team, '#f1c40f', projType, 0, 'none', 0, 0
        );
        this.projectiles.push(proj);
        this.effects.push(new BattleEffect('projectile', tower.x, tower.y, 100, '#f1c40f', 0.1, tower.team, closestUnit.x, closestUnit.y));
      }
    }
  }

  private updateAI(currentTime: number): void {
    if (this.aiNextPlayTime === 0) {
      this.aiNextPlayTime = currentTime + this.getRandomInterval();
    }

    if (currentTime < this.aiNextPlayTime) return;

    this.makeAIDecision(currentTime);
    this.aiNextPlayTime = currentTime + this.getRandomInterval();
  }

  private getRandomInterval(): number {
    return this.aiMinPlayInterval +
      Math.random() * (this.aiMaxPlayInterval - this.aiMinPlayInterval);
  }

  private makeAIDecision(currentTime: number): void {
    const playableCards: CardData[] = [];
    for (const card of this.enemyHand) {
      if (card.cost <= this.enemyElixir && this.isCardUsable(card.id, 'enemy', currentTime)) {
        playableCards.push(card);
      }
    }

    if (playableCards.length === 0) return;

    const threatLevel = this.calculateThreatLevel();
    const bestCard = this.selectBestCard(playableCards, threatLevel);

    if (!bestCard) return;

    const position = this.selectBestPosition(bestCard, threatLevel);
    this.playCard(bestCard.id, position.x, position.y, 'enemy', currentTime);
  }

  private calculateThreatLevel(): number {
    let threat = 0;

    for (const unit of this.units) {
      if (unit.team !== 'player' || unit.isDead) continue;

      const enemyKingTower = this.towers.find(t => t.team === 'enemy' && t.type === 'king');
      if (!enemyKingTower) continue;

      const distance = Math.sqrt(
        Math.pow(unit.x - enemyKingTower.x, 2) +
          Math.pow(unit.y - enemyKingTower.y, 2)
      );

      threat += unit.health / Math.max(distance, 1);
    }

    return threat;
  }

  private selectBestCard(playableCards: CardData[], threatLevel: number): CardData | null {
    if (threatLevel > 500) {
      const defensiveCards: CardData[] = [];
      for (const card of playableCards) {
        if (card.type === 'trap' || (card.health && card.health > 500)) {
          defensiveCards.push(card);
        }
      }
      if (defensiveCards.length > 0) {
        return defensiveCards[Math.floor(Math.random() * defensiveCards.length)];
      }
    } else if (threatLevel < 200 && this.enemyElixir >= 7) {
      const offensiveCards: CardData[] = [];
      for (const card of playableCards) {
        if (card.cost >= 4) {
          offensiveCards.push(card);
        }
      }
      if (offensiveCards.length > 0) {
        return offensiveCards[Math.floor(Math.random() * offensiveCards.length)];
      }
    }

    return playableCards[Math.floor(Math.random() * playableCards.length)];
  }

  private selectBestPosition(card: CardData, threatLevel: number): GeneratedTypeLiteralInterface_1 {
    // 法术：瞄准玩家单位最密集的区域
    if (card.type === 'spell') {
      return this.findBestSpellTarget();
    }

    // 陷阱：放在自身半场防守
    if (card.type === 'trap') {
      return {
        x: 1 + Math.random() * 6,
        y: 7 + Math.random() * 2
      };
    }

    // 单位：根据威胁等级决定进攻/防守位置
    if (threatLevel > 500) {
      return {
        x: 1 + Math.random() * 6,
        y: 3 + Math.random() * 3
      };
    } else {
      return {
        x: 1 + Math.random() * 6,
        y: 5 + Math.random() * 3
      };
    }
  }

  // 找到玩家单位最密集的坐标，用于法术瞄准
  private findBestSpellTarget(): GeneratedTypeLiteralInterface_1 {
    let bestX = 4;
    let bestY = 10;
    let maxDensity = -1;

    // 在敌人半场区域搜索最佳轰炸位置
    for (let gx = 1; gx <= 7; gx++) {
      for (let gy = 7; gy <= 14; gy++) {
        let density = 0;
        for (const unit of this.units) {
          if (unit.team !== 'player' || unit.isDead) continue;
          const dist = Math.sqrt(Math.pow(unit.x - gx, 2) + Math.pow(unit.y - gy, 2));
          if (dist < 3) {
            density += unit.health; // 偏好高血量单位集群
          }
        }
        if (density > maxDensity) {
          maxDensity = density;
          bestX = gx;
          bestY = gy;
        }
      }
    }

    return { x: bestX, y: bestY };
  }

  private checkGameOver(): void {
    const playerKingTower = this.towers.find(t => t.team === 'player' && t.type === 'king');
    const enemyKingTower = this.towers.find(t => t.team === 'enemy' && t.type === 'king');

    if (playerKingTower?.isDead) {
      this.gameOver = true;
      this.winner = 'enemy';
    } else if (enemyKingTower?.isDead) {
      this.gameOver = true;
      this.winner = 'player';
    }
  }

  private endGame(): void {
    this.gameOver = true;
    const playerKingTower = this.towers.find(t => t.team === 'player' && t.type === 'king');
    const enemyKingTower = this.towers.find(t => t.team === 'enemy' && t.type === 'king');

    const playerCrowns = this.getCrownCount('player');
    const enemyCrowns = this.getCrownCount('enemy');
    if (playerCrowns !== enemyCrowns) {
      this.winner = playerCrowns > enemyCrowns ? 'player' : 'enemy';
      return;
    }

    if (playerKingTower && enemyKingTower && playerKingTower.health !== enemyKingTower.health) {
      this.winner = playerKingTower.health > enemyKingTower.health ? 'player' : 'enemy';
      return;
    }

    const playerTowerHealth = this.getRemainingTowerHealth('player');
    const enemyTowerHealth = this.getRemainingTowerHealth('enemy');
    if (playerTowerHealth !== enemyTowerHealth) {
      this.winner = playerTowerHealth > enemyTowerHealth ? 'player' : 'enemy';
    } else {
      this.winner = null;
    }
  }

  private getCrownCount(team: 'player' | 'enemy'): number {
    const opponent: 'player' | 'enemy' = team === 'player' ? 'enemy' : 'player';
    const opponentKingTower = this.towers.find(t => t.team === opponent && t.type === 'king');
    if (opponentKingTower?.isDead) {
      return 3;
    }
    return this.towers.filter(t => t.team === opponent && t.type === 'princess' && t.isDead).length;
  }

  private getRemainingTowerHealth(team: 'player' | 'enemy'): number {
    return this.towers
      .filter(t => t.team === team && !t.isDead)
      .reduce((sum, tower) => sum + Math.max(0, tower.health), 0);
  }

  pause(): void {
    this.isPaused = true;
  }

  resume(): void {
    this.isPaused = false;
  }

  restart(): void {
    BattleState.reset();
    BattleState.instance.aiDifficulty = this.aiDifficulty;
  }

  setDifficulty(difficulty: 'easy' | 'normal' | 'hard'): void {
    this.aiDifficulty = difficulty;
    switch (difficulty) {
      case 'easy':
        this.aiMinPlayInterval = 2500;
        this.aiMaxPlayInterval = 4500;
        break;
      case 'normal':
        this.aiMinPlayInterval = 1500;
        this.aiMaxPlayInterval = 3500;
        break;
      case 'hard':
        this.aiMinPlayInterval = 800;
        this.aiMaxPlayInterval = 2000;
        break;
    }
  }
}