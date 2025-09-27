import { Fish, FishState, DrawPoint } from '../model/Fish';
import { PaintPanel } from '../components/PaintPanel';
import { RockerComponent, CoordinateType } from '@liuzhanghao/remote';
import media from '@ohos.multimedia.media';
import audio from '@ohos.multimedia.audio';

// 第三方摇杆事件类型（文件顶层声明）
interface RockerTiltEvent {
  x?: number;
  y?: number;
  tiltX?: number;
  tiltY?: number;
  dx?: number;
  dy?: number;
  percentX?: number;
  percentY?: number;
  ratioX?: number;
  ratioY?: number;
  angle?: number;
  radius?: number;
}

@Entry({ routeName: 'GamePage' })
@Component
struct GamePage {
  @State isPanelVisible: boolean = false;
  @State fishList: Fish[] = [];
  @State currentFish: Fish | null = null;
  @State animationTrigger: number = 0;
  @State joystickActive: boolean = false;
  @State joystickKnobX: number = 60; // 相对摇杆组件坐标
  @State joystickKnobY: number = 60; // 相对摇杆组件坐标
  @State joystickVecX: number = 0;   // -1..1
  @State joystickVecY: number = 0;   // -1..1
  private maxFishCount: number = 4;
  private fishIdCounter: number = 0;
  private animationTimer: number = -1;
  private audioPlayer: media.AVPlayer | null = null;
  private audioRenderer: audio.AudioRenderer | null = null;
  private joystickRadius: number = 50; // 摇杆半径（用于第三方摇杆的半径配置）

  // 第三方摇杆事件回调（兼容多签名）：
  // 1) onTilt(x: number, y: number)
  // 2) onTilt(angle: number)
  // 3) onTilt(event: RockerTiltEvent)
  onTilt(xOrEvent?: number | RockerTiltEvent, yMaybe?: number, evMaybe?: RockerTiltEvent): void {
    let rawX: number | undefined;
    let rawY: number | undefined;
    let dbgSrc: string = '';

    // 情况1：两个数值参数（优先处理）
    if (typeof xOrEvent === 'number' && typeof yMaybe === 'number') {
      rawX = xOrEvent;
      rawY = yMaybe;
      dbgSrc = 'xy';
    } else if (typeof xOrEvent === 'number' && (yMaybe === undefined || typeof yMaybe !== 'number')) {
      // 情况2：单数值（角度），按弧度/角度推断
      const angleVal: number = xOrEvent;
      let theta = angleVal;
      if (Math.abs(theta) > Math.PI * 2) {
        theta = (theta * Math.PI) / 180;
      }
      rawX = Math.cos(theta);
      rawY = Math.sin(theta);
      dbgSrc = 'angle';
    } else {
      // 情况3：对象事件（可能来源于第3个参数或第1个参数）
      const event: RockerTiltEvent | undefined = (evMaybe ?? (xOrEvent as RockerTiltEvent | undefined));
      if (event) {
        rawX = event.x ?? event.tiltX ?? event.dx ?? event.ratioX ?? event.percentX ?? undefined;
        rawY = event.y ?? event.tiltY ?? event.dy ?? event.ratioY ?? event.percentY ?? undefined;
        if ((rawX === undefined || rawY === undefined) && event.angle !== undefined) {
          let theta = event.angle;
          if (Math.abs(theta) > Math.PI * 2) {
            theta = (theta * Math.PI) / 180;
          }
          const r = (event.radius ?? 1);
          rawX = r * Math.cos(theta);
          rawY = r * Math.sin(theta);
        }
        dbgSrc = 'event';
      }
    }

    if (rawX === undefined) rawX = 0;
    if (rawY === undefined) rawY = 0;
    console.info(`[Rocker] src=${dbgSrc} -> rawX=${rawX}, rawY=${rawY}`);

    // 归一化
    const radius = Math.max(1, this.joystickRadius);
    const maxAbs = Math.max(Math.abs(rawX), Math.abs(rawY));
    if (maxAbs > 1.2 && maxAbs <= 100) {
      rawX = rawX / 100;
      rawY = rawY / 100;
    } else if (maxAbs > 1.2) {
      rawX = rawX / radius;
      rawY = rawY / radius;
    }
    const deadZone = 0.03;
    const withDeadZone = (v: number) => (Math.abs(v) < deadZone ? 0 : v);
    const clamp = (v: number) => Math.max(-1, Math.min(1, v));
    this.joystickVecX = clamp(withDeadZone(rawX));
    this.joystickVecY = clamp(withDeadZone(-rawY)); // 上推为上
    console.info(`[Rocker] vec=(${this.joystickVecX.toFixed(2)}, ${this.joystickVecY.toFixed(2)})`);
  }


  aboutToAppear() {
    // 启动动画定时器
    this.startAnimation();
    // 初始化背景音乐
    try {
      this.initBackgroundMusic();
    } catch (error) {
      console.error('Failed to start background music:', error);
    }
    // 若无鱼，自动创建一条默认鱼供摇杆控制
    if (this.fishList.length === 0) {
      this.createNewFish(undefined, undefined, 'default_auto');
    }
  }

  aboutToDisappear() {
    // 清理定时器
    if (this.animationTimer !== -1) {
      try {
        clearInterval(this.animationTimer);
      } catch (e) {
        console.warn('clearInterval failed:', JSON.stringify(e));
      } finally {
        this.animationTimer = -1;
      }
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
    if (this.animationTimer !== -1) {
      return;
    }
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
        // 若为当前被摇杆控制的鱼，则用摇杆向量设置速度
        if (this.currentFish && fish.id === this.currentFish.id) {
          const maxSpeedX = 160; // X轴最大速度
          const maxSpeedY = 120; // Y轴最大速度
          fish.velocityX = this.joystickVecX * maxSpeedX;
          fish.velocityY = this.joystickVecY * maxSpeedY;
          if (Math.abs(fish.velocityX) > 1) {
            fish.direction = fish.velocityX > 0 ? 'left' : 'right';
          }
        }
        // 更新位置
        fish.positionX += fish.velocityX * deltaTime;
        fish.positionY += fish.velocityY * deltaTime;
        
        // 边界检测（受控鱼不反弹，只钳制；非受控鱼保持原有反弹）
        const isControlled = this.currentFish && fish.id === this.currentFish.id;
        if (isControlled) {
          fish.positionX = Math.max(0, Math.min(screenWidth - fishSize, fish.positionX));
          fish.positionY = Math.max(100, Math.min(screenHeight - fishSize, fish.positionY));
        } else {
          if (fish.positionX <= 0 || fish.positionX >= screenWidth - fishSize) {
            fish.velocityX = -fish.velocityX; // X轴反弹
            fish.direction = fish.velocityX > 0 ? 'left' : 'right';
            fish.positionX = Math.max(0, Math.min(screenWidth - fishSize, fish.positionX));
          }
          if (fish.positionY <= 100 || fish.positionY >= screenHeight - fishSize) {
            fish.velocityY = -fish.velocityY; // Y轴反弹
            fish.positionY = Math.max(100, Math.min(screenHeight - fishSize, fish.positionY));
          }
        }
      }
      return fish;
    });
  }

  // 创建新鱼的方法 - 直接在屏幕内出现
  createNewFish(coloredFishImage?: Resource, drawingPoints?: DrawPoint[], fishTemplateId?: string): void {
    console.info('开始创建新鱼，涂鸦数据:', drawingPoints?.length || 0);
    
    // 如果有涂鸦数据，记录详细信息
    if (drawingPoints && drawingPoints.length > 0) {
      console.info('涂鸦数据详情:', JSON.stringify(drawingPoints));
      console.info('涂鸦颜色信息:');
      drawingPoints.forEach((point, index) => {
        console.info(`点 ${index}: 位置(${point.x}, ${point.y}), 颜色: ${point.color}`);
      });
      
      // 计算涂鸦的边界范围
      const minX = Math.min(...drawingPoints.map(p => p.x));
      const maxX = Math.max(...drawingPoints.map(p => p.x));
      const minY = Math.min(...drawingPoints.map(p => p.y));
      const maxY = Math.max(...drawingPoints.map(p => p.y));
      console.info(`涂鸦边界范围: X(${minX}-${maxX}), Y(${minY}-${maxY})`);
      
      // 记录坐标转换信息
      console.info(`Canvas尺寸: 300x180, 鱼尺寸: 80x48`);
      console.info(`涂鸦点数: ${drawingPoints.length}`);
    }
    
    // 只保留一条鱼：创建新鱼前清空已有鱼
    this.fishList = [];
    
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
    this.currentFish = newFish; // 将新鱼设为当前可控制的鱼
    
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
          if (index + 1 < fish.drawingPoints.length) {
            Line()
              .width(2)
              .backgroundColor(point.color)
              .startPoint([
                Math.max(0, Math.min(80, (point.x / 300) * 80)),
                Math.max(0, Math.min(48, (point.y / 180) * 48))
              ])
              .endPoint([
                Math.max(0, Math.min(80, (fish.drawingPoints[index + 1].x / 300) * 80)),
                Math.max(0, Math.min(48, (fish.drawingPoints[index + 1].y / 180) * 48))
              ])
              .opacity(0.8)
          }
        }, (point: DrawPoint, index: number) => `${fish.id}_line_${index}`)
        
        // 在每个点位置添加小圆点，显示不连续的点
        ForEach(fish.drawingPoints, (point: DrawPoint, index: number) => {
          Circle({ width: 4, height: 4 })
            .fill(point.color)
            .stroke('#FFFFFF')
            .strokeWidth(1)
            .position({ 
              x: Math.max(0, Math.min(80, (point.x / 300) * 80)) - 2,
              y: Math.max(0, Math.min(48, (point.y / 180) * 48)) - 2
            })
            .opacity(0.9)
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

      // 第三方摇杆控件（右下角，略偏左上）
      RockerComponent({
        rockerOptions: {
          tiltRadius: this.joystickRadius,
          coordinate: CoordinateType.cartesian,
          getBackgroundStyle: () => new ImageBitmap("img/remote_background.svg"),
          getTiltStyle: () => new ImageBitmap("img/remote.svg")
        },
        // 兼容库可能的多参数回调签名
        tiltEvent: (x: number, y?: number, ev?: RockerTiltEvent): void => { this.onTilt(x, y, ev); }
      })
        .width('120vp')
        .height('120vp')
        .position({ x: '78%', y: '72%' })
        .zIndex(10000)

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