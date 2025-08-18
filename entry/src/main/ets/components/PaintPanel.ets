import { COLOR_PALETTE, FISH_TEMPLATES, FishTemplate, DrawPoint } from '../model/Fish';

@Component
export struct PaintPanel {
  @State selectedFishIndex: number = 0;
  @State selectedColorIndex: number = 0;
  @State drawingPoints: DrawPoint[] = [];
  @State drawHistory: DrawPoint[][] = [];
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  
  // 回调函数，当用户完成涂鸦并点击发送按钮时调用
  onFinish: (coloredFishImage?: Resource, drawingData?: DrawPoint[]) => void = () => {};
  
  // 回调函数，当用户关闭面板时调用
  onClose: () => void = () => {};

  aboutToAppear() {
    console.info('PaintPanel组件初始化完成，使用图片显示模式');
  }

  // 撤销最后一步操作
  async undoLastAction() {
    if (this.drawHistory.length > 0) {
      // 获取上一步的绘制点
      const previousState = this.drawHistory.pop();
      if (previousState) {
        this.drawingPoints = previousState;
        await this.redrawCanvas();
      }
    }
  }

  // 保存当前绘制状态
  saveDrawState() {
    // 深拷贝当前绘制点
    const currentState: DrawPoint[] = JSON.parse(JSON.stringify(this.drawingPoints));
    this.drawHistory.push(currentState);
  }

  // 重新绘制画布
  async redrawCanvas() {
    // 清空画布
    this.context.clearRect(0, 0, 300, 180);
    
    // 重新绘制所有点，形成连续的线条
    if (this.drawingPoints.length > 0) {
      this.context.beginPath();
      this.context.moveTo(this.drawingPoints[0].x, this.drawingPoints[0].y);
      
      for (let i = 1; i < this.drawingPoints.length; i++) {
        const point = this.drawingPoints[i];
        const prevPoint = this.drawingPoints[i - 1];
        
        // 如果颜色相同，绘制连续线条
        if (point.color === prevPoint.color) {
          this.context.lineTo(point.x, point.y);
        } else {
          // 颜色不同时，完成当前路径并开始新路径
          this.context.strokeStyle = prevPoint.color;
          this.context.lineWidth = 8;
          this.context.lineCap = 'round';
          this.context.lineJoin = 'round';
          this.context.stroke();
          
          this.context.beginPath();
          this.context.moveTo(point.x, point.y);
        }
      }
      
      // 绘制最后一段路径
      if (this.drawingPoints.length > 0) {
        const lastPoint = this.drawingPoints[this.drawingPoints.length - 1];
        this.context.strokeStyle = lastPoint.color;
        this.context.lineWidth = 8;
        this.context.lineCap = 'round';
        this.context.lineJoin = 'round';
        this.context.stroke();
      }
    }
  }

  build() {
    Row() {
      // 左侧涂鸦区域
      Column() {
        // 面板标题
        Row() {
          Text($r('app.string.paint_panel_title'))
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
          
          Blank()
          
          Button() {
            Image($r('app.media.startIcon'))
              .width(20)
              .height(20)
          }
          .type(ButtonType.Circle)
          .width(32)
          .height(32)
          .backgroundColor('#F0F0F0')
          .onClick(() => {
            this.onClose();
          })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .backgroundColor('#FAFAFA')
        .borderRadius({ topLeft: 12, topRight: 12 })
        
        // 鱼类选择区域
        Text($r('app.string.select_fish'))
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#666666')
          .margin({ top: 6, bottom: 4 })
        
        Row() {
          ForEach(FISH_TEMPLATES, (fish: FishTemplate, index: number) => {
            Column() {
              Image(fish.outlineImage)
                .width(60)
                .height(45)
                .objectFit(ImageFit.Contain)
                .backgroundColor(this.selectedFishIndex === index ? '#E3F2FD' : '#FFFFFF')
                .border(this.selectedFishIndex === index ? {
                  width: 2,
                  color: '#2196F3',
                  style: BorderStyle.Solid
                } : {
                  width: 1,
                  color: '#E0E0E0',
                  style: BorderStyle.Solid
                })
                .borderRadius(8)
                .onClick(() => {
                  this.selectedFishIndex = index;
                  this.drawingPoints = [];
                  this.drawHistory = [];
                  
                  // 清空画布
                  this.context.clearRect(0, 0, 300, 180);
                })
              
              Text(fish.name)
                .fontSize(12)
                .fontColor(this.selectedFishIndex === index ? '#2196F3' : '#999999')
                .margin({ top: 3 })
            }
            .margin(3)
          })
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceAround)
        .margin({ top: 2, bottom: 4 })
        
        // 涂鸦区域 - 使用Stack组合Image和Canvas
        Stack() {
          // 底层显示鱼类图片
          if (this.selectedFishIndex === 0) {
            // 鲨鱼使用shark.png
            Image($r('app.media.shark'))
              .width('100%')
              .height(180)
              .objectFit(ImageFit.Contain)
              .backgroundColor('#FFFFFF')
          } else {
            // 其他鱼类使用默认图片
            Image(FISH_TEMPLATES[this.selectedFishIndex].outlineImage)
              .width('100%')
              .height(180)
              .objectFit(ImageFit.Contain)
              .backgroundColor('#FFFFFF')
          }
          
          // 上层Canvas用于涂鸦
          Canvas(this.context)
            .width('100%')
            .height(180)
            .backgroundColor('transparent')
            .onReady(() => {
              console.info('Canvas准备就绪');
              // Canvas准备就绪后清空画布
              this.context.clearRect(0, 0, 300, 180);
            })
            .onTouch((event: TouchEvent) => {
              // 获取触摸点坐标
              const touch = event.touches[0];
              if (!touch) {
                console.info('没有触摸点数据');
                return;
              }
              
              // 直接使用触摸事件的坐标，HarmonyOS已经提供了相对于组件的坐标
              const touchX = touch.x;
              const touchY = touch.y;
              
              console.info(`触摸事件: ${event.type}, 位置: (${touchX}, ${touchY}), 颜色: ${COLOR_PALETTE[this.selectedColorIndex]}`);
              
              // 检查触摸点是否在Canvas范围内
              if (touchX < 0 || touchX > 300 || touchY < 0 || touchY > 180) {
                console.info(`触摸点超出范围: (${touchX}, ${touchY})`);
                return;
              }
              
              if (event.type === TouchType.Down) {
                console.info(`开始绘制，起始点: (${touchX}, ${touchY})`);
                // 保存当前状态，用于撤销功能
                this.saveDrawState();
                // 开始新的绘制路径
                this.context.beginPath();
                this.context.moveTo(touchX, touchY);
                // 添加起始点
                this.drawingPoints.push({
                  x: touchX,
                  y: touchY,
                  color: COLOR_PALETTE[this.selectedColorIndex]
                });
                console.info(`当前绘制点数量: ${this.drawingPoints.length}`);
              }
              
              if (event.type === TouchType.Move) {
                // 绘制连续线条
                this.context.lineTo(touchX, touchY);
                this.context.strokeStyle = COLOR_PALETTE[this.selectedColorIndex];
                this.context.lineWidth = 8;
                this.context.lineCap = 'round';
                this.context.lineJoin = 'round';
                this.context.stroke();
                
                // 添加移动点
                this.drawingPoints.push({
                  x: touchX,
                  y: touchY,
                  color: COLOR_PALETTE[this.selectedColorIndex]
                });
                console.info(`绘制移动点: (${touchX}, ${touchY}), 总点数: ${this.drawingPoints.length}`);
              }
              
              if (event.type === TouchType.Up) {
                console.info(`完成绘制，总点数: ${this.drawingPoints.length}`);
                // 完成绘制路径
                this.context.closePath();
              }
            })
        }
        .width('100%')
        .height(180)
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .border({ width: 1, color: '#E0E0E0' })
        
        // 操作按钮区域
        Row() {
          Button('撤销')
            .fontSize(14)
            .height(36)
            .width('45%')
            .backgroundColor('#F5F5F5')
            .fontColor('#666666')
            .borderRadius(6)
            .onClick(async () => {
              await this.undoLastAction();
            })
          
          Button('发送')
            .fontSize(14)
            .height(36)
            .width('45%')
            .backgroundColor('#2196F3')
            .fontColor('#FFFFFF')
            .borderRadius(6)
            .onClick(async () => {
              console.info(`准备发送涂鸦数据，点数: ${this.drawingPoints.length}`);
              console.info('涂鸦数据详情:', JSON.stringify(this.drawingPoints));
              
              // 只发送涂鸦数据，不包含图片信息
              this.onFinish(undefined, this.drawingPoints);
              
              // 清空画布
              this.drawingPoints = [];
              this.drawHistory = [];
              this.context.clearRect(0, 0, 300, 180);
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ top: 8 })
      }
      .width('75%')
      .height('100%')
      .padding({ left: 8, right: 8, top: 4, bottom: 8 })
      .alignItems(HorizontalAlign.Center)
      .justifyContent(FlexAlign.Start)
      
      // 分隔线
      Line()
        .width(1)
        .height('100%')
        .backgroundColor('#E5E5E5')
        .margin({ left: 4, right: 4 })
      
      // 右侧颜色选择区域
      Column() {
        Text($r('app.string.select_color'))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#666666')
          .margin({ top: 4, bottom: 2 })
        
        Scroll() {
          Column() {
            ForEach(COLOR_PALETTE, (color: string, index: number) => {
              Circle({ width: 30, height: 30 })
                .fill(color)
                .stroke(this.selectedColorIndex === index ? '#2196F3' : '#E0E0E0')
                .strokeWidth(this.selectedColorIndex === index ? 2 : 1)
                .margin(3)
                .onClick(() => {
                  this.selectedColorIndex = index;
                })
            })
          }
        }
        .height('90%')
        .scrollBar(BarState.Off)
      }
      .width('20%')
      .height('100%')
      .padding({ left: 4, top: 8 })
      .alignItems(HorizontalAlign.Center)
      .justifyContent(FlexAlign.Start)
    }
    .width('70%')
    .height('100%')
    .backgroundColor('#FFFFFF')
    .position({ x: '15%', y: '0%' })
    .borderRadius(12)
    .shadow({ radius: 8, color: 'rgba(0,0,0,0.1)', offsetX: 0, offsetY: 4 })
    .zIndex(9999)
    .animation({
      duration: 300,
      curve: Curve.EaseOut,
      iterations: 1,
      playMode: PlayMode.Normal
    })
  }
}
