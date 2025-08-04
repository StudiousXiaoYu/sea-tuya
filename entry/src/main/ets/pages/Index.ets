import { router } from '@kit.ArkUI';

@Entry
@Component
struct Index {
  build() {
    Stack() {
      Image($r('app.media.background'))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .onClick(() => {
          router.pushUrl({
            url: 'pages/GamePage'
          }).catch((error: Error) => {
            console.error('路由跳转失败:', error);
          });
        })
      
      Column() {
        Text('海洋涂鸦')
          .fontSize(36)
          .fontColor('#FFFFFF')
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 20 })
        
        Text('点击屏幕进入游戏')
          .fontSize(20)
          .fontColor('#FFFFFF')
          .opacity(0.8)
      }
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .position({ x: '50%', y: '50%' })
      .translate({ x: '-50%', y: '-50%' })
    }
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
