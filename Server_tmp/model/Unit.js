class Unit {
  constructor(card, x, y, team) {
    this.id = Math.random().toString(36).substr(2, 9);
    this.cardId = card.id;
    this.x = x;
    this.y = y;
    this.health = card.health;
    this.maxHealth = card.health;
    this.damage = card.damage;
    this.speed = card.speed;
    this.range = card.range;
    this.attackSpeed = card.attackSpeed;
    this.targetType = card.targetType;
    this.color = card.color;
    this.team = team;
    this.isFlying = card.isFlying || false;
    this.aoeRadius = card.aoeRadius || 0;
    this.chargeBonus = card.chargeBonus || 0;
    this.chargeTicks = 0;
    this.attackConfig = card.attackConfig || { type: 'melee_slash' };
    this.isHero = card.cost >= 4;
    this.hasAttackedTower = false;
    this.lastAttackTime = 0;
    this.target = null;
    this.isDead = false;
    this.slowedUntil = 0;
    this.slowFactor = 1;
    this.hasThrownBomb = false;
  }

  getChargeDamage() {
    if (this.chargeBonus > 0 && this.chargeTicks >= 60) {
      return this.damage * this.chargeBonus;
    }
    return this.damage;
  }

  resetCharge() {
    this.chargeTicks = 0;
  }

  takeDamage(damage) {
    this.health -= damage;
    if (this.health <= 0) {
      this.isDead = true;
    }
  }

  applySlow(factor, duration, currentTime) {
    this.slowFactor = factor;
    this.slowedUntil = currentTime + duration * 1000;
  }

  getCurrentSpeed(currentTime) {
    if (currentTime < this.slowedUntil) {
      return this.speed * this.slowFactor;
    }
    return this.speed;
  }

  toJSON() {
    return {
      id: this.id,
      cardId: this.cardId,
      x: this.x,
      y: this.y,
      health: this.health,
      maxHealth: this.maxHealth,
      team: this.team,
      isDead: this.isDead,
      isFlying: this.isFlying,
      slowedUntil: this.slowedUntil
    };
  }
}

class Trap {
  constructor(card, x, y, team, currentTime) {
    this.id = Math.random().toString(36).substr(2, 9);
    this.cardId = card.id;
    this.x = x;
    this.y = y;
    this.radius = card.radius;
    this.damage = card.damage;
    this.duration = card.duration;
    this.color = card.color;
    this.team = team;
    this.createdAt = currentTime;
    this.triggered = false;
    this.slowEffect = card.slowEffect;
    this.slowDuration = card.slowDuration;
  }

  isExpired(currentTime) {
    return currentTime - this.createdAt > this.duration * 1000;
  }

  toJSON() {
    return {
      id: this.id,
      cardId: this.cardId,
      x: this.x,
      y: this.y,
      radius: this.radius,
      team: this.team,
      triggered: this.triggered
    };
  }
}

class Tower {
  constructor(x, y, health, type, team) {
    this.id = Math.random().toString(36).substr(2, 9);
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
    this.lastAttackTime = 0;
    this.isDead = false;
  }

  takeDamage(damage) {
    this.health -= damage;
    if (this.health <= 0) {
      this.isDead = true;
    }
  }

  toJSON() {
    return {
      id: this.id,
      x: this.x,
      y: this.y,
      health: this.health,
      maxHealth: this.maxHealth,
      team: this.team,
      type: this.type,
      isDead: this.isDead
    };
  }
}

module.exports = { Unit, Trap, Tower };