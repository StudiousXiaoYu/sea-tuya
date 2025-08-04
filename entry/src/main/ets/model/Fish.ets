/**
 * 鱼的状态枚举
 */
export enum FishState {
  ENTERING = 'entering',  // 正在游入屏幕
  SWIMMING = 'swimming',  // 正常游动
  EXITING = 'exiting'     // 正在游出屏幕
}

/**
 * 绘制点接口
 */
export interface DrawPoint {
  x: number;
  y: number;
  color: string;
}

/**
 * 鱼类模型
 */
export class Fish {
  // 鱼的唯一标识
  id: string = '';
  
  // 涂色后的鱼图片路径
  coloredImage: string = '';
  
  // 鱼在屏幕上的X坐标
  positionX: number = 0;
  
  // 鱼在屏幕上的Y坐标
  positionY: number = 0;
  
  // 鱼的游动方向：'left'表示从左到右，'right'表示从右到左
  direction: 'left' | 'right' = 'left';
  
  // 鱼的当前状态
  state: FishState = FishState.ENTERING;
  
  // 鱼的创建时间戳
  createTime: number = 0;
  
  // 鱼的X轴速度（像素/秒）
  velocityX: number = 0;
  
  // 鱼的Y轴速度（像素/秒）
  velocityY: number = 0;
  
  // 用户的涂鸦数据
  drawingPoints: DrawPoint[] = [];
  
  // 鱼类模板ID
  fishTemplateId: string = '';

  constructor(id: string, coloredImage: string, positionX: number, positionY: number, direction: 'left' | 'right', drawingPoints?: DrawPoint[], fishTemplateId?: string) {
    this.id = id;
    this.coloredImage = coloredImage;
    this.positionX = positionX;
    this.positionY = positionY;
    this.direction = direction;
    this.state = FishState.ENTERING;
    this.createTime = Date.now();
    
    // 设置随机速度
    this.velocityX = (Math.random() - 0.5) * 120; // -60 到 60 像素/秒
    this.velocityY = (Math.random() - 0.5) * 80;  // -40 到 40 像素/秒
    
    // 确保速度不会太小
    if (Math.abs(this.velocityX) < 20) {
      this.velocityX = this.velocityX >= 0 ? 20 : -20;
    }
    if (Math.abs(this.velocityY) < 10) {
      this.velocityY = this.velocityY >= 0 ? 10 : -10;
    }
    
    // 根据X轴速度设置初始方向
    this.direction = this.velocityX > 0 ? 'left' : 'right';
    
    // 设置涂鸦数据
    this.drawingPoints = drawingPoints || [];
    this.fishTemplateId = fishTemplateId || '';
  }
}

/**
 * 鱼类模板接口
 */
export interface FishTemplate {
  id: string;
  name: string;
  outlineImage: Resource;
}

/**
 * 鱼类模板数据
 */
export const FISH_TEMPLATES: FishTemplate[] = [
  {
    id: 'fish1',
    name: '热带鱼',
    outlineImage: $r('app.media.startIcon') // 临时使用现有图标
  },
  {
    id: 'fish2',
    name: '金鱼',
    outlineImage: $r('app.media.startIcon') // 临时使用现有图标
  },
  {
    id: 'fish3',
    name: '小丑鱼',
    outlineImage: $r('app.media.startIcon') // 临时使用现有图标
  }
];

/**
 * 可用颜色列表
 */
export const COLOR_PALETTE: string[] = [
  '#FF0000', // 红色
  '#FF7F00', // 橙色
  '#FFFF00', // 黄色
  '#00FF00', // 绿色
  '#0000FF', // 蓝色
  '#4B0082', // 靛蓝色
  '#9400D3', // 紫色
  '#FF69B4', // 粉色
  '#964B00', // 棕色
  '#000000'  // 黑色
];
