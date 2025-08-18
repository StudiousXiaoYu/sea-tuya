import { Fish, FishState, DrawPoint } from '../model/Fish';
import { PaintPanel } from '../components/PaintPanel';
import media from '@ohos.multimedia.media';
import audio from '@ohos.multimedia.audio';

@Entry({ routeName: 'GamePage' })
@Component
struct GamePage {
  @State isPanelVisible: boolean = false;
  @State fishList: Fish[] = [];
  @State currentFish: Fish | null = null;
  @State animationTrigger: number = 0;
  private maxFishCount: number = 4;
  private fishIdCounter: number = 0;
  private animationTimer: number = -1;
  private audioPlayer: media.AVPlayer | null = null;
  private audioRenderer: audio.AudioRenderer | null = null;

  aboutToAppear() {
    // 启动动画定时器
    this.startAnimation();
    // 初始化背景音乐
    try {
      this.initBackgroundMusic();
    } catch (error) {
      console.error('Failed to start background music:', error);
    }
  }

  aboutToDisappear() {
    // 清理定时器
    if (this.animationTimer !== -1) {
      clearInterval(this.animationTimer);
    }
    // 停止背景音乐
    try {
      if (this.audioPlayer) {
        this.audioPlayer.stop();
        this.audioPlayer.release();
      }
    } catch (error) {
      console.error('Failed to stop background music:', error);
    }
  }

  // 启动游动动画
  startAnimation() {
    this.animationTimer = setInterval(() => {
      this.animationTrigger++;
      this.updateFishPositions();
    }, 50); // 更频繁的更新，使游动更流畅
  }
  
  // 初始化背景音乐 - 使用AVPlayer API
  async initBackgroundMusic() {
    try {
      console.info('Creating AVPlayer for background music...');
      
      // 创建AVPlayer实例
      this.audioPlayer = await media.createAVPlayer();
      
      // 设置音频属性
       this.audioPlayer.url = 'resource://RAWFILE/bgmusic.mp3';
       this.audioPlayer.loop = true;
      
      // 监听状态变化事件
      this.audioPlayer.on('stateChange', async (state) => {
        console.info(`AVPlayer state: ${state}`);
        try {
          switch (state) {
            case 'idle':
              console.info('AVPlayer is idle');
              break;
            case 'initialized':
              console.info('AVPlayer initialized, preparing...');
              await this.audioPlayer?.prepare();
              break;
            case 'prepared':
              console.info('AVPlayer prepared, starting playback...');
              await this.audioPlayer?.play();
              break;
            case 'playing':
              console.info('Background music is now playing!');
              break;
            case 'paused':
              console.info('Background music paused');
              break;
            case 'stopped':
              console.info('Background music stopped');
              break;
            case 'released':
              console.info('AVPlayer released');
              break;
            case 'error':
              console.error('AVPlayer entered error state');
              break;
          }
        } catch (stateError) {
          console.error('Error handling state change:', JSON.stringify(stateError));
        }
      });
      
      // 监听错误事件
      this.audioPlayer.on('error', (error) => {
        console.error('AVPlayer error occurred:', JSON.stringify(error));
      });
      
      // 监听播放完成事件
      this.audioPlayer.on('endOfStream', () => {
        console.info('Audio playback ended, will loop automatically');
      });
      
      // 开始准备播放
      console.info('Starting AVPlayer preparation...');
      await this.audioPlayer.prepare();
      
    } catch (error) {
      console.error('Failed to initialize background music with AVPlayer:', JSON.stringify(error));
      console.error('Error details:', error);
    }
  }
  
  // 更新鱼的位置
  updateFishPositions() {
    const deltaTime = 0.05; // 50ms = 0.05秒
    const screenWidth = 800; // 屏幕宽度
    const screenHeight = 400; // 屏幕高度
    const fishSize = 60; // 鱼的大小
    
    this.fishList = this.fishList.map(fish => {
      if (fish.state === FishState.SWIMMING) {
        // 更新位置
        fish.positionX += fish.velocityX * deltaTime;
        fish.positionY += fish.velocityY * deltaTime;
        
        // 边界检测和反弹
        if (fish.positionX <= 0 || fish.positionX >= screenWidth - fishSize) {
          fish.velocityX = -fish.velocityX; // X轴反弹
          fish.direction = fish.velocityX > 0 ? 'left' : 'right'; // 更新游动方向
          // 确保鱼不会超出边界
          fish.positionX = Math.max(0, Math.min(screenWidth - fishSize, fish.positionX));
        }
        
        if (fish.positionY <= 100 || fish.positionY >= screenHeight - fishSize) {
          fish.velocityY = -fish.velocityY; // Y轴反弹
          // 确保鱼不会超出边界
          fish.positionY = Math.max(100, Math.min(screenHeight - fishSize, fish.positionY));
        }
      }
      return fish;
    });
  }

  // 创建新鱼的方法 - 直接在屏幕内出现
  createNewFish(coloredFishImage?: Resource, drawingPoints?: DrawPoint[], fishTemplateId?: string): void {
    console.info('开始创建新鱼，涂鸦数据:', drawingPoints?.length || 0);
    
    // 如果鱼的数量已达到最大值，让最早的鱼消失
    if (this.fishList.length >= this.maxFishCount) {
      this.removeOldestFish();
    }
    
    // 设置鱼的随机位置（直接在屏幕内）
    const positionX: number = 100 + Math.random() * 600; // 屏幕内随机X位置
    const positionY: number = 120 + Math.random() * 200; // 屏幕内随机Y位置
    
    // 创建新的鱼（方向由速度自动决定）
    const fishId = (this.fishIdCounter++).toString();
    const newFish = new Fish(
      fishId,
      drawingPoints && drawingPoints.length > 0 ? 'colored_fish' : 'default_fish', // 有涂鸦数据时使用colored_fish标识
      positionX, // 直接在屏幕内
      positionY,
      'left', // 临时值，会被构造函数中的速度逻辑覆盖
      drawingPoints, // 传递涂鸦数据
      fishTemplateId // 传递鱼类模板ID
    );
    
    // 设置为游动状态
    newFish.state = FishState.SWIMMING;
    
    // 添加到鱼列表
    this.fishList = [...this.fishList, newFish];
    
    // 显示提示信息
    if (drawingPoints && drawingPoints.length > 0) {
      console.info(`涂鸦鱼 ${fishId} 出现在海洋中！位置: (${positionX}, ${positionY})，鱼列表长度: ${this.fishList.length}`);
    } else {
      console.info(`新鱼 ${fishId} 出现在海洋中！位置: (${positionX}, ${positionY})，鱼列表长度: ${this.fishList.length}`);
    }
  }

  // 移除最早的鱼 - 使用淡出效果
  removeOldestFish(): void {
    if (this.fishList.length > 0) {
      // 找到最早创建的鱼
      let oldestFish = this.fishList[0];
      for (let fish of this.fishList) {
        if (fish.createTime < oldestFish.createTime) {
          oldestFish = fish;
        }
      }
      
      // 设置鱼为退出状态
      const fishIndex = this.fishList.findIndex(f => f.id === oldestFish.id);
      if (fishIndex !== -1) {
        this.fishList[fishIndex].state = FishState.EXITING;
        this.fishList = [...this.fishList];
        
        // 延迟移除鱼
        setTimeout(() => {
          const finalIndex = this.fishList.findIndex(f => f.id === oldestFish.id);
          if (finalIndex !== -1) {
            this.fishList.splice(finalIndex, 1);
            this.fishList = [...this.fishList];
          }
        }, 1000); // 1秒后移除
      }
    }
  }

  // 自定义鱼儿组件，支持显示涂鸦
  @Builder
  FishComponent(fish: Fish) {
    Stack() {
      // 如果有涂鸦数据，只显示涂鸦效果，不显示基础图片
      if (fish.drawingPoints && fish.drawingPoints.length > 0) {
        // 绘制连续的涂鸦线条 - 使用多个连接的线段
        ForEach(fish.drawingPoints.slice(0, fish.drawingPoints.length - 1), (point: DrawPoint, index: number) => {
          Line()
            .width(3)
            .backgroundColor(point.color)
            .startPoint([
              (point.x / 300) * 80,
              (point.y / 180) * 48
            ])
            .endPoint([
              (fish.drawingPoints[index + 1].x / 300) * 80,
              (fish.drawingPoints[index + 1].y / 180) * 48
            ])
        }, (point: DrawPoint, index: number) => `${fish.id}_line_${index}`)
        
        // 在关键点位置添加小圆点，增强视觉效果
        ForEach(fish.drawingPoints.slice(0, 10), (point: DrawPoint, index: number) => {
          Circle({ width: 3, height: 3 })
            .fill(point.color)
            .stroke('#FFFFFF')
            .strokeWidth(1)
            .position({ 
              x: (point.x / 300) * 80 - 1.5,
              y: (point.y / 180) * 48 - 1.5
            })
        }, (point: DrawPoint, index: number) => `${fish.id}_point_${index}`)
      } else {
        // 没有涂鸦数据时才显示基础图片
        Image($r('app.media.startIcon'))
          .width(80)
          .height(48)
          .objectFit(ImageFit.Contain)
          .rotate({ angle: fish.direction === 'left' ? 0 : 180 })
          .opacity(fish.state === FishState.EXITING ? 0.3 : 1.0)
          .animation({
            duration: 1000,
            curve: Curve.EaseInOut,
            iterations: 1,
            playMode: PlayMode.Normal
          })
      }
    }
  }

  build() {
    Stack() {
      // 海洋动态背景
      Video({
        src: $r('app.media.bgjpg'),
        previewUri: $r('app.media.background')
      })
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .autoPlay(true)
        .loop(true)
        .muted(true)
        .controls(false)

      // 鱼类展示区域 - 使用原生动画
      ForEach(this.fishList, (fish: Fish, index: number) => {
        Stack() {
          // 自定义鱼儿组件，支持显示涂鸦
          this.FishComponent(fish)
        }
        .position({ x: fish.positionX, y: fish.positionY })
        // 添加游动效果 - 使用translate实现小幅摆动
        .translate({ 
          x: fish.state === FishState.SWIMMING ? 
            (Math.sin(this.animationTrigger * 0.1 + index) * 15) : 0,
          y: fish.state === FishState.SWIMMING ? 
            (Math.sin(this.animationTrigger * 0.08 + index * 0.5) * 8) : 0
        })
      }, (fish: Fish, index: number) => `${fish.id}_${index}`)

      // 涂鸦功能按钮 - 右上角
      Button({ type: ButtonType.Circle }) {
        Image($r('app.media.startIcon'))
          .width(24)
          .height(24)
      }
      .width(48)
      .height(48)
      .position({ x: '90%', y: '10%' })
      .backgroundColor('#007DFF')
      .onClick(() => {
        this.isPanelVisible = true;
      })
      // 按钮悬浮动画
      .scale({ x: 1.0, y: 1.0 })
      .animation({
        duration: 1000,
        curve: Curve.EaseInOut,
        iterations: -1,
        playMode: PlayMode.Alternate
      })

      // 临时测试按钮 - 测试涂鸦鱼创建
      Button('测试涂鸦鱼')
        .fontSize(12)
        .height(32)
        .width(80)
        .position({ x: '80%', y: '20%' })
        .backgroundColor('#FF6B6B')
        .fontColor('#FFFFFF')
        .onClick(() => {
          // 创建测试涂鸦数据
          const testDrawingPoints: DrawPoint[] = [
            { x: 50, y: 50, color: '#FF0000' },
            { x: 100, y: 50, color: '#FF0000' },
            { x: 150, y: 50, color: '#FF0000' },
            { x: 200, y: 50, color: '#FF0000' }
          ];
          this.createNewFish(undefined, testDrawingPoints, 'test_fish');
        })

      // 画画面板 - 添加滑入动画
      if (this.isPanelVisible) {
        PaintPanel({
          onFinish: (coloredFishImage: Resource | undefined, drawingData?: DrawPoint[]) => {
            console.info(`GamePage接收到涂鸦数据，点数: ${drawingData?.length || 0}`);
            console.info('接收到的涂鸦数据详情:', JSON.stringify(drawingData));
            
            // 只使用涂鸦数据创建新鱼，不依赖图片参数
            this.createNewFish(undefined, drawingData, 'user_painted_fish');
            this.isPanelVisible = false;
          },
          onClose: () => {
            this.isPanelVisible = false;
          }
        })
        .transition(TransitionEffect.SLIDE)
        .animation({
          duration: 300,
          curve: Curve.EaseOut
        })
      }

      // 添加一些装饰性的气泡动画
      Circle({ width: 20, height: 20 })
        .fill('#87CEEB')
        .opacity(0.3)
        .position({ x: 100, y: 300 })
        .translate({ y: Math.sin(this.animationTrigger * 0.08) * 50 })

      Circle({ width: 15, height: 15 })
        .fill('#87CEEB')
        .opacity(0.4)
        .position({ x: 500, y: 250 })
        .translate({ y: Math.sin(this.animationTrigger * 0.06 + 1) * 30 })

      Circle({ width: 25, height: 25 })
        .fill('#87CEEB')
        .opacity(0.2)
        .position({ x: 700, y: 320 })
        .translate({ y: Math.sin(this.animationTrigger * 0.05 + 2) * 40 })
    }
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}