import { router } from '@kit.ArkUI';
import { GameMode } from '../model/GameTypes';

@Entry
@Component
struct Index {
  @State buttonScale1: number = 1.0;
  @State buttonScale2: number = 1.0;
  @State titleAnimation: number = 0;
  @State bubbleAnimation: number = 0;
  private animationTimer: number = -1;

  aboutToAppear() {
    // 启动动画定时器
    this.animationTimer = setInterval(() => {
      this.titleAnimation++;
      this.bubbleAnimation++;
    }, 50);
  }

  aboutToDisappear() {
    if (this.animationTimer !== -1) {
      clearInterval(this.animationTimer);
      this.animationTimer = -1;
    }
  }

  // 导航到游戏页面
  navigateToGame(mode: GameMode): void {
    try {
      router.replaceUrl({
        url: 'pages/GamePageFixed',
        params: { gameMode: mode }
      });
      console.info(`导航到游戏模式: ${mode}`);
    } catch (error) {
      console.error('导航失败:', error);
    }
  }

  // 可爱的按钮组件
  @Builder
  CuteGameButton(
    title: string, 
    subtitle: string, 
    icon: string, 
    color: string,
    scale: number,
    onPress: () => void,
    onScaleChange: (scale: number) => void
  ): void {
    Column() {
      // 图标区域
      Circle({ width: 80, height: 80 })
        .fill(color)
        .shadow({ radius: 15, color: color, offsetY: 5, offsetX: 0 })
      
      Text(icon)
        .fontSize(40)
        .fontColor('#FFFFFF')
        .position({ x: '50%', y: '50%' })
        .markAnchor({ x: '50%', y: '50%' })
        .margin({ bottom: 15 })
      
      // 标题
      Text(title)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .textShadow({ radius: 3, color: 'rgba(0,0,0,0.3)', offsetX: 1, offsetY: 1 })
        .margin({ bottom: 5 })
      
      // 副标题
      Text(subtitle)
        .fontSize(14)
        .fontColor('#E8F4FD')
        .opacity(0.9)
        .textAlign(TextAlign.Center)
        .maxLines(2)
    }
    .width(180)
    .height(200)
    .padding(20)
    .backgroundColor('rgba(255,255,255,0.15)')
    .borderRadius(25)
    .backdropBlur(10)
    .border({ width: 2, color: 'rgba(255,255,255,0.3)' })
    .scale({ x: scale, y: scale })
    .animation({
      duration: 200,
      curve: Curve.EaseOut
    })
    .gesture(
      TapGesture()
        .onAction(() => {
          onScaleChange(0.95);
          setTimeout(() => {
            onScaleChange(1.0);
            setTimeout(() => onPress(), 100);
          }, 150);
        })
    )
  }

  build() {
    Stack() {
      // 动态渐变背景
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 45 + Math.sin(this.titleAnimation * 0.02) * 10,
          colors: [
            ['#4A90E2', 0.0],
            ['#7B68EE', 0.3], 
            ['#87CEEB', 0.6],
            ['#20B2AA', 1.0]
          ]
        })

      // 动态气泡背景
      ForEach([1, 2, 3, 4, 5, 6], (index: number) => {
        Circle({ 
          width: 30 + index * 15, 
          height: 30 + index * 15 
        })
          .fill(`rgba(255,255,255,${0.1 + index * 0.05})`)
          .position({ 
            x: `${10 + index * 15}%`, 
            y: `${20 + index * 10}%` 
          })
          .translate({ 
            y: Math.sin(this.bubbleAnimation * 0.03 + index) * 20,
            x: Math.cos(this.bubbleAnimation * 0.02 + index) * 10
          })
      })

      // 主要内容
      Column() {
        // 游戏标题
        Column() {
          Text('🐠')
            .fontSize(60)
            .margin({ bottom: 10 })
            .rotate({ angle: Math.sin(this.titleAnimation * 0.05) * 5 })
          
          Text('海洋奇幻世界')
            .fontSize(42)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .textShadow({ radius: 5, color: 'rgba(0,0,0,0.3)', offsetX: 2, offsetY: 2 })
            .letterSpacing(3)
            .margin({ bottom: 8 })
          
          Text('Ocean Fantasy World')
            .fontSize(16)
            .fontColor('#E8F4FD')
            .opacity(0.8)
            .letterSpacing(2)
            .margin({ bottom: 40 })
        }
        .translate({ y: Math.sin(this.titleAnimation * 0.04) * 8 })

        // 游戏模式选择按钮
        Row() {
          // 休闲涂鸦模式按钮
          this.CuteGameButton(
            '休闲涂鸦',
            '给小鱼涂上\n美丽的颜色',
            '🎨',
            '#FF6B9D',
            this.buttonScale1,
            () => this.navigateToGame(GameMode.CASUAL_DRAWING),
            (scale: number) => { this.buttonScale1 = scale; }
          )

          // 喂鱼冒险模式按钮  
          this.CuteGameButton(
            '喂鱼冒险',
            '控制小鱼\n成长冒险',
            '🐟',
            '#4ECDC4', 
            this.buttonScale2,
            () => this.navigateToGame(GameMode.FEEDING_FISH),
            (scale: number) => { this.buttonScale2 = scale; }
          )
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceEvenly)
        .margin({ bottom: 60 })

        // 底部提示
        Text('选择你喜欢的游戏模式开始冒险吧！')
          .fontSize(16)
          .fontColor('#E8F4FD')
          .opacity(0.7)
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .padding({ left: 40, right: 40 })

      // 装饰性元素
      Text('✨')
        .fontSize(30)
        .position({ x: '15%', y: '25%' })
        .rotate({ angle: this.titleAnimation * 2 })
        .opacity(0.6)

      Text('🌊')
        .fontSize(25)
        .position({ x: '85%', y: '30%' })
        .translate({ x: Math.sin(this.titleAnimation * 0.03) * 15 })
        .opacity(0.7)

      Text('🐚')
        .fontSize(20)
        .position({ x: '10%', y: '75%' })
        .rotate({ angle: -this.titleAnimation })
        .opacity(0.5)

      Text('⭐')
        .fontSize(18)
        .position({ x: '90%', y: '80%' })
        .scale({ x: 1 + Math.sin(this.titleAnimation * 0.04) * 0.2, y: 1 + Math.sin(this.titleAnimation * 0.04) * 0.2 })
        .opacity(0.6)
    }
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
