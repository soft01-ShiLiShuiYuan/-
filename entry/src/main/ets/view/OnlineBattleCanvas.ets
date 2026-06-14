import { WebSocketClient, GameState } from '../utils/WebSocketClient';
import { CardLoader } from '../utils/CardLoader';
import { GameTimer } from '../utils/GameTimer';

// 显式定义接口，消除匿名对象报错
interface GridPosition {
  x: number;
  y: number;
}

interface UnitRenderStyle {
  body: string;
  accent: string;
  silhouette: 'shield' | 'bow' | 'horse' | 'staff' | 'round' | 'axe' | 'giant' | 'armor' | 'dragon' | 'bomb' | 'gun' | 'hog' | 'wing';
}

interface RgbColor {
  red: number;
  green: number;
  blue: number;
}

@Component
export struct OnlineBattleCanvas {
  private canvasSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private canvasRenderer: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.canvasSettings);
  private wsClient: WebSocketClient = WebSocketClient.getInstance();
  private gameState: GameState | null = null;
  private gridWidth: number = 8;
  private gridHeight: number = 18;
  private cellSize: number = 0;
  private xScale: number = 1;
  private cardLoader: CardLoader = CardLoader.getInstance();
  private gameTimer: GameTimer | null = null;
  private readonly BRIDGE_HALF_WIDTH: number = 1.0;
  @Prop selectedCardId: string = '';
  @Prop playerTeam: 'player' | 'enemy' | '' = '';
  @Prop mockGameState: GameState | null = null;
  onPlayCard: (cardId: string, x: number, y: number) => void = () => {};

  // 修复：回调参数兼容 GameState | null
  private onGameStateUpdate: (state: GameState | null) => void = (state: GameState | null) => {
    this.gameState = state;
  };

  aboutToAppear(): void {
    if (this.mockGameState) {
      this.gameState = this.mockGameState;
    }
    this.wsClient.onGameState(this.onGameStateUpdate);
  }

  aboutToDisappear(): void {
    this.wsClient.offGameState(this.onGameStateUpdate);
    this.gameTimer?.stop();
  }

  build() {
    Canvas(this.canvasRenderer)
      .width('100%')
      .height('100%')
      .backgroundColor('#1b1b1d')
      .onClick((event: ClickEvent) => {
        if (this.selectedCardId === '' || this.gameState?.gameOver) {
          return;
        }

        const touchX = event.x ?? 0;
        const touchY = event.y ?? 0;
        const gridPosition = this.screenToGrid(touchX, touchY);
        const cardType = this.cardLoader.getCard(this.selectedCardId)?.type ?? 'unit';
        const isPlayerSide = this.playerTeam !== 'enemy';

        if (cardType === 'spell') {
          if (gridPosition.x >= 0 && gridPosition.x <= this.gridWidth &&
            gridPosition.y >= 0 && gridPosition.y <= this.gridHeight) {
            this.onPlayCard(this.selectedCardId, gridPosition.x, gridPosition.y);
          }
          return;
        }

        const canDeployOnThisSide = isPlayerSide
          ? (gridPosition.y >= 9.5 && gridPosition.y <= this.gridHeight)
          : (gridPosition.y >= 0 && gridPosition.y <= 8.5);

        if (canDeployOnThisSide && gridPosition.x >= 0 && gridPosition.x <= this.gridWidth) {
          this.onPlayCard(this.selectedCardId, gridPosition.x, gridPosition.y);
        }
      })
      .onReady(() => {
        this.onCanvasReady();
      })
  }

  private onCanvasReady(): void {
    const width = this.canvasRenderer.width;
    const height = this.canvasRenderer.height;
    this.updateCanvasScale(width, height);

    this.startRenderLoop();
  }

  private updateCanvasScale(width: number, height: number): void {
    if (width <= 0 || height <= 0) {
      this.cellSize = 0;
      this.xScale = 1;
      return;
    }

    this.cellSize = height / this.gridHeight;
    const logicalBoardWidth = this.gridWidth * this.cellSize;
    this.xScale = logicalBoardWidth > 0 ? width / logicalBoardWidth : 1;
  }

  private startRenderLoop(): void {
    this.gameTimer = new GameTimer(() => {
      this.render();
    });
    this.gameTimer.start();
  }

  private render(): void {
    const ctx = this.canvasRenderer;
    const width = ctx.width;
    const height = ctx.height;
    this.updateCanvasScale(width, height);

    ctx.clearRect(0, 0, width, height);
    ctx.save();
    if (this.isMirroredView()) {
      ctx.translate(0, height);
      ctx.scale(1, -1);
    }
    ctx.scale(this.xScale, 1);
    this.drawArena(ctx);
    this.drawRiver3D(ctx);
    if (this.gameState) {
      this.drawTraps(ctx);
      this.drawTowers(ctx);
      this.drawUnits(ctx);
      this.drawEffects(ctx);
      this.drawProjectiles(ctx);
    }
    ctx.restore();

    if (!this.gameState) {
      this.drawWaitingOverlay(ctx);
      return;
    }
    this.drawUI(ctx);
  }

  private drawWaitingOverlay(ctx: CanvasRenderingContext2D): void {
    ctx.fillStyle = 'rgba(0, 0, 0, 0.35)';
    ctx.fillRect(0, 0, ctx.width, ctx.height);
    ctx.fillStyle = '#ffffff';
    ctx.font = 'bold 22px sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText('等待联机数据...', ctx.width / 2, ctx.height / 2);
  }

  private drawArena(ctx: CanvasRenderingContext2D): void {
    const width = this.gridWidth * this.cellSize;
    const height = this.gridHeight * this.cellSize;
    ctx.fillStyle = '#1b1b1d';
    ctx.fillRect(0, 0, width, height);

    ctx.fillStyle = '#141417';
    ctx.fillRect(0, 0, this.cellSize * 0.35, height);
    ctx.fillRect(width - this.cellSize * 0.35, 0, this.cellSize * 0.35, height);
    ctx.fillStyle = '#ff7a1a';
    ctx.fillRect(0, 0, 4, height);
    ctx.fillRect(width - 4, 0, 4, height);
    for (let index = 0; index < 52; index++) {
      const y = index * this.cellSize * 0.38 - 4;
      ctx.fillStyle = index % 3 === 0 ? '#5b4d44' : '#2b2d30';
      ctx.fillRect(4 + (index % 2) * 6, y, this.cellSize * 0.36, this.cellSize * 0.28);
      ctx.fillRect(width - this.cellSize * 0.30 + (index % 2) * 4, y + 3, this.cellSize * 0.36, this.cellSize * 0.28);
    }

    ctx.fillStyle = '#2b2724';
    ctx.fillRect(this.cellSize * 1.2, 0, this.cellSize * 0.48, height);
    ctx.fillRect(this.cellSize * 6.28, 0, this.cellSize * 0.48, height);
    ctx.fillRect(this.cellSize * 0.35, this.cellSize * 1.1, this.cellSize * 7.3, this.cellSize * 0.45);
    ctx.fillRect(this.cellSize * 0.35, this.cellSize * 16.45, this.cellSize * 7.3, this.cellSize * 0.45);
    ctx.fillStyle = 'rgba(255, 126, 24, 0.38)';
    ctx.fillRect(this.cellSize * 1.32, 0, this.cellSize * 0.18, height);
    ctx.fillRect(this.cellSize * 6.40, 0, this.cellSize * 0.18, height);
    ctx.fillStyle = '#1f2024';
    ctx.fillRect(this.cellSize * 7.62, this.cellSize * 10.5, this.cellSize * 0.36, this.cellSize * 5.2);
    ctx.fillStyle = '#c0392b';
    ctx.fillRect(this.cellSize * 7.70, this.cellSize * 11.1, this.cellSize * 0.20, this.cellSize * 1.0);
    ctx.fillStyle = '#2980b9';
    ctx.fillRect(this.cellSize * 7.70, this.cellSize * 13.1, this.cellSize * 0.20, this.cellSize * 1.0);

    for (let row = 0; row < this.gridHeight; row++) {
      for (let col = 0; col < this.gridWidth; col++) {
        const isPathTile = col === 1 || col === 6 || row === 1 || row === 16 || (col >= 3 && col <= 4 && (row <= 2 || row >= 15));
        const baseColor = isPathTile ? ((row + col) % 2 === 0 ? '#5b5148' : '#463f39') : ((row + col) % 2 === 0 ? '#6a625a' : '#524b45');
        const topColor = isPathTile ? '#81766d' : '#756d66';
        this.drawGrassTile(ctx, (col + 0.08) * this.cellSize, (row + 0.08) * this.cellSize, this.cellSize * 0.85, this.cellSize * 0.85, baseColor, topColor, row + col);
      }
    }

    ctx.strokeStyle = 'rgba(255,255,255,0.08)';
    ctx.lineWidth = 1;
    for (let col = 0; col <= this.gridWidth; col++) {
      ctx.beginPath();
      ctx.moveTo(col * this.cellSize, 0);
      ctx.lineTo(col * this.cellSize, height);
      ctx.stroke();
    }
    for (let row = 0; row <= this.gridHeight; row++) {
      ctx.beginPath();
      ctx.moveTo(0, row * this.cellSize);
      ctx.lineTo(width, row * this.cellSize);
      ctx.stroke();
    }
  }

  private drawGrassTile(ctx: CanvasRenderingContext2D, x: number, y: number, width: number, height: number, baseColor: string, topColor: string, seed: number): void {
    ctx.fillStyle = baseColor;
    ctx.fillRect(x, y, width, height);
    ctx.fillStyle = topColor + '48';
    ctx.fillRect(x + 2, y + 2, width - 4, height - 4);
    ctx.fillStyle = seed % 2 === 0 ? 'rgba(255,255,255,0.07)' : 'rgba(0,0,0,0.05)';
    ctx.fillRect(x + width * 0.10, y + height * 0.12, width * 0.55, height * 0.12);
    ctx.fillStyle = 'rgba(50, 95, 28, 0.18)';
    ctx.fillRect(x, y + height - 2, width, 2);
  }

  private drawRiver3D(ctx: CanvasRenderingContext2D): void {
    const width = this.gridWidth * this.cellSize;
    const riverTop = 9 * this.cellSize;
    const riverHeight = this.cellSize;
    const riverBottom = riverTop + riverHeight;
    const waterGradient = ctx.createLinearGradient(0, riverTop, 0, riverTop + riverHeight);
    waterGradient.addColorStop(0, '#30333a');
    waterGradient.addColorStop(0.5, '#202329');
    waterGradient.addColorStop(1, '#111317');
    ctx.fillStyle = waterGradient;
    ctx.fillRect(0, riverTop, width, riverHeight);
    ctx.fillStyle = '#111111';
    ctx.fillRect(0, riverTop - 4, width, 4);
    ctx.fillRect(0, riverBottom, width, 4);
    ctx.fillStyle = 'rgba(255, 111, 0, 0.55)';
    ctx.fillRect(0, riverTop + 6, width, 2);
    ctx.fillRect(0, riverBottom - 8, width, 2);

    this.drawBridge3D(ctx, 1.5);
    this.drawBridge3D(ctx, 5.5);
  }

  private drawBridge3D(ctx: CanvasRenderingContext2D, bridgeX: number): void {
    const width = this.cellSize * this.BRIDGE_HALF_WIDTH * 2;
    const x = (bridgeX - this.BRIDGE_HALF_WIDTH) * this.cellSize;
    const y = 9 * this.cellSize - 5;
    const height = this.cellSize + 10;
    ctx.fillStyle = '#202124';
    ctx.fillRect(x - 3, y, width + 6, height);
    ctx.fillStyle = '#6a625a';
    ctx.fillRect(x, y + 2, width, height - 4);
    for (let index = 0; index < 5; index++) {
      ctx.fillStyle = index % 2 === 0 ? '#80766d' : '#4f4740';
      ctx.fillRect(x + index * width / 5, y + 2, width / 5 - 1, height - 4);
    }
  }

  private drawTraps(ctx: CanvasRenderingContext2D): void {
    if (!this.gameState) return;

    for (const trap of this.gameState.traps) {
      const x = trap.x * this.cellSize;
      const y = trap.y * this.cellSize;
      const radius = trap.radius * this.cellSize;
      const cardData = this.cardLoader.getCard(trap.cardId);

      if (!cardData) continue;

      ctx.beginPath();
      ctx.arc(x, y, radius, 0, Math.PI * 2);
      ctx.fillStyle = cardData.color + '40';
      ctx.fill();
      ctx.strokeStyle = cardData.color;
      ctx.lineWidth = 2;
      ctx.stroke();

      ctx.fillStyle = cardData.color;
      ctx.font = `${this.cellSize * 0.6}px sans-serif`;
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(trap.cardId === 'fireTrap' ? '🔥' : '❄️', x, y);
    }
  }

  private getUnitStyle(cardId: string): UnitRenderStyle {
    const style: UnitRenderStyle = {
      body: this.getUnitColor(cardId),
      accent: this.getUnitAccentColor(cardId),
      silhouette: this.getUnitSilhouette(cardId)
    };
    return style;
  }

  private getUnitColor(cardId: string): string {
    const card = this.cardLoader.getCard(cardId);
    return card?.color ?? '#5b4b8a';
  }

  private getUnitAccentColor(cardId: string): string {
    if (cardId === 'barbarians') return '#f6c95c';
    if (cardId === 'archer' || cardId === 'elf_archer') return '#b8f26b';
    if (cardId === 'witch') return '#d56cff';
    if (cardId === 'wizard') return '#ff9f43';
    if (cardId === 'valkyrie') return '#f39c12';
    if (cardId === 'prince' || cardId === 'royal_giant') return '#f8e39a';
    if (cardId === 'skeletons' || cardId === 'giant_skeleton' || cardId === 'bomber') return '#f8f9fa';
    if (cardId === 'mini_pekka' || cardId === 'pekka') return '#80deea';
    if (cardId === 'baby_dragon') return '#8cff9a';
    if (cardId === 'musketeer') return '#d7bde2';
    if (cardId === 'giant') return '#f5b47b';
    if (cardId === 'ice_wizard') return '#dff9ff';
    if (cardId === 'hog_rider') return '#d7a86e';
    if (cardId === 'princess') return '#ffc0dc';
    if (cardId === 'minions') return '#a29bfe';
    return '#ffffff';
  }

  private getUnitSilhouette(cardId: string): 'shield' | 'bow' | 'horse' | 'staff' | 'round' | 'axe' | 'giant' | 'armor' | 'dragon' | 'bomb' | 'gun' | 'hog' | 'wing' {
    if (cardId === 'barbarians') return 'shield';
    if (cardId === 'archer' || cardId === 'elf_archer' || cardId === 'princess') return 'bow';
    if (cardId === 'musketeer') return 'gun';
    if (cardId === 'witch' || cardId === 'wizard' || cardId === 'ice_wizard') return 'staff';
    if (cardId === 'valkyrie') return 'axe';
    if (cardId === 'prince') return 'horse';
    if (cardId === 'skeletons') return 'round';
    if (cardId === 'mini_pekka' || cardId === 'pekka') return 'armor';
    if (cardId === 'giant_skeleton' || cardId === 'giant' || cardId === 'royal_giant') return 'giant';
    if (cardId === 'baby_dragon') return 'dragon';
    if (cardId === 'hog_rider') return 'hog';
    if (cardId === 'bomber') return 'bomb';
    if (cardId === 'minions') return 'wing';
    return 'round';
  }

  private getUnitFaceColor(cardId: string): string {
    if (cardId === 'skeletons' || cardId === 'giant_skeleton' || cardId === 'bomber') return '#f8f9fa';
    if (cardId === 'mini_pekka' || cardId === 'pekka') return '#17202a';
    if (cardId === 'baby_dragon' || cardId === 'minions') return '#b8f7c0';
    if (cardId === 'warrior') return '#f5d6b3';
    if (cardId === 'archer') return '#ead7c1';
    if (cardId === 'cavalry') return '#f0d8b0';
    if (cardId === 'monk') return '#f7e7b0';
    return '#f3d8c0';
  }

  private drawRoundedRect(ctx: CanvasRenderingContext2D, x: number, y: number, width: number, height: number, radius: number): void {
    ctx.beginPath();
    ctx.moveTo(x + radius, y);
    ctx.arcTo(x + width, y, x + width, y + height, radius);
    ctx.arcTo(x + width, y + height, x, y + height, radius);
    ctx.arcTo(x, y + height, x, y, radius);
    ctx.arcTo(x, y, x + width, y, radius);
    ctx.closePath();
  }

  private drawTowers(ctx: CanvasRenderingContext2D): void {
    if (!this.gameState) return;

    for (const tower of this.gameState.towers) {
      const x = tower.x * this.cellSize;
      const y = tower.y * this.cellSize;
      const size = tower.type === 'king' ? this.cellSize * 1.2 : this.cellSize * 0.92;

      if (tower.type === 'king') {
        this.drawKingTower(ctx, x, y, size, tower.team === 'player');
      } else {
        this.drawPrincessTower(ctx, x, y, size, tower.team === 'player');
      }

      const healthBarWidth = size * 1.2;
      const healthBarHeight = 6;
      const healthBarY = y - size - 10;

      ctx.fillStyle = '#333';
      ctx.fillRect(x - healthBarWidth / 2, healthBarY, healthBarWidth, healthBarHeight);

      const healthPercent = tower.health / tower.maxHealth;
      ctx.fillStyle = healthPercent > 0.5 ? '#4CAF50' : healthPercent > 0.25 ? '#FFC107' : '#F44336';
      ctx.fillRect(x - healthBarWidth / 2, healthBarY, healthBarWidth * healthPercent, healthBarHeight);
    }
  }

  private drawPrincessTower(ctx: CanvasRenderingContext2D, x: number, y: number, size: number, isPlayer: boolean): void {
    const teamColor = isPlayer ? '#2f80c9' : '#c4473d';
    const roofColor = isPlayer ? '#2b74b7' : '#b94636';
    this.drawPrism(ctx, x, y + size * 0.20, size * 0.96, size * 0.74, '#9aa5ad', '#5f6d78', '#d8dee2');
    this.drawPrism(ctx, x, y + size * 0.03, size * 0.78, size * 0.44, teamColor, this.mixHexColor(teamColor, '#000000', 0.34), this.mixHexColor(teamColor, '#ffffff', 0.25));
    this.drawPrism(ctx, x, y - size * 0.30, size * 0.70, size * 0.28, '#c49a6c', '#806142', '#f0c28c');
    this.drawPoly(ctx, [
      { x: x - size * 0.44, y: y - size * 0.20 },
      { x: x - size * 0.26, y: y - size * 0.48 },
      { x: x + size * 0.26, y: y - size * 0.48 },
      { x: x + size * 0.44, y: y - size * 0.20 },
      { x: x, y: y - size * 0.02 }
    ], roofColor);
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

  private drawKingTower(ctx: CanvasRenderingContext2D, x: number, y: number, size: number, isPlayer: boolean): void {
    const teamColor = isPlayer ? '#2468b2' : '#a93226';
    this.drawPrism(ctx, x, y + size * 0.30, size * 1.05, size * 0.58, '#8d969e', '#58636c', '#d4d9dd');
    this.drawPrism(ctx, x, y + size * 0.06, size * 0.92, size * 0.62, teamColor, this.mixHexColor(teamColor, '#000000', 0.36), this.mixHexColor(teamColor, '#ffffff', 0.26));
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

  private drawUnits(ctx: CanvasRenderingContext2D): void {
    if (!this.gameState) return;

    const visibleLeft = 0;
    const visibleRight = this.gridWidth * this.cellSize;
    const visibleTop = 0;
    const visibleBottom = this.gridHeight * this.cellSize;

    for (const unit of this.gameState.units) {
      const x = unit.x * this.cellSize;
      const y = unit.y * this.cellSize;
      const size = this.cellSize * 0.6;

      if (x + size < visibleLeft || x - size > visibleRight ||
        y + size < visibleTop || y - size > visibleBottom) {
        continue;
      }

      const cardData = this.cardLoader.getCard(unit.cardId);
      if (!cardData) continue;

      const style = this.getUnitStyle(unit.cardId);
      const bodySize = unit.cardId === 'cavalry' ? size * 0.82 : size * 0.68;
      const chargeBonus = unit.chargeBonus ?? 0;
      const chargeTicks = unit.chargeTicks ?? 0;
      const isHero = unit.isHero ?? false;
      const isFlying = unit.isFlying ?? false;

      ctx.save();

      ctx.beginPath();
      ctx.ellipse(x, y + size * 0.28, size * 0.34, size * 0.12, 0, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(0, 0, 0, 0.2)';
      ctx.fill();

      if (chargeBonus > 0 && chargeTicks > 30) {
        ctx.beginPath();
        ctx.arc(x, y, size * 0.42, 0, Math.PI * 2);
        ctx.fillStyle = 'rgba(255, 215, 0, 0.2)';
        ctx.fill();
      }

      if (isHero) {
        ctx.beginPath();
        ctx.arc(x, y, size * 0.46, 0, Math.PI * 2);
        ctx.strokeStyle = '#FFD700';
        ctx.lineWidth = 1.5;
        ctx.stroke();
      }

      this.drawLowPolyHero(ctx, x, y, bodySize, unit.team === 'player', style, unit.cardId);

      if (isFlying) {
        ctx.fillStyle = 'rgba(255,255,255,0.65)';
        ctx.fillRect(x - size * 0.12, y - size * 0.2, size * 0.24, 2);
        ctx.fillRect(x - size * 0.12, y + size * 0.13, size * 0.24, 2);
      }

      if (unit.slowedUntil > Date.now()) {
        ctx.strokeStyle = '#00BFFF';
        ctx.lineWidth = 2;
        ctx.beginPath();
        ctx.arc(x, y, size / 2 + 3, 0, Math.PI * 2);
        ctx.stroke();
      }

      if (isHero) {
        ctx.fillStyle = '#FFD700';
        ctx.font = `bold ${Math.max(8, Math.floor(size * 0.22))}px sans-serif`;
        ctx.fillText('★', x + size * 0.18, y - size * 0.2);
      }

      ctx.restore();

      const healthBarWidth = size;
      const healthBarHeight = 4;
      const healthBarY = y - size / 2 - 8;

      ctx.fillStyle = '#333';
      ctx.fillRect(x - healthBarWidth / 2, healthBarY, healthBarWidth, healthBarHeight);

      const healthPercent = unit.health / unit.maxHealth;
      ctx.fillStyle = healthPercent > 0.5 ? '#4CAF50' : healthPercent > 0.25 ? '#FFC107' : '#F44336';
      ctx.fillRect(x - healthBarWidth / 2, healthBarY, healthBarWidth * healthPercent, healthBarHeight);

      if (unit.slowedUntil > Date.now()) {
        ctx.strokeStyle = '#00BFFF';
        ctx.lineWidth = 2;
        ctx.beginPath();
        ctx.arc(x, y, size / 2 + 3, 0, Math.PI * 2);
        ctx.stroke();
      }
    }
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

    if (cardId === 'warrior' || cardId === 'barbarians') {
      this.drawPrism(ctx, x + size * 0.02, y + size * 0.07, size * 0.54, size * 0.70, '#6d4c41', '#3e2723', '#a1887f');
      this.drawPrism(ctx, x - size * 0.43, y + size * 0.05, size * 0.42, size * 0.72, '#b0bec5', '#607d8b', '#eceff1');
      this.drawDiamond(ctx, x + size * 0.04, y - size * 0.46, size * 0.28, faceColor, '#455a64');
      this.drawDiamond(ctx, x, y - size * 0.72, size * 0.16, '#ffd166', '#8d5524');
      this.drawPoly(ctx, [{ x: x + size * 0.18, y: y - size * 0.02 }, { x: x + size * 0.74, y: y - size * 0.46 }, { x: x + size * 0.82, y: y - size * 0.36 }, { x: x + size * 0.28, y: y + size * 0.12 }], '#d7ccc8');
      this.drawLegs(ctx, x - size * 0.02, y + size * 0.36, size, '#3e2723');
      return;
    }

    if (cardId === 'archer') {
      this.drawPrism(ctx, x - size * 0.14, y + size * 0.10, size * 0.38, size * 0.62, '#2e7d32', '#1b5e20', '#81c784');
      this.drawDiamond(ctx, x - size * 0.16, y - size * 0.42, size * 0.22, faceColor, '#1b5e20');
      ctx.beginPath();
      ctx.arc(x + size * 0.42, y - size * 0.02, size * 0.46, -Math.PI * 0.72, Math.PI * 0.72);
      ctx.strokeStyle = '#6d4c41';
      ctx.lineWidth = 3;
      ctx.stroke();
      this.drawPoly(ctx, [{ x: x - size * 0.06, y: y - size * 0.04 }, { x: x + size * 0.54, y: y - size * 0.04 }, { x: x + size * 0.68, y: y - size * 0.12 }, { x: x + size * 0.54, y: y + size * 0.04 }, { x: x - size * 0.06, y: y + size * 0.04 }], '#eeeeee');
      this.drawLegs(ctx, x - size * 0.02, y + size * 0.34, size * 0.88, '#2e3d22');
      return;
    }

    if (style.silhouette === 'horse') {
      this.drawPrism(ctx, x - size * 0.12, y + size * 0.14, size * 0.95, size * 0.42, style.body, '#5b3b25', lightBody);
      this.drawPoly(ctx, [
        { x: x + size * 0.30, y: y - size * 0.03 },
        { x: x + size * 0.53, y: y - size * 0.12 },
        { x: x + size * 0.46, y: y + size * 0.13 },
        { x: x + size * 0.25, y: y + size * 0.13 }
      ], '#4e342e');
      this.drawPrism(ctx, x + size * 0.06, y - size * 0.14, size * 0.36, size * 0.32, teamRim, darkBody, style.accent);
      this.drawDiamond(ctx, x + size * 0.23, y - size * 0.34, size * 0.28, faceColor, '#2c3e50');
      this.drawPoly(ctx, [{ x: x + size * 0.10, y: y - size * 0.25 }, { x: x + size * 0.86, y: y - size * 0.64 }, { x: x + size * 0.94, y: y - size * 0.54 }, { x: x + size * 0.18, y: y - size * 0.08 }], '#d7ccc8');
      this.drawLegs(ctx, x - size * 0.12, y + size * 0.30, size, '#3e2723');
      return;
    }

    if (style.silhouette === 'hog') {
      this.drawPrism(ctx, x - size * 0.08, y + size * 0.18, size * 0.94, size * 0.45, '#9a6b42', '#5d4037', '#c78b57');
      this.drawDiamond(ctx, x + size * 0.36, y + size * 0.02, size * 0.18, '#d7a86e', '#5d4037');
      this.drawPrism(ctx, x - size * 0.04, y - size * 0.18, size * 0.42, size * 0.38, '#8d5524', '#4e342e', '#d7a86e');
      this.drawDiamond(ctx, x + size * 0.02, y - size * 0.46, size * 0.22, faceColor, '#263238');
      this.drawPoly(ctx, [{ x: x + size * 0.22, y: y - size * 0.12 }, { x: x + size * 0.68, y: y - size * 0.34 }, { x: x + size * 0.74, y: y - size * 0.22 }, { x: x + size * 0.28, y: y + size * 0.02 }], '#b0bec5');
      this.drawLegs(ctx, x - size * 0.10, y + size * 0.33, size, '#3e2723');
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
    if (cardId === 'elf_archer' || cardId === 'princess') {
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

  private drawPrism(
    ctx: CanvasRenderingContext2D,
    cx: number,
    cy: number,
    width: number,
    height: number,
    front: string,
    side: string,
    top: string
  ): void {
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

  private isMirroredView(): boolean {
    return this.playerTeam === 'enemy';
  }

  private parseHexColor(color: string): RgbColor {
    const hex = color.replace('#', '');
    const rgbColor: RgbColor = {
      red: parseInt(hex.substring(0, 2), 16),
      green: parseInt(hex.substring(2, 4), 16),
      blue: parseInt(hex.substring(4, 6), 16)
    };
    return rgbColor;
  }

  private drawUI(ctx: CanvasRenderingContext2D): void {
    if (!this.gameState) return;

    ctx.fillStyle = '#00BFFF';
    ctx.font = 'bold 24px sans-serif';
    ctx.textAlign = 'center';
    ctx.fillText(`圣水: ${this.gameState.playerElixir.toFixed(1)}`, ctx.width / 2, 62);

    const minutes = Math.floor(this.gameState.battleTime / 60);
    const seconds = Math.floor(this.gameState.battleTime % 60);
    ctx.fillStyle = '#fff';
    ctx.textAlign = 'center';
    ctx.fillText(`${minutes}:${seconds.toString().padStart(2, '0')}`, ctx.width / 2, 30);

    if (this.gameState.gameOver) {
      ctx.fillStyle = 'rgba(0, 0, 0, 0.7)';
      ctx.fillRect(0, 0, ctx.width, ctx.height);

      ctx.fillStyle = '#fff';
      ctx.font = 'bold 48px sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(
        this.gameState.winner === 'player' ? '胜利！' : '失败！',
        ctx.width / 2,
        ctx.height / 2 - 30
      );

      if (this.gameState.reason) {
        ctx.font = 'bold 24px sans-serif';
        ctx.fillText(this.gameState.reason, ctx.width / 2, ctx.height / 2 + 30);
      }
    }
  }

  private drawEffects(ctx: CanvasRenderingContext2D): void {
    if (!this.gameState?.effects || this.gameState.effects.length === 0) {
      return;
    }
    const now = Date.now();
    for (const effect of this.gameState.effects) {
      const elapsed = now - effect.startTime;
      if (elapsed < 0 || elapsed > effect.duration) continue;
      const progress = elapsed / effect.duration;
      const x = effect.x * this.cellSize;
      const y = effect.y * this.cellSize;
      const radius = effect.radius * this.cellSize * (0.35 + progress * 0.65);

      // 根据卡牌类型选择特效颜色
      const cardData = this.cardLoader.getCard(effect.cardId);
      const effectColor = cardData?.color ?? '#8e44ad';

      ctx.beginPath();
      ctx.arc(x, y, radius, 0, Math.PI * 2);
      ctx.fillStyle = this.hexAlpha(effectColor, 0.28 * (1 - progress));
      ctx.fill();
      ctx.strokeStyle = this.hexAlpha('#ffffff', 0.42 * (1 - progress));
      ctx.lineWidth = 2;
      ctx.stroke();
    }
  }

  private drawProjectiles(ctx: CanvasRenderingContext2D): void {
    if (!this.gameState?.projectiles || this.gameState.projectiles.length === 0) {
      return;
    }
    for (const proj of this.gameState.projectiles) {
      const x = proj.x * this.cellSize;
      const y = proj.y * this.cellSize;

      ctx.save();
      if (proj.type === 'arrow') {
        ctx.translate(x, y);
        ctx.rotate(Math.atan2(proj.targetY - proj.y, proj.targetX - proj.x));
        this.drawPoly(ctx, [
          { x: -8, y: -2 }, { x: 8, y: -2 }, { x: 12, y: 0 }, { x: 8, y: 2 }, { x: -8, y: 2 }
        ], proj.color);
      } else {
        const r = proj.type === 'bolt' ? 5 : (proj.type === 'bomb' ? 8 : 10);
        ctx.beginPath();
        ctx.arc(x, y, r, 0, Math.PI * 2);
        ctx.fillStyle = proj.color;
        ctx.shadowBlur = 8;
        ctx.shadowColor = proj.color;
        ctx.fill();
      }
      ctx.restore();
    }
  }

  private hexAlpha(hex: string, alpha: number): string {
    let r = 0, g = 0, b = 0;
    const clean = hex.replace('#', '');
    if (clean.length === 6) {
      r = parseInt(clean.substring(0, 2), 16);
      g = parseInt(clean.substring(2, 4), 16);
      b = parseInt(clean.substring(4, 6), 16);
    }
    return `rgba(${r}, ${g}, ${b}, ${alpha})`;
  }

  screenToGrid(screenX: number, screenY: number): GridPosition {
    const width = this.canvasRenderer.width;
    const height = this.canvasRenderer.height;
    this.updateCanvasScale(width, height);

    const position: GridPosition = {
      x: width > 0 ? (screenX / width) * this.gridWidth : 0,
      y: this.cellSize > 0 ? (this.isMirroredView() ? this.gridHeight - (screenY / this.cellSize) : (screenY / this.cellSize)) : 0
    };
    return position;
  }
}