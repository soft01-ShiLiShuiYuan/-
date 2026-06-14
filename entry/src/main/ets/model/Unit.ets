import { CardData } from './CardData';
import { AttackConfig, StatusEffect } from './AttackStyle';

export class Unit {
  id: string;
  cardId: string;
  x: number;
  y: number;
  health: number;
  maxHealth: number;
  damage: number;
  speed: number;
  range: number;
  attackSpeed: number;
  targetType: 'ground' | 'air' | 'both' | 'building';
  color: string;
  team: 'player' | 'enemy';
  lastAttackTime: number = 0;
  target: Unit | Tower | null = null;
  isDead: boolean = false;
  // 特殊状态
  slowedUntil: number = 0;
  slowFactor: number = 1;
  isFlying: boolean = false;
  aoeRadius: number = 0;
  chargeBonus: number = 0;
  chargeTicks: number = 0;
  // 攻击方式配置
  attackConfig: AttackConfig;
  // 状态效果列表
  statusEffects: StatusEffect[] = [];
  // 技能系统
  skillCooldown: number = 0;
  skillDamage: number = 0;
  skillRadius: number = 0;
  lastSkillTime: number = 0;
  // 是否是英雄（更强大的单位）
  isHero: boolean = false;
  // 英雄一旦攻击过防御塔，就会锁定建筑目标，不再攻击英雄
  hasAttackedTower: boolean = false;
  // 渲染状态
  facingAngle: number = -Math.PI / 2;
  attackAnimStartTime: number = 0;
  spawnAnimStartTime: number = 0;
  // 被眩晕时无法移动/攻击
  stunnedUntil: number = 0;
  // 护盾值
  shield: number = 0;
  // 骷髅炸弹只能投掷一次
  hasThrownBomb: boolean = false;
  private readonly CHARGE_THRESHOLD: number = 60;

  constructor(card: CardData, x: number, y: number, team: 'player' | 'enemy') {
    this.id = Math.random().toString(36).substring(2, 11);
    this.cardId = card.id;
    this.x = x;
    this.y = y;
    this.health = card.health!;
    this.maxHealth = card.health!;
    this.damage = card.damage!;
    this.speed = card.speed!;
    this.range = card.range!;
    this.attackSpeed = card.attackSpeed!;
    this.targetType = card.targetType!;
    this.color = card.color;
    this.team = team;
    this.isFlying = card.isFlying ?? false;
    this.aoeRadius = card.aoeRadius ?? 0;
    this.chargeBonus = card.chargeBonus ?? 0;

    // 攻击方式配置（默认近战挥砍）
    this.attackConfig = card.attackConfig ?? { type: 'melee_slash' };

    // 英雄属性
    this.skillCooldown = (card.skillCooldown ?? 0) * 1000;
    this.skillDamage = card.skillDamage ?? 0;
    this.skillRadius = card.skillRadius ?? 0;
    this.isHero = card.cost >= 4; // 4费以上视为英雄单位

    this.spawnAnimStartTime = Date.now();
  }

  takeDamage(damage: number): void {
    // 护盾优先吸收伤害
    if (this.shield > 0) {
      if (this.shield >= damage) {
        this.shield -= damage;
        return;
      } else {
        damage -= this.shield;
        this.shield = 0;
      }
    }
    this.health -= damage;
    if (this.health <= 0) {
      this.isDead = true;
    }
  }

  applySlow(factor: number, duration: number, currentTime: number): void {
    this.slowFactor = factor;
    this.slowedUntil = currentTime + duration * 1000;
  }

  applyStatus(effect: StatusEffect): void {
    // 同类型效果覆盖
    this.statusEffects = this.statusEffects.filter(e => e.type !== effect.type);
    this.statusEffects.push(effect);
    if (effect.type === 'stun') {
      this.stunnedUntil = effect.appliedAt + effect.duration;
    }
    if (effect.type === 'shield') {
      this.shield += effect.value;
    }
  }

  getCurrentSpeed(currentTime: number): number {
    if (currentTime < this.stunnedUntil) {
      return 0;
    }
    if (currentTime < this.slowedUntil) {
      return this.speed * this.slowFactor;
    }
    // 检查加速效果
    for (const effect of this.statusEffects) {
      if (effect.type === 'speedup' && effect.isActive(currentTime)) {
        return this.speed * effect.value;
      }
    }
    return this.speed;
  }

  isStunned(currentTime: number): boolean {
    return currentTime < this.stunnedUntil;
  }

  canUseSkill(currentTime: number): boolean {
    if (this.skillCooldown <= 0 || this.skillDamage <= 0) return false;
    return currentTime - this.lastSkillTime >= this.skillCooldown;
  }

  useSkill(currentTime: number): void {
    this.lastSkillTime = currentTime;
  }

  // 获取冲锋后的实际伤害
  getChargeDamage(): number {
    if (this.chargeBonus > 0 && this.chargeTicks >= 60) {
      return this.damage * this.chargeBonus;
    }
    return this.damage;
  }

  // 重置冲锋计数
  resetCharge(): void {
    this.chargeTicks = 0;
  }

  // 更新状态效果（清理过期效果）
  updateStatusEffects(currentTime: number): void {
    this.statusEffects = this.statusEffects.filter(e => e.isActive(currentTime));
  }
}

export class Trap {
  id: string;
  cardId: string;
  x: number;
  y: number;
  radius: number;
  damage: number;
  duration: number;
  color: string;
  team: 'player' | 'enemy';
  createdAt: number;
  triggered: boolean = false;
  // 特殊效果
  slowEffect?: number;
  slowDuration?: number;
  // 触发后附加状态效果
  applyStatus?: 'stun' | 'burn' | 'freeze';
  statusDuration?: number;

  constructor(card: CardData, x: number, y: number, team: 'player' | 'enemy', currentTime: number) {
    this.id = Math.random().toString(36).substring(2, 11);
    this.cardId = card.id;
    this.x = x;
    this.y = y;
    this.radius = card.radius!;
    this.damage = card.damage!;
    this.duration = card.duration!;
    this.color = card.color;
    this.team = team;
    this.createdAt = currentTime;
    this.slowEffect = card.slowEffect;
    this.slowDuration = card.slowDuration;
  }

  isExpired(currentTime: number): boolean {
    return currentTime - this.createdAt > this.duration * 1000;
  }
}

export class Tower {
  id: string;
  x: number;
  y: number;
  health: number;
  maxHealth: number;
  damage: number;
  range: number;
  attackSpeed: number;
  team: 'player' | 'enemy';
  type: 'princess' | 'king';
  lastAttackTime: number = 0;
  isDead: boolean = false;
  // 塔的攻击方式
  attackConfig: AttackConfig = { type: 'ranged_magic', projectileSpeed: 12, projectileType: 'bolt' };

  constructor(x: number, y: number, health: number, type: 'princess' | 'king', team: 'player' | 'enemy') {
    this.id = Math.random().toString(36).substring(2, 11);
    this.x = x;
    this.y = y;
    this.health = health;
    this.maxHealth = health;
    this.damage = type === 'king' ? 150 : 100;
    // 参考皇室战争：公主塔约 7.5 格，国王塔约 7 格
    this.range = type === 'king' ? 7 : 7.5;
    this.attackSpeed = 1.0;
    this.team = team;
    this.type = type;
  }

  takeDamage(damage: number): void {
    this.health -= damage;
    if (this.health <= 0) {
      this.isDead = true;
    }
  }
}
