/**
 * 攻击方式类型 - 参考皇室战争的各种攻击模式
 */
export type AttackType =
  | 'melee_slash'      // 近战挥砍（骑士、小皮卡）
  | 'melee_aoe'        // 近战旋风斩（女武神）
  | 'melee_charge'     // 冲锋撞击（王子、野猪骑士）
  | 'ranged_arrow'     // 远程箭矢（弓箭手、火枪手）
  | 'ranged_magic'     // 远程魔法弹（法师）
  | 'ranged_bomb'      // 远程炸弹（炸弹人）
  | 'building_focus'   // 只攻击建筑（巨人）
  | 'spawn_units';     // 召唤型（不直接攻击，召唤小弟）

/**
 * 攻击方式的详细配置
 */
export interface AttackConfig {
  type: AttackType;
  // 弹道速度（远程攻击用，格/秒）
  projectileSpeed?: number;
  // 弹道类型（用于渲染）
  projectileType?: 'arrow' | 'fireball' | 'bolt' | 'bomb';
  // 近战攻击范围形状
  meleeShape?: 'single' | 'arc' | 'circle';
  // 冲锋需要蓄力时间（毫秒）
  chargeTime?: number;
  // 冲锋速度加成倍数
  chargeSpeedMul?: number;
  // 冲锋伤害加成倍数
  chargeDamageMul?: number;
  // 攻击附带效果
  hitEffect?: 'none' | 'stun' | 'knockback' | 'burn' | 'freeze';
  // 效果持续时间（秒）
  effectDuration?: number;
  // 效果数值
  effectValue?: number;
}

/**
 * 弹道飞行中的箭矢/魔法弹
 */
export class Projectile {
  id: string;
  x: number;
  y: number;
  targetX: number;
  targetY: number;
  speed: number;
  damage: number;
  team: 'player' | 'enemy';
  color: string;
  type: 'arrow' | 'fireball' | 'bolt' | 'bomb';
  // 到达目标后是否产生AOE
  aoeRadius: number;
  aoeDamageRatio: number;
  // 飞行特效ID
  effectId: string;
  // 到达后触发的额外效果
  hitEffect: 'none' | 'stun' | 'knockback' | 'burn' | 'freeze';
  effectDuration: number;
  effectValue: number;

  constructor(
    x: number, y: number,
    targetX: number, targetY: number,
    speed: number, damage: number,
    team: 'player' | 'enemy',
    color: string,
    type: 'arrow' | 'fireball' | 'bolt' | 'bomb',
    aoeRadius: number = 0,
    hitEffect: 'none' | 'stun' | 'knockback' | 'burn' | 'freeze' = 'none',
    effectDuration: number = 0,
    effectValue: number = 0
  ) {
    this.id = Math.random().toString(36).substring(2, 11);
    this.x = x;
    this.y = y;
    this.targetX = targetX;
    this.targetY = targetY;
    this.speed = speed;
    this.damage = damage;
    this.team = team;
    this.color = color;
    this.type = type;
    this.aoeRadius = aoeRadius;
    this.aoeDamageRatio = 0.5;
    this.effectId = '';
    this.hitEffect = hitEffect;
    this.effectDuration = effectDuration;
    this.effectValue = effectValue;
  }

  update(deltaTime: number): boolean {
    const dx = this.targetX - this.x;
    const dy = this.targetY - this.y;
    const dist = Math.sqrt(dx * dx + dy * dy);

    if (dist < 0.2) {
      return true; // 到达目标
    }

    const moveDist = this.speed * deltaTime / 1000;
    this.x += (dx / dist) * moveDist;
    this.y += (dy / dist) * moveDist;
    return false;
  }
}

/**
 * 状态效果（眩晕、灼烧、冰冻等）
 */
export class StatusEffect {
  type: 'stun' | 'burn' | 'freeze' | 'shield' | 'speedup';
  duration: number; // 毫秒
  value: number;
  appliedAt: number;

  constructor(type: 'stun' | 'burn' | 'freeze' | 'shield' | 'speedup', duration: number, value: number) {
    this.type = type;
    this.duration = duration;
    this.value = value;
    this.appliedAt = Date.now();
  }

  isActive(currentTime: number): boolean {
    return currentTime - this.appliedAt < this.duration;
  }

  getRemainingTime(currentTime: number): number {
    return Math.max(0, this.duration - (currentTime - this.appliedAt));
  }
}
