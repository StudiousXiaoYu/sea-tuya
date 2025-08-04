import { FISH_TEMPLATES } from '../model/Fish';
import { image } from '@kit.ImageKit';
import { common } from '@kit.AbilityKit';

@Entry({ routeName: 'TestImagePage' })
@Component
struct TestImagePage {
  @State message: string = '测试图片加载';
  @State imageLoadStatus: string = '未开始';
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private loadedImage: PixelMap | null = null;

  async loadTestImage() {
    try {
      this.imageLoadStatus = '开始加载图片...';
      console.info('开始测试图片加载');
      
      const sharkResource = FISH_TEMPLATES[0].outlineImage; // 鲨鱼图片
      console.info('鲨鱼资源:', JSON.stringify(sharkResource));
      
      // 获取上下文
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const resourceManager = context.resourceManager;
      console.info('获取资源管理器成功');
      
      // 获取图片数据
      const fileData = await resourceManager.getRawFileContent('shark.png');
      console.info('获取图片数据成功，大小:', fileData.byteLength);
      this.imageLoadStatus = `图片数据大小: ${fileData.byteLength} 字节`;
      
      // 创建ImageSource
      console.info('开始创建ImageSource，fileData类型:', typeof fileData, '大小:', fileData.byteLength);
      // 获取图片的ArrayBuffer
      const buffer = fileData.buffer.slice(0);
      const imageSource: image.ImageSource = image.createImageSource(buffer);
      console.info('ImageSource创建成功:', imageSource);
      
      if (!imageSource) {
        throw new Error('ImageSource创建失败，返回undefined');
      }
      console.info('创建ImageSource成功');
      
      // 创建PixelMap
      const pixelMap = await imageSource.createPixelMap();
      console.info('创建PixelMap成功');
      
      const imageInfo = await pixelMap.getImageInfo();
      console.info('图片信息:', imageInfo);
      
      this.loadedImage = pixelMap;
      this.imageLoadStatus = `加载成功! 尺寸: ${imageInfo.size.width}x${imageInfo.size.height}`;
      
      // 绘制到Canvas
      this.drawImageToCanvas();
      
    } catch (error) {
      console.error('测试图片加载失败:', error);
      this.imageLoadStatus = `加载失败: ${error instanceof Error ? error.message : String(error)}`;
    }
  }
  
  drawImageToCanvas() {
    if (this.loadedImage && this.context) {
      try {
        // 清空画布
        this.context.clearRect(0, 0, 300, 200);
        
        // 绘制图片
        this.context.drawImage(this.loadedImage, 10, 10, 280, 180);
        console.info('图片绘制到Canvas成功');
        
      } catch (error) {
        console.error('绘制图片到Canvas失败:', error);
        this.imageLoadStatus += ` 绘制失败: ${error instanceof Error ? error.message : String(error)}`;
      }
    }
  }

  build() {
    Column() {
      Text(this.message)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 })
      
      Text(this.imageLoadStatus)
        .fontSize(14)
        .fontColor('#666666')
        .margin({ bottom: 20 })
      
      Button('测试加载鲨鱼图片')
        .onClick(() => {
          this.loadTestImage();
        })
        .margin({ bottom: 20 })
      
      Canvas(this.context)
        .width(300)
        .height(200)
        .backgroundColor('#F0F0F0')
        .border({ width: 1, color: '#CCCCCC' })
        .onReady(() => {
          console.info('测试Canvas准备就绪');
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .padding(20)
  }
}