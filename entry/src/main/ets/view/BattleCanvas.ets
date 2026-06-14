import { BattleState } from '../model/BattleState';
import { Unit, Tower, Trap } from '../model/Unit';
import { BattleEffect } from '../model/Effect';
import { Projectile } from '../model/AttackStyle';
import { GameTimer } from '../utils/GameTimer';
import { CardLoader } from '../utils/CardLoader';
import { CardData } from '../model/CardData';

interface TowerUI {
  x: number;
  y: number;
  health: number;
  maxHealth: number;
  type: 'princess' | 'king';
  team: 'player' | 'enemy';
  isDead: boolean;
}

interface GridPosition {
  x: number;
  y: number;
}

interface UnitRenderStyle {
  body: string;
  accent: string;
  silhouette: string;
}

interface RgbColor {
  red: number;
  green: number;
  blue: number;
}

@Component
struct BattleCanvas {
  private battleState: BattleState = BattleState.getInstance();
  private gameTimer: GameTimer | null = null;
  private canvasSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private canvasRenderer: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.canvasSettings);

  @State private units: Unit[] = [];
  @State private towers: TowerUI[] = [];
  @State private traps: Trap[] = [];
  @State private effects: BattleEffect[] = [];
  @State private projectiles: Projectile[] = [];
  @State private playerElixir: number = 5;
  @State private battleTime: number = 0;
  @State private gameOver: boolean = false;
  @State private winner: string | null = null;
  @State private frameTime: number = 0;
  @Prop selectedCardId: string = '';
  onBattlefieldTap: (x: number, y: number) => void = () => {};

  private readonly GRID_COLS: number = 8;
  private readonly GRID_ROWS: number = 18;
  private BATTLEFIELD_WIDTH: number = 320;
  private BATTLEFIELD_HEIGHT: number = 348;
  private readonly TOP_BAR_HEIGHT: number = 28;
  private readonly BRIDGE_LEFT_X: number = 1.5;
  private readonly BRIDGE_RIGHT_X: number = 5.5;
  private readonly BRIDGE_HALF_WIDTH: number = 1.0;

  aboutToAppear(): void {
    this.towers = this.battleState.towers.map((tower: Tower): TowerUI => ({
      x: tower.x,
      y: tower.y,
      health: tower.health,
      maxHealth: tower.maxHealth,
      type: tower.type,
      team: tower.team,
      isDead: tower.isDead
    }));
    this.units = [...this.battleState.units];
    this.traps = [...this.battleState.traps];
    this.effects = [...this.battleState.effects];
    this.projectiles = [...this.battleState.projectiles];
    this.playerElixir = this.battleState.playerElixir;
    this.battleTime = this.battleState.battleTime;
    this.frameTime = Date.now();

    this.gameTimer = new GameTimer((deltaTime: number, currentTime: number) => {
      this.battleState.update(deltaTime, currentTime);
      this.units = [...this.battleState.units];
      this.traps = [...this.battleState.traps];
      this.effects = [...this.battleState.effects];
      this.projectiles = [...this.battleState.projectiles];
      this.towers = this.battleState.towers.map((tower: Tower): TowerUI => ({
        x: tower.x,
        y: tower.y,
        health: tower.health,
        maxHealth: tower.maxHealth,
        type: tower.type,
        team: tower.team,
        isDead: tower.isDead
      }));
      this.playerElixir = this.battleState.playerElixir;
      this.battleTime = this.battleState.battleTime;
      this.gameOver = this.battleState.gameOver;
      this.winner = this.battleState.winner;
      this.frameTime = Date.now();
      this.renderCanvas();
    });
    this.gameTimer.start();
  }

  aboutToDisappear(): void {
    if (this.gameTimer) {
      this.gameTimer.stop();
    }
  }

  gridToPixelX(gridX: number): number {
    return (gridX / this.GRID_COLS) * this.BATTLEFIELD_WIDTH;
  }

  gridToPixelY(gridY: number): number {
    return (gridY / this.GRID_ROWS) * this.BATTLEFIELD_HEIGHT;
  }

  private getCard(cardId: string): CardData | undefined {
    return CardLoader.getInstance().getCard(cardId);
  }

  private getUnitIcon(cardId: string): string {
    const card = this.getCard(cardId);
    return card?.icon ?? '?';
  }

  private getUnitColor(cardId: string): string {
    const card = this.getCard(cardId);
    if (!card) return '#ffffff';
    return card.color;
  }

  private getUnitAccentColor(cardId: string): string {
    if (cardId === 'barbarians') return '#f6c95c';
    if (cardId === 'archer' || cardId === 'elf_archer') return '#b8f26b';
    if (cardId === 'witch') return '#d88cff';
    if (cardId === 'wizard') return '#ffb24d';
    if (cardId === 'valkyrie') return '#ffd166';
    if (cardId === 'prince' || cardId === 'royal_giant') return '#fff0a8';
    if (cardId === 'skeletons' || cardId === 'giant_skeleton' || cardId === 'bomber') return '#f7f7f7';
    if (cardId === 'mini_pekka' || cardId === 'pekka') return '#7df0ff';
    if (cardId === 'baby_dragon') return '#b6ff7d';
    if (cardId === 'musketeer' || cardId === 'princess') return '#ffd1dc';
    if (cardId === 'giant') return '#ffcc9a';
    if (cardId === 'ice_wizard') return '#e9fbff';
    if (cardId === 'hog_rider') return '#ffd2a6';
    if (cardId === 'minions') return '#c7b6ff';
    return '#ffffff';
  }

  private getUnitSilhouette(cardId: string): 'shield' | 'bow' | 'horse' | 'staff' | 'round' | 'axe' | 'giant' | 'armor' | 'dragon' | 'bomb' | 'gun' | 'hog' | 'wing' {
    if (cardId === 'barbarians') return 'shield';
    if (cardId === 'archer' || cardId === 'elf_archer' || cardId === 'princess') return 'bow';
    if (cardId === 'witch' || cardId === 'wizard' || cardId === 'ice_wizard') return 'staff';
    if (cardId === 'prince') return 'horse';
    if (cardId === 'valkyrie') return 'axe';
    if (cardId === 'skeletons') return 'round';
    if (cardId === 'mini_pekka' || cardId === 'pekka') return 'armor';
    if (cardId === 'giant_skeleton' || cardId === 'giant' || cardId === 'royal_giant') return 'giant';
    if (cardId === 'baby_dragon') return 'dragon';
    if (cardId === 'musketeer') return 'gun';
    if (cardId === 'hog_rider') return 'hog';
    if (cardId === 'bomber') return 'bomb';
    if (cardId === 'minions') return 'wing';
    return 'round';
  }

  private getUnitFaceColor(cardId: string): string {
    if (cardId === 'skeletons' || cardId === 'giant_skeleton' || cardId === 'bomber') return '#f8f9fa';
    if (cardId === 'mini_pekka' || cardId === 'pekka') return '#17202a';
    if (cardId === 'baby_dragon') return '#a3e86f';
    if (cardId === 'minions') return '#8f7dff';
    if (cardId === 'ice_wizard') return '#d9fbff';
    return '#f3d8c0';
  }

  private isAttackingNow(unit: Unit): boolean {
    return this.frameTime - unit.attackAnimStartTime < 200;
  }

  private getSpawnScale(unit: Unit): number {
    const progress = Math.min(1, (this.frameTime - unit.spawnAnimStartTime) / 400);
    return 0.5 + progress * 0.5;
  }

  private getHealthRatio(unit: Unit): number {
    return Math.max(0, unit.health / unit.maxHealth);
  }

  private getTowerSize(tower: TowerUI): number {
    return tower.type === 'king' ? 48 : 38;
  }

  private getTowerHealthRatio(tower: TowerUI): number {
    return Math.max(0, tower.health / tower.maxHealth);
  }

  private getTowerHealthColor(tower: TowerUI): string {
    const ratio = this.getTowerHealthRatio(tower);
    if (ratio > 0.5) return '#2ecc71';
    if (ratio > 0.25) return '#f1c40f';
    return '#e74c3c';
  }

  private getStatusIcons(unit: Unit): string[] {
    const icons: string[] = [];
    for (let i = 0; i < unit.statusEffects.length; i++) {
      const effect = unit.statusEffects[i];
      if (!effect.isActive(this.frameTime)) continue;
      if (effect.type === 'stun') icons.push('stun');
      else if (effect.type === 'burn') icons.push('burn');
      else if (effect.type === 'freeze') icons.push('freeze');
      else if (effect.type === 'shield') icons.push('shield');
      else if (effect.type === 'speedup') icons.push('speedup');
    }
    return icons;
  }

  private getEffectProgress(effect: BattleEffect): number {
    return effect.getProgress(this.frameTime);
  }

  private getProjectileX(proj: Projectile): number {
    return proj.x;
  }

  private getProjectileY(proj: Projectile): number {
    return proj.y;
  }

  private getEffectInterpolatedX(effect: BattleEffect): number {
    const p = effect.getProgress(this.frameTime);
    return effect.x + (effect.targetX - effect.x) * p;
  }

  private getEffectInterpolatedY(effect: BattleEffect): number {
    const p = effect.getProgress(this.frameTime);
    return effect.y + (effect.targetY - effect.y) * p;
  }

  private hexAlpha(hex: string, alpha: number): string {
    let r = 0, g = 0, b = 0;
    if (hex.startsWith('#')) {
      const clean = hex.substring(1);
      if (clean.length === 6) {
        r = parseInt(clean.substring(0, 2), 16);
        g = parseInt(clean.substring(2, 4), 16);
        b = parseInt(clean.substring(4, 6), 16);
      }
    }
    return `rgba(${r}, ${g}, ${b}, ${alpha})`;
  }

  private onCanvasReady(): void {
    this.syncBattlefieldSize();
    this.renderCanvas();
  }

  private syncBattlefieldSize(): void {
    if (this.canvasRenderer.width > 0) {
      this.BATTLEFIELD_WIDTH = this.canvasRenderer.width;
    }
    if (this.canvasRenderer.height > 0) {
      this.BATTLEFIELD_HEIGHT = this.canvasRenderer.height;
    }
  }

  private screenToGrid(touchX: number, touchY: number): GridPosition {
    this.syncBattlefieldSize();
    const safeWidth = Math.max(1, this.BATTLEFIELD_WIDTH);
    const safeHeight = Math.max(1, this.BATTLEFIELD_HEIGHT);
    const clampedX = Math.max(0, Math.min(safeWidth, touchX));
    const clampedY = Math.max(0, Math.min(safeHeight, touchY));
    return {
      x: (clampedX / safeWidth) * this.GRID_COLS,
      y: (clampedY / safeHeight) * this.GRID_ROWS
    };
  }

  private renderCanvas(): void {
    this.syncBattlefieldSize();
    const ctx = this.canvasRenderer;
    ctx.clearRect(0, 0, this.BATTLEFIELD_WIDTH, this.BATTLEFIELD_HEIGHT);
    this.draw3DBattlefield(ctx);
    this.draw3DTraps(ctx);
    this.draw3DProjectiles(ctx);
    this.draw3DEffects(ctx);
    this.draw3DTowers(ctx);
    this.draw3DUnits(ctx);
  }

  private draw3DBattlefield(ctx: CanvasRenderingContext2D): void {
    const riverTop = this.gridToPixelY(9);
    const riverBottom = this.gridToPixelY(10);
    ctx.fillStyle = '#1b1b1d';
    ctx.fillRect(0, 0, this.BATTLEFIELD_WIDTH, this.BATTLEFIELD_HEIGHT);

    this.drawArenaForest(ctx);
    this.drawArenaPaths(ctx);

    const arenaLeft = this.gridToPixelX(0.35);
    const arenaRight = this.gridToPixelX(7.65);
    const tileWidth = this.gridToPixelX(0.85);
    const tileHeight = this.gridToPixelY(0.85);
    for (let row = 0; row < this.GRID_ROWS; row++) {
      for (let col = 0; col < this.GRID_COLS; col++) {
        const x = this.gridToPixelX(col + 0.08);
        const y = this.gridToPixelY(row + 0.08);
        const isPathTile = col === 1 || col === 6 || row === 1 || row === 16 || (col >= 3 && col <= 4 && (row <= 2 || row >= 15));
        const baseColor = isPathTile ? ((row + col) % 2 === 0 ? '#5b5148' : '#463f39') : ((row + col) % 2 === 0 ? '#6a625a' : '#524b45');
        const topColor = isPathTile ? '#81766d' : '#756d66';
        this.drawGrassTile(ctx, x, y, tileWidth, tileHeight, baseColor, topColor, row + col);
      }
    }

    ctx.fillStyle = 'rgba(0, 0, 0, 0.30)';
    ctx.fillRect(arenaLeft - 3, 0, 3, this.BATTLEFIELD_HEIGHT);
    ctx.fillRect(arenaRight, 0, 3, this.BATTLEFIELD_HEIGHT);

    this.drawRiver3D(ctx, riverTop, riverBottom);
    this.drawBridge3D(ctx, this.BRIDGE_LEFT_X);
    this.drawBridge3D(ctx, this.BRIDGE_RIGHT_X);
    ctx.strokeStyle = 'rgba(255,255,255,0.08)';
    ctx.lineWidth = 1;
    for (let col = 0; col <= this.GRID_COLS; col++) {
      ctx.beginPath();
      ctx.moveTo(this.gridToPixelX(col), 0);
      ctx.lineTo(this.gridToPixelX(col), this.BATTLEFIELD_HEIGHT);
      ctx.stroke();
    }
    for (let row = 0; row <= this.GRID_ROWS; row++) {
      ctx.beginPath();
      ctx.moveTo(0, this.gridToPixelY(row));
      ctx.lineTo(this.BATTLEFIELD_WIDTH, this.gridToPixelY(row));
      ctx.stroke();
    }
  }

  private drawArenaForest(ctx: CanvasRenderingContext2D): void {
    const leftEdge = this.gridToPixelX(0.35);
    const rightEdge = this.gridToPixelX(7.65);
    ctx.fillStyle = '#141417';
    ctx.fillRect(0, 0, leftEdge, this.BATTLEFIELD_HEIGHT);
    ctx.fillRect(rightEdge, 0, this.BATTLEFIELD_WIDTH - rightEdge, this.BATTLEFIELD_HEIGHT);
    ctx.fillStyle = '#ff7a1a';
    ctx.fillRect(0, 0, 4, this.BATTLEFIELD_HEIGHT);
    ctx.fillRect(this.BATTLEFIELD_WIDTH - 4, 0, 4, this.BATTLEFIELD_HEIGHT);
    for (let index = 0; index < 52; index++) {
      const y = index * 12 - 4;
      const offset = index % 2 === 0 ? 0 : 7;
      ctx.fillStyle = index % 3 === 0 ? '#5b4d44' : '#2b2d30';
      ctx.fillRect(4 + offset, y, 16, 12);
      ctx.fillRect(rightEdge + 6 + offset, y + 3, 18, 12);
      if (index % 5 === 0) {
        ctx.fillStyle = '#f39c12';
        ctx.fillRect(8 + offset, y + 10, 8, 4);
        ctx.fillRect(rightEdge + 10 + offset, y + 13, 8, 4);
      }
    }
  }

  private drawArenaPaths(ctx: CanvasRenderingContext2D): void {
    ctx.fillStyle = '#2b2724';
    ctx.fillRect(this.gridToPixelX(1.2), 0, this.gridToPixelX(0.48), this.BATTLEFIELD_HEIGHT);
    ctx.fillRect(this.gridToPixelX(6.28), 0, this.gridToPixelX(0.48), this.BATTLEFIELD_HEIGHT);
    ctx.fillRect(this.gridToPixelX(0.35), this.gridToPixelY(1.1), this.gridToPixelX(7.3), this.gridToPixelY(0.45));
    ctx.fillRect(this.gridToPixelX(0.35), this.gridToPixelY(16.45), this.gridToPixelX(7.3), this.gridToPixelY(0.45));
    ctx.fillStyle = 'rgba(255, 126, 24, 0.38)';
    ctx.fillRect(this.gridToPixelX(1.32), 0, this.gridToPixelX(0.18), this.BATTLEFIELD_HEIGHT);
    ctx.fillRect(this.gridToPixelX(6.40), 0, this.gridToPixelX(0.18), this.BATTLEFIELD_HEIGHT);
    ctx.fillStyle = '#1f2024';
    ctx.fillRect(this.gridToPixelX(7.62), this.gridToPixelY(10.5), this.gridToPixelX(0.36), this.gridToPixelY(5.2));
    ctx.fillStyle = '#c0392b';
    ctx.fillRect(this.gridToPixelX(7.70), this.gridToPixelY(11.1), this.gridToPixelX(0.20), this.gridToPixelY(1.0));
    ctx.fillStyle = '#2980b9';
    ctx.fillRect(this.gridToPixelX(7.70), this.gridToPixelY(13.1), this.gridToPixelX(0.20), this.gridToPixelY(1.0));
  }

  private drawGrassTile(ctx: CanvasRenderingContext2D, x: number, y: number, width: number, height: number, baseColor: string, topColor: string, seed: number): void {
    ctx.fillStyle = baseColor;
    ctx.fillRect(x, y, width, height);
    ctx.fillStyle = this.hexAlpha(topColor, 0.28);
    ctx.fillRect(x + 2, y + 2, width - 4, height - 4);
    ctx.fillStyle = seed % 2 === 0 ? 'rgba(255,255,255,0.07)' : 'rgba(0,0,0,0.05)';
    ctx.fillRect(x + width * 0.10, y + height * 0.12, width * 0.55, height * 0.12);
    ctx.fillStyle = 'rgba(50, 95, 28, 0.18)';
    ctx.fillRect(x, y + height - 2, width, 2);
  }

  private drawRiver3D(ctx: CanvasRenderingContext2D, riverTop: number, riverBottom: number): void {
    const waterGradient = ctx.createLinearGradient(0, riverTop, 0, riverBottom);
    waterGradient.addColorStop(0, '#30333a');
    waterGradient.addColorStop(0.5, '#202329');
    waterGradient.addColorStop(1, '#111317');
    ctx.fillStyle = waterGradient;
    ctx.fillRect(0, riverTop, this.BATTLEFIELD_WIDTH, riverBottom - riverTop);
    ctx.fillStyle = '#111111';
    ctx.fillRect(0, riverTop - 4, this.BATTLEFIELD_WIDTH, 4);
    ctx.fillRect(0, riverBottom, this.BATTLEFIELD_WIDTH, 4);
    ctx.fillStyle = 'rgba(255, 111, 0, 0.55)';
    ctx.fillRect(0, riverTop + 6, this.BATTLEFIELD_WIDTH, 2);
    ctx.fillRect(0, riverBottom - 8, this.BATTLEFIELD_WIDTH, 2);
  }

  private drawBridge3D(ctx: CanvasRenderingContext2D, bridgeX: number): void {
    const x = this.gridToPixelX(bridgeX - this.BRIDGE_HALF_WIDTH);
    const y = this.gridToPixelY(9) - 5;
    const width = this.gridToPixelX(this.BRIDGE_HALF_WIDTH * 2);
    const height = this.gridToPixelY(1) + 10;
    ctx.fillStyle = '#202124';
    ctx.fillRect(x - 3, y, width + 6, height);
    ctx.fillStyle = '#6a625a';
    ctx.fillRect(x, y + 2, width, height - 4);
    for (let index = 0; index < 5; index++) {
      ctx.fillStyle = index % 2 === 0 ? '#80766d' : '#4f4740';
      ctx.fillRect(x + index * width / 5, y + 2, width / 5 - 1, height - 4);
    }
  }

  private draw3DTraps(ctx: CanvasRenderingContext2D): void {
    for (const trap of this.traps) {
      const x = this.gridToPixelX(trap.x);
      const y = this.gridToPixelY(trap.y);
      const radius = this.gridToPixelX(trap.radius);
      ctx.beginPath();
      ctx.arc(x, y, radius, 0, Math.PI * 2);
      ctx.fillStyle = this.hexAlpha(trap.color, trap.triggered ? 0.28 : 0.16);
      ctx.fill();
      ctx.strokeStyle = trap.color;
      ctx.lineWidth = 2;
      ctx.stroke();
      if (!trap.triggered) {
        this.drawDiamond(ctx, x, y - 2, 8, trap.color, '#ffffff');
      }
    }
  }

  private draw3DProjectiles(ctx: CanvasRenderingContext2D): void {
    for (const proj of this.projectiles) {
      const x = this.gridToPixelX(this.getProjectileX(proj));
      const y = this.gridToPixelY(this.getProjectileY(proj));
      ctx.save();
      if (proj.type === 'arrow') {
        ctx.translate(x, y);
        ctx.rotate(Math.atan2(proj.targetY - proj.y, proj.targetX - proj.x));
        this.drawPoly(ctx, [
          { x: -8, y: -2 }, { x: 8, y: -2 }, { x: 12, y: 0 }, { x: 8, y: 2 }, { x: -8, y: 2 }
        ], proj.color);
      } else {
        ctx.beginPath();
        ctx.arc(x, y, proj.type === 'bolt' ? 5 : 8, 0, Math.PI * 2);
        ctx.fillStyle = proj.color;
        ctx.shadowBlur = 8;
        ctx.shadowColor = proj.color;
        ctx.fill();
      }
      ctx.restore();
    }
  }

  private draw3DEffects(ctx: CanvasRenderingContext2D): void {
    for (const effect of this.effects) {
      const progress = this.getEffectProgress(effect);
      const x = this.gridToPixelX(effect.x);
      const y = this.gridToPixelY(effect.y);
      const radius = this.gridToPixelX(effect.radius) * (0.35 + progress);
      if (effect.type === 'projectile') {
        const px = this.gridToPixelX(this.getEffectInterpolatedX(effect));
        const py = this.gridToPixelY(this.getEffectInterpolatedY(effect));
        ctx.beginPath();
        ctx.arc(px, py, 5, 0, Math.PI * 2);
        ctx.fillStyle = effect.color;
        ctx.fill();
      } else if (effect.type === 'stun' || effect.type === 'burn' || effect.type === 'freeze' || effect.type === 'heal') {
        ctx.fillStyle = effect.color;
        ctx.font = 'bold 14px sans-serif';
        ctx.textAlign = 'center';
        ctx.fillText(effect.type === 'heal' ? '+' : effect.type === 'burn' ? '火' : effect.type === 'freeze' ? '冰' : '晕', x, y - 25 - progress * 10);
      } else {
        ctx.beginPath();
        ctx.arc(x, y, radius, 0, Math.PI * 2);
        ctx.fillStyle = this.hexAlpha(effect.color, 0.28 * (1 - progress));
        ctx.fill();
        ctx.strokeStyle = this.hexAlpha('#ffffff', 0.42 * (1 - progress));
        ctx.lineWidth = 2;
        ctx.stroke();
      }
    }
  }

  private draw3DTowers(ctx: CanvasRenderingContext2D): void {
    const visibleTowers = this.towers.filter((tower: TowerUI) => !tower.isDead);
    for (const tower of visibleTowers) {
      const x = this.gridToPixelX(tower.x);
      const y = this.getTowerRenderY(tower);
      if (tower.type === 'king') {
        this.drawKingTower3D(ctx, tower, x, y);
      } else {
        this.drawPrincessTower3D(ctx, tower, x, y);
      }
      this.drawHealthBar(ctx, x, y - this.getTowerSize(tower) * 1.05, this.getTowerSize(tower) * 1.15, 6, this.getTowerHealthRatio(tower), this.getTowerHealthColor(tower));
    }
  }

  private getTowerRenderY(tower: TowerUI): number {
    const rawY = this.gridToPixelY(tower.y);
    const drawSize = tower.type === 'king' ? 58 : 44;
    const minY = drawSize * 1.02;
    const maxY = this.BATTLEFIELD_HEIGHT - drawSize * 0.58;
    return Math.max(minY, Math.min(maxY, rawY));
  }

  private drawPrincessTower3D(ctx: CanvasRenderingContext2D, tower: TowerUI, x: number, y: number): void {
    const size = 44;
    const teamColor = tower.team === 'player' ? '#2f80c9' : '#c4473d';
    const roofColor = tower.team === 'player' ? '#2b74b7' : '#b94636';
    const dark = this.mixHexColor(teamColor, '#000000', 0.34);
    const light = this.mixHexColor(teamColor, '#ffffff', 0.25);
    this.drawShadow(ctx, x, y + size * 0.48, size * 0.62, size * 0.18);
    this.drawPrism(ctx, x, y + size * 0.20, size * 0.96, size * 0.74, '#9aa5ad', '#5f6d78', '#d8dee2');
    this.drawPrism(ctx, x, y + size * 0.03, size * 0.78, size * 0.44, teamColor, dark, light);
    this.drawPrism(ctx, x, y - size * 0.30, size * 0.70, size * 0.28, '#c49a6c', '#806142', '#f0c28c');
    this.drawPoly(ctx, [
      { x: x - size * 0.44, y: y - size * 0.20 },
      { x: x - size * 0.26, y: y - size * 0.48 },
      { x: x + size * 0.26, y: y - size * 0.48 },
      { x: x + size * 0.44, y: y - size * 0.20 },
      { x: x, y: y - size * 0.02 }
    ], roofColor);
    this.drawPoly(ctx, [
      { x: x - size * 0.18, y: y - size * 0.42 },
      { x: x + size * 0.18, y: y - size * 0.42 },
      { x: x + size * 0.12, y: y - size * 0.16 },
      { x: x - size * 0.12, y: y - size * 0.16 }
    ], '#263238');
    ctx.fillStyle = '#4a3425';
    ctx.fillRect(x - size * 0.07, y - size * 0.64, size * 0.14, size * 0.24);
    ctx.beginPath();
    ctx.arc(x, y - size * 0.68, size * 0.16, 0, Math.PI * 2);
    ctx.fillStyle = '#222831';
    ctx.fill();
    ctx.strokeStyle = '#f3c546';
    ctx.lineWidth = 3;
    ctx.stroke();
    this.drawCrown(ctx, x, y + size * 0.05, size * 0.17);
  }

  private drawKingTower3D(ctx: CanvasRenderingContext2D, tower: TowerUI, x: number, y: number): void {
    const size = 58;
    const teamColor = tower.team === 'player' ? '#2468b2' : '#a93226';
    const dark = this.mixHexColor(teamColor, '#000000', 0.36);
    const light = this.mixHexColor(teamColor, '#ffffff', 0.26);
    this.drawShadow(ctx, x, y + size * 0.50, size * 0.75, size * 0.20);
    this.drawPrism(ctx, x, y + size * 0.30, size * 1.05, size * 0.58, '#8d969e', '#58636c', '#d4d9dd');
    this.drawPrism(ctx, x, y + size * 0.06, size * 0.92, size * 0.62, teamColor, dark, light);
    this.drawPrism(ctx, x, y - size * 0.38, size * 0.82, size * 0.34, '#c49a6c', '#806142', '#f0c28c');
    ctx.fillStyle = '#263238';
    ctx.fillRect(x - size * 0.09, y - size * 0.82, size * 0.18, size * 0.38);
    ctx.beginPath();
    ctx.arc(x, y - size * 0.90, size * 0.18, 0, Math.PI * 2);
    ctx.fillStyle = '#20242a';
    ctx.fill();
    ctx.strokeStyle = '#f3c546';
    ctx.lineWidth = 4;
    ctx.stroke();
    this.drawPoly(ctx, [
      { x: x - size * 0.30, y: y - size * 0.10 },
      { x: x - size * 0.54, y: y + size * 0.12 },
      { x: x - size * 0.42, y: y + size * 0.33 },
      { x: x - size * 0.20, y: y + size * 0.10 }
    ], '#f0c5a0');
    this.drawPoly(ctx, [
      { x: x + size * 0.30, y: y - size * 0.10 },
      { x: x + size * 0.54, y: y + size * 0.12 },
      { x: x + size * 0.42, y: y + size * 0.33 },
      { x: x + size * 0.20, y: y + size * 0.10 }
    ], '#f0c5a0');
    this.drawPoly(ctx, [
      { x: x - size * 0.28, y: y - size * 0.02 },
      { x: x + size * 0.28, y: y - size * 0.02 },
      { x: x + size * 0.20, y: y + size * 0.32 },
      { x: x - size * 0.20, y: y + size * 0.32 }
    ], '#7b2d25');
    this.drawDiamond(ctx, x, y - size * 0.22, size * 0.27, '#f4c49e', '#5d2f24');
    this.drawCrown(ctx, x, y - size * 0.47, size * 0.25);
    ctx.fillStyle = '#f7e6d2';
    ctx.fillRect(x - size * 0.14, y - size * 0.19, size * 0.08, size * 0.04);
    ctx.fillRect(x + size * 0.06, y - size * 0.19, size * 0.08, size * 0.04);
    ctx.fillStyle = '#2c1a16';
    ctx.fillRect(x - size * 0.10, y - size * 0.03, size * 0.20, size * 0.04);
  }

  private drawCrown(ctx: CanvasRenderingContext2D, x: number, y: number, size: number): void {
    this.drawPoly(ctx, [
      { x: x - size, y: y + size * 0.28 },
      { x: x - size * 0.72, y: y - size * 0.52 },
      { x: x - size * 0.24, y: y + size * 0.02 },
      { x: x, y: y - size * 0.72 },
      { x: x + size * 0.24, y: y + size * 0.02 },
      { x: x + size * 0.72, y: y - size * 0.52 },
      { x: x + size, y: y + size * 0.28 }
    ], '#f1c40f');
    ctx.fillStyle = '#b8870b';
    ctx.fillRect(x - size * 0.88, y + size * 0.18, size * 1.76, size * 0.28);
  }

  private draw3DUnits(ctx: CanvasRenderingContext2D): void {
    const visibleUnits = this.units.filter((unit: Unit) => !unit.isDead);
    for (const unit of visibleUnits) {
      const x = this.gridToPixelX(unit.x);
      const y = this.gridToPixelY(unit.y);
      const size = unit.cardId === 'cavalry' ? 31 : 27;
      ctx.save();
      ctx.translate(x, y);
      ctx.rotate(unit.facingAngle + Math.PI / 2);
      const spawnScale = this.isAttackingNow(unit) ? 1.12 : this.getSpawnScale(unit);
      ctx.scale(spawnScale, spawnScale);
      this.drawShadow(ctx, 0, size * 0.35, size * 0.42, size * 0.12);
      if (unit.chargeBonus > 0 && unit.chargeTicks > 30) {
        ctx.beginPath();
        ctx.arc(0, 0, size * 0.62, 0, Math.PI * 2);
        ctx.fillStyle = 'rgba(255,215,0,0.20)';
        ctx.fill();
      }
      if (unit.isHero) {
        ctx.beginPath();
        ctx.arc(0, 0, size * 0.68, 0, Math.PI * 2);
        ctx.strokeStyle = '#FFD700';
        ctx.lineWidth = 2;
        ctx.stroke();
      }
      const style: UnitRenderStyle = {
        body: this.getUnitColor(unit.cardId),
        accent: this.getUnitAccentColor(unit.cardId),
        silhouette: this.getUnitSilhouette(unit.cardId)
      };
      this.drawLowPolyHero(ctx, 0, 0, size, unit.team === 'player', style, unit.cardId);
      if (unit.isFlying) {
        ctx.fillStyle = 'rgba(255,255,255,0.68)';
        ctx.fillRect(-8, -14, 16, 2);
        ctx.fillRect(-8, 12, 16, 2);
      }
      if (this.isAttackingNow(unit)) {
        ctx.beginPath();
        ctx.arc(0, 0, size * 0.72, 0, Math.PI * 2);
        ctx.fillStyle = 'rgba(255,255,255,0.28)';
        ctx.fill();
      }
      ctx.restore();
      this.drawHealthBar(ctx, x, y - size * 0.95, size * 1.05, 4, this.getHealthRatio(unit), unit.team === 'player' ? '#2ecc71' : '#e74c3c');
      if (unit.shield > 0) {
        this.drawHealthBar(ctx, x, y - size * 1.12, size * 1.05, 2, Math.min(1, unit.shield / unit.maxHealth), '#3498DB');
      }
      const icons = this.getStatusIcons(unit);
      if (icons.length > 0) {
        ctx.fillStyle = '#ffffff';
        ctx.font = 'bold 10px sans-serif';
        ctx.textAlign = 'center';
        ctx.fillText(icons.map((icon: string) => icon.substring(0, 1)).join(' '), x, y - size * 1.35);
      }
    }
  }

  private drawHealthBar(ctx: CanvasRenderingContext2D, x: number, y: number, width: number, height: number, ratio: number, color: string): void {
    ctx.fillStyle = '#1f2529';
    ctx.fillRect(x - width / 2, y, width, height);
    ctx.fillStyle = color;
    ctx.fillRect(x - width / 2, y, width * Math.max(0, Math.min(1, ratio)), height);
  }

  private drawShadow(ctx: CanvasRenderingContext2D, x: number, y: number, radiusX: number, radiusY: number): void {
    ctx.beginPath();
    ctx.ellipse(x, y, radiusX, radiusY, 0, 0, Math.PI * 2);
    ctx.fillStyle = 'rgba(0,0,0,0.25)';
    ctx.fill();
  }

  private drawLowPolyHero(
    ctx: CanvasRenderingContext2D,
    x: number,
    y: number,
    size: number,
    isPlayer: boolean,
    style: UnitRenderStyle,
    cardId: string
  ): void {
    const teamRim = isPlayer ? '#8ad1ff' : '#ff9a8b';
    const faceColor = this.getUnitFaceColor(cardId);
    const darkBody = this.mixHexColor(style.body, '#000000', 0.34);
    const lightBody = this.mixHexColor(style.body, '#ffffff', 0.24);
    if (cardId === 'warrior') {
      this.drawPrism(ctx, x + size * 0.02, y + size * 0.07, size * 0.54, size * 0.70, '#6d4c41', '#3e2723', '#a1887f');
      this.drawPrism(ctx, x - size * 0.43, y + size * 0.05, size * 0.42, size * 0.72, '#b0bec5', '#607d8b', '#eceff1');
      this.drawPoly(ctx, [
        { x: x - size * 0.65, y: y - size * 0.10 },
        { x: x - size * 0.43, y: y - size * 0.38 },
        { x: x - size * 0.17, y: y - size * 0.10 },
        { x: x - size * 0.24, y: y + size * 0.38 },
        { x: x - size * 0.46, y: y + size * 0.55 },
        { x: x - size * 0.65, y: y + size * 0.30 }
      ], '#90a4ae');
      this.drawDiamond(ctx, x - size * 0.43, y + size * 0.02, size * 0.11, '#fdd835', '#455a64');
      this.drawDiamond(ctx, x + size * 0.04, y - size * 0.46, size * 0.28, faceColor, '#455a64');
      this.drawPoly(ctx, [
        { x: x + size * 0.20, y: y - size * 0.08 },
        { x: x + size * 0.74, y: y - size * 0.46 },
        { x: x + size * 0.82, y: y - size * 0.36 },
        { x: x + size * 0.28, y: y + size * 0.12 }
      ], '#d7ccc8');
      this.drawPoly(ctx, [
        { x: x + size * 0.74, y: y - size * 0.46 },
        { x: x + size * 0.96, y: y - size * 0.60 },
        { x: x + size * 0.82, y: y - size * 0.36 }
      ], '#f5f5f5');
      this.drawLegs(ctx, x - size * 0.02, y + size * 0.36, size, '#3e2723');
      return;
    }
    if (cardId === 'archer') {
      this.drawPrism(ctx, x - size * 0.14, y + size * 0.10, size * 0.38, size * 0.62, '#2e7d32', '#1b5e20', '#81c784');
      this.drawDiamond(ctx, x - size * 0.16, y - size * 0.42, size * 0.22, faceColor, '#1b5e20');
      this.drawPoly(ctx, [
        { x: x - size * 0.34, y: y - size * 0.60 },
        { x: x - size * 0.16, y: y - size * 0.78 },
        { x: x + size * 0.02, y: y - size * 0.60 },
        { x: x - size * 0.16, y: y - size * 0.55 }
      ], '#2e7d32');
      ctx.beginPath();
      ctx.arc(x + size * 0.42, y - size * 0.02, size * 0.46, -Math.PI * 0.72, Math.PI * 0.72);
      ctx.strokeStyle = '#6d4c41';
      ctx.lineWidth = 3;
      ctx.stroke();
      this.drawPoly(ctx, [
        { x: x + size * 0.12, y: y - size * 0.46 },
        { x: x + size * 0.17, y: y - size * 0.46 },
        { x: x + size * 0.17, y: y + size * 0.46 },
        { x: x + size * 0.12, y: y + size * 0.46 }
      ], '#f5f5f5');
      this.drawPoly(ctx, [
        { x: x - size * 0.06, y: y - size * 0.04 },
        { x: x + size * 0.54, y: y - size * 0.04 },
        { x: x + size * 0.68, y: y - size * 0.12 },
        { x: x + size * 0.54, y: y + size * 0.04 },
        { x: x - size * 0.06, y: y + size * 0.04 }
      ], '#eeeeee');
      this.drawPoly(ctx, [
        { x: x - size * 0.36, y: y + size * 0.00 },
        { x: x - size * 0.58, y: y + size * 0.18 },
        { x: x - size * 0.42, y: y + size * 0.30 },
        { x: x - size * 0.20, y: y + size * 0.14 }
      ], '#5d4037');
      this.drawLegs(ctx, x - size * 0.02, y + size * 0.34, size * 0.88, '#2e3d22');
      return;
    }
    if (cardId === 'monk') {
      this.drawPrism(ctx, x, y + size * 0.12, size * 0.70, size * 0.66, '#d6a51d', '#8d5a00', '#fff176');
      this.drawPoly(ctx, [
        { x: x - size * 0.24, y: y - size * 0.12 },
        { x: x, y: y - size * 0.02 },
        { x: x + size * 0.24, y: y - size * 0.12 },
        { x: x + size * 0.18, y: y + size * 0.42 },
        { x: x - size * 0.18, y: y + size * 0.42 }
      ], '#b7791f');
      ctx.beginPath();
      ctx.arc(x, y - size * 0.43, size * 0.24, 0, Math.PI * 2);
      ctx.fillStyle = faceColor;
      ctx.fill();
      ctx.beginPath();
      ctx.arc(x, y - size * 0.54, size * 0.10, 0, Math.PI * 2);
      ctx.fillStyle = '#fff3c4';
      ctx.fill();
      this.drawPoly(ctx, [
        { x: x - size * 0.40, y: y - size * 0.12 },
        { x: x - size * 0.78, y: y - size * 0.24 },
        { x: x - size * 0.88, y: y - size * 0.05 },
        { x: x - size * 0.36, y: y + size * 0.18 }
      ], '#b7791f');
      this.drawDiamond(ctx, x - size * 0.90, y - size * 0.06, size * 0.16, '#f8d9b0', '#6d4c41');
      this.drawPoly(ctx, [
        { x: x + size * 0.40, y: y - size * 0.12 },
        { x: x + size * 0.78, y: y - size * 0.24 },
        { x: x + size * 0.88, y: y - size * 0.05 },
        { x: x + size * 0.36, y: y + size * 0.18 }
      ], '#b7791f');
      this.drawDiamond(ctx, x + size * 0.90, y - size * 0.06, size * 0.16, '#f8d9b0', '#6d4c41');
      this.drawLegs(ctx, x, y + size * 0.31, size, '#6d4c41');
      return;
    }
    if (style.silhouette === 'horse') {
      this.drawPrism(ctx, x - size * 0.14, y + size * 0.18, size * 1.05, size * 0.44, '#8d5524', '#4e342e', '#c08457');
      this.drawPoly(ctx, [
        { x: x + size * 0.35, y: y - size * 0.02 },
        { x: x + size * 0.62, y: y - size * 0.18 },
        { x: x + size * 0.55, y: y + size * 0.15 },
        { x: x + size * 0.28, y: y + size * 0.15 }
      ], '#4e342e');
      this.drawPrism(ctx, x - size * 0.02, y - size * 0.18, size * 0.34, size * 0.34, teamRim, '#34495e', '#ecf0f1');
      this.drawDiamond(ctx, x + size * 0.15, y - size * 0.43, size * 0.24, faceColor, '#2c3e50');
      this.drawPoly(ctx, [
        { x: x + size * 0.10, y: y - size * 0.25 },
        { x: x + size * 0.92, y: y - size * 0.72 },
        { x: x + size * 1.00, y: y - size * 0.62 },
        { x: x + size * 0.18, y: y - size * 0.08 }
      ], '#d7ccc8');
      this.drawLegs(ctx, x - size * 0.18, y + size * 0.32, size, '#3e2723');
      this.drawLegs(ctx, x + size * 0.16, y + size * 0.32, size * 0.86, '#3e2723');
      return;
    }
    this.drawPrism(ctx, x, y + size * 0.03, size * 0.60, size * 0.70, style.body, darkBody, lightBody);
    this.drawPoly(ctx, [
      { x: x - size * 0.30, y: y + size * 0.00 },
      { x: x - size * 0.50, y: y + size * 0.20 },
      { x: x - size * 0.36, y: y + size * 0.36 },
      { x: x - size * 0.20, y: y + size * 0.18 }
    ], '#5d4037');
    this.drawPoly(ctx, [
      { x: x + size * 0.30, y: y + size * 0.00 },
      { x: x + size * 0.50, y: y + size * 0.18 },
      { x: x + size * 0.36, y: y + size * 0.34 },
      { x: x + size * 0.20, y: y + size * 0.16 }
    ], '#5d4037');
    this.drawDiamond(ctx, x, y - size * 0.36, size * 0.36, faceColor, '#263238');
    this.drawLegs(ctx, x - size * 0.02, y + size * 0.34, size, '#3e2723');
    this.drawUnitSignature(ctx, x, y, size, style, cardId);
    if (style.silhouette === 'shield') {
      this.drawPrism(ctx, x - size * 0.48, y + size * 0.06, size * 0.22, size * 0.42, '#b0bec5', '#607d8b', '#eceff1');
      this.drawPoly(ctx, [
        { x: x + size * 0.18, y: y - size * 0.02 },
        { x: x + size * 0.58, y: y - size * 0.16 },
        { x: x + size * 0.62, y: y - size * 0.08 },
        { x: x + size * 0.22, y: y + size * 0.08 }
      ], '#d7ccc8');
    } else if (style.silhouette === 'bow') {
      ctx.beginPath();
      ctx.arc(x + size * 0.44, y - size * 0.03, size * 0.20, -Math.PI * 0.7, Math.PI * 0.7);
      ctx.strokeStyle = '#6d4c41';
      ctx.lineWidth = 3;
      ctx.stroke();
      this.drawPoly(ctx, [
        { x: x + size * 0.30, y: y - size * 0.22 },
        { x: x + size * 0.34, y: y - size * 0.22 },
        { x: x + size * 0.34, y: y + size * 0.22 },
        { x: x + size * 0.30, y: y + size * 0.22 }
      ], '#f5f5f5');
    } else if (style.silhouette === 'staff') {
      this.drawPoly(ctx, [
        { x: x + size * 0.42, y: y - size * 0.62 },
        { x: x + size * 0.50, y: y - size * 0.62 },
        { x: x + size * 0.48, y: y + size * 0.18 },
        { x: x + size * 0.40, y: y + size * 0.18 }
      ], '#8d6e63');
      this.drawDiamond(ctx, x + size * 0.46, y - size * 0.70, size * 0.14, style.accent, '#fdd835');
    }
  }

  private drawUnitSignature(ctx: CanvasRenderingContext2D, x: number, y: number, size: number, style: UnitRenderStyle, cardId: string): void {
    if (cardId === 'barbarians') {
      this.drawDiamond(ctx, x, y - size * 0.72, size * 0.16, '#ffd166', '#8d5524');
      this.drawPoly(ctx, [{ x: x + size * 0.18, y: y - size * 0.02 }, { x: x + size * 0.64, y: y - size * 0.36 }, { x: x + size * 0.72, y: y - size * 0.24 }, { x: x + size * 0.26, y: y + size * 0.12 }], '#d7ccc8');
    } else if (cardId === 'elf_archer' || cardId === 'princess') {
      this.drawDiamond(ctx, x, y - size * 0.66, size * 0.12, cardId === 'princess' ? '#f8c8dc' : '#9cff7a', style.accent);
    } else if (cardId === 'witch' || cardId === 'wizard' || cardId === 'ice_wizard') {
      this.drawPoly(ctx, [{ x: x - size * 0.34, y: y - size * 0.58 }, { x: x, y: y - size * 0.92 }, { x: x + size * 0.34, y: y - size * 0.58 }], cardId === 'witch' ? '#3c1458' : cardId === 'ice_wizard' ? '#bdefff' : '#1f6feb');
      this.drawDiamond(ctx, x + size * 0.46, y - size * 0.70, size * 0.16, style.accent, '#ffffff');
    } else if (cardId === 'valkyrie') {
      this.drawPoly(ctx, [{ x: x + size * 0.20, y: y - size * 0.10 }, { x: x + size * 0.70, y: y - size * 0.34 }, { x: x + size * 0.78, y: y - size * 0.20 }, { x: x + size * 0.28, y: y + size * 0.10 }], '#cfd8dc');
      this.drawPoly(ctx, [{ x: x + size * 0.58, y: y - size * 0.50 }, { x: x + size * 0.90, y: y - size * 0.32 }, { x: x + size * 0.70, y: y - size * 0.08 }], '#b0bec5');
    } else if (cardId === 'skeletons') {
      this.drawPoly(ctx, [{ x: x - size * 0.12, y: y - size * 0.08 }, { x: x + size * 0.50, y: y - size * 0.28 }, { x: x + size * 0.56, y: y - size * 0.18 }, { x: x - size * 0.06, y: y + size * 0.04 }], '#d7ccc8');
    } else if (cardId === 'mini_pekka' || cardId === 'pekka') {
      this.drawPrism(ctx, x, y - size * 0.08, size * (cardId === 'pekka' ? 0.78 : 0.62), size * 0.56, '#273746', '#111820', '#80deea');
      this.drawDiamond(ctx, x, y - size * 0.48, size * 0.28, '#1b2631', '#80deea');
    } else if (cardId === 'giant_skeleton' || cardId === 'giant' || cardId === 'royal_giant') {
      this.drawPrism(ctx, x, y + size * 0.02, size * 0.88, size * 0.86, style.body, this.mixHexColor(style.body, '#000000', 0.28), this.mixHexColor(style.body, '#ffffff', 0.18));
      if (cardId === 'giant_skeleton') this.drawDiamond(ctx, x + size * 0.42, y + size * 0.10, size * 0.20, '#263238', '#90a4ae');
      if (cardId === 'royal_giant') this.drawCrown(ctx, x, y - size * 0.70, size * 0.20);
    } else if (cardId === 'baby_dragon') {
      this.drawPoly(ctx, [{ x: x - size * 0.34, y: y - size * 0.12 }, { x: x - size * 0.78, y: y - size * 0.38 }, { x: x - size * 0.54, y: y + size * 0.08 }], '#66bb6a');
      this.drawPoly(ctx, [{ x: x + size * 0.34, y: y - size * 0.12 }, { x: x + size * 0.78, y: y - size * 0.38 }, { x: x + size * 0.54, y: y + size * 0.08 }], '#66bb6a');
    } else if (cardId === 'musketeer') {
      this.drawPoly(ctx, [{ x: x + size * 0.20, y: y - size * 0.12 }, { x: x + size * 0.82, y: y - size * 0.18 }, { x: x + size * 0.84, y: y - size * 0.08 }, { x: x + size * 0.20, y: y + size * 0.02 }], '#4e342e');
    } else if (cardId === 'bomber') {
      this.drawDiamond(ctx, x + size * 0.50, y - size * 0.20, size * 0.20, '#202124', '#607d8b');
      ctx.fillStyle = '#ff7043';
      ctx.fillRect(x + size * 0.58, y - size * 0.44, size * 0.08, size * 0.18);
    } else if (cardId === 'minions') {
      this.drawPoly(ctx, [{ x: x - size * 0.28, y: y - size * 0.14 }, { x: x - size * 0.70, y: y - size * 0.32 }, { x: x - size * 0.48, y: y + size * 0.10 }], '#7c6cff');
      this.drawPoly(ctx, [{ x: x + size * 0.28, y: y - size * 0.14 }, { x: x + size * 0.70, y: y - size * 0.32 }, { x: x + size * 0.48, y: y + size * 0.10 }], '#7c6cff');
    }
  }

  private drawPrism(ctx: CanvasRenderingContext2D, cx: number, cy: number, width: number, height: number, front: string, side: string, top: string): void {
    const halfWidth = width / 2;
    const halfHeight = height / 2;
    const depth = Math.min(width, height) * 0.22;
    this.drawPoly(ctx, [
      { x: cx - halfWidth, y: cy - halfHeight + depth },
      { x: cx, y: cy - halfHeight },
      { x: cx + halfWidth, y: cy - halfHeight + depth },
      { x: cx, y: cy - halfHeight + depth * 1.8 }
    ], top);
    this.drawPoly(ctx, [
      { x: cx, y: cy - halfHeight + depth * 1.8 },
      { x: cx + halfWidth, y: cy - halfHeight + depth },
      { x: cx + halfWidth * 0.82, y: cy + halfHeight },
      { x: cx, y: cy + halfHeight + depth }
    ], side);
    this.drawPoly(ctx, [
      { x: cx - halfWidth, y: cy - halfHeight + depth },
      { x: cx, y: cy - halfHeight + depth * 1.8 },
      { x: cx, y: cy + halfHeight + depth },
      { x: cx - halfWidth * 0.82, y: cy + halfHeight }
    ], front);
  }

  private drawDiamond(ctx: CanvasRenderingContext2D, cx: number, cy: number, size: number, fill: string, cap: string): void {
    this.drawPoly(ctx, [
      { x: cx, y: cy - size },
      { x: cx + size * 0.72, y: cy - size * 0.12 },
      { x: cx + size * 0.46, y: cy + size * 0.74 },
      { x: cx - size * 0.52, y: cy + size * 0.70 },
      { x: cx - size * 0.72, y: cy - size * 0.08 }
    ], fill);
    this.drawPoly(ctx, [
      { x: cx - size * 0.54, y: cy - size * 0.28 },
      { x: cx, y: cy - size },
      { x: cx + size * 0.54, y: cy - size * 0.28 },
      { x: cx + size * 0.38, y: cy - size * 0.02 },
      { x: cx - size * 0.38, y: cy - size * 0.02 }
    ], cap);
  }

  private drawLegs(ctx: CanvasRenderingContext2D, cx: number, cy: number, size: number, color: string): void {
    this.drawPoly(ctx, [
      { x: cx - size * 0.16, y: cy - size * 0.02 },
      { x: cx - size * 0.03, y: cy - size * 0.02 },
      { x: cx - size * 0.06, y: cy + size * 0.30 },
      { x: cx - size * 0.20, y: cy + size * 0.30 }
    ], color);
    this.drawPoly(ctx, [
      { x: cx + size * 0.06, y: cy - size * 0.02 },
      { x: cx + size * 0.19, y: cy - size * 0.02 },
      { x: cx + size * 0.22, y: cy + size * 0.30 },
      { x: cx + size * 0.08, y: cy + size * 0.30 }
    ], color);
  }

  private drawPoly(ctx: CanvasRenderingContext2D, points: GridPosition[], fill: string): void {
    if (points.length === 0) return;
    ctx.beginPath();
    ctx.moveTo(points[0].x, points[0].y);
    for (let index = 1; index < points.length; index++) {
      ctx.lineTo(points[index].x, points[index].y);
    }
    ctx.closePath();
    ctx.fillStyle = fill;
    ctx.fill();
  }

  private mixHexColor(baseColor: string, targetColor: string, amount: number): string {
    const base = this.parseHexColor(baseColor);
    const target = this.parseHexColor(targetColor);
    const red = Math.round(base.red + (target.red - base.red) * amount);
    const green = Math.round(base.green + (target.green - base.green) * amount);
    const blue = Math.round(base.blue + (target.blue - base.blue) * amount);
    return `rgb(${red}, ${green}, ${blue})`;
  }

  private parseHexColor(color: string): RgbColor {
    const hex = color.replace('#', '');
    return {
      red: parseInt(hex.substring(0, 2), 16),
      green: parseInt(hex.substring(2, 4), 16),
      blue: parseInt(hex.substring(4, 6), 16)
    };
  }

  build() {
    Column() {
      this.buildTopBar();
      this.buildBattlefield();
    }
    .width('100%')
    .height('100%');
  }

  @Builder
  buildTopBar() {
    Row() {
      if (this.selectedCardId !== '') {
        Text(this.getCard(this.selectedCardId)?.type === 'spell' ? '全图释放' : '点击战场放置')
          .fontSize(13)
          .fontColor('#FFD700');
        Blank();
      }

      Blank();

      Text(`${Math.floor(this.battleTime / 60)}:${Math.floor(this.battleTime % 60).toString().padStart(2, '0')}`)
        .fontSize(16)
        .fontColor('#FFFFFF')
        .fontWeight(FontWeight.Bold);
    }
    .width('100%')
    .height(this.TOP_BAR_HEIGHT)
    .backgroundColor('#1a1a2e')
    .padding({ left: 12, right: 12 });
  }

  @Builder
  buildBattlefield() {
    Stack() {
      Canvas(this.canvasRenderer)
        .width('100%')
        .height('100%')
        .backgroundColor('#223126')
        .onReady(() => {
          this.onCanvasReady();
        });
      this.buildSelectedPreview();

      if (this.gameOver) {
        this.buildGameOverOverlay();
      }
    }
    .width('100%')
    .height('100%')
    .layoutWeight(1)
    .onClick((event: ClickEvent) => {
      if (this.selectedCardId !== '' && !this.gameOver) {
        const touchX = event.x ?? 0;
        const touchY = event.y ?? 0;
        const gridPosition = this.screenToGrid(touchX, touchY);
        const gridX = gridPosition.x;
        const gridY = gridPosition.y;
        const cardType = this.getCard(this.selectedCardId)?.type ?? 'unit';
        if (cardType === 'spell') {
          if (gridY >= 0 && gridY <= this.GRID_ROWS && gridX >= 0 && gridX <= this.GRID_COLS) {
            this.onBattlefieldTap(gridX, gridY);
          }
        } else {
          if (gridY >= 9.5 && gridY <= this.GRID_ROWS && gridX >= 0 && gridX <= this.GRID_COLS) {
            this.onBattlefieldTap(gridX, gridY);
          }
        }
      }
    });
  }

  @Builder
  buildSelectedPreview() {
    if (this.selectedCardId !== '') {
      if (this.getCard(this.selectedCardId)?.type === 'spell') {
        Rect()
          .width(this.BATTLEFIELD_WIDTH)
          .height(this.BATTLEFIELD_HEIGHT)
          .fill('rgba(255, 215, 0, 0.05)');
        if ((this.getCard(this.selectedCardId)!.radius ?? 0) > 0) {
          Circle()
            .width(this.gridToPixelX(this.getCard(this.selectedCardId)!.radius! * 2))
            .height(this.gridToPixelX(this.getCard(this.selectedCardId)!.radius! * 2))
            .fill('rgba(255, 215, 0, 0.1)')
            .stroke('rgba(255, 215, 0, 0.35)')
            .strokeWidth(2)
            .position({
              x: this.BATTLEFIELD_WIDTH / 2 - this.gridToPixelX(this.getCard(this.selectedCardId)!.radius!),
              y: this.BATTLEFIELD_HEIGHT / 2 - this.gridToPixelX(this.getCard(this.selectedCardId)!.radius!)
            });
        }
      } else {
        Rect()
          .width(this.BATTLEFIELD_WIDTH)
          .height(this.BATTLEFIELD_HEIGHT * 0.5)
          .fill('rgba(255, 215, 0, 0.04)')
          .position({ y: this.BATTLEFIELD_HEIGHT * 0.5 });
        Rect()
          .width(this.BATTLEFIELD_WIDTH - 8)
          .height(this.BATTLEFIELD_HEIGHT * 0.5 - 4)
          .fill('transparent')
          .stroke('rgba(255, 215, 0, 0.2)')
          .strokeWidth(2)
          .position({ x: 4, y: this.BATTLEFIELD_HEIGHT * 0.5 + 2 });
      }
    }
  }

  @Builder
  buildBackground() {
    Stack() {
      Rect()
        .width(this.BATTLEFIELD_WIDTH)
        .height(this.BATTLEFIELD_HEIGHT)
        .fill('#3a4a3a');

      Rect()
        .width(this.BATTLEFIELD_WIDTH)
        .height(this.BATTLEFIELD_HEIGHT - this.gridToPixelY(10))
        .fill('#4a6b4a')
        .position({ y: this.gridToPixelY(10) });

      Rect()
        .width(this.BATTLEFIELD_WIDTH)
        .height(this.gridToPixelY(9))
        .fill('#6b4a4a')
        .position({ y: 0 });

      this.buildGridLines();
    }
  }

  @Builder
  buildGridLines() {
    ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8], (col: number) => {
      Rect()
        .width(1)
        .height(this.BATTLEFIELD_HEIGHT - this.gridToPixelY(10))
        .fill('rgba(0,0,0,0.05)')
        .position({ x: this.gridToPixelX(col), y: this.gridToPixelY(10) });
    }, (col: number) => `col-${col}`);
    ForEach([10, 11, 12, 13, 14, 15, 16, 17, 18], (row: number) => {
      Rect()
        .width(this.BATTLEFIELD_WIDTH)
        .height(1)
        .fill('rgba(0,0,0,0.05)')
        .position({ y: this.gridToPixelY(row) });
    }, (row: number) => `row-${row}`);
  }

  @Builder
  buildRiver() {
    Stack() {
      Rect()
        .width(this.BATTLEFIELD_WIDTH)
        .height(this.gridToPixelY(10) - this.gridToPixelY(9))
        .fill('#1e6f96')
        .position({ y: this.gridToPixelY(9) });

      Rect()
        .width(this.BATTLEFIELD_WIDTH)
        .height(2)
        .fill('#ffffff18')
        .position({ y: this.gridToPixelY(9.2) });
      Rect()
        .width(this.BATTLEFIELD_WIDTH)
        .height(2)
        .fill('#ffffff12')
        .position({ y: this.gridToPixelY(9.5) });
      Rect()
        .width(this.BATTLEFIELD_WIDTH)
        .height(2)
        .fill('#ffffff18')
        .position({ y: this.gridToPixelY(9.8) });

      Rect()
        .width(this.BATTLEFIELD_WIDTH)
        .height(2)
        .fill('#145a7a')
        .position({ y: this.gridToPixelY(9) });
      Rect()
        .width(this.BATTLEFIELD_WIDTH)
        .height(2)
        .fill('#145a7a')
        .position({ y: this.gridToPixelY(10) - 2 });
    }
  }

  @Builder
  buildBridge() {
    Row() {
      this.buildSingleBridge(this.BRIDGE_LEFT_X);
      Blank();
      this.buildSingleBridge(this.BRIDGE_RIGHT_X);
    }
    .width(this.BATTLEFIELD_WIDTH)
    .height(this.gridToPixelY(10) - this.gridToPixelY(9) + 8)
    .position({ y: this.gridToPixelY(9) - 4 });
  }

  @Builder
  buildSingleBridge(bridgeX: number) {
    Rect()
      .width(this.gridToPixelX(2.0))
      .height(this.gridToPixelY(10) - this.gridToPixelY(9) + 8)
      .fill('#A0826D')
      .borderRadius(4)
      .stroke('#7A5E4A')
      .strokeWidth(2)
      .shadow({ radius: 3, color: '#00000040' })
      .position({ x: this.gridToPixelX(bridgeX - this.BRIDGE_HALF_WIDTH) });
  }

  @Builder
  buildTowerItem(tower: TowerUI) {
    Stack() {
      Circle()
        .width(this.getTowerSize(tower) + 8)
        .height(this.getTowerSize(tower) + 8)
        .fill('rgba(0,0,0,0.18)')
        .position({ x: -4, y: 2 });

      Rect()
        .width(this.getTowerSize(tower))
        .height(this.getTowerSize(tower))
        .fill(tower.team === 'player' ? '#2980b9' : '#c0392b')
        .borderRadius(tower.type === 'king' ? 24 : 10)
        .stroke('#f1c40f')
        .strokeWidth(tower.type === 'king' ? 3 : 2)
        .shadow({ radius: 5, color: 'rgba(0,0,0,0.3)' });

      if (tower.type === 'king') {
        Text('♛')
          .fontSize(18)
          .fontColor('#f1c40f')
          .position({ x: this.getTowerSize(tower) / 2 - 9, y: 0 });
      }

      Rect()
        .width(this.getTowerSize(tower) - 8)
        .height(5)
        .fill('#2d3436')
        .borderRadius(3)
        .position({ x: 4, y: 4 });

      Rect()
        .width((this.getTowerSize(tower) - 8) * this.getTowerHealthRatio(tower))
        .height(5)
        .fill(this.getTowerHealthColor(tower))
        .borderRadius(3)
        .position({ x: 4, y: 4 });

      Text(tower.type === 'king' ? '王' : '塔')
        .fontSize(tower.type === 'king' ? 20 : 14)
        .fontColor('#ffffff')
        .fontWeight(FontWeight.Bold)
        .textAlign(TextAlign.Center)
        .width(this.getTowerSize(tower))
        .position({ y: tower.type === 'king' ? 14 : 10 });
    }
    .position({
      x: this.gridToPixelX(tower.x) - this.getTowerSize(tower) / 2,
      y: this.gridToPixelY(tower.y) - this.getTowerSize(tower) / 2
    });
  }

  @Builder
  buildTowers() {
    ForEach(this.towers.filter((tower: TowerUI) => !tower.isDead), (tower: TowerUI) => {
      this.buildTowerItem(tower);
    }, (tower: TowerUI) => `${tower.team}-${tower.type}-${tower.x}-${tower.y}`);
  }

  @Builder
  buildUnitModel(unit: Unit) {
    Stack() {
      Circle()
        .width(36)
        .height(12)
        .fill('rgba(0,0,0,0.28)')
        .position({ x: -1, y: 28 });

      if (this.getUnitSilhouette(unit.cardId) === 'horse') {
        Rect()
          .width(38)
          .height(19)
          .fill(this.hexAlpha(this.getUnitColor(unit.cardId), 0.92))
          .borderRadius(7)
          .position({ x: -2, y: 16 });
        Rect()
          .width(30)
          .height(10)
          .fill(this.getUnitAccentColor(unit.cardId))
          .borderRadius(5)
          .position({ x: 2, y: 12 });
        Rect()
          .width(15)
          .height(16)
          .fill(this.getUnitFaceColor(unit.cardId))
          .borderRadius(4)
          .position({ x: 24, y: 7 });
        Rect()
          .width(7)
          .height(18)
          .fill('#3e2723')
          .borderRadius(3)
          .position({ x: 7, y: 26 });
        Rect()
          .width(7)
          .height(18)
          .fill('#3e2723')
          .borderRadius(3)
          .position({ x: 25, y: 26 });
        Rect()
          .width(10)
          .height(12)
          .fill(unit.team === 'player' ? '#74b9ff' : '#ff7675')
          .borderRadius(3)
          .position({ x: 11, y: 4 });
      } else {
        Rect()
          .width(30)
          .height(24)
          .fill(this.getUnitColor(unit.cardId))
          .borderRadius(7)
          .stroke(unit.team === 'player' ? '#74b9ff' : '#ff7675')
          .strokeWidth(2)
          .shadow({ radius: 5, color: 'rgba(0,0,0,0.35)' })
          .position({ x: 2, y: 15 });
        Rect()
          .width(24)
          .height(8)
          .fill(this.getUnitAccentColor(unit.cardId))
          .borderRadius(4)
          .position({ x: 5, y: 12 });
        Rect()
          .width(30)
          .height(9)
          .fill(this.hexAlpha('#000000', 0.22))
          .borderRadius(4)
          .position({ x: 2, y: 30 });
        Rect()
          .width(18)
          .height(18)
          .fill(this.getUnitFaceColor(unit.cardId))
          .borderRadius(5)
          .stroke('#ffffff99')
          .strokeWidth(1)
          .position({ x: 8, y: 0 });
        Rect()
          .width(16)
          .height(6)
          .fill('#263238')
          .borderRadius(3)
          .position({ x: 9, y: -2 });
        Rect()
          .width(5)
          .height(12)
          .fill('#4e342e')
          .borderRadius(2)
          .position({ x: 5, y: 35 });
        Rect()
          .width(5)
          .height(12)
          .fill('#4e342e')
          .borderRadius(2)
          .position({ x: 24, y: 35 });

        if (this.getUnitSilhouette(unit.cardId) === 'shield') {
          Rect()
            .width(12)
            .height(18)
            .fill('#b0bec5')
            .borderRadius(4)
            .stroke('#eceff1')
            .strokeWidth(1)
            .position({ x: -6, y: 17 });
          Rect()
            .width(20)
            .height(5)
            .fill('#d7ccc8')
            .borderRadius(2)
            .position({ x: 20, y: 18 });
        } else if (this.getUnitSilhouette(unit.cardId) === 'bow') {
          Rect()
            .width(7)
            .height(28)
            .fill('transparent')
            .borderRadius(6)
            .stroke('#6d4c41')
            .strokeWidth(2)
            .position({ x: 29, y: 7 });
          Rect()
            .width(2)
            .height(27)
            .fill('#eeeeee')
            .position({ x: 27, y: 8 });
        } else if (this.getUnitSilhouette(unit.cardId) === 'staff') {
          Rect()
            .width(4)
            .height(34)
            .fill('#8d6e63')
            .borderRadius(2)
            .position({ x: 31, y: -4 });
          Rect()
            .width(10)
            .height(10)
            .fill(this.getUnitAccentColor(unit.cardId))
            .borderRadius(3)
            .rotate({ angle: 45, centerX: '50%', centerY: '50%' })
            .position({ x: 28, y: -10 });
        }
      }

      Circle()
        .width(4)
        .height(4)
        .fill('#263238')
        .position({ x: 13, y: 7 });
      Circle()
        .width(4)
        .height(4)
        .fill('#263238')
        .position({ x: 20, y: 7 });
      Rect()
        .width(7)
        .height(2)
        .fill('#8b5e3c')
        .borderRadius(1)
        .position({ x: 15, y: 13 });
    }
  }

  @Builder
  buildUnitItem(unit: Unit) {
    Stack() {
      Circle()
        .width(unit.isFlying ? 18 : 26)
        .height(unit.isFlying ? 18 : 26)
        .fill('rgba(0,0,0,0.2)')
        .position({ x: unit.isFlying ? 8 : 4, y: unit.isFlying ? 26 : 22 });

      Stack() {
        if (unit.chargeBonus > 0 && unit.chargeTicks > 30) {
          Circle()
            .width(44)
            .height(44)
            .fill('rgba(255, 215, 0, 0.22)')
            .position({ x: -5, y: -5 });
        }

        if (unit.isHero) {
          Circle()
            .width(42)
            .height(42)
            .fill('transparent')
            .stroke('#FFD700')
            .strokeWidth(1.5)
            .position({ x: -4, y: -4 });
        }

        this.buildUnitModel(unit);

        if (unit.isFlying) {
          Rect()
            .width(14)
            .height(3)
            .fill('rgba(255,255,255,0.65)')
            .borderRadius(2)
            .position({ x: 10, y: 5 });
          Rect()
            .width(14)
            .height(3)
            .fill('rgba(255,255,255,0.65)')
            .borderRadius(2)
            .position({ x: 10, y: 26 });
        }

        if (this.isAttackingNow(unit)) {
          Circle()
            .width(38)
            .height(38)
            .fill('rgba(255,255,255,0.4)')
            .position({ x: -2, y: -2 });
        }

        if (unit.isHero) {
          Text('★')
            .fontSize(10)
            .fontColor('#FFD700')
            .position({ x: 24, y: -2 });
        }

        if (this.getUnitSilhouette(unit.cardId) === 'horse') {
          Rect()
            .width(8)
            .height(2)
            .fill('#ffffff')
            .borderRadius(1)
            .position({ x: 13, y: 13 });
        }

        Rect()
          .width(28)
          .height(4)
          .fill('#2d3436')
          .borderRadius(2)
          .position({ x: 3, y: 2 });

        Rect()
          .width(28 * this.getHealthRatio(unit))
          .height(4)
          .fill(unit.team === 'player' ? '#2ecc71' : '#e74c3c')
          .borderRadius(2)
          .position({ x: 3, y: 2 });

        if (unit.shield > 0) {
          Rect()
            .width(28 * Math.min(1, unit.shield / unit.maxHealth))
            .height(2)
            .fill('#3498DB')
            .borderRadius(1)
            .position({ x: 3, y: 0 });
        }
      }
      .scale({ x: this.isAttackingNow(unit) ? 1.18 : this.getSpawnScale(unit), y: this.isAttackingNow(unit) ? 1.18 : this.getSpawnScale(unit) })
      .rotate({ angle: (unit.facingAngle * 180 / Math.PI) + 90, centerX: '50%', centerY: '50%' })

      if (this.getStatusIcons(unit).length > 0) {
        Row() {
          ForEach(this.getStatusIcons(unit), (iconType: string) => {
            if (iconType === 'stun') {
              Text('晕').fontSize(9).fontColor('#FFD700');
            } else if (iconType === 'burn') {
              Text('火').fontSize(9).fontColor('#FF4500');
            } else if (iconType === 'freeze') {
              Text('冰').fontSize(9).fontColor('#74B9FF');
            } else if (iconType === 'shield') {
              Text('盾').fontSize(9).fontColor('#3498DB');
            } else if (iconType === 'speedup') {
              Text('速').fontSize(9).fontColor('#F1C40F');
            }
          }, (iconType: string) => iconType);
        }
        .width(34)
        .justifyContent(FlexAlign.Center)
        .position({ y: -16 });
      }
    }
    .position({
      x: this.gridToPixelX(unit.x) - 17,
      y: this.gridToPixelY(unit.y) - 17
    });
  }

  @Builder
  buildUnits() {
    ForEach(this.units.filter((unit: Unit) => !unit.isDead), (unit: Unit) => {
      this.buildUnitItem(unit);
    }, (unit: Unit) => unit.id);
  }

  @Builder
  buildTrapItem(trap: Trap) {
    if (trap.triggered) {
      Stack() {
        Rect()
          .width(this.gridToPixelX(trap.radius * 2))
          .height(this.gridToPixelY(trap.radius * 2))
          .fill('rgba(255, 80, 30, 0.18)')
          .borderRadius(this.gridToPixelX(trap.radius))
          .stroke('rgba(255, 80, 30, 0.45)')
          .strokeWidth(2)
          .position({
            x: this.gridToPixelX(trap.x) - this.gridToPixelX(trap.radius),
            y: this.gridToPixelY(trap.y) - this.gridToPixelY(trap.radius)
          });
        Text('✦')
          .fontSize(22)
          .fontColor('rgba(255, 200, 50, 0.75)')
          .position({
            x: this.gridToPixelX(trap.x) - 11,
            y: this.gridToPixelY(trap.y) - 11
          });
      }
    } else {
      Stack() {
        Rect()
          .width(26)
          .height(26)
          .fill(trap.color)
          .borderRadius(6)
          .stroke('#ffffff')
          .strokeWidth(1.5)
          .shadow({ radius: 3, color: 'rgba(0,0,0,0.28)' });

        Rect()
          .width(26)
          .height(26)
          .fill('rgba(255,255,255,0.1)')
          .borderRadius(6)
          .position({ x: 0, y: 0 });

        Text('⚠')
          .fontSize(13)
          .fontColor('#ffffff')
          .fontWeight(FontWeight.Bold)
          .textAlign(TextAlign.Center)
          .width(22)
          .position({ x: 2, y: 4 });
      }
      .position({
        x: this.gridToPixelX(trap.x) - 13,
        y: this.gridToPixelY(trap.y) - 13
      });
    }
  }

  @Builder
  buildTraps() {
    ForEach(this.traps, (trap: Trap) => {
      this.buildTrapItem(trap);
    }, (trap: Trap) => trap.id);
  }

  @Builder
  buildProjectiles() {
    ForEach(this.projectiles, (proj: Projectile) => {
      Stack() {
        if (proj.type === 'arrow') {
          Rect()
            .width(10)
            .height(3)
            .fill(proj.color)
            .borderRadius(2)
            .rotate({ angle: Math.atan2(proj.targetY - proj.y, proj.targetX - proj.x) * 180 / Math.PI, centerX: '50%', centerY: '50%' });
        } else if (proj.type === 'fireball') {
          Circle()
            .width(10)
            .height(10)
            .fill(proj.color)
            .shadow({ radius: 8, color: proj.color });
        } else if (proj.type === 'bolt') {
          Circle()
            .width(7)
            .height(7)
            .fill('#ffffff')
            .shadow({ radius: 6, color: proj.color });
        } else {
          Circle()
            .width(12)
            .height(12)
            .fill(proj.color)
            .stroke('#333333')
            .strokeWidth(1)
            .shadow({ radius: 4, color: '#000000' });
        }
      }
      .position({
        x: this.gridToPixelX(this.getProjectileX(proj)) - 6,
        y: this.gridToPixelY(this.getProjectileY(proj)) - 6
      });
    }, (proj: Projectile) => proj.id);
  }

  @Builder
  buildEffects() {
    ForEach(this.effects, (effect: BattleEffect) => {
      this.renderEffectItem(effect);
    }, (effect: BattleEffect) => effect.id);
  }

  @Builder
  renderEffectItem(effect: BattleEffect) {
    if (effect.type === 'spell_explosion') {
      Stack() {
        Circle()
          .width(this.gridToPixelX(effect.radius * 2) * (0.5 + this.getEffectProgress(effect) * 0.5))
          .height(this.gridToPixelX(effect.radius * 2) * (0.5 + this.getEffectProgress(effect) * 0.5))
          .fill(this.hexAlpha(effect.color, 0.3 * (1 - this.getEffectProgress(effect))))
          .position({
            x: this.gridToPixelX(effect.x) - this.gridToPixelX(effect.radius) * (0.5 + this.getEffectProgress(effect) * 0.5),
            y: this.gridToPixelY(effect.y) - this.gridToPixelX(effect.radius) * (0.5 + this.getEffectProgress(effect) * 0.5)
          });
        Circle()
          .width(this.gridToPixelX(effect.radius * 1.2) * this.getEffectProgress(effect))
          .height(this.gridToPixelX(effect.radius * 1.2) * this.getEffectProgress(effect))
          .fill(this.hexAlpha('#ffffff', 0.4 * (1 - this.getEffectProgress(effect))))
          .position({
            x: this.gridToPixelX(effect.x) - this.gridToPixelX(effect.radius * 1.2) * this.getEffectProgress(effect) / 2,
            y: this.gridToPixelY(effect.y) - this.gridToPixelX(effect.radius * 1.2) * this.getEffectProgress(effect) / 2
          });
      }
    } else if (effect.type === 'projectile') {
      Circle()
        .width(8)
        .height(8)
        .fill(effect.color)
        .shadow({ radius: 6, color: effect.color })
        .position({
          x: this.gridToPixelX(this.getEffectInterpolatedX(effect)) - 4,
          y: this.gridToPixelY(this.getEffectInterpolatedY(effect)) - 4
        });
    } else if (effect.type === 'spawn') {
      Circle()
        .width(this.gridToPixelX(effect.radius * 2) * this.getEffectProgress(effect))
        .height(this.gridToPixelX(effect.radius * 2) * this.getEffectProgress(effect))
        .fill(this.hexAlpha(effect.color, 0.28 * (1 - this.getEffectProgress(effect))))
        .stroke(this.hexAlpha('#ffffff', 0.5 * (1 - this.getEffectProgress(effect))))
        .strokeWidth(2)
        .position({
          x: this.gridToPixelX(effect.x) - this.gridToPixelX(effect.radius) * this.getEffectProgress(effect),
          y: this.gridToPixelY(effect.y) - this.gridToPixelX(effect.radius) * this.getEffectProgress(effect)
        });
    } else if (effect.type === 'death') {
      Circle()
        .width(this.gridToPixelX(effect.radius * 2) * (1 - this.getEffectProgress(effect)))
        .height(this.gridToPixelX(effect.radius * 2) * (1 - this.getEffectProgress(effect)))
        .fill(this.hexAlpha(effect.color, 0.22 * (1 - this.getEffectProgress(effect))))
        .position({
          x: this.gridToPixelX(effect.x) - this.gridToPixelX(effect.radius) * (1 - this.getEffectProgress(effect)),
          y: this.gridToPixelY(effect.y) - this.gridToPixelX(effect.radius) * (1 - this.getEffectProgress(effect))
        });
    } else if (effect.type === 'attack_flash') {
      Circle()
        .width(this.gridToPixelX(effect.radius * 2) * (1 - this.getEffectProgress(effect)))
        .height(this.gridToPixelX(effect.radius * 2) * (1 - this.getEffectProgress(effect)))
        .fill(this.hexAlpha(effect.color, 0.45 * (1 - this.getEffectProgress(effect))))
        .position({
          x: this.gridToPixelX(effect.x) - this.gridToPixelX(effect.radius) * (1 - this.getEffectProgress(effect)),
          y: this.gridToPixelY(effect.y) - this.gridToPixelX(effect.radius) * (1 - this.getEffectProgress(effect))
        });
    } else if (effect.type === 'skill_cast') {
      Circle()
        .width(this.gridToPixelX(effect.radius * 2) * this.getEffectProgress(effect))
        .height(this.gridToPixelX(effect.radius * 2) * this.getEffectProgress(effect))
        .fill(this.hexAlpha(effect.color, 0.2 * (1 - this.getEffectProgress(effect))))
        .stroke(this.hexAlpha('#ffffff', 0.65 * (1 - this.getEffectProgress(effect))))
        .strokeWidth(3)
        .position({
          x: this.gridToPixelX(effect.x) - this.gridToPixelX(effect.radius) * this.getEffectProgress(effect),
          y: this.gridToPixelY(effect.y) - this.gridToPixelX(effect.radius) * this.getEffectProgress(effect)
        });
    } else if (effect.type === 'stun') {
      Text('晕')
        .fontSize(11)
        .fontColor(this.hexAlpha('#FFD700', 0.85 * (1 - this.getEffectProgress(effect))))
        .position({ x: this.gridToPixelX(effect.x) - 5, y: this.gridToPixelY(effect.y) - 28 });
    } else if (effect.type === 'burn') {
      Text('火')
        .fontSize(11)
        .fontColor('#FF4500')
        .position({ x: this.gridToPixelX(effect.x) - 5, y: this.gridToPixelY(effect.y) - 26 });
    } else if (effect.type === 'freeze') {
      Text('冰')
        .fontSize(11)
        .fontColor('#74B9FF')
        .position({ x: this.gridToPixelX(effect.x) - 5, y: this.gridToPixelY(effect.y) - 26 });
    } else if (effect.type === 'shield') {
      Circle()
        .width(this.gridToPixelX(effect.radius * 2))
        .height(this.gridToPixelX(effect.radius * 2))
        .fill(this.hexAlpha('#3498DB', 0.12))
        .stroke(this.hexAlpha('#3498DB', 0.35))
        .strokeWidth(2)
        .position({
          x: this.gridToPixelX(effect.x) - this.gridToPixelX(effect.radius),
          y: this.gridToPixelY(effect.y) - this.gridToPixelX(effect.radius)
        });
    } else if (effect.type === 'heal') {
      Text('+')
        .fontSize(14)
        .fontColor(this.hexAlpha('#2ECC71', 0.85))
        .position({ x: this.gridToPixelX(effect.x) - 7, y: this.gridToPixelY(effect.y) - 26 });
    }
  }

  @Builder
  buildGameOverOverlay() {
    Column() {
      Text(this.winner === 'player' ? '胜利！' : '失败！')
        .fontSize(48)
        .fontColor(this.winner === 'player' ? '#f39c12' : '#e74c3c')
        .fontWeight(FontWeight.Bold);

      Text('对战结束')
        .fontSize(20)
        .fontColor('#ecf0f1')
        .margin({ top: 15 });
    }
    .width(this.BATTLEFIELD_WIDTH)
    .height(this.BATTLEFIELD_HEIGHT)
    .justifyContent(FlexAlign.Center)
    .backgroundColor('rgba(0, 0, 0, 0.85)');
  }
}

export { BattleCanvas };
