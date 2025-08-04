import { COLOR_PALETTE, FISH_TEMPLATES, FishTemplate, DrawPoint } from '../model/Fish';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

// 定义SVG命令接口
interface SvgCommand {
  command: string;
  points: number[];
}

// 定义点坐标接口
interface Point {
  x: number;
  y: number;
}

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
    console.info('PaintPanel组件初始化完成，使用SVG路径检测');
    this.loadSvgPaths();
  }

  // 从SVG文件中加载路径数据
  private async loadSvgPaths(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const resourceManager = context.resourceManager;
      const textDecoder = util.TextDecoder.create('utf-8');
      
      // 读取shark.svg文件内容（从rawfile目录）
      resourceManager.getRawFileContent('shark.svg', (error: BusinessError, value: Uint8Array) => {
        if (error) {
          console.error('读取SVG文件失败:', error.message);
          this.sharkSvgPath = 'M50,80 C30,70 20,60 30,40 C40,20 80,10 120,15 C160,20 200,25 240,30 C280,35 320,45 340,60 C350,70 345,75 330,80 C320,85 310,90 290,85 L280,75 L270,85 C250,90 200,95 150,90 C100,85 70,85 50,80 Z';
          this.svgPathsLoaded = true;
          this.drawFishOutline();
          return;
        }
        
        try {
          // 将Uint8Array转换为字符串
          const svgContent = textDecoder.decodeWithStream(value, {stream: false});
          // 解析SVG内容，提取path标签的d属性
          this.sharkSvgPath = this.extractSvgPath(svgContent);
          this.svgPathsLoaded = true;
          console.info('SVG路径加载成功:', this.sharkSvgPath.substring(0, 100) + '...');
          // 加载完成后立即绘制
          this.drawFishOutline();
        } catch (parseError) {
          console.error('解析SVG内容失败:', parseError);
          this.sharkSvgPath = 'M50,80 C30,70 20,60 30,40 C40,20 80,10 120,15 C160,20 200,25 240,30 C280,35 320,45 340,60 C350,70 345,75 330,80 C320,85 310,90 290,85 L280,75 L270,85 C250,90 200,95 150,90 C100,85 70,85 50,80 Z';
          this.svgPathsLoaded = true;
          this.drawFishOutline();
        }
      });
    } catch (error) {
      console.error('加载SVG文件时发生错误:', error);
      this.sharkSvgPath = 'M50,80 C30,70 20,60 30,40 C40,20 80,10 120,15 C160,20 200,25 240,30 C280,35 320,45 340,60 C350,70 345,75 330,80 C320,85 310,90 290,85 L280,75 L270,85 C250,90 200,95 150,90 C100,85 70,85 50,80 Z';
      this.svgPathsLoaded = true;
      this.drawFishOutline();
    }
  }

  // 从SVG内容中提取路径数据
  private extractSvgPath(svgContent: string): string {
    // 查找第一个包含较长路径数据的path标签
    const pathRegex = /<path[^>]*\sd="([^"]+)"[^>]*>/gi;
    let match: RegExpExecArray | null;
    let longestPath = '';
    
    while ((match = pathRegex.exec(svgContent)) !== null) {
      const pathData = match[1];
      // 选择最长的路径作为主要轮廓（通常是鲨鱼的主体）
      if (pathData.length > longestPath.length) {
        longestPath = pathData;
      }
    }
    
    if (longestPath) {
      return longestPath;
    }
    
    // 如果没有找到path标签，返回默认路径
    return 'M50,80 C30,70 20,60 30,40 C40,20 80,10 120,15 C160,20 200,25 240,30 C280,35 320,45 340,60 C350,70 345,75 330,80 C320,85 310,90 290,85 L280,75 L270,85 C250,90 200,95 150,90 C100,85 70,85 50,80 Z';
  }

  // SVG路径检测不需要图片加载，移除相关方法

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

  // SVG路径数据 - 从文件中动态加载
  private sharkSvgPath: string = '';
  private svgPathsLoaded: boolean = false;
  
  // 解析SVG路径命令
  private parseSvgPath(pathData: string): SvgCommand[] {
    const commands: SvgCommand[] = [];
    const regex = /([MmLlHhVvCcSsQqTtAaZz])([^MmLlHhVvCcSsQqTtAaZz]*)/g;
    let match: RegExpExecArray | null;
    
    while ((match = regex.exec(pathData)) !== null) {
      const command = match[1];
      const pointsStr = match[2].trim();
      const points: number[] = [];
      
      if (pointsStr) {
        const coords = pointsStr.split(/[,\s]+/).filter((s: string) => s.length > 0);
        for (const coord of coords) {
          const num = parseFloat(coord);
          if (!isNaN(num)) {
            points.push(num);
          }
        }
      }
      
      const svgCommand: SvgCommand = { command, points };
      commands.push(svgCommand);
    }
    
    return commands;
  }
  
  // 检查点是否在SVG路径内部（使用射线投射算法）
  private isPointInSvgPath(x: number, y: number, pathData: string, scaleX: number, scaleY: number, offsetX: number, offsetY: number): boolean {
    const commands: SvgCommand[] = this.parseSvgPath(pathData);
    const polygon: Point[] = [];
    
    let currentX = 0;
    let currentY = 0;
    
    // 将SVG路径转换为多边形点集
    for (const cmd of commands) {
      switch (cmd.command.toUpperCase()) {
        case 'M': // MoveTo
          if (cmd.points.length >= 2) {
            currentX = cmd.points[0] * scaleX + offsetX;
            currentY = cmd.points[1] * scaleY + offsetY;
            const movePoint: Point = {x: currentX, y: currentY};
            polygon.push(movePoint);
          }
          break;
        case 'L': // LineTo
          if (cmd.points.length >= 2) {
            currentX = cmd.points[0] * scaleX + offsetX;
            currentY = cmd.points[1] * scaleY + offsetY;
            const linePoint: Point = {x: currentX, y: currentY};
            polygon.push(linePoint);
          }
          break;
        case 'H': // Horizontal LineTo
          if (cmd.points.length >= 1) {
            currentX = cmd.points[0] * scaleX + offsetX;
            const hLinePoint: Point = {x: currentX, y: currentY};
            polygon.push(hLinePoint);
          }
          break;
        case 'V': // Vertical LineTo
          if (cmd.points.length >= 1) {
            currentY = cmd.points[0] * scaleY + offsetY;
            const vLinePoint: Point = {x: currentX, y: currentY};
            polygon.push(vLinePoint);
          }
          break;
        case 'C': // CubicBezierCurveTo - 简化为直线
          if (cmd.points.length >= 6) {
            currentX = cmd.points[4] * scaleX + offsetX;
            currentY = cmd.points[5] * scaleY + offsetY;
            const curvePoint: Point = {x: currentX, y: currentY};
            polygon.push(curvePoint);
          }
          break;
        case 'Z': // ClosePath
          break;
      }
    }
    
    // 射线投射算法检查点是否在多边形内
    if (polygon.length < 3) return false;
    
    let inside = false;
    let j = polygon.length - 1;
    
    for (let i = 0; i < polygon.length; i++) {
      const xi = polygon[i].x;
      const yi = polygon[i].y;
      const xj = polygon[j].x;
      const yj = polygon[j].y;
      
      if (((yi > y) !== (yj > y)) && (x < (xj - xi) * (y - yi) / (yj - yi) + xi)) {
        inside = !inside;
      }
      j = i;
    }
    
    return inside;
  }
  
  // 检查指定位置的像素是否透明（使用SVG路径检测）
  private isPixelTransparent(x: number, y: number): boolean {
    try {
      // 如果SVG路径还未加载完成，使用默认检测
      if (!this.svgPathsLoaded || !this.sharkSvgPath) {
        return true; // 路径未加载时认为是透明的
      }
      
      const fishTemplate = FISH_TEMPLATES[this.selectedFishIndex];
      console.info('检查SVG路径内部:', x, y, fishTemplate.id);
      
      // 计算鲨鱼在Canvas中的绘制位置和缩放
      let imageWidth = 240;
      let imageHeight = 150;
      if (fishTemplate.id === 'shark1') {
        imageWidth = 260;
        imageHeight = 160;
      }
      
      const centerX = 150;
      const centerY = 90;
      const drawX = centerX - imageWidth / 2;
      const drawY = centerY - imageHeight / 2;
      
      // 检查点击位置是否在图片绘制区域内
      if (x < drawX || x > drawX + imageWidth || y < drawY || y > drawY + imageHeight) {
        return true; // 超出图片绘制区域，认为是透明的
      }
      
      // SVG原始尺寸（从viewBox获取）
      const svgWidth = 366.936;
      const svgHeight = 124.768;
      
      // 计算缩放比例
      const scaleX = imageWidth / svgWidth;
      const scaleY = imageHeight / svgHeight;
      
      // 将Canvas坐标转换为相对于SVG的坐标
      const relativeX = x - drawX;
      const relativeY = y - drawY;
      const svgX = relativeX / scaleX;
      const svgY = relativeY / scaleY;
      
      // 使用SVG路径检测点是否在鲨鱼轮廓内
      const isInside = this.isPointInSvgPath(svgX, svgY, this.sharkSvgPath, 1, 1, 0, 0);
      
      console.info('SVG路径检测结果:', isInside, '坐标:', svgX, svgY);
      
      return !isInside; // 如果在路径内部，则不透明（返回false）
    } catch (error) {
      console.error('SVG路径检测失败:', error);
      return true; // 出错时认为是透明的
    }
  }
  
  // 检查点是否在鱼类轮廓内 - 基于SVG路径检测
  private isPointInsideFish(x: number, y: number): boolean {
    // 首先检查是否在Canvas范围内
    if (x < 0 || x > 300 || y < 0 || y > 180) {
      return false;
    }
    
    // 检查该位置的像素是否透明
    const isTransparent = this.isPixelTransparent(x, y);
    return !isTransparent; // 不透明的地方才能涂鸦
  }

  // 重新绘制画布
  async redrawCanvas() {
    // 绘制鱼的轮廓（包含清空画布的操作）
    this.drawFishOutline();
    
    // 重新绘制所有点
    for (let point of this.drawingPoints) {
      this.context.fillStyle = point.color;
      this.context.beginPath();
      this.context.arc(point.x, point.y, 5, 0, 2 * Math.PI);
      this.context.fill();
    }
  }

  // 绘制鲨鱼轮廓（基于SVG路径）
  private drawFishOutline() {
    try {
      const fishTemplate = FISH_TEMPLATES[this.selectedFishIndex];
      console.info('开始绘制鲨鱼轮廓:', fishTemplate.id);
      
      // 清空画布
      this.context.clearRect(0, 0, 300, 180);
      
      // 计算绘制位置和缩放
      let imageWidth = 240;
      let imageHeight = 150;
      if (fishTemplate.id === 'shark1') {
        imageWidth = 260;
        imageHeight = 160;
      }
      
      const centerX = 150;
      const centerY = 90;
      const drawX = centerX - imageWidth / 2;
      const drawY = centerY - imageHeight / 2;
      
      // SVG原始尺寸
      const svgWidth = 366.936;
      const svgHeight = 124.768;
      
      // 计算缩放比例
      const scaleX = imageWidth / svgWidth;
      const scaleY = imageHeight / svgHeight;
      
      console.info('绘制位置:', drawX, drawY, '尺寸:', imageWidth, imageHeight, '缩放:', scaleX, scaleY);
      
      // 设置绘制样式
      this.context.save();
      this.context.translate(drawX, drawY);
      this.context.scale(scaleX, scaleY);
      
      // 绘制鲨鱼轮廓
      this.context.beginPath();
      this.drawSvgPath(this.sharkSvgPath);
      
      // 设置轮廓样式
      this.context.strokeStyle = '#333333';
      this.context.lineWidth = 2 / Math.min(scaleX, scaleY); // 调整线宽以适应缩放
      this.context.fillStyle = '#FFFFFF'; // 白色填充，便于涂色
      
      // 先填充白色背景，再描边
      this.context.fill();
      this.context.stroke();
      
      this.context.restore();
      
      console.info('鲨鱼轮廓绘制完成');
    } catch (error) {
      console.error('绘制鲨鱼轮廓失败:', error);
    }
  }
  
  // 绘制SVG路径到Canvas
  private drawSvgPath(pathData: string): void {
    const commands: SvgCommand[] = this.parseSvgPath(pathData);
    let currentX = 0;
    let currentY = 0;
    
    for (const cmd of commands) {
      switch (cmd.command.toUpperCase()) {
        case 'M': // MoveTo
          if (cmd.points.length >= 2) {
            currentX = cmd.points[0];
            currentY = cmd.points[1];
            this.context.moveTo(currentX, currentY);
          }
          break;
        case 'L': // LineTo
          if (cmd.points.length >= 2) {
            currentX = cmd.points[0];
            currentY = cmd.points[1];
            this.context.lineTo(currentX, currentY);
          }
          break;
        case 'H': // Horizontal LineTo
          if (cmd.points.length >= 1) {
            currentX = cmd.points[0];
            this.context.lineTo(currentX, currentY);
          }
          break;
        case 'V': // Vertical LineTo
          if (cmd.points.length >= 1) {
            currentY = cmd.points[0];
            this.context.lineTo(currentX, currentY);
          }
          break;
        case 'C': // CubicBezierCurveTo
          if (cmd.points.length >= 6) {
            this.context.bezierCurveTo(
              cmd.points[0], cmd.points[1],
              cmd.points[2], cmd.points[3],
              cmd.points[4], cmd.points[5]
            );
            currentX = cmd.points[4];
            currentY = cmd.points[5];
          }
          break;
        case 'Z': // ClosePath
          this.context.closePath();
          break;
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
                  
                  // 清空画布并重新绘制鱼类轮廓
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
            console.info('Canvas准备就绪');
            // Canvas准备就绪，如果SVG已加载则绘制
            if (this.svgPathsLoaded) {
              this.drawFishOutline();
            }
          })
          .onTouch((event: TouchEvent) => {
            const touchX = event.touches[0].x;
            const touchY = event.touches[0].y;
            
            // 检查触摸点是否在鱼类轮廓内
            const isInsideFish = this.isPointInsideFish(touchX, touchY);
            if (!isInsideFish) {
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
              // 将涂鸦数据和鱼类模板一起发送
              const selectedFish = FISH_TEMPLATES[this.selectedFishIndex];
              
              // 调用回调函数，传递鱼类图片和绘制数据
              this.onFinish(selectedFish.outlineImage, this.drawingPoints);
              
              // 清空画布
              this.drawingPoints = [];
              this.drawHistory = [];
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
