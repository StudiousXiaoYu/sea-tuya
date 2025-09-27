import { COLOR_PALETTE, FISH_TEMPLATES, FishTemplate, DrawPoint } from '../model/Fish';

@Component
export struct PaintPanel {
  @State selectedFishIndex: number = 0;
  @State selectedColorIndex: number = 0;
  @State drawingPoints: DrawPoint[] = [];
  @State drawHistory: DrawPoint[][] = [];
  @State isDrawing: boolean = false; // 新增：标记是否正在绘制
  @State currentDrawingColor: string = ''; // 新增：当前绘制会话的颜色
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
     // 获取Canvas的实际尺寸
     const canvasWidth = 300;
     const canvasHeight = 180;
     // 完全清空画布，包括可能的残留状态
     this.context.clearRect(0, 0, canvasWidth, canvasHeight);
     // 重置Canvas状态
     this.context.resetTransform();
     // 设置默认样式
     this.context.strokeStyle = 'transparent';
     this.context.fillStyle = 'transparent';
     // 确保没有默认的绘制路径
     this.context.beginPath();
           // 强制刷新Canvas状态
      this.context.closePath();
      // 额外确保没有默认的绘制状态
      this.context.stroke();
      this.context.fill();
      
      // 重新绘制所有点，只绘制点不绘制线条
      if (this.drawingPoints.length > 0) {
        for (let i = 0; i < this.drawingPoints.length; i++) {
          const point = this.drawingPoints[i];
          
                     // 允许显示所有点，包括左侧区域
           // 但在发送前会过滤掉左侧的点
           if (point.x <= 10 || point.y <= 10 || point.x >= canvasWidth - 10 || point.y >= canvasHeight - 10) {
             console.info('边界区域禁止显示');
             continue;
           }
          
          // 绘制每个点
          this.context.beginPath();
          this.context.arc(point.x, point.y, 4, 0, 2 * Math.PI);
          this.context.fillStyle = point.color;
          this.context.fill();
        }
        
        console.info(`重新绘制完成，总点数: ${this.drawingPoints.length}`);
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
          
          // 绘制状态提示
          if (this.isDrawing) {
            Text('绘制中...')
              .fontSize(12)
              .fontColor('#FF6B6B')
              .margin({ left: 8 })
          }
          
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
                .opacity(this.isDrawing ? 0.5 : 1.0) // 绘制过程中降低透明度
                .onClick(() => {
                  // 绘制过程中不允许改变鱼类
                  if (this.isDrawing) {
                    console.info('绘制过程中不允许改变鱼类');
                    return;
                  }
                  
                  this.selectedFishIndex = index;
                  this.drawingPoints = [];
                  this.drawHistory = [];
                  
                                     // 清空画布
                   this.context.clearRect(0, 0, 300, 180);
                   // 重置Canvas状态
                   this.context.resetTransform();
                   // 设置默认样式
                   this.context.strokeStyle = 'transparent';
                   this.context.fillStyle = 'transparent';
                   // 确保没有默认的绘制路径
                   this.context.beginPath();
                   // 强制刷新Canvas状态
                   this.context.closePath();
                   // 额外确保没有默认的绘制状态
                   this.context.stroke();
                   this.context.fill();
                   console.info('鱼类选择后画布已清空');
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
                // 获取Canvas的实际尺寸
                const canvasWidth = 300; // 保持内部坐标系统一致
                const canvasHeight = 180;
                // 确保Canvas完全清空，包括可能的默认状态
                this.context.clearRect(0, 0, canvasWidth, canvasHeight);
                // 重置Canvas状态
                this.context.resetTransform();
                // 设置默认样式
                this.context.strokeStyle = 'transparent';
                this.context.fillStyle = 'transparent';
                // 确保没有默认的绘制路径
                this.context.beginPath();
                // 强制刷新Canvas状态
                this.context.closePath();
                // 额外确保没有默认的绘制状态
                this.context.stroke();
                this.context.fill();
                console.info('Canvas初始化完成，已清空所有状态');
              })
                         .onTouch((event: TouchEvent) => {
               // 获取触摸点坐标
               const touch = event.touches[0];
               if (!touch) {
                 console.info('没有触摸点数据');
                 return;
               }
               
               // 获取Canvas的实际显示尺寸（300x180）
               const canvasWidth = 300;
               const canvasHeight = 180;
               
                                               // 将触摸坐标正确映射到Canvas坐标系统
                // 触摸坐标是相对于Canvas组件的，需要按比例映射到300x180的内部坐标系统
                const touchX = Math.round(Math.max(0, Math.min(canvasWidth, (touch.x / 300) * canvasWidth)));
                const touchY = Math.round(Math.max(0, Math.min(canvasHeight, (touch.y / 180) * canvasHeight)));
                
                // 允许用户在任何区域绘制，包括左侧区域
                // 但在发送前会过滤掉左侧的点
                if (touchX <= 10 || touchY <= 10 || touchX >= canvasWidth - 10 || touchY >= canvasHeight - 10) {
                  console.info('边界区域禁止绘制');
                  return;
                }
               
                               // 调试信息：输出原始触摸坐标和映射后的坐标
                console.info(`原始触摸坐标: (${touch.x}, ${touch.y}), 映射后: (${touchX}, ${touchY}), 边界检查: x<=10:${touchX <= 10}, y<=10:${touchY <= 10}, x>=290:${touchX >= canvasWidth - 10}, y>=170:${touchY >= canvasHeight - 10}`);
               
               if (event.type === TouchType.Down) {
                 // 开始绘制时锁定当前选择的颜色
                 this.currentDrawingColor = COLOR_PALETTE[this.selectedColorIndex];
                 this.isDrawing = true;
                 
                 console.info(`开始绘制，起始点: (${touchX}, ${touchY}), 锁定颜色: ${this.currentDrawingColor}`);
                 
                 // 保存当前状态，用于撤销功能
                 this.saveDrawState();
                 
                 // 添加起始点
                 this.drawingPoints.push({
                   x: touchX,
                   y: touchY,
                   color: this.currentDrawingColor
                 });
                 
                 // 在Canvas上绘制一个点
                 this.context.beginPath();
                 this.context.arc(touchX, touchY, 4, 0, 2 * Math.PI);
                 this.context.fillStyle = this.currentDrawingColor;
                 this.context.fill();
                 
                 console.info(`当前绘制点数量: ${this.drawingPoints.length}`);
               }
               
               if (event.type === TouchType.Move && this.isDrawing) {
                 // 只绘制点，不绘制连续线条
                 this.context.beginPath();
                 this.context.arc(touchX, touchY, 4, 0, 2 * Math.PI);
                 this.context.fillStyle = this.currentDrawingColor;
                 this.context.fill();
                 
                 // 添加移动点
                 this.drawingPoints.push({
                   x: touchX,
                   y: touchY,
                   color: this.currentDrawingColor
                 });
                 
                 console.info(`绘制移动点: (${touchX}, ${touchY}), 总点数: ${this.drawingPoints.length}`);
               }
               
               if (event.type === TouchType.Up) {
                 console.info(`完成绘制，总点数: ${this.drawingPoints.length}`);
                 // 重置绘制状态
                 this.isDrawing = false;
                 this.currentDrawingColor = '';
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
            .backgroundColor(this.isDrawing ? '#E0E0E0' : '#F5F5F5')
            .fontColor(this.isDrawing ? '#999999' : '#666666')
            .borderRadius(6)
            .onClick(async () => {
              // 绘制过程中不允许撤销
              if (this.isDrawing) {
                console.info('绘制过程中不允许撤销');
                return;
              }
              
              await this.undoLastAction();
            })
          
          Button('发送')
            .fontSize(14)
            .height(36)
            .width('45%')
            .backgroundColor(this.isDrawing ? '#E0E0E0' : '#2196F3')
            .fontColor('#FFFFFF')
            .borderRadius(6)
            .onClick(async () => {
              // 绘制过程中不允许发送
              if (this.isDrawing) {
                console.info('绘制过程中不允许发送');
                return;
              }
              
              console.info(`准备发送涂鸦数据，点数: ${this.drawingPoints.length}`);
              console.info('涂鸦数据详情:', JSON.stringify(this.drawingPoints));
              
              // 验证涂鸦数据
              if (this.drawingPoints.length === 0) {
                console.error('警告：没有涂鸦数据！');
                // 显示提示信息
                AlertDialog.show({
                  title: '提示',
                  message: '请先进行涂鸦再发送',
                  primaryButton: {
                    value: '确定',
                    action: () => {
                      console.info('用户确认了提示');
                    }
                  }
                });
                return;
              }
              
                                            // 验证涂鸦数据的有效性，并过滤掉所有异常坐标
               const validPoints = this.drawingPoints.filter(point => {
                 // 基本类型检查
                 if (typeof point.x !== 'number' || typeof point.y !== 'number' || typeof point.color !== 'string') {
                   return false;
                 }
                 
                                                     // 只过滤掉左侧区域，防止发送后出现竖线
                  if (point.x < 50) {
                    console.info(`过滤掉左侧点: (${point.x}, ${point.y})，防止发送后出现竖线`);
                    return false;
                  }
                  
                  // 过滤掉边界区域
                  if (point.x <= 20 || point.y <= 20 || point.x >= 280 || point.y >= 160) {
                    console.info(`过滤掉边界点: (${point.x}, ${point.y})`);
                    return false;
                  }
                 
                 return true;
               });
              
              console.info(`有效涂鸦点数: ${validPoints.length}`);
              
              if (validPoints.length === 0) {
                console.error('警告：没有有效的涂鸦数据！');
                return;
              }
              
              // 只发送涂鸦数据，不包含图片信息
              this.onFinish(undefined, validPoints);
              
                                            // 清空画布
                this.drawingPoints = [];
                this.drawHistory = [];
                this.context.clearRect(0, 0, 300, 180);
                // 重置Canvas状态
                this.context.resetTransform();
                // 设置默认样式
                this.context.strokeStyle = 'transparent';
                this.context.fillStyle = 'transparent';
                // 确保没有默认的绘制路径
                this.context.beginPath();
                // 强制刷新Canvas状态
                this.context.closePath();
                // 额外确保没有默认的绘制状态
                this.context.stroke();
                this.context.fill();
                console.info('发送后画布已清空');
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ top: 8 })
      }
      .width('85%')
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
                .opacity(this.isDrawing ? 0.5 : 1.0) // 绘制过程中降低透明度
                .onClick(() => {
                  // 绘制过程中不允许改变颜色
                  if (this.isDrawing) {
                    console.info('绘制过程中不允许改变颜色');
                    return;
                  }
                  
                  const previousColor = COLOR_PALETTE[this.selectedColorIndex];
                  this.selectedColorIndex = index;
                  const newColor = COLOR_PALETTE[index];
                  console.info(`颜色选择变化: 从 ${previousColor} (索引${this.selectedColorIndex}) 到 ${newColor} (索引${index})`);
                })
            })
          }
        }
        .height('90%')
        .scrollBar(BarState.Off)
      }
      .width('10%')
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
