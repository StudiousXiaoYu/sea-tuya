import { router } from '@kit.ArkUI';
import { GameMode, Fish3D, FoodParticle, Position3D, Fish3DState, GameConfig, DrawPoint } from '../model/GameTypes';
import { Fish3DRenderer, FoodRenderer } from '../components/Fish3DRenderer';
import { PaintPanel } from '../components/PaintPanel';
import { RockerComponent, CoordinateType } from '@liuzhanghao/remote';

// 摇杆事件接口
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
struct GamePageFixed {
  // 游戏模式
  @State currentGameMode: GameMode = GameMode.CASUAL_DRAWING;
  
  // 3D游戏数据
  @State fishList: Fish3D[] = [];
  @State foodList: FoodParticle[] = [];
  private fishIdCounter: number = 0;
  
  // UI状态
  @State isPaintPanelVisible: boolean = false;
  @State isGameStarted: boolean = false;
  @State gameScore: number = 0;
  @State playerLevel: number = 1;
  
  // 摇杆控制
  @State joystickVecX: number = 0;
  @State joystickVecY: number = 0;
  private joystickRadius: number = 50;
  
  // 定时器
  private gameLoopTimer: number = -1;
  private foodSpawnTimer: number = -1;
  private aiSpawnTimer: number = -1;
  private survivalTimer: number = -1;
  
  // 游戏统计
  @State fishEaten: number = 0;
  @State foodEaten: number = 0;
  @State survivalTime: number = 0;
  
  // 动画
  @State animationTrigger: number = 0;
  private lastUpdateTime: number = 0;

  aboutToAppear() {
    // 获取路由参数
    const params = router.getParams() as Record<string, Object> | undefined;
    const gameMode = params?.gameMode as GameMode | undefined;
    if (gameMode) {
      this.currentGameMode = gameMode;
    }
    
    console.info(`游戏模式: ${this.currentGameMode}`);
    this.initializeGame();
  }

  aboutToDisappear() {
    this.cleanupTimers();
  }

  /**
   * 初始化游戏
   */
  initializeGame() {
    this.fishList = [];
    this.foodList = [];
    this.fishIdCounter = 0;
    
    if (this.currentGameMode === GameMode.FEEDING_FISH) {
      this.initializeFeedingMode();
    } else {
      this.initializeDrawingMode();
    }
    
    this.startGameLoop();
  }

  /**
   * 启动游戏循环
   */
  startGameLoop() {
    if (this.gameLoopTimer !== -1) return;
    
    this.lastUpdateTime = Date.now();
    this.gameLoopTimer = setInterval(() => {
      const currentTime = Date.now();
      const deltaTime = (currentTime - this.lastUpdateTime) / 1000;
      this.lastUpdateTime = currentTime;
      
      this.updateGame(deltaTime);
      this.animationTrigger++;
    }, 16); // 60 FPS
  }

  /**
   * 游戏主更新循环
   */
  updateGame(deltaTime: number) {
    this.updateFishMovement(deltaTime);
    this.updateFoodMovement(deltaTime);
    this.checkCollisions();
  }

  /**
   * 更新鱼类移动
   */
  updateFishMovement(deltaTime: number) {
    this.fishList = this.fishList.map(fish => {
      // 更新位置
      fish.updatePosition(deltaTime);
      
      // 边界检查
      this.constrainToBounds(fish);
      
      // 自动游动行为（非玩家控制的鱼）
      if (!fish.isPlayerControlled) {
        this.updateAIMovement(fish, deltaTime);
      }
      
      // 更新旋转
      this.updateFishRotation(fish);
      
      return fish;
    });
  }

  /**
   * 约束到世界边界
   */
  constrainToBounds(fish: Fish3D) {
    const bounds = GameConfig.WORLD_BOUNDS;
    
    if (fish.position.x < bounds.minX) {
      fish.position.x = bounds.minX;
      fish.velocity.x = Math.abs(fish.velocity.x);
    } else if (fish.position.x > bounds.maxX) {
      fish.position.x = bounds.maxX;
      fish.velocity.x = -Math.abs(fish.velocity.x);
    }
    
    if (fish.position.y < bounds.minY) {
      fish.position.y = bounds.minY;
      fish.velocity.y = Math.abs(fish.velocity.y);
    } else if (fish.position.y > bounds.maxY) {
      fish.position.y = bounds.maxY;
      fish.velocity.y = -Math.abs(fish.velocity.y);
    }
    
    if (fish.position.z < bounds.minZ) {
      fish.position.z = bounds.minZ;
      fish.velocity.z = Math.abs(fish.velocity.z);
    } else if (fish.position.z > bounds.maxZ) {
      fish.position.z = bounds.maxZ;
      fish.velocity.z = -Math.abs(fish.velocity.z);
    }
  }

  /**
   * 更新AI鱼类移动
   */
  updateAIMovement(fish: Fish3D, deltaTime: number) {
    const randomFactor = 0.5;
    const targetSpeed = 1.0 + Math.random() * 2.0;
    
    // 添加随机扰动
    fish.velocity.x += (Math.random() - 0.5) * randomFactor * deltaTime;
    fish.velocity.y += (Math.random() - 0.5) * randomFactor * deltaTime;
    fish.velocity.z += (Math.random() - 0.5) * randomFactor * deltaTime;
    
    // 限制速度
    const speed = Math.sqrt(
      fish.velocity.x ** 2 + fish.velocity.y ** 2 + fish.velocity.z ** 2
    );
    
    if (speed > targetSpeed) {
      const factor = targetSpeed / speed;
      fish.velocity.x *= factor;
      fish.velocity.y *= factor;
      fish.velocity.z *= factor;
    }
    
    // 应用摩擦力
    fish.velocity.x *= GameConfig.PHYSICS.friction;
    fish.velocity.y *= GameConfig.PHYSICS.friction;
    fish.velocity.z *= GameConfig.PHYSICS.friction;
  }

  /**
   * 更新鱼类旋转
   */
  updateFishRotation(fish: Fish3D) {
    const speed = Math.sqrt(
      fish.velocity.x ** 2 + fish.velocity.y ** 2 + fish.velocity.z ** 2
    );
    
    if (speed > 0.1) {
      fish.rotation.rotateY = Math.atan2(fish.velocity.x, fish.velocity.z) * 180 / Math.PI;
      fish.rotation.rotateX = Math.atan2(-fish.velocity.y, 
        Math.sqrt(fish.velocity.x ** 2 + fish.velocity.z ** 2)) * 180 / Math.PI;
    }
  }

  /**
   * 更新食物移动
   */
  updateFoodMovement(deltaTime: number) {
    this.foodList = this.foodList.map(food => {
      // 食物缓慢下沉
      food.position.y -= 0.5 * deltaTime;
      
      // 轻微摆动
      food.position.x += Math.sin(Date.now() * 0.001 + parseFloat(food.id)) * 0.1 * deltaTime;
      
      return food;
    }).filter(food => food.position.y > GameConfig.WORLD_BOUNDS.minY && !food.isEaten);
  }

  /**
   * 碰撞检测
   */
  checkCollisions() {
    // 鱼吃鱼碰撞检测
    for (let i = 0; i < this.fishList.length; i++) {
      for (let j = i + 1; j < this.fishList.length; j++) {
        const fish1 = this.fishList[i];
        const fish2 = this.fishList[j];
        
        if (this.checkFishCollision(fish1, fish2)) {
          this.handleFishEating(fish1, fish2);
        }
      }
    }
    
    // 鱼吃食物碰撞检测
    this.fishList.forEach(fish => {
      this.foodList.forEach(food => {
        if (!food.isEaten && this.checkFoodCollision(fish, food)) {
          this.handleFoodEating(fish, food);
        }
      });
    });
  }

  /**
   * 检查鱼类碰撞
   */
  checkFishCollision(fish1: Fish3D, fish2: Fish3D): boolean {
    const distance = this.calculateDistance(fish1.position, fish2.position);
    const collisionDistance = (fish1.scale + fish2.scale) * 0.8;
    return distance < collisionDistance;
  }

  /**
   * 检查食物碰撞
   */
  checkFoodCollision(fish: Fish3D, food: FoodParticle): boolean {
    const distance = this.calculateDistance(fish.position, food.position);
    const collisionDistance = fish.scale * 0.5 + food.size;
    return distance < collisionDistance;
  }

  /**
   * 计算3D距离
   */
  calculateDistance(pos1: Position3D, pos2: Position3D): number {
    return Math.sqrt(
      (pos1.x - pos2.x) ** 2 +
      (pos1.y - pos2.y) ** 2 +
      (pos1.z - pos2.z) ** 2
    );
  }

  /**
   * 处理鱼吃鱼
   */
  handleFishEating(fish1: Fish3D, fish2: Fish3D) {
    let eater: Fish3D, eaten: Fish3D;
    
    if (fish1.canEat(fish2)) {
      eater = fish1;
      eaten = fish2;
    } else if (fish2.canEat(fish1)) {
      eater = fish2;
      eaten = fish1;
    } else {
      return;
    }
    
    // 移除被吃的鱼
    this.fishList = this.fishList.filter(f => f.id !== eaten.id);
    
    // 吃鱼者成长
    eater.grow();
    eater.state = Fish3DState.EATING;
    
    this.onFishEaten(eater, eaten);
  }

  /**
   * 处理鱼吃食物
   */
  handleFoodEating(fish: Fish3D, food: FoodParticle) {
    food.isEaten = true;
    fish.state = Fish3DState.EATING;
    
    // 小幅成长
    if (Math.random() < 0.3) {
      fish.grow();
      if (fish.isPlayerControlled) {
        this.onPlayerGrow(fish);
      }
    }
    
    this.onFoodEaten(fish, food);
  }

  /**
   * 初始化喂鱼模式
   */
  initializeFeedingMode() {
    // 创建玩家鱼
    const playerFish = new Fish3D(
      'player',
      { x: 0, y: 0, z: 0 },
      1,
      true
    );
    playerFish.color = '#FFD700';
    this.fishList = [playerFish];
    
    // 创建AI鱼类
    this.spawnAIFish();
    
    // 启动定时器
    this.startFoodSpawning();
    this.startAISpawning();
    this.startSurvivalTimer();
    
    this.isGameStarted = true;
  }

  /**
   * 初始化涂鸦模式
   */
  initializeDrawingMode() {
    this.isGameStarted = true;
  }

  /**
   * 生成AI鱼类
   */
  spawnAIFish() {
    const fishCount = GameConfig.FEEDING_MODE.initialFishCount;
    
    for (let i = 0; i < fishCount; i++) {
      const position: Position3D = {
        x: (Math.random() - 0.5) * 16,
        y: (Math.random() - 0.5) * 10,
        z: (Math.random() - 0.5) * 16
      };
      
      const sizeLevel = 1 + Math.floor(Math.random() * 5);
      const aiFish = new Fish3D(`ai_${i}`, position, sizeLevel, false);
      
      aiFish.velocity = {
        x: (Math.random() - 0.5) * 2,
        y: (Math.random() - 0.5) * 2,
        z: (Math.random() - 0.5) * 2
      };
      
      this.fishList = [...this.fishList, aiFish];
    }
  }

  /**
   * 启动食物生成
   */
  startFoodSpawning() {
    this.foodSpawnTimer = setInterval(() => {
      if (this.foodList.length < GameConfig.FEEDING_MODE.maxFoodCount) {
        this.spawnFood();
      }
    }, GameConfig.FEEDING_MODE.foodSpawnRate);
  }

  /**
   * 生成食物
   */
  spawnFood() {
    const position: Position3D = {
      x: (Math.random() - 0.5) * 16,
      y: 5 + Math.random() * 2,
      z: (Math.random() - 0.5) * 16
    };
    
    const food = new FoodParticle(`food_${Date.now()}`, position);
    this.foodList = [...this.foodList, food];
  }

  /**
   * 启动AI鱼生成
   */
  startAISpawning() {
    this.aiSpawnTimer = setInterval(() => {
      const aiFishCount = this.fishList.filter(f => !f.isPlayerControlled).length;
      if (aiFishCount < 6) {
        this.spawnSingleAIFish();
      }
    }, 5000);
  }

  /**
   * 生成单个AI鱼
   */
  spawnSingleAIFish() {
    const position: Position3D = {
      x: (Math.random() - 0.5) * 16,
      y: (Math.random() - 0.5) * 10,
      z: (Math.random() - 0.5) * 16
    };
    
    const sizeLevel = 1 + Math.floor(Math.random() * 8);
    const aiFish = new Fish3D(`ai_${Date.now()}`, position, sizeLevel, false);
    
    aiFish.velocity = {
      x: (Math.random() - 0.5) * 2,
      y: (Math.random() - 0.5) * 2,
      z: (Math.random() - 0.5) * 2
    };
    
    this.fishList = [...this.fishList, aiFish];
  }

  /**
   * 启动生存时间计时器
   */
  startSurvivalTimer() {
    this.survivalTimer = setInterval(() => {
      this.survivalTime++;
    }, 1000);
  }

  /**
   * 清理定时器
   */
  cleanupTimers() {
    [this.gameLoopTimer, this.foodSpawnTimer, this.aiSpawnTimer, this.survivalTimer].forEach(timer => {
      if (timer !== -1) {
        clearInterval(timer);
      }
    });
  }

  /**
   * 摇杆控制
   */
  setPlayerFishVelocity(velocityX: number, velocityY: number, velocityZ: number = 0) {
    const playerFish = this.fishList.find(f => f.isPlayerControlled);
    if (playerFish) {
      const maxSpeed = GameConfig.PHYSICS.maxSpeed;
      playerFish.velocity.x = velocityX * maxSpeed;
      playerFish.velocity.y = velocityY * maxSpeed;
      playerFish.velocity.z = velocityZ * maxSpeed;
      playerFish.state = Fish3DState.SWIMMING;
    }
  }

  /**
   * 摇杆控制回调
   */
  onJoystickTilt(xOrEvent?: number | RockerTiltEvent, yMaybe?: number): void {
    let rawX: number = 0;
    let rawY: number = 0;

    if (typeof xOrEvent === 'number' && typeof yMaybe === 'number') {
      rawX = xOrEvent;
      rawY = yMaybe;
    } else if (typeof xOrEvent === 'object' && xOrEvent) {
      const event = xOrEvent as RockerTiltEvent;
      rawX = event.x ?? event.tiltX ?? event.ratioX ?? 0;
      rawY = event.y ?? event.tiltY ?? event.ratioY ?? 0;
    }

    const deadZone = 0.1;
    rawX = Math.abs(rawX) < deadZone ? 0 : rawX;
    rawY = Math.abs(rawY) < deadZone ? 0 : rawY;
    
    this.joystickVecX = Math.max(-1, Math.min(1, rawX));
    this.joystickVecY = Math.max(-1, Math.min(1, -rawY));

    if (this.currentGameMode === GameMode.FEEDING_FISH) {
      this.setPlayerFishVelocity(this.joystickVecX, this.joystickVecY, 0);
    }
  }

  /**
   * 事件回调
   */
  onFishEaten(eater: Fish3D, eaten: Fish3D) {
    if (eater.isPlayerControlled) {
      this.fishEaten++;
      this.gameScore += eaten.sizeLevel * 10;
    } else if (eaten.isPlayerControlled) {
      this.gameOver();
    }
  }

  onFoodEaten(fish: Fish3D, food: FoodParticle) {
    if (fish.isPlayerControlled) {
      this.foodEaten++;
      this.gameScore += 5;
    }
  }

  onPlayerGrow(fish: Fish3D) {
    this.playerLevel = fish.sizeLevel;
    console.info(`玩家成长到等级 ${this.playerLevel}`);
  }

  /**
   * 游戏结束
   */
  gameOver() {
    this.cleanupTimers();
    this.isGameStarted = false;
    
    AlertDialog.show({
      title: '游戏结束',
      message: `生存时间: ${this.survivalTime}秒\n吃掉鱼类: ${this.fishEaten}条\n最高等级: ${this.playerLevel}`,
      primaryButton: {
        value: '重新开始',
        action: () => {
          this.restartGame();
        }
      },
      secondaryButton: {
        value: '返回首页',
        action: () => {
          router.replaceUrl({ url: 'pages/Index' });
        }
      }
    });
  }

  /**
   * 重新开始游戏
   */
  restartGame() {
    this.gameScore = 0;
    this.playerLevel = 1;
    this.fishEaten = 0;
    this.foodEaten = 0;
    this.survivalTime = 0;
    this.initializeGame();
  }

  /**
   * 涂鸦完成回调
   */
  onPaintFinished(coloredFishImage?: Resource, drawingData?: DrawPoint[]) {
    if (drawingData && drawingData.length > 0) {
      const position: Position3D = {
        x: (Math.random() - 0.5) * 10,
        y: (Math.random() - 0.5) * 6,
        z: (Math.random() - 0.5) * 10
      };
      
      const paintedFish = new Fish3D(`painted_${Date.now()}`, position, 2, false);
      paintedFish.drawingPoints = drawingData;
      paintedFish.state = Fish3DState.SWIMMING;
      
      paintedFish.velocity = {
        x: (Math.random() - 0.5) * 3,
        y: (Math.random() - 0.5) * 2,
        z: (Math.random() - 0.5) * 3
      };
      
      this.fishList = [...this.fishList, paintedFish];
      this.isPaintPanelVisible = false;
      
      console.info('涂鸦鱼类已添加到海洋中');
    }
  }

  build() {
    Stack() {
      // 3D海洋背景
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 180,
          colors: [
            ['#87CEEB', 0.0],
            ['#4682B4', 0.3],
            ['#191970', 0.7],
            ['#000080', 1.0]
          ]
        })

      // 3D透视容器
      Stack() {
        // 渲染所有鱼类
        ForEach(this.fishList, (fish: Fish3D) => {
          Fish3DRenderer({ fish: fish })
        }, (fish: Fish3D) => fish.id)
        
        // 渲染所有食物
        ForEach(this.foodList, (food: FoodParticle) => {
          if (!food.isEaten) {
            FoodRenderer({ food: food })
          }
        }, (food: FoodParticle) => food.id)
      }
      .width('100%')
      .height('100%')
      // 简化的3D效果
      .translate({ x: 0, y: 0 })

      // 顶部状态栏
      Row() {
        if (this.currentGameMode === GameMode.FEEDING_FISH) {
          Text(`等级: ${this.playerLevel}`)
            .fontSize(16)
            .fontColor('#FFFFFF')
            .fontWeight(FontWeight.Bold)
          
          Text(`分数: ${this.gameScore}`)
            .fontSize(16)
            .fontColor('#FFFFFF')
            .margin({ left: 20 })
          
          Text(`时间: ${this.survivalTime}s`)
            .fontSize(16)
            .fontColor('#FFFFFF')
            .margin({ left: 20 })
        } else {
          Text(`鱼类数量: ${this.fishList.length}`)
            .fontSize(16)
            .fontColor('#FFFFFF')
            .fontWeight(FontWeight.Bold)
        }
        
        Blank()
        
        Button('返回')
          .fontSize(14)
          .backgroundColor('rgba(0,0,0,0.3)')
          .fontColor('#FFFFFF')
          .borderRadius(15)
          .onClick(() => {
            router.replaceUrl({ url: 'pages/Index' });
          })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 10 })
      .zIndex(1000)

      // 控制按钮
      if (this.currentGameMode === GameMode.CASUAL_DRAWING) {
        Button() {
          Column() {
            Text('🎨')
              .fontSize(24)
            Text('涂鸦')
              .fontSize(12)
              .fontColor('#FFFFFF')
          }
        }
        .width(60)
        .height(60)
        .backgroundColor('#FF6B9D')
        .borderRadius(30)
        .position({ x: '85%', y: '15%' })
        .onClick(() => {
          this.isPaintPanelVisible = true;
        })
      } else {
        RockerComponent({
          rockerOptions: {
            tiltRadius: this.joystickRadius,
            coordinate: CoordinateType.cartesian
          },
          tiltEvent: (x: number, y?: number): void => {
            this.onJoystickTilt(x, y);
          }
        })
          .width('120vp')
          .height('120vp')
          .position({ x: '75%', y: '70%' })
          .zIndex(1000)
      }

      // 涂鸦面板
      if (this.isPaintPanelVisible) {
        PaintPanel({
          onFinish: (coloredFishImage?: Resource, drawingData?: DrawPoint[]) => {
            this.onPaintFinished(coloredFishImage, drawingData);
          },
          onClose: () => {
            this.isPaintPanelVisible = false;
          }
        })
        .zIndex(2000)
      }

      // 装饰性气泡
      ForEach([1, 2, 3, 4, 5], (index: number) => {
        Circle({ width: 20 + index * 5, height: 20 + index * 5 })
          .fill(`rgba(255,255,255,${0.1 + index * 0.05})`)
          .position({ 
            x: `${20 + index * 15}%`, 
            y: `${30 + index * 10}%` 
          })
          .translate({ 
            y: Math.sin(this.animationTrigger * 0.01 + index) * 30
          })
      })
    }
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}