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
  onFinish: (coloredFishImage: Resource, drawingData?: DrawPoint[]) => void = () => {};
  
  // 回调函数，当用户关闭面板时调用
  onClose: () => void = () => {};

  aboutToAppear() {
    // 初始化操作
  }

  // 撤销最后一步操作
  undoLastAction() {
    if (this.drawHistory.length > 0) {
      // 获取上一步的绘制点
      const previousState = this.drawHistory.pop();
      if (previousState) {
        this.drawingPoints = previousState;
        this.redrawCanvas();
      }
    }
  }

  // 保存当前绘制状态
  saveDrawState() {
    // 深拷贝当前绘制点
    const currentState: DrawPoint[] = JSON.parse(JSON.stringify(this.drawingPoints));
    this.drawHistory.push(currentState);
  }

  // 检查点是否在鱼类轮廓内
  private isPointInsideFish(x: number, y: number): boolean {
    // 获取当前选中鱼类的轮廓数据
    const fishTemplate = FISH_TEMPLATES[this.selectedFishIndex];
    
    // 简化的边界检测：基于鱼类的基本形状
    // 这里使用椭圆形状作为鱼类的基本轮廓
    const centerX = 150; // 画布中心X
    const centerY = 90;  // 画布中心Y
    const radiusX = 120; // 椭圆X半径
    const radiusY = 60;  // 椭圆Y半径
    
    // 椭圆公式：((x-cx)/rx)² + ((y-cy)/ry)² <= 1
    const normalizedX = (x - centerX) / radiusX;
    const normalizedY = (y - centerY) / radiusY;
    
    return (normalizedX * normalizedX + normalizedY * normalizedY) <= 1;
  }

  // 重新绘制画布
  redrawCanvas() {
    // 清空画布
    this.context.clearRect(0, 0, 300, 180);
    
    // 绘制鱼的轮廓
    this.drawFishOutline();
    
    // 重新绘制所有点
    for (let point of this.drawingPoints) {
      this.context.fillStyle = point.color;
      this.context.beginPath();
      this.context.arc(point.x, point.y, 5, 0, 2 * Math.PI);
      this.context.fill();
    }
  }

  // 绘制鱼类轮廓
  private drawFishOutline() {
    this.context.strokeStyle = '#CCCCCC';
    this.context.lineWidth = 2;
    this.context.beginPath();
    
    // 绘制鱼的基本轮廓（椭圆形）
    const centerX = 150;
    const centerY = 90;
    const radiusX = 120;
    const radiusY = 60;
    
    this.context.ellipse(centerX, centerY, radiusX, radiusY, 0, 0, 2 * Math.PI);
    this.context.stroke();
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
                  // 清空画布并重新绘制鱼类轮廓
                  this.context.clearRect(0, 0, 300, 180);
                  this.drawFishOutline();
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
        
        // 涂鸦区域
        Canvas(this.context)
          .width('100%')
          .height(180)
          .backgroundColor('#FFFFFF')
          .borderRadius(8)
          .border({ width: 1, color: '#E0E0E0' })
          .onReady(() => {
            // Canvas准备就绪后绘制鱼类轮廓
            this.drawFishOutline();
          })
          .onTouch((event: TouchEvent) => {
            const touchX = event.touches[0].x;
            const touchY = event.touches[0].y;
            
            // 检查触摸点是否在鱼类轮廓内
            if (!this.isPointInsideFish(touchX, touchY)) {
              return; // 如果不在轮廓内，不进行绘制
            }
            
            if (event.type === TouchType.Down) {
              // 保存当前状态，用于撤销功能
              this.saveDrawState();
            }
            
            if (event.type === TouchType.Move || event.type === TouchType.Down) {
              // 添加绘制点
              this.drawingPoints.push({
                x: touchX,
                y: touchY,
                color: COLOR_PALETTE[this.selectedColorIndex]
              });
              
              // 绘制点
              this.context.fillStyle = COLOR_PALETTE[this.selectedColorIndex];
              this.context.beginPath();
              this.context.arc(touchX, touchY, 5, 0, 2 * Math.PI);
              this.context.fill();
            }
          })
        
        // 操作按钮区域
        Row() {
          Button('撤销')
            .fontSize(14)
            .height(36)
            .width('45%')
            .backgroundColor('#F5F5F5')
            .fontColor('#666666')
            .borderRadius(6)
            .onClick(() => {
              this.undoLastAction();
            })
          
          Button('发送')
            .fontSize(14)
            .height(36)
            .width('45%')
            .backgroundColor('#2196F3')
            .fontColor('#FFFFFF')
            .borderRadius(6)
            .onClick(() => {
              // 将涂鸦数据和鱼类模板一起发送
              const selectedFish = FISH_TEMPLATES[this.selectedFishIndex];
              
              // 调用回调函数，传递鱼类图片和绘制数据
              this.onFinish(selectedFish.outlineImage, this.drawingPoints);
              
              // 清空画布
              this.drawingPoints = [];
              this.drawHistory = [];
              this.context.clearRect(0, 0, 300, 180);
              this.drawFishOutline();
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
