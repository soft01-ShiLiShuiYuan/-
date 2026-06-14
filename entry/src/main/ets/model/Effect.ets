export class BattleEffect {
  id: string;
  type: 'spell_explosion' | 'projectile' | 'spawn' | 'death' | 'attack_flash'
    | 'skill_cast' | 'stun' | 'burn' | 'freeze' | 'shield' | 'heal' | 'knockback';
  x: number;
  y: number;
  createdAt: number;
  duration: number;
  radius: number;
  color: string;
  targetX: number;
  targetY: number;
  team: 'player' | 'enemy';
  // 额外数值
  value: number;

  constructor(
    type: 'spell_explosion' | 'projectile' | 'spawn' | 'death' | 'attack_flash'
      | 'skill_cast' | 'stun' | 'burn' | 'freeze' | 'shield' | 'heal' | 'knockback',
    x: number,
    y: number,
    duration: number,
    color: string,
    radius: number = 0,
    team: 'player' | 'enemy' = 'player',
    targetX: number = x,
    targetY: number = y,
    value: number = 0
  ) {
    this.id = Math.random().toString(36).substring(2, 11);
    this.type = type;
    this.x = x;
    this.y = y;
    this.createdAt = Date.now();
    this.duration = duration;
    this.color = color;
    this.radius = radius;
    this.team = team;
    this.targetX = targetX;
    this.targetY = targetY;
    this.value = value;
  }

  isExpired(currentTime: number): boolean {
    return currentTime - this.createdAt > this.duration;
  }

  getProgress(currentTime: number): number {
    const p = (currentTime - this.createdAt) / this.duration;
    return p < 0 ? 0 : (p > 1 ? 1 : p);
  }
}
