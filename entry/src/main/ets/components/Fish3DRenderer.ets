import { Fish3D, Fish3DState, FoodParticle, DrawPoint } from '../model/GameTypes';

/**
 * 3D鱼类渲染组件
 * 使用CSS 3D Transform和ArkUI动画实现3D效果
 */
@Component
export struct Fish3DRenderer {
  @Prop fish: Fish3D;
  @State animationPhase: number = 0;
  private animationTimer: number = -1;

  aboutToAppear() {
    // 启动游泳动画
    this.animationTimer = setInterval(() => {
      this.animationPhase += 0.1;
    }, 50);
  }

  aboutToDisappear() {
    if (this.animationTimer !== -1) {
      clearInterval(this.animationTimer);
      this.animationTimer = -1;
    }
  }

  /**
   * 获取鱼类状态对应的动画效果
   */
  getStateAnimation(): AnimateParam {
    switch (this.fish.state) {
      case Fish3DState.EATING:
        return {
          duration: 300,
          curve: Curve.EaseInOut,
          iterations: 2,
          playMode: PlayMode.Alternate
        } as AnimateParam;
      case Fish3DState.GROWING:
        return {
          duration: 500,
          curve: Curve.EaseOut,
          iterations: 1,
          playMode: PlayMode.Normal
        } as AnimateParam;
      default:
        return {
          duration: 2000,
          curve: Curve.Linear,
          iterations: -1,
          playMode: PlayMode.Normal
        } as AnimateParam;
    }
  }

  /**
   * 获取鱼类状态对应的缩放效果
   */
  getStateScale(): number {
    switch (this.fish.state) {
      case Fish3DState.EATING:
        return this.fish.scale * 1.2;
      case Fish3DState.GROWING:
        return this.fish.scale * 1.3;
      default:
        return this.fish.scale;
    }
  }

  /**
   * 渲染涂鸦效果（休闲模式）
   */
  @Builder
  DrawingOverlay() {
    if (this.fish.drawingPoints && this.fish.drawingPoints.length > 0) {
      Stack() {
        // 绘制涂鸦点
        ForEach(this.fish.drawingPoints, (point: DrawPoint, index: number) => {
          Circle({ width: 6, height: 6 })
            .fill(point.color)
            .position({ 
              x: (point.x / 300) * 80 - 3,
              y: (point.y / 180) * 60 - 3
            })
            .opacity(0.8)
        }, (point: DrawPoint, index: number) => `${this.fish.id}_point_${index}`)
        
        // 连接线条
        ForEach(this.fish.drawingPoints.slice(0, -1), (point: DrawPoint, index: number) => {
          if (this.fish.drawingPoints && index + 1 < this.fish.drawingPoints.length) {
            Line()
              .width(3)
              .backgroundColor(point.color)
              .startPoint([
                (point.x / 300) * 80,
                (point.y / 180) * 60
              ])
              .endPoint([
                (this.fish.drawingPoints![index + 1].x / 300) * 80,
                (this.fish.drawingPoints![index + 1].y / 180) * 60
              ])
              .opacity(0.6)
          }
        }, (point: DrawPoint, index: number) => `${this.fish.id}_line_${index}`)
      }
      .width(80)
      .height(60)
    }
  }

  /**
   * 鱼类基础形状
   */
  @Builder
  FishShape() {
    Stack() {
      // 鱼身体（椭圆）
      Ellipse({ width: 60, height: 40 })
        .fill(this.fish.color)
        .stroke('#FFFFFF')
        .strokeWidth(2)
        .shadow({ radius: 8, color: this.fish.color, offsetY: 3 })
      
      // 鱼尾巴
      Polygon({ width: 25, height: 30 })
        .points([
          [0, 15], [20, 0], [25, 15], [20, 30]
        ])
        .fill(this.fish.color)
        .stroke('#FFFFFF')
        .strokeWidth(1)
        .position({ x: -35, y: 5 })
        .rotate({ angle: Math.sin(this.animationPhase) * 15 }) // 摆尾动画
      
      // 鱼鳍
      Ellipse({ width: 15, height: 25 })
        .fill(this.fish.color)
        .opacity(0.8)
        .position({ x: -5, y: -15 })
        .rotate({ angle: Math.sin(this.animationPhase + 1) * 10 })
      
      Ellipse({ width: 15, height: 25 })
        .fill(this.fish.color)
        .opacity(0.8)
        .position({ x: -5, y: 15 })
        .rotate({ angle: Math.sin(this.animationPhase + 1) * -10 })
      
      // 鱼眼睛
      Circle({ width: 12, height: 12 })
        .fill('#FFFFFF')
        .position({ x: 15, y: -8 })
      
      Circle({ width: 6, height: 6 })
        .fill('#000000')
        .position({ x: 17, y: -7 })
      
      // 嘴巴
      Ellipse({ width: 8, height: 4 })
        .fill('#FF69B4')
        .position({ x: 25, y: 2 })
        .opacity(this.fish.state === Fish3DState.EATING ? 1.0 : 0.7)
      
      // 涂鸦覆盖层
      this.DrawingOverlay()
    }
    .width(80)
    .height(60)
  }

  build() {
    Stack() {
      this.FishShape()
    }
    .width(80)
    .height(60)
    // 3D变换
    .translate({ 
      x: this.fish.position.x * 30,  // 转换为屏幕坐标
      y: -this.fish.position.y * 30  // Y轴翻转
    })
    .rotate({ 
      angle: this.fish.rotation.rotateZ + Math.sin(this.animationPhase) * 3 
    })
    .scale({ 
      x: this.getStateScale(),
      y: this.getStateScale(),
      z: this.getStateScale()
    })
    // 透视效果 - 使用简化的缩放效果模拟深度
    .scale({ 
      x: Math.max(0.5, 1.0 - Math.abs(this.fish.position.z) * 0.02),
      y: Math.max(0.5, 1.0 - Math.abs(this.fish.position.z) * 0.02)
    })
    // 状态动画
    .animation(this.getStateAnimation())
    // 玩家控制的鱼有特殊边框
    .border(this.fish.isPlayerControlled ? {
      width: 3,
      color: '#FFD700',
      style: BorderStyle.Solid
    } : undefined)
    .borderRadius(this.fish.isPlayerControlled ? 10 : 0)
    // 根据Z轴位置调整透明度（景深效果）
    .opacity(Math.max(0.3, 1.0 - Math.abs(this.fish.position.z) * 0.05))
  }
}

/**
 * 3D食物粒子渲染组件
 */
@Component
export struct FoodRenderer {
  @Prop food: FoodParticle;
  @State sparklePhase: number = 0;
  private sparkleTimer: number = -1;

  aboutToAppear() {
    this.sparkleTimer = setInterval(() => {
      this.sparklePhase += 0.2;
    }, 100);
  }

  aboutToDisappear() {
    if (this.sparkleTimer !== -1) {
      clearInterval(this.sparkleTimer);
      this.sparkleTimer = -1;
    }
  }

  build() {
    Stack() {
      // 食物主体
      Circle({ width: this.food.size * 40, height: this.food.size * 40 })
        .fill(this.food.color)
        .stroke('#FFF8DC')
        .strokeWidth(1)
        .shadow({ radius: 5, color: this.food.color, offsetY: 2 })
      
      // 闪烁效果
      Circle({ width: this.food.size * 50, height: this.food.size * 50 })
        .fill('transparent')
        .stroke(this.food.color)
        .strokeWidth(2)
        .opacity(Math.abs(Math.sin(this.sparklePhase)) * 0.5)
      
      // 内部高光
      Circle({ width: this.food.size * 20, height: this.food.size * 20 })
        .fill('#FFFFFF')
        .opacity(0.6)
        .position({ x: -this.food.size * 8, y: -this.food.size * 8 })
    }
    .translate({ 
      x: this.food.position.x * 30,
      y: -this.food.position.y * 30
    })
    .rotate({ angle: this.sparklePhase * 10 })
    .scale({ 
      x: 1 + Math.sin(this.sparklePhase) * 0.1,
      y: 1 + Math.sin(this.sparklePhase) * 0.1,
      z: 1
    })
    .opacity(this.food.isEaten ? 0 : Math.max(0.3, 1.0 - Math.abs(this.food.position.z) * 0.05))
    .animation({
      duration: 200,
      curve: Curve.EaseOut
    })
  }
}