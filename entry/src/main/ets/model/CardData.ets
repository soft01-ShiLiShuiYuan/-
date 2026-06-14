import { AttackConfig } from './AttackStyle';

export interface CardData {
  id: string;
  name: string;
  cost: number;
  type?: 'unit' | 'trap' | 'spell';
  health?: number;
  damage?: number;
  speed?: number;
  range?: number;
  attackSpeed?: number;
  targetType?: 'ground' | 'air' | 'both' | 'building';
  color: string;
  icon?: string;
  // 特殊属性
  chargeBonus?: number;
  aoeRadius?: number;
  radius?: number;
  duration?: number;
  slowEffect?: number;
  slowDuration?: number;
  isFlying?: boolean;
  // 攻击方式配置
  attackConfig?: AttackConfig;
  // 英雄特有：技能冷却（秒）
  skillCooldown?: number;
  // 英雄特有：技能伤害
  skillDamage?: number;
  // 英雄特有：技能范围
  skillRadius?: number;
}

export interface GameConfig {
  elixirRegenRate: number;
  maxElixir: number;
  battleTime: number;
  towerHealth: number;
  kingTowerHealth: number;
}