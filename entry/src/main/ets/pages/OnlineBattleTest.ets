import router from '@ohos.router';
import { common } from '@kit.AbilityKit';
import { CardData } from '../model/CardData';
import { CardLoader } from '../utils/CardLoader';
import { OnlineBattleCanvas } from '../view/OnlineBattleCanvas';
import { OnlineCardHand } from '../view/OnlineCardHand';
import { GameState, CardCooldownMap } from '../utils/WebSocketClient';

@Entry
@Component
struct OnlineBattleTest {
  @State private selectedCardId: string = 'archer';
  @State private isLoading: boolean = true;
  @State private handCards: CardData[] = [];
  @State private elixirValue: number = 7.5;
  @State private cooldowns: CardCooldownMap = new CardCooldownMap();

  private readonly cardLoader: CardLoader = CardLoader.getInstance();

  private readonly mockGameState: GameState = {
    battleTime: 95,
    gameOver: false,
    winner: null,
    playerElixir: 7.5,
    enemyElixir: 4.0,
    playerHand: ['archer', 'barbarians', 'wizard', 'mini_pekka'],
    cardCooldowns: new CardCooldownMap(),
    units: [
      { id: 'u1', cardId: 'archer', x: 2.4, y: 14.2, health: 220, maxHealth: 300, team: 'player', isDead: false, isFlying: false, slowedUntil: 0 },
      { id: 'u2', cardId: 'barbarians', x: 5.1, y: 13.8, health: 520, maxHealth: 600, team: 'player', isDead: false, isFlying: false, slowedUntil: 0 },
      { id: 'u3', cardId: 'wizard', x: 3.8, y: 4.4, health: 630, maxHealth: 900, team: 'enemy', isDead: false, isFlying: false, slowedUntil: 0 },
      { id: 'u4', cardId: 'minions', x: 4.9, y: 3.2, health: 180, maxHealth: 180, team: 'enemy', isDead: false, isFlying: true, slowedUntil: 0 }
    ],
    traps: [
      { id: 't1', cardId: 'fireTrap', x: 2.5, y: 10.2, radius: 0.6, team: 'player', triggered: false },
      { id: 't2', cardId: 'iceTrap', x: 5.5, y: 7.8, radius: 0.6, team: 'enemy', triggered: false }
    ],
    towers: [
      { id: 'p1', x: 1.5, y: 16.2, health: 2200, maxHealth: 2500, team: 'player', type: 'princess', isDead: false },
      { id: 'p2', x: 5.5, y: 16.2, health: 2120, maxHealth: 2500, team: 'player', type: 'princess', isDead: false },
      { id: 'pk', x: 4.0, y: 17.1, health: 4200, maxHealth: 5000, team: 'player', type: 'king', isDead: false },
      { id: 'e1', x: 1.5, y: 1.8, health: 1600, maxHealth: 2500, team: 'enemy', type: 'princess', isDead: false },
      { id: 'e2', x: 5.5, y: 1.8, health: 1980, maxHealth: 2500, team: 'enemy', type: 'princess', isDead: false },
      { id: 'ek', x: 4.0, y: 0.9, health: 5000, maxHealth: 5000, team: 'enemy', type: 'king', isDead: false }
    ]
  };

  aboutToAppear(): void {
    const context = getContext(this) as common.Context;
    if (context) {
      this.cardLoader.setContext(context);
    }
    this.cardLoader.loadCards().then(() => {
      const cards: CardData[] = [];
      for (const cardId of this.mockGameState.playerHand) {
        const loadedCard = this.cardLoader.getCard(cardId);
        if (loadedCard) {
          cards.push(loadedCard);
        }
      }
      this.handCards = cards;
      this.elixirValue = this.mockGameState.playerElixir;
      if (this.mockGameState.cardCooldowns instanceof CardCooldownMap) {
        this.cooldowns = this.mockGameState.cardCooldowns;
      }
      this.isLoading = false;
    }).catch(() => {
      this.isLoading = false;
    });
  }

  build() {
    if (this.isLoading) {
      Column() {
        LoadingProgress()
          .width(50)
          .height(50)
          .color('#00BFFF')
        Text('正在加载测试数据...')
          .fontSize(18)
          .fontColor('#fff')
          .margin({ top: 20 })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#16213e')
    } else {
      Column() {
        OnlineBattleCanvas({
          selectedCardId: this.selectedCardId,
          playerTeam: 'player',
          mockGameState: this.mockGameState,
          onPlayCard: (cardId: string, gridX: number, gridY: number) => {
            console.info(`测试版出牌：${cardId} -> (${gridX.toFixed(2)}, ${gridY.toFixed(2)})`);
          }
        })
          .width('100%')
          .layoutWeight(1)

        OnlineCardHand({
          selectedCardId: $selectedCardId,
          mockHand: this.handCards,
          mockElixir: this.elixirValue,
          mockCooldowns: this.cooldowns,
          onCardSelected: (cardId: string) => {
            this.selectedCardId = cardId;
          }
        })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Start)
      .backgroundColor('#16213e')
    }
  }
}

export default OnlineBattleTest;