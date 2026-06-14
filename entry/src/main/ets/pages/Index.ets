import router from '@ohos.router';

@Entry
@Component
struct Index {
  build() {
    Column() {
      Text('卡牌战争')
        .fontSize(48)
        .fontWeight(FontWeight.Bold)
        .fontColor('#fff')
        .margin({ bottom: 80 })

      Button('单机对战')
        .width(250)
        .height(70)
        .fontSize(24)
        .backgroundColor('#4CAF50')
        .onClick(async () => {
          try {
            // 异步跳转必须包在 try 内部
            await router.pushUrl({ url: 'pages/SingleGame' });
          } catch (err) {
            // 捕获所有跳转异常，打印错误码定位问题
            console.error('页面跳转失败，错误码：', err.code, '详情：', err.message);
            // 可选：弹窗提示用户跳转失败
          }
        })
        .margin({ bottom: 30 })

      Button('联机对战')
        .width(250)
        .height(70)
        .fontSize(24)
        .backgroundColor('#2196F3')
        .onClick(async () => {
          try {
            // 异步跳转必须包在 try 内部
            await router.pushUrl({ url: 'pages/OnlineGame' });
          } catch (err) {
            // 捕获所有跳转异常，打印错误码定位问题
            console.error('页面跳转失败，错误码：', err.code, '详情：', err.message);
            // 可选：弹窗提示用户跳转失败
          }
        })

      Button('联机测试版')
        .width(250)
        .height(70)
        .fontSize(24)
        .backgroundColor('#9C27B0')
        .onClick(async () => {
          try {
            await router.pushUrl({ url: 'pages/OnlineBattleTest' });
          } catch (err) {
            console.error('页面跳转失败，错误码：', err.code, '详情：', err.message);
          }
        })
        .margin({ top: 30 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#16213e')
  }
}