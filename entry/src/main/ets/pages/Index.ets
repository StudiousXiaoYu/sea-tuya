import { router } from '@kit.ArkUI';
import './GamePage'; // 引入命名路由页面
import './TestImagePage'; // 引入命名路由页面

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
          .margin({ bottom: 30 })
        
        Button('测试图片加载')
          .fontSize(16)
          .backgroundColor('#FF6B35')
          .fontColor('#FFFFFF')
          .borderRadius(8)
          .padding({ left: 20, right: 20, top: 10, bottom: 10 })
          .onClick(() => {
            router.pushUrl({
              url: 'pages/TestImagePage'
            }).catch((error: Error) => {
              console.error('跳转到测试页面失败:', error);
            });
          })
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
