import router from '@ohos.router';
import { common } from '@kit.AbilityKit';
import { CardLoader } from '../utils/CardLoader';
import { WebSocketClient, RoomErrorData, RoomStatusData, ServerInfoData } from '../utils/WebSocketClient';

@Entry
@Component
struct OnlineGame {
  @State private isLoading: boolean = true;
  @State private isConnected: boolean = false;
  @State private playerName: string = '';
  @State private roomId: string = '';
  @State private roomInput: string = '';
  @State private serverUrlInput: string = 'ws://10.0.2.2:8080';
  @State private statusText: string = '请先连接联机服务器';
  @State private serverInfoText: string = '未连接服务器';
  private readonly wsClient = WebSocketClient.getInstance();
  private hasOpenedBattlePage: boolean = false;

  private readonly waitingHandler = () => {
    this.statusText = this.playerName !== ''
      ? `${this.playerName} 正在等待对手加入房间...`
      : '正在等待对手加入房间...';
  };

  private readonly roomStatusHandler = (data: RoomStatusData | null) => {
    if (!data) {
      return;
    }
    this.roomId = data.roomId;
    if (typeof data.playerName === 'string' && data.playerName !== '') {
      this.playerName = data.playerName;
    }
    if (data.status === 'roomCreated') {
      this.statusText = `房间 ${data.roomId} 已创建，等待对手加入...`;
      return;
    }

    this.statusText = `房间已就绪：${data.roomId}，玩家：${this.playerName !== '' ? this.playerName : '未命名'}，准备进入对战...`;
    if (data.status === 'roomJoined' || data.status === 'roomReady') {
      this.openBattlePage();
    }
  };

  private readonly roomErrorHandler = (data: RoomErrorData | null) => {
    this.statusText = data?.reason ? `房间错误：${data.reason}` : '房间操作失败';
  };

  private readonly serverInfoHandler = (data: ServerInfoData | null) => {
    if (!data) {
      this.serverInfoText = '服务器信息不可用';
      return;
    }
    const name = data.serverName ?? '联机服务端';
    const version = data.version ?? 'unknown';
    const cards = typeof data.cardCount === 'number' ? data.cardCount : 0;
    const rooms = typeof data.roomCount === 'number' ? data.roomCount : 0;
    this.serverInfoText = `${name} v${version} | 卡牌:${cards} | 房间:${rooms}`;
  };

  private readonly closeHandler = () => {
    this.isConnected = false;
    this.roomId = '';
    this.playerName = '';
    this.statusText = '连接已断开';
  };

  async aboutToAppear(): Promise<void> {
    try {
      const context = getContext(this) as common.Context;
      if (context) {
        CardLoader.getInstance().setContext(context);
      }
      await CardLoader.getInstance().loadCards();
      this.wsClient.onServerInfo(this.serverInfoHandler);
      this.bindSocketEvents();
    } catch (error) {
      console.error('OnlineGame 初始化失败:', JSON.stringify(error));
      this.statusText = '卡牌资源加载失败';
    } finally {
      this.isLoading = false;
    }
  }

  aboutToDisappear(): void {
    this.roomId = '';
    this.roomInput = '';
    this.playerName = '';
    this.wsClient.offServerInfo(this.serverInfoHandler);
    this.unbindSocketEvents();
  }

  build() {
    if (this.isLoading) {
      Column() {
        LoadingProgress()
          .width(50)
          .height(50)
          .color('#00BFFF')
        Text('正在加载联机模式...')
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
        Row() {
          Button('返回')
            .width(82)
            .height(36)
            .fontSize(14)
            .backgroundColor('#555')
            .onClick(() => {
              router.back();
            })

          Text('联机对战')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#fff')
            .layoutWeight(1)
            .textAlign(TextAlign.Center)

          Button(this.isConnected ? '已连接' : '连接')
            .width(82)
            .height(36)
            .fontSize(14)
            .enabled(!this.isConnected)
            .backgroundColor(this.isConnected ? '#4CAF50' : '#2196F3')
            .onClick(() => {
              this.connectServer();
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 10, bottom: 8 })

        Text(this.statusText)
          .fontSize(14)
          .fontColor('#dfe6e9')
          .margin({ bottom: 8 })

        if (this.playerName !== '') {
          Text(`当前玩家：${this.playerName}`)
            .fontSize(12)
            .fontColor('#b2bec3')
            .margin({ bottom: 6 })
        }

        TextInput({ placeholder: 'ws://服务器IP:8080', text: this.serverUrlInput })
          .height(40)
          .fontSize(14)
          .backgroundColor('#ffffff')
          .onChange((value: string) => {
            this.serverUrlInput = value;
          })
          .margin({ bottom: 8, left: 12, right: 12 })

        Text(this.serverInfoText)
          .fontSize(12)
          .fontColor('#b2bec3')
          .margin({ bottom: 8 })

        if (this.roomId !== '') {
          Text(`当前房间号：${this.roomId}（4位数字）`)
            .fontSize(16)
            .fontColor('#ffffff')
            .margin({ bottom: 8 })
        }

        Row() {
          TextInput({ placeholder: '输入房间号加入对局', text: this.roomInput })
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .backgroundColor('#ffffff')
            .onChange((value: string) => {
              this.roomInput = value;
            })

          Button('创建房间')
            .margin({ left: 8 })
            .height(40)
            .enabled(this.isConnected)
            .backgroundColor(this.isConnected ? '#4CAF50' : '#777')
            .onClick(() => {
              this.createRoom();
            })

          Button('加入房间')
            .margin({ left: 8 })
            .height(40)
            .enabled(this.isConnected && this.roomInput.trim() !== '')
            .backgroundColor(this.isConnected && this.roomInput.trim() !== '' ? '#2196F3' : '#777')
            .onClick(() => {
              this.joinRoom();
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, bottom: 8 })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Start)
      .backgroundColor('#16213e')
    }
  }

  private connectServer(): void {
    const targetUrl = this.serverUrlInput.trim() === '' ? 'ws://10.0.2.2:8080' : this.serverUrlInput.trim();
    const fallbackUrl = this.buildFallbackUrl(targetUrl);

    this.statusText = `正在连接服务器：${targetUrl}...`;
    this.wsClient.connect(targetUrl)
      .then(() => {
        this.isConnected = true;
        this.statusText = '服务器已连接，请创建或加入房间';
      })
      .catch((error: Error) => {
        console.error('联机服务器连接失败（首选地址）:', JSON.stringify(error));
        if (fallbackUrl !== '' && fallbackUrl !== targetUrl) {
          this.statusText = `正在重试连接：${fallbackUrl}...`;
          this.wsClient.connect(fallbackUrl)
            .then(() => {
              this.isConnected = true;
              this.statusText = `服务器已连接（已自动切换到 ${fallbackUrl}）`;
            })
            .catch((fallbackError: Error) => {
              console.error('联机服务器连接失败（备用地址）:', JSON.stringify(fallbackError));
              this.isConnected = false;
              this.statusText = '连接失败，请将地址改为电脑局域网 IP 或确认服务端监听正常';
            });
          return;
        }

        this.isConnected = false;
        this.statusText = '连接失败，请确认服务端已启动或地址可访问';
      });
  }

  private buildFallbackUrl(url: string): string {
    if (url.indexOf('10.0.2.2') !== -1) {
      return url.replace('10.0.2.2', '127.0.0.1');
    }
    if (url.indexOf('127.0.0.1') !== -1) {
      return url.replace('127.0.0.1', '10.0.2.2');
    }
    if (url.indexOf('localhost') !== -1) {
      return url.replace('localhost', '10.0.2.2');
    }
    return '';
  }

  private createRoom(): void {
    if (!this.isConnected) {
      this.statusText = '请先连接服务器';
      return;
    }
    this.statusText = '正在创建房间...';
    this.wsClient.createRoom();
  }

  private joinRoom(): void {
    const roomId = this.roomInput.trim();
    if (!this.isConnected) {
      this.statusText = '请先连接服务器';
      return;
    }
    if (roomId === '') {
      this.statusText = '请输入房间号';
      return;
    }
    this.statusText = `正在加入房间：${roomId}`;
    this.wsClient.joinRoom(roomId);
  }

  private openBattlePage(): void {
    if (this.hasOpenedBattlePage) {
      return;
    }
    this.hasOpenedBattlePage = true;
    try {
      router.replaceUrl({ url: 'pages/OnlineBattle' });
    } catch (err) {
      this.hasOpenedBattlePage = false;
      console.error('进入在线对战页失败：', JSON.stringify(err));
      this.statusText = '进入对战页失败，请重试';
    }
  }

  private bindSocketEvents(): void {
    this.wsClient.onWaitingForOpponent(this.waitingHandler);
    this.wsClient.onRoomStatus(this.roomStatusHandler);
    this.wsClient.onRoomError(this.roomErrorHandler);
    this.wsClient.onClose(this.closeHandler);
  }

  private unbindSocketEvents(): void {
    this.wsClient.offWaitingForOpponent(this.waitingHandler);
    this.wsClient.offRoomStatus(this.roomStatusHandler);
    this.wsClient.offRoomError(this.roomErrorHandler);
    this.wsClient.offClose(this.closeHandler);
  }
}

export default OnlineGame;