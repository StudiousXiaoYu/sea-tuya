/**
 * 游戏模式枚举
 */
export enum GameMode {
  CASUAL_DRAWING = 'casual_drawing',  // 休闲涂鸦模式
  FEEDING_FISH = 'feeding_fish'       // 喂鱼模式
}

/**
 * 3D鱼类状态
 */
export enum Fish3DState {
  IDLE = 'idle',           // 静止
  SWIMMING = 'swimming',   // 游动
  EATING = 'eating',       // 进食
  GROWING = 'growing',     // 成长
  DYING = 'dying'          // 死亡
}

/**
 * 鱼类大小等级
 */
export enum FishSize {
  TINY = 'tiny',       // 微小 (1-2)
  SMALL = 'small',     // 小型 (3-5) 
  MEDIUM = 'medium',   // 中型 (6-8)
  LARGE = 'large',     // 大型 (9-12)
  GIANT = 'giant'      // 巨型 (13+)
}

/**
 * 3D位置接口
 */
export interface Position3D {
  x: number;
  y: number;
  z: number;
}

/**
 * 3D旋转接口
 */
export interface Rotation3D {
  rotateX: number;
  rotateY: number;
  rotateZ: number;
}

/**
 * 3D鱼类实体
 */
export class Fish3D {
  id: string;
  position: Position3D;
  rotation: Rotation3D;
  scale: number;
  size: FishSize;
  sizeLevel: number;  // 具体大小等级 1-15
  state: Fish3DState;
  velocity: Position3D;
  color: string;
  isPlayerControlled: boolean;
  drawingPoints?: DrawPoint[];  // 涂鸦数据（休闲模式）
  createTime: number;
  
  constructor(
    id: string,
    position: Position3D = { x: 0, y: 0, z: 0 },
    sizeLevel: number = 1,
    isPlayerControlled: boolean = false
  ) {
    this.id = id;
    this.position = position;
    this.rotation = { rotateX: 0, rotateY: 0, rotateZ: 0 };
    this.sizeLevel = Math.max(1, Math.min(15, sizeLevel));
    this.scale = this.calculateScale();
    this.size = this.calculateSizeCategory();
    this.state = Fish3DState.IDLE;
    this.velocity = { x: 0, y: 0, z: 0 };
    this.color = this.generateRandomColor();
    this.isPlayerControlled = isPlayerControlled;
    this.createTime = Date.now();
  }
  
  /**
   * 根据等级计算缩放比例
   */
  private calculateScale(): number {
    return 0.3 + (this.sizeLevel - 1) * 0.15; // 0.3 到 2.4 的缩放
  }
  
  /**
   * 根据等级计算大小分类
   */
  private calculateSizeCategory(): FishSize {
    if (this.sizeLevel <= 2) return FishSize.TINY;
    if (this.sizeLevel <= 5) return FishSize.SMALL;
    if (this.sizeLevel <= 8) return FishSize.MEDIUM;
    if (this.sizeLevel <= 12) return FishSize.LARGE;
    return FishSize.GIANT;
  }
  
  /**
   * 生成随机颜色
   */
  private generateRandomColor(): string {
    const colors = [
      '#FF6B9D', '#4ECDC4', '#45B7D1', '#96CEB4', 
      '#FFEAA7', '#DDA0DD', '#98D8C8', '#F7DC6F'
    ];
    return colors[Math.floor(Math.random() * colors.length)];
  }
  
  /**
   * 检查是否可以吃掉目标鱼
   */
  canEat(target: Fish3D): boolean {
    return this.sizeLevel > target.sizeLevel;
  }
  
  /**
   * 成长（增加大小等级）
   */
  grow(): void {
    if (this.sizeLevel < 15) {
      this.sizeLevel++;
      this.scale = this.calculateScale();
      this.size = this.calculateSizeCategory();
      this.state = Fish3DState.GROWING;
    }
  }
  
  /**
   * 更新位置
   */
  updatePosition(deltaTime: number): void {
    this.position.x += this.velocity.x * deltaTime;
    this.position.y += this.velocity.y * deltaTime;
    this.position.z += this.velocity.z * deltaTime;
  }
}

/**
 * 食物粒子
 */
export class FoodParticle {
  id: string;
  position: Position3D;
  size: number;
  color: string;
  isEaten: boolean;
  
  constructor(id: string, position: Position3D) {
    this.id = id;
    this.position = position;
    this.size = 0.1 + Math.random() * 0.2; // 随机大小
    this.color = '#FFD700'; // 金色食物
    this.isEaten = false;
  }
}

/**
 * 绘制点接口（从原有代码继承）
 */
export interface DrawPoint {
  x: number;
  y: number;
  color: string;
}

/**
 * 边界配置接口
 */
export interface WorldBounds {
  minX: number;
  maxX: number;
  minY: number;
  maxY: number;
  minZ: number;
  maxZ: number;
}

/**
 * 物理配置接口
 */
export interface PhysicsConfig {
  maxSpeed: number;
  acceleration: number;
  friction: number;
}

/**
 * 喂鱼模式配置接口
 */
export interface FeedingModeConfig {
  initialFishCount: number;
  foodSpawnRate: number;
  maxFoodCount: number;
}

/**
 * 绘画模式配置接口
 */
export interface DrawingModeConfig {
  maxFishCount: number;
}

/**
 * 游戏配置
 */
export class GameConfig {
  static readonly WORLD_BOUNDS: WorldBounds = {
    minX: -10, maxX: 10,
    minY: -6, maxY: 6,
    minZ: -10, maxZ: 10
  };
  
  static readonly PHYSICS: PhysicsConfig = {
    maxSpeed: 5.0,
    acceleration: 2.0,
    friction: 0.95
  };
  
  static readonly FEEDING_MODE: FeedingModeConfig = {
    initialFishCount: 8,
    foodSpawnRate: 2000, // 毫秒
    maxFoodCount: 20
  };
  
  static readonly DRAWING_MODE: DrawingModeConfig = {
    maxFishCount: 6
  };
}