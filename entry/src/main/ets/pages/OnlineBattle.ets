import { common } from '@kit.AbilityKit';
import { CardLoader } from '../utils/CardLoader';
import { WebSocketClient, RoomStatusData, PlayCardFailedData } from '../utils/WebSocketClient';
import { OnlineBattleCanvas } from '../view/OnlineBattleCanvas';
import { OnlineCardHand } from '../view/OnlineCardHand';

@Entry
@Component
struct OnlineBattle {
  @State private isLoading: boolean = true;
  @State private selectedCardId: string = '';
  @State private playerTeam: 'player' | 'enemy' | '' = '';
  @State private roomId: string = '';
  @State private playerName: string = '';
  @State private statusText: string = '正在准备联机对战...';

  private readonly wsClient = WebSocketClient.getInstance();

  private readonly roomStatusHandler = (data: RoomStatusData | null) => {
    if (!data) {
      return;
    }
    this.roomId = data.roomId;
    this.playerTeam = data.playerTeam;
    if (typeof data.playerName === 'string' && data.playerName !== '') {
      this.playerName = data.playerName;
    }
    this.statusText = `房间 ${data.roomId} 已就绪，你的阵营：${data.playerTeam === 'player' ? '下方' : '上方'}`;
  };

  private readonly playCardFailedHandler = (data: PlayCardFailedData | null): void => {
    if (data) {
      this.statusText = `出牌失败：${data.reason ?? '圣水不足或卡牌不可用'}`;
    }
  };

  private readonly reconnectingHandler = (attempt: number, maxAttempts: number): void => {
    this.statusText = `连接断开，正在重连 (${attempt}/${maxAttempts})...`;
  };

  private readonly reconnectSuccessHandler = (): void => {
    this.statusText = '重连成功！对局已恢复';
  };

  aboutToAppear(): void {
    try {
      const context = getContext(this) as common.Context;
      if (context) {
        CardLoader.getInstance().setContext(context);
      }

      const cachedRoom = this.wsClient.getRoomStatus();
      if (cachedRoom) {
        this.roomStatusHandler(cachedRoom);
      }

      CardLoader.getInstance().loadCards().catch((error: Error) => {
        console.error('OnlineBattle 卡牌加载失败:', JSON.stringify(error));
        this.statusText = '卡牌资源加载失败';
      });

      this.wsClient.onRoomStatus(this.roomStatusHandler);
      this.wsClient.onPlayCardFailed(this.playCardFailedHandler);
      this.wsClient.onReconnecting(this.reconnectingHandler);
      this.wsClient.onReconnectSuccess(this.reconnectSuccessHandler);
    } catch (error) {
      console.error('OnlineBattle 初始化失败:', JSON.stringify(error));
      this.statusText = '对战页初始化失败';
    } finally {
      this.isLoading = false;
    }
  }

  aboutToDisappear(): void {
    this.selectedCardId = '';
    this.wsClient.offRoomStatus(this.roomStatusHandler);
    this.wsClient.offPlayCardFailed(this.playCardFailedHandler);
    this.wsClient.offReconnecting(this.reconnectingHandler);
    this.wsClient.offReconnectSuccess(this.reconnectSuccessHandler);
  }

  build() {
    if (this.isLoading) {
      Column() {
        LoadingProgress()
          .width(50)
          .height(50)
          .color('#00BFFF')
        Text('正在加载对战资源...')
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
          playerTeam: this.playerTeam,
          onPlayCard: (cardId: string, gridX: number, gridY: number) => {
            this.wsClient.playCard(cardId, gridX, gridY);
            this.statusText = `已请求出牌：${cardId}`;
          }
        })
          .width('100%')
          .layoutWeight(1)
          .alignSelf(ItemAlign.Center)

        OnlineCardHand({
          selectedCardId: $selectedCardId,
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

export default OnlineBattle;