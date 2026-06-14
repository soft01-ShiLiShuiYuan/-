import { CardLoader } from '../utils/CardLoader';
import { BattleState } from '../model/BattleState';
import { BattleCanvas } from '../view/BattleCanvas';
import { CardHand } from '../view/CardHand';
import router from '@ohos.router';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct SingleGame {
  @State private isLoading: boolean = true;
  @State private gameStarted: boolean = false;
  @State private selectedDifficulty: 'easy' | 'normal' | 'hard' = 'normal';
  @State private selectedCardId: string = '';

  async aboutToAppear() {
    try {
      const context = getContext(this) as common.Context;
      if (context) {
        CardLoader.getInstance().setContext(context);
      }
      await CardLoader.getInstance().loadCards();
    } catch (e) {
      console.error('SingleGame 初始化失败:', JSON.stringify(e));
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    if (this.isLoading) {
      Column() {
        LoadingProgress()
          .width(50)
          .height(50)
          .color('#00BFFF')
        Text('正在加载...')
          .fontSize(18)
          .fontColor('#fff')
          .margin({ top: 20 })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#16213e')
    } else if (!this.gameStarted) {
      Column() {
        Button('返回')
          .width(100)
          .height(40)
          .fontSize(16)
          .backgroundColor('#555')
          .position({ x: 20, y: 20 })
          .onClick(() => {
            router.back();
          })

        Text('单机对战')
          .fontSize(48)
          .fontWeight(FontWeight.Bold)
          .fontColor('#fff')
          .margin({ bottom: 50 })

        Text('选择难度')
          .fontSize(24)
          .fontColor('#fff')
          .margin({ bottom: 30 })

        Button('简单')
          .width(200)
          .height(60)
          .fontSize(20)
          .backgroundColor(this.selectedDifficulty === 'easy' ? '#4CAF50' : '#555')
          .onClick(() => { this.selectedDifficulty = 'easy'; })
          .margin({ bottom: 20 })

        Button('普通')
          .width(200)
          .height(60)
          .backgroundColor(this.selectedDifficulty === 'normal' ? '#4CAF50' : '#555')
          .onClick(() => { this.selectedDifficulty = 'normal'; })
          .margin({ bottom: 20 })

        Button('困难')
          .width(200)
          .height(60)
          .fontSize(20)
          .backgroundColor(this.selectedDifficulty === 'hard' ? '#F44336' : '#555')
          .onClick(() => { this.selectedDifficulty = 'hard'; })
          .margin({ bottom: 50 })

        Button('开始游戏')
          .width(200)
          .height(60)
          .fontSize(24)
          .backgroundColor('#2196F3')
          .onClick(() => {
            BattleState.reset();
            BattleState.getInstance().setDifficulty(this.selectedDifficulty);
            this.selectedCardId = '';
            this.gameStarted = true;
          })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#16213e')
    } else {
      Column() {
        BattleCanvas({
          selectedCardId: this.selectedCardId,
          onBattlefieldTap: (gridX: number, gridY: number) => {
            if (this.selectedCardId !== '') {
              console.info('出牌: ' + this.selectedCardId + ' 网格坐标: ' + gridX.toFixed(2) + ', ' + gridY.toFixed(2));
              const success = BattleState.getInstance().playCard(
                this.selectedCardId,
                gridX,
                gridY,
                'player',
                Date.now()
              );
              if (success) {
                console.info('出牌成功！');
                this.selectedCardId = '';
              } else {
                console.error('出牌失败：圣水不足或卡牌无效');
              }
            }
          }
        })
          .width('100%')
          .layoutWeight(1)
          .alignSelf(ItemAlign.Center)

        CardHand({
          selectedCardId: $selectedCardId,
          onCardSelected: (cardId: string) => {
            console.info('选牌: ' + (cardId || '取消选择'));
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

export default SingleGame;
