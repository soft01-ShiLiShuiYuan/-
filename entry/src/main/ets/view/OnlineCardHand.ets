import { CardData } from '../model/CardData';
import { CardLoader } from '../utils/CardLoader';
import { WebSocketClient, GameState, CardCooldownMap } from '../utils/WebSocketClient';

@Component
export struct OnlineCardHand {
  @State private playerHand: CardData[] = [];
  @State private playerElixir: number = 0;
  @Link selectedCardId: string;
  @State private currentTime: number = Date.now();
  @State private cardCooldowns: CardCooldownMap = new CardCooldownMap();

  mockHand: CardData[] = [];
  mockElixir: number = 0;
  mockCooldowns: CardCooldownMap = new CardCooldownMap();

  private readonly cardLoader: CardLoader = CardLoader.getInstance();
  private readonly wsClient: WebSocketClient = WebSocketClient.getInstance();
  private gameStateHandler: (data: GameState | null) => void = () => {};
  onCardSelected: (cardId: string) => void = () => {};
  private updateInterval: number | null = null;

  private useMockData(): boolean {
    return this.mockHand.length > 0;
  }

  aboutToAppear(): void {
    if (this.useMockData()) {
      this.playerHand = this.mockHand;
      this.playerElixir = this.mockElixir;
      this.cardCooldowns = this.mockCooldowns;
      return;
    }
    this.gameStateHandler = (data: GameState | null): void => {
      this.updateFromGameState(data);
    };
    this.wsClient.onGameState(this.gameStateHandler);
    this.updateFromGameState(this.wsClient.getGameState());

    this.updateInterval = setInterval(() => {
      this.currentTime = Date.now();
      if (this.selectedCardId !== '' && !this.playerHand.some((card: CardData) => card.id === this.selectedCardId)) {
        this.selectedCardId = '';
        this.onCardSelected('');
      }
    }, 100);
  }

  aboutToDisappear(): void {
    if (this.updateInterval !== null) {
      clearInterval(this.updateInterval);
    }
    if (!this.useMockData()) {
      this.wsClient.offGameState(this.gameStateHandler);
    }
  }

  private updateFromGameState(data: GameState | null): void {
    if (!data) {
      this.playerHand = [];
      this.playerElixir = 0;
      this.cardCooldowns = new CardCooldownMap();
      return;
    }

    const nextHand: CardData[] = [];
    for (const cardId of data.playerHand) {
      const loadedCard = this.cardLoader.getCard(cardId);
      if (loadedCard) {
        nextHand.push(loadedCard);
      }
    }

    this.playerHand = nextHand;
    this.playerElixir = data.playerElixir;
    // cardCooldowns 可能是 CardCooldownMap（已转换）或 string[][]（原始键值对）
    if (data.cardCooldowns instanceof CardCooldownMap) {
      this.cardCooldowns = data.cardCooldowns;
    } else if (Array.isArray(data.cardCooldowns)) {
      this.cardCooldowns = CardCooldownMap.fromPairs(data.cardCooldowns as string[][]);
    } else {
      this.cardCooldowns = new CardCooldownMap();
    }
  }

  build() {
    Column() {
      Row() {
        ForEach(
          this.playerHand,
          (card: CardData) => {
            this.buildCardItem(card);
          },
          (card: CardData) => card.id
        );
      }
      .justifyContent(FlexAlign.SpaceEvenly)
      .width('100%')
      .height(106)
      .alignItems(VerticalAlign.Center);

      this.buildBottomElixirBar();
    }
    .width('100%')
    .height(130)
    .backgroundColor('rgba(10, 15, 30, 0.85)')
    .justifyContent(FlexAlign.End);
  }

  @Builder
  buildBottomElixirBar() {
    Row() {
      Text(`圣水: ${this.playerElixir.toFixed(1)}`)
        .fontSize(15)
        .fontColor('#00BFFF')
        .fontWeight(FontWeight.Bold);
    }
    .width('100%')
    .height(24)
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
    .backgroundColor('rgba(0, 0, 0, 0.35)');
  }

  @Builder
  buildCardItem(card: CardData) {
    Stack() {
      if (card.type === 'spell') {
        Rect()
          .width(74)
          .height(104)
          .fill('#27344f')
          .opacity(this.canUseCard(card) ? 0.95 : 0.35)
          .borderRadius(16)
          .stroke(this.selectedCardId === card.id ? '#ffd166' : '#6aa9ff55')
          .strokeWidth(this.selectedCardId === card.id ? 3 : 1)
          .shadow({
            radius: this.selectedCardId === card.id ? 14 : 5,
            color: this.selectedCardId === card.id ? '#ffd16688' : '#00000050'
          });
      } else if (card.type === 'trap') {
        Rect()
          .width(74)
          .height(104)
          .fill('#2e3a41')
          .opacity(this.canUseCard(card) ? 0.95 : 0.35)
          .borderRadius(10)
          .stroke(this.selectedCardId === card.id ? '#ffd166' : '#ffffff40')
          .strokeWidth(this.selectedCardId === card.id ? 3 : 1)
          .shadow({
            radius: this.selectedCardId === card.id ? 14 : 5,
            color: this.selectedCardId === card.id ? '#ffd16688' : '#00000050'
          });
      } else {
        Rect()
          .width(74)
          .height(104)
          .fill('#402a55')
          .opacity(this.canUseCard(card) ? 1.0 : 0.4)
          .borderRadius(16)
          .stroke(this.selectedCardId === card.id ? '#ffd166' : '#ffffff40')
          .strokeWidth(this.selectedCardId === card.id ? 3 : 1)
          .shadow({
            radius: this.selectedCardId === card.id ? 14 : 5,
            color: this.selectedCardId === card.id ? '#ffd16688' : '#00000050'
          });
      }

      Rect()
        .width(74)
        .height(26)
        .fill('rgba(255,255,255,0.08)')
        .borderRadius({ topLeft: 16, topRight: 16 })
        .position({ x: 0, y: 0 });

      Rect()
        .width(58)
        .height(46)
        .fill(this.getPortraitBaseColor(card))
        .borderRadius(23)
        .position({ x: 8, y: 20 });

      Circle()
        .width(36)
        .height(36)
        .fill('rgba(255,255,255,0.18)')
        .position({ x: 19, y: 26 });

      if (card.type === 'unit') {
        Rect()
          .width(30)
          .height(8)
          .fill(this.getHelmetColor(card))
          .borderRadius(4)
          .position({ x: 22, y: 20 });

        if ((card.damage ?? 0) > 120) {
          Rect()
            .width(24)
            .height(4)
            .fill('#2c3e50')
            .position({ x: 25, y: 29 });
        } else {
          Rect()
            .width(20)
            .height(4)
            .fill('#2c3e50')
            .position({ x: 27, y: 29 });
        }

        if ((card.range ?? 1) > 1) {
          Circle()
            .width(10)
            .height(10)
            .fill('#f1c40f')
            .position({ x: 30, y: 39 });
        } else {
          Rect()
            .width(14)
            .height(10)
            .fill('#7f8c8d')
            .borderRadius(3)
            .position({ x: 28, y: 38 });
        }
      }

      if (card.type === 'spell') {
        Circle()
          .width(22)
          .height(22)
          .fill('#8e44ad')
          .position({ x: 2, y: 2 });
        Text('法')
          .fontSize(10)
          .fontColor('#ffffff')
          .fontWeight(FontWeight.Bold)
          .position({ x: 6, y: 5 });
      } else if (card.type === 'trap') {
        Circle()
          .width(22)
          .height(22)
          .fill('#7f8c8d')
          .position({ x: 2, y: 2 });
        Text('陷')
          .fontSize(10)
          .fontColor('#ffffff')
          .fontWeight(FontWeight.Bold)
          .position({ x: 6, y: 5 });
      } else {
        Circle()
          .width(22)
          .height(22)
          .fill('#c0392b')
          .position({ x: 2, y: 2 });
        Text('英')
          .fontSize(10)
          .fontColor('#ffffff')
          .fontWeight(FontWeight.Bold)
          .position({ x: 6, y: 5 });
      }

      Stack() {
        Circle()
          .width(28)
          .height(28)
          .fill(this.canUseCard(card) ? '#1a1a2e' : '#7f0000')
          .stroke('#ffffff30')
          .strokeWidth(1);
        Text(card.cost.toString())
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.canUseCard(card) ? '#00BFFF' : '#ffaaaa')
          .textAlign(TextAlign.Center)
          .width(26);
      }
      .position({ x: 4, y: 74 });

      if (card.type === 'unit') {
        this.buildUnitPortrait(card);
      } else {
        Text(card.icon ?? card.name.substring(0, 1))
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .fontColor('#ffffff')
          .textAlign(TextAlign.Center)
          .width(60)
          .position({ x: 7, y: 31 });
      }

      if (card.type === 'unit' && card.health && card.damage) {
        Row() {
          Text(`⚔${card.damage}`)
            .fontSize(9)
            .fontColor('#ffcccb')
            .textAlign(TextAlign.Center)
            .width(34);
          Text(`❤${card.health}`)
            .fontSize(9)
            .fontColor('#90ee90')
            .textAlign(TextAlign.Center)
            .width(34);
        }
        .width(70)
        .height(16)
        .backgroundColor('rgba(0,0,0,0.35)')
        .borderRadius(4)
        .position({ x: 2, y: 60 });
      }

      if (card.type === 'spell' && card.radius) {
        Row() {
          Text(`范围${card.radius}`)
            .fontSize(9)
            .fontColor('#ffd700')
            .textAlign(TextAlign.Center)
            .width(66);
        }
        .width(70)
        .height(16)
        .backgroundColor('rgba(0,0,0,0.35)')
        .borderRadius(4)
        .position({ x: 2, y: 60 });
      }

      if (card.type === 'trap' && card.radius) {
        Row() {
          Text(`范围${card.radius}`)
            .fontSize(9)
            .fontColor('#ffaaa0')
            .textAlign(TextAlign.Center)
            .width(66);
        }
        .width(70)
        .height(16)
        .backgroundColor('rgba(0,0,0,0.35)')
        .borderRadius(4)
        .position({ x: 2, y: 60 });
      }

      Text(card.name)
        .fontSize(11)
        .fontColor('#ffffff')
        .fontWeight(FontWeight.Medium)
        .textAlign(TextAlign.Center)
        .width(70)
        .position({ x: 2, y: 78 });

      Rect()
        .width(38)
        .height(7)
        .fill('rgba(255,255,255,0.12)')
        .borderRadius(4)
        .position({ x: 31, y: 94 });

      Rect()
        .width(38 * this.getPowerRatio(card))
        .height(7)
        .fill(this.getPowerColor(card))
        .borderRadius(4)
        .position({ x: 31, y: 94 });

      if (this.getCooldownSeconds(card) > 0) {
        Rect()
          .width(74)
          .height(104)
          .fill('rgba(0, 0, 0, 0.55)')
          .borderRadius(16)
          .position({ x: 0, y: 0 });
        Text(`${this.getCooldownSeconds(card).toFixed(1)}s`)
          .fontSize(18)
          .fontColor('#ffffff')
          .fontWeight(FontWeight.Bold)
          .textAlign(TextAlign.Center)
          .width(74)
          .position({ x: 0, y: 41 });
      }
    }
    .onClick(() => {
      if (this.canUseCard(card)) {
        if (this.selectedCardId === card.id) {
          this.selectedCardId = '';
          this.onCardSelected('');
        } else {
          this.selectedCardId = card.id;
          this.onCardSelected(card.id);
        }
      }
    });
  }

  private canUseCard(card: CardData): boolean {
    if (this.playerElixir < card.cost) {
      return false;
    }
    const remaining = this.getCooldownRemaining(card.id);
    return remaining <= 0;
  }

  private getCooldownSeconds(card: CardData): number {
    return this.getCooldownRemaining(card.id) / 1000;
  }

  private getCooldownRemaining(cardId: string): number {
    if (!this.cardCooldowns || !this.cardCooldowns.has(cardId)) {
      return 0;
    }
    const until = this.cardCooldowns.get(cardId) ?? 0;
    // 服务端发送的是"距过期剩余毫秒"，需扣除本地流逝时间
    const elapsed = Date.now() - this.currentTime;
    return Math.max(0, until - elapsed);
  }

  private getPortraitBaseColor(card: CardData): string {
    if (card.type === 'spell') {
      return '#6f42c1';
    }
    if (card.type === 'trap') {
      return '#55636b';
    }
    if ((card.cost ?? 0) >= 5) {
      return '#d4af37';
    }
    if ((card.range ?? 1) > 2) {
      return '#3b82f6';
    }
    if ((card.chargeBonus ?? 0) > 0) {
      return '#c08457';
    }
    return card.color;
  }

  private getHelmetColor(card: CardData): string {
    if ((card.health ?? 0) >= 800) {
      return '#f1c40f';
    }
    if ((card.range ?? 1) > 2) {
      return '#9b59b6';
    }
    return '#bdc3c7';
  }

  @Builder
  private buildUnitPortrait(card: CardData) {
    Stack() {
      if (this.getPortraitSilhouette(card) === 'horse' || this.getPortraitSilhouette(card) === 'hog') {
        Rect()
          .width(44)
          .height(18)
          .fill(this.getPortraitSilhouette(card) === 'hog' ? '#9a6b42' : '#8d5524')
          .borderRadius(9)
          .position({ x: 8, y: 32 });
      }

      if (this.getPortraitSilhouette(card) === 'wing' || this.getPortraitSilhouette(card) === 'dragon') {
        Circle()
          .width(20)
          .height(14)
          .fill(this.getAccentColor(card))
          .position({ x: 8, y: 28 });
        Circle()
          .width(20)
          .height(14)
          .fill(this.getAccentColor(card))
          .position({ x: 46, y: 28 });
      }

      Rect()
        .width(this.getPortraitSilhouette(card) === 'giant' ? 32 : 24)
        .height(this.getPortraitSilhouette(card) === 'giant' ? 34 : 28)
        .fill(card.color)
        .borderRadius(8)
        .position({ x: this.getPortraitSilhouette(card) === 'giant' ? 21 : 25, y: this.getPortraitSilhouette(card) === 'horse' || this.getPortraitSilhouette(card) === 'hog' ? 20 : 29 });

      Circle()
        .width(20)
        .height(20)
        .fill(this.getFaceColor(card))
        .position({ x: 27, y: this.getPortraitSilhouette(card) === 'horse' || this.getPortraitSilhouette(card) === 'hog' ? 12 : 21 });

      this.buildPortraitWeapon(card);

      Text(card.icon ?? card.name.substring(0, 1))
        .fontSize(12)
        .fontWeight(FontWeight.Bold)
        .fontColor('#ffffff')
        .textAlign(TextAlign.Center)
        .width(18)
        .position({ x: 28, y: 39 });
    }
    .width(74)
    .height(62)
    .position({ x: 0, y: 18 });
  }

  @Builder
  private buildPortraitWeapon(card: CardData) {
    if (this.getPortraitSilhouette(card) === 'bow') {
      Rect().width(4).height(32).fill('#6d4c41').borderRadius(2).position({ x: 52, y: 18 });
      Rect().width(22).height(3).fill('#eeeeee').borderRadius(2).position({ x: 42, y: 33 });
    } else if (this.getPortraitSilhouette(card) === 'staff') {
      Rect().width(4).height(38).fill('#8d6e63').borderRadius(2).position({ x: 52, y: 12 });
      Circle().width(10).height(10).fill(this.getAccentColor(card)).position({ x: 49, y: 8 });
    } else if (this.getPortraitSilhouette(card) === 'gun') {
      Rect().width(30).height(5).fill('#4e342e').borderRadius(2).position({ x: 40, y: 30 });
    } else if (this.getPortraitSilhouette(card) === 'axe') {
      Rect().width(25).height(5).fill('#cfd8dc').borderRadius(2).rotate({ angle: -24 }).position({ x: 42, y: 26 });
    } else if (this.getPortraitSilhouette(card) === 'bomb') {
      Circle().width(16).height(16).fill('#202124').position({ x: 50, y: 25 });
      Rect().width(4).height(10).fill('#ff7043').borderRadius(2).position({ x: 58, y: 17 });
    } else if (this.getPortraitSilhouette(card) === 'shield') {
      Rect().width(18).height(24).fill('#b0bec5').borderRadius(5).position({ x: 12, y: 27 });
      Rect().width(22).height(5).fill('#d7ccc8').borderRadius(2).rotate({ angle: -20 }).position({ x: 44, y: 28 });
    } else if (this.getPortraitSilhouette(card) === 'armor') {
      Rect().width(card.id === 'pekka' ? 36 : 28).height(18).fill('#273746').borderRadius(5).position({ x: card.id === 'pekka' ? 19 : 23, y: 32 });
      Circle().width(6).height(6).fill('#80deea').position({ x: 34, y: 27 });
    }
  }

  private getPortraitSilhouette(card: CardData): string {
    if (card.id === 'barbarians') return 'shield';
    if (card.id === 'archer' || card.id === 'elf_archer' || card.id === 'princess') return 'bow';
    if (card.id === 'witch' || card.id === 'wizard' || card.id === 'ice_wizard') return 'staff';
    if (card.id === 'valkyrie') return 'axe';
    if (card.id === 'prince') return 'horse';
    if (card.id === 'mini_pekka' || card.id === 'pekka') return 'armor';
    if (card.id === 'giant_skeleton' || card.id === 'giant' || card.id === 'royal_giant') return 'giant';
    if (card.id === 'baby_dragon') return 'dragon';
    if (card.id === 'hog_rider') return 'hog';
    if (card.id === 'bomber') return 'bomb';
    if (card.id === 'musketeer') return 'gun';
    if (card.id === 'minions') return 'wing';
    return 'round';
  }

  private getAccentColor(card: CardData): string {
    if (card.id === 'ice_wizard') return '#dff9ff';
    if (card.id === 'witch') return '#d56cff';
    if (card.id === 'wizard') return '#ff9f43';
    if (card.id === 'princess') return '#ffc0dc';
    if (card.id === 'baby_dragon') return '#8cff9a';
    if (card.id === 'minions') return '#a29bfe';
    return '#f1c40f';
  }

  private getFaceColor(card: CardData): string {
    if (card.id === 'skeletons' || card.id === 'giant_skeleton' || card.id === 'bomber') return '#f8f9fa';
    if (card.id === 'mini_pekka' || card.id === 'pekka') return '#17202a';
    if (card.id === 'baby_dragon' || card.id === 'minions') return '#b8f7c0';
    return '#f3d8c0';
  }

  private getPowerRatio(card: CardData): number {
    if (card.type === 'spell') {
      return Math.min(1, (card.radius ?? 2) / 4);
    }
    if (card.type === 'trap') {
      return Math.min(1, (card.damage ?? 0) / 200);
    }
    const healthScore = Math.min(1, (card.health ?? 0) / 1200);
    const damageScore = Math.min(1, (card.damage ?? 0) / 200);
    return Math.min(1, healthScore * 0.55 + damageScore * 0.45);
  }

  private getPowerColor(card: CardData): string {
    if (card.type === 'spell') {
      return '#8e44ad';
    }
    if (card.type === 'trap') {
      return '#95a5a6';
    }
    return (card.cost ?? 0) >= 4 ? '#f39c12' : '#2ecc71';
  }
}
