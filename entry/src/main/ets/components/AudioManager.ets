import media from '@ohos.multimedia.media';

/**
 * 音效管理器
 * 管理游戏中的背景音乐和音效
 */
export class AudioManager {
  private static instance: AudioManager;
  private backgroundPlayer: media.AVPlayer | null = null;
  private effectPlayers: Map<string, media.AVPlayer> = new Map();
  private isBackgroundMusicEnabled: boolean = true;
  private isSoundEffectsEnabled: boolean = true;

  private constructor() {}

  static getInstance(): AudioManager {
    if (!AudioManager.instance) {
      AudioManager.instance = new AudioManager();
    }
    return AudioManager.instance;
  }

  /**
   * 初始化背景音乐
   */
  async initBackgroundMusic(): Promise<void> {
    try {
      if (this.backgroundPlayer) {
        await this.backgroundPlayer.release();
      }

      this.backgroundPlayer = await media.createAVPlayer();
      this.backgroundPlayer.url = 'resource://RAWFILE/ocean_bg_music.mp3';
      this.backgroundPlayer.loop = true;

      this.backgroundPlayer.on('stateChange', async (state) => {
        console.info(`Background music state: ${state}`);
        switch (state) {
          case 'initialized':
            await this.backgroundPlayer?.prepare();
            break;
          case 'prepared':
            if (this.isBackgroundMusicEnabled) {
              await this.backgroundPlayer?.play();
            }
            break;
          case 'error':
            console.error('Background music error');
            break;
        }
      });

      this.backgroundPlayer.on('error', (error) => {
        console.error('Background music error:', JSON.stringify(error));
      });

    } catch (error) {
      console.error('Failed to initialize background music:', error);
    }
  }

  /**
   * 播放音效
   */
  async playEffect(effectName: string, audioFile: string): Promise<void> {
    if (!this.isSoundEffectsEnabled) return;

    try {
      let player = this.effectPlayers.get(effectName);
      
      if (!player) {
        player = await media.createAVPlayer();
        player.url = `resource://RAWFILE/${audioFile}`;
        this.effectPlayers.set(effectName, player);

        player.on('stateChange', async (state) => {
          if (state === 'initialized') {
            await player?.prepare();
          } else if (state === 'prepared') {
            await player?.play();
          }
        });
      } else {
        // 重置并播放
        await player.reset();
        player.url = `resource://RAWFILE/${audioFile}`;
        await player.prepare();
      }

    } catch (error) {
      console.error(`Failed to play effect ${effectName}:`, error);
    }
  }

  /**
   * 播放吃鱼音效
   */
  async playEatFishSound(): Promise<void> {
    await this.playEffect('eat_fish', 'eat_fish.mp3');
  }

  /**
   * 播放吃食物音效
   */
  async playEatFoodSound(): Promise<void> {
    await this.playEffect('eat_food', 'eat_food.mp3');
  }

  /**
   * 播放成长音效
   */
  async playGrowSound(): Promise<void> {
    await this.playEffect('grow', 'grow.mp3');
  }

  /**
   * 播放游戏结束音效
   */
  async playGameOverSound(): Promise<void> {
    await this.playEffect('game_over', 'game_over.mp3');
  }

  /**
   * 切换背景音乐
   */
  toggleBackgroundMusic(): void {
    this.isBackgroundMusicEnabled = !this.isBackgroundMusicEnabled;
    
    if (this.backgroundPlayer) {
      if (this.isBackgroundMusicEnabled) {
        this.backgroundPlayer.play();
      } else {
        this.backgroundPlayer.pause();
      }
    }
  }

  /**
   * 切换音效
   */
  toggleSoundEffects(): void {
    this.isSoundEffectsEnabled = !this.isSoundEffectsEnabled;
  }

  /**
   * 清理资源
   */
  async cleanup(): Promise<void> {
    try {
      if (this.backgroundPlayer) {
        await this.backgroundPlayer.release();
        this.backgroundPlayer = null;
      }

      for (const [name, player] of this.effectPlayers) {
        await player.release();
      }
      this.effectPlayers.clear();

    } catch (error) {
      console.error('Failed to cleanup audio resources:', error);
    }
  }

  /**
   * 获取背景音乐状态
   */
  isBackgroundMusicPlaying(): boolean {
    return this.isBackgroundMusicEnabled;
  }

  /**
   * 获取音效状态
   */
  areSoundEffectsEnabled(): boolean {
    return this.isSoundEffectsEnabled;
  }
}